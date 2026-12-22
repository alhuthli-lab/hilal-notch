//
//  PrayerSchedule.swift
//  boringNotch
//
//  Offline prayer time calculation, built on the Adhan library.
//

import Adhan
import Foundation

struct PrayerCity: Identifiable, Hashable {
    let id: String
    private let nameResource: LocalizedStringResource
    let latitude: Double
    let longitude: Double
    let timeZoneID: String
    let method: CalculationMethod

    var name: String { String(localized: nameResource) }
    var timeZone: TimeZone { TimeZone(identifier: timeZoneID) ?? .current }

    static func == (lhs: PrayerCity, rhs: PrayerCity) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }

    init(
        _ id: String, _ name: LocalizedStringResource, _ latitude: Double, _ longitude: Double,
        _ timeZoneID: String, _ method: CalculationMethod
    ) {
        self.id = id
        self.nameResource = name
        self.latitude = latitude
        self.longitude = longitude
        self.timeZoneID = timeZoneID
        self.method = method
    }

    static let all: [PrayerCity] = [
        .init("makkah", "Makkah", 21.4225, 39.8262, "Asia/Riyadh", .ummAlQura),
        .init("madinah", "Madinah", 24.4686, 39.6142, "Asia/Riyadh", .ummAlQura),
        .init("riyadh", "Riyadh", 24.7136, 46.6753, "Asia/Riyadh", .ummAlQura),
        .init("jeddah", "Jeddah", 21.5433, 39.1728, "Asia/Riyadh", .ummAlQura),
        .init("taif", "Taif", 21.2703, 40.4158, "Asia/Riyadh", .ummAlQura),
        .init("dammam", "Dammam", 26.4207, 50.0888, "Asia/Riyadh", .ummAlQura),
        .init("ahsa", "Al-Ahsa", 25.3833, 49.5867, "Asia/Riyadh", .ummAlQura),
        .init("buraidah", "Buraidah", 26.3260, 43.9750, "Asia/Riyadh", .ummAlQura),
        .init("hail", "Hail", 27.5219, 41.6907, "Asia/Riyadh", .ummAlQura),
        .init("tabuk", "Tabuk", 28.3838, 36.5550, "Asia/Riyadh", .ummAlQura),
        .init("abha", "Abha", 18.2164, 42.5053, "Asia/Riyadh", .ummAlQura),
        .init("jazan", "Jazan", 16.8892, 42.5511, "Asia/Riyadh", .ummAlQura),
        .init("najran", "Najran", 17.4933, 44.1277, "Asia/Riyadh", .ummAlQura),
        .init("cairo", "Cairo", 30.0444, 31.2357, "Africa/Cairo", .egyptian),
        .init("alexandria", "Alexandria", 31.2001, 29.9187, "Africa/Cairo", .egyptian),
        .init("dubai", "Dubai", 25.2048, 55.2708, "Asia/Dubai", .dubai),
        .init("abudhabi", "Abu Dhabi", 24.4539, 54.3773, "Asia/Dubai", .dubai),
        .init("kuwait", "Kuwait", 29.3759, 47.9774, "Asia/Kuwait", .kuwait),
        .init("doha", "Doha", 25.2854, 51.5310, "Asia/Qatar", .qatar),
        .init("istanbul", "Istanbul", 41.0082, 28.9784, "Europe/Istanbul", .turkey),
        .init("london", "London", 51.5074, -0.1278, "Europe/London", .moonsightingCommittee),
        .init("newyork", "New York", 40.7128, -74.0060, "America/New_York", .moonsightingCommittee),
        .init("kualalumpur", "Kuala Lumpur", 3.1390, 101.6869, "Asia/Kuala_Lumpur", .singapore),
    ]

    /// First listed city in the Mac's time zone, otherwise Makkah.
    static var suggested: PrayerCity {
        all.first { $0.timeZoneID == TimeZone.current.identifier } ?? all[0]
    }

    static func with(id: String) -> PrayerCity {
        all.first { $0.id == id } ?? suggested
    }
}

struct PrayerEntry: Identifiable, Equatable {
    let prayer: Prayer
    let date: Date

    var id: Date { date }
    /// Sunrise is displayed but is not a prayer: no countdown and no alert.
    var isPrayer: Bool { prayer != .sunrise }

    var name: String {
        switch prayer {
        case .fajr: return String(localized: "Fajr")
        case .sunrise: return String(localized: "Sunrise")
        case .dhuhr: return String(localized: "Dhuhr")
        case .asr: return String(localized: "Asr")
        case .maghrib: return String(localized: "Maghrib")
        case .isha: return String(localized: "Isha")
        }
    }
}

enum PrayerSchedule {
    /// The six times for the civil day containing `date` in the city's time zone.
    static func day(containing date: Date, in city: PrayerCity) -> [PrayerEntry] {
        // Always Gregorian: the Mac itself may be set to the Hijri calendar.
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = city.timeZone
        let components = gregorian.dateComponents([.year, .month, .day], from: date)

        var parameters = city.method.params
        if city.method == .ummAlQura, isRamadan(date, timeZone: city.timeZone) {
            // Umm al-Qura delays Isha to two hours after Maghrib in Ramadan.
            parameters.adjustments.isha = 30
        }

        guard let times = PrayerTimes(
            coordinates: Coordinates(latitude: city.latitude, longitude: city.longitude),
            date: components,
            calculationParameters: parameters
        ) else { return [] }

        return [
            PrayerEntry(prayer: .fajr, date: times.fajr),
            PrayerEntry(prayer: .sunrise, date: times.sunrise),
            PrayerEntry(prayer: .dhuhr, date: times.dhuhr),
            PrayerEntry(prayer: .asr, date: times.asr),
            PrayerEntry(prayer: .maghrib, date: times.maghrib),
            PrayerEntry(prayer: .isha, date: times.isha),
        ]
    }

    static func upcomingPrayers(after date: Date, days: Int, in city: PrayerCity) -> [PrayerEntry] {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = city.timeZone
        return (0..<days)
            .compactMap { gregorian.date(byAdding: .day, value: $0, to: date) }
            .flatMap { day(containing: $0, in: city) }
            .filter { $0.isPrayer && $0.date > date }
    }

    static func next(after date: Date, in city: PrayerCity) -> PrayerEntry? {
        upcomingPrayers(after: date, days: 2, in: city).first
    }

    /// The language the app is shown in, always with Western digits so the countdown matches.
    static var displayLocale: Locale {
        Locale(identifier: (Bundle.main.preferredLocalizations.first ?? "en") + "@numbers=latn")
    }

    static func hijriDate(_ date: Date, timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .islamicUmmAlQura)
        formatter.locale = displayLocale
        formatter.timeZone = timeZone
        formatter.dateFormat = "d MMMM y"
        return formatter.string(from: date)
    }

    private static func isRamadan(_ date: Date, timeZone: TimeZone) -> Bool {
        var hijri = Calendar(identifier: .islamicUmmAlQura)
        hijri.timeZone = timeZone
        return hijri.component(.month, from: date) == 9
    }
}
