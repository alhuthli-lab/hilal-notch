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
    static let prayerAlertsEnabled = Key<Bool>("prayerAlertsEnabled", default: false)
}

@MainActor
final class PrayerTimesManager: ObservableObject {
    static let shared = PrayerTimesManager()

    @Published private(set) var city: PrayerCity
    @Published private(set) var alertsEnabled: Bool
    /// Set when macOS refuses notifications, so the view can explain why alerts stay off.
    @Published private(set) var alertsDenied = false

    // macOS keeps at most 64 pending notifications: 5 prayers x 10 days fits.
    private let daysScheduledAhead = 10
    private var dayChangeObserver: NSObjectProtocol?

    private init() {
        city = PrayerCity.with(id: Defaults[.prayerCityID])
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
        city = newCity
        Defaults[.prayerCityID] = newCity.id
        rescheduleAlerts()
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
