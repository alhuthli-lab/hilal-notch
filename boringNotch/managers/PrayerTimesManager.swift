//
//  PrayerTimesManager.swift
//  boringNotch
//

import Defaults
import Foundation
import UserNotifications

extension Defaults.Keys {
    /// Empty until the user picks a city; a suggestion based on the time zone is used meanwhile.
    static let prayerCityID = Key<String>("prayerCityID", default: "")
    /// A PrayerMethod raw value; empty means the usual one for the city.
    static let prayerMethod = Key<String>("prayerMethod", default: "")
    static let prayerAsr = Key<String>("prayerAsr", default: AsrChoice.automatic.rawValue)
    static let prayerAlertsEnabled = Key<Bool>("prayerAlertsEnabled", default: false)
}

@MainActor
final class PrayerTimesManager: ObservableObject {
    static let shared = PrayerTimesManager()

    /// The chosen city, with the user's calculation choices applied.
    @Published private(set) var city: PrayerCity
    /// The method and Asr time that are usual in the chosen city.
    private(set) var cityDefaults: PrayerCity
    /// nil means automatic.
    @Published private(set) var method: PrayerMethod?
    @Published private(set) var asr: AsrChoice
    @Published private(set) var alertsEnabled: Bool
    /// Set when macOS refuses notifications, so the view can explain why alerts stay off.
    @Published private(set) var alertsDenied = false

    // macOS keeps at most 64 pending notifications: 5 prayers x 10 days fits.
    private let daysScheduledAhead = 10
    private var dayChangeObserver: NSObjectProtocol?

    private init() {
        let chosenMethod = PrayerMethod(rawValue: Defaults[.prayerMethod])
        let chosenAsr = AsrChoice(rawValue: Defaults[.prayerAsr]) ?? .automatic
        let chosenCity = PrayerCity.with(id: Defaults[.prayerCityID])
        method = chosenMethod
        asr = chosenAsr
        cityDefaults = chosenCity
        city = Self.applying(chosenMethod, chosenAsr, to: chosenCity)
        alertsEnabled = Defaults[.prayerAlertsEnabled]
    }

    /// Called at launch to refresh the scheduled alerts, then again every day.
    func start() {
        guard dayChangeObserver == nil else { return }
        dayChangeObserver = NotificationCenter.default.addObserver(
            forName: .NSCalendarDayChanged, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.rescheduleAlerts() }
        }
        rescheduleAlerts()
    }

    func select(_ newCity: PrayerCity) {
        cityDefaults = newCity
        Defaults[.prayerCityID] = newCity.id
        update()
    }

    func select(_ newMethod: PrayerMethod?) {
        method = newMethod
        Defaults[.prayerMethod] = newMethod?.rawValue ?? ""
        update()
    }

    func select(_ newAsr: AsrChoice) {
        asr = newAsr
        Defaults[.prayerAsr] = newAsr.rawValue
        update()
    }

    private func update() {
        city = Self.applying(method, asr, to: cityDefaults)
        rescheduleAlerts()
    }

    private static func applying(_ method: PrayerMethod?, _ asr: AsrChoice, to city: PrayerCity) -> PrayerCity {
        var city = city
        if let method { city.method = method }
        if asr != .automatic { city.hanafiAsr = asr == .hanafi }
        return city
    }

    func toggleAlerts() {
        if alertsEnabled {
            setAlerts(false)
            return
        }
        Task {
            let granted = (try? await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound])) ?? false
            alertsDenied = !granted
            setAlerts(granted)
        }
    }

    private func setAlerts(_ enabled: Bool) {
        alertsEnabled = enabled
        Defaults[.prayerAlertsEnabled] = enabled
        rescheduleAlerts()
    }

    private func rescheduleAlerts() {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        guard alertsEnabled else { return }

        for entry in PrayerSchedule.upcomingPrayers(after: Date(), days: daysScheduledAhead, in: city) {
            let content = UNMutableNotificationContent()
            content.title = String(localized: "Time for \(entry.name) prayer")
            content.body = String(localized: "Times for \(city.name)")
            content.sound = .default

            // UTC components keep the alert at the right instant if the Mac changes time zone.
            var utc = Calendar(identifier: .gregorian)
            utc.timeZone = TimeZone(secondsFromGMT: 0)!
            var components = utc.dateComponents([.year, .month, .day, .hour, .minute], from: entry.date)
            components.calendar = utc
            components.timeZone = utc.timeZone

            center.add(UNNotificationRequest(
                identifier: "prayer-\(Int(entry.date.timeIntervalSince1970))",
                content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            ))
        }
    }
}
