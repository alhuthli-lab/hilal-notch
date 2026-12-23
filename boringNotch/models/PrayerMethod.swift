//
//  PrayerMethod.swift
//  boringNotch
//

import Adhan
import Foundation

/// How Fajr and Isha are calculated. Raw values are saved in the user's settings.
enum PrayerMethod: String, CaseIterable, Identifiable {
    case ummAlQura, gulf, kuwait, qatar, dubai, egyptian, jordan, morocco, algeria, tunisia
    case turkey, karachi, tehran, singapore, muslimWorldLeague, moonsighting, northAmerica, france, russia

    var id: String { rawValue }

    var name: String {
        switch self {
        case .ummAlQura: String(localized: "Umm al-Qura, Makkah")
        case .gulf: String(localized: "Gulf region")
        case .kuwait: String(localized: "Kuwait")
        case .qatar: String(localized: "Qatar")
        case .dubai: String(localized: "United Arab Emirates")
        case .egyptian: String(localized: "Egyptian General Authority of Survey")
        case .jordan: String(localized: "Jordan")
        case .morocco: String(localized: "Morocco")
        case .algeria: String(localized: "Algeria")
        case .tunisia: String(localized: "Tunisia")
        case .turkey: String(localized: "Turkey (Diyanet)")
        case .karachi: String(localized: "University of Islamic Sciences, Karachi")
        case .tehran: String(localized: "University of Tehran")
        case .singapore: String(localized: "Malaysia, Indonesia and Singapore")
        case .muslimWorldLeague: String(localized: "Muslim World League")
        case .moonsighting: String(localized: "Moonsighting Committee")
        case .northAmerica: String(localized: "North America (ISNA)")
        case .france: String(localized: "France (UOIF)")
        case .russia: String(localized: "Russia")
        }
    }

    var parameters: CalculationParameters {
        switch self {
        case .ummAlQura: CalculationMethod.ummAlQura.params
        case .kuwait: CalculationMethod.kuwait.params
        case .qatar: CalculationMethod.qatar.params
        case .dubai: CalculationMethod.dubai.params
        case .egyptian: CalculationMethod.egyptian.params
        case .turkey: CalculationMethod.turkey.params
        case .karachi: CalculationMethod.karachi.params
        case .tehran: CalculationMethod.tehran.params
        case .singapore: CalculationMethod.singapore.params
        case .muslimWorldLeague: CalculationMethod.muslimWorldLeague.params
        case .moonsighting: CalculationMethod.moonsightingCommittee.params
        case .northAmerica: CalculationMethod.northAmerica.params
        // The library has no preset for these; the values are the ones published by api.aladhan.com/v1/methods.
        case .gulf: Self.custom(fajr: 19.5, ishaMinutes: 90)
        case .jordan: Self.custom(fajr: 18, isha: 18, maghribDelay: 5)
        case .morocco: Self.custom(fajr: 19, isha: 17, dhuhrDelay: 5, maghribDelay: 5)
        case .algeria: Self.custom(fajr: 18, isha: 17)
        case .tunisia: Self.custom(fajr: 18, isha: 18)
        case .france: Self.custom(fajr: 12, isha: 12)
        case .russia: Self.custom(fajr: 16, isha: 15)
        }
    }

    private static func custom(
        fajr: Double, isha: Double = 0, ishaMinutes: Int = 0, dhuhrDelay: Int = 0, maghribDelay: Int = 0
    ) -> CalculationParameters {
        var parameters = CalculationMethod.other.params
        parameters.fajrAngle = fajr
        parameters.ishaAngle = isha
        parameters.ishaInterval = ishaMinutes
        parameters.adjustments.dhuhr = dhuhrDelay
        parameters.adjustments.maghrib = maghribDelay
        return parameters
    }

    /// The usual method in a country, by ISO code.
    static func usual(in country: String) -> PrayerMethod {
        switch country {
        case "SA", "YE": .ummAlQura
        case "BH", "OM": .gulf
        case "KW": .kuwait
        case "QA": .qatar
        case "AE": .dubai
        case "EG", "SD", "LY", "SY", "LB", "IQ", "PS": .egyptian
        case "JO": .jordan
        case "MA", "EH": .morocco
        case "DZ": .algeria
        case "TN": .tunisia
        case "TR": .turkey
        case "PK", "IN", "BD", "AF": .karachi
        case "IR": .tehran
        case "MY", "SG", "ID", "BN": .singapore
        case "GB", "IE", "US", "CA": .moonsighting
        case "FR": .france
        case "RU": .russia
        default: .muslimWorldLeague
        }
    }

    /// Where mosques usually pray Asr at the later, Hanafi time.
    static func usesHanafiAsr(in country: String) -> Bool {
        ["PK", "IN", "BD", "AF"].contains(country)
    }
}

enum AsrChoice: String, CaseIterable, Identifiable {
    case automatic, standard, hanafi

    var id: String { rawValue }

    var name: String {
        switch self {
        case .automatic: String(localized: "Automatic")
        case .standard: String(localized: "Standard (Shafi'i, Maliki, Hanbali)")
        case .hanafi: String(localized: "Hanafi (later)")
        }
    }
}
