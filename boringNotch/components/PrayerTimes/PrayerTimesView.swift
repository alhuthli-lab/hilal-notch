//
//  PrayerTimesView.swift
//  boringNotch
//

import SwiftUI

struct PrayerTimesView: View {
    @ObservedObject private var manager = PrayerTimesManager.shared
    @State private var menuIsOpen = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            schedule(at: context.date)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // Keep the notch open while the pointer is over the city menu, which extends beyond it.
        .onReceive(NotificationCenter.default.publisher(for: NSMenu.didBeginTrackingNotification)) { _ in setMenuOpen(true) }
        .onReceive(NotificationCenter.default.publisher(for: NSMenu.didEndTrackingNotification)) { _ in setMenuOpen(false) }
        .onDisappear { setMenuOpen(false) }
    }

    private func setMenuOpen(_ open: Bool) {
        guard open != menuIsOpen else { return }
        menuIsOpen = open
        if open {
            SharingStateManager.shared.beginInteraction()
        } else {
            SharingStateManager.shared.endInteraction()
        }
    }

    private func schedule(at now: Date) -> some View {
        let next = PrayerSchedule.next(after: now, in: manager.city)
        // After Isha the next prayer is tomorrow's Fajr, so show the day it belongs to.
        let entries = PrayerSchedule.day(containing: next?.date ?? now, in: manager.city)

        return VStack(spacing: 12) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Next prayer: \(next?.name ?? "—")")
                        .font(.headline)
                        .foregroundStyle(.white)
                    if let next {
                        Text(verbatim: countdown(to: next.date, from: now))
                            .font(.system(size: 26, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 6) {
                    Text(verbatim: manager.alertsDenied
                        ? String(localized: "Turn on notifications for this app in System Settings")
                        : PrayerSchedule.hijriDate(now, timeZone: manager.city.timeZone))
                        .font(.subheadline)
                        .foregroundStyle(manager.alertsDenied ? .orange : .gray)
                    HStack(spacing: 6) {
                        CityMenu(manager: manager)
                        pill(String(localized: "Alerts"), icon: manager.alertsEnabled ? "bell.fill" : "bell.slash",
                             highlighted: manager.alertsEnabled) {
                            manager.toggleAlerts()
                        }
                        .accessibilityAddTraits(manager.alertsEnabled ? .isSelected : [])
                    }
                }
            }

            HStack(spacing: 6) {
                ForEach(entries) { entry in
                    timeCell(entry, isNext: entry == next)
                }
            }
        }
    }

    private func timeCell(_ entry: PrayerEntry, isNext: Bool) -> some View {
        VStack(spacing: 2) {
            Text(verbatim: entry.name)
                .font(.caption)
                .foregroundStyle(isNext ? .black.opacity(0.7) : .gray)
            Text(verbatim: PrayerSchedule.timeText(entry.date, in: manager.city))
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(isNext ? .black : .white)
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(isNext ? Color.white : Color(nsColor: .secondarySystemFill))
        )
    }

    private func pill(
        _ title: String, icon: String, highlighted: Bool, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                Text(verbatim: title)
            }
            .font(.caption.weight(.medium))
            .foregroundStyle(highlighted ? .black : .white)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(Capsule().fill(highlighted ? Color.white : Color(nsColor: .secondarySystemFill)))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func countdown(to date: Date, from now: Date) -> String {
        let seconds = max(0, Int(date.timeIntervalSince(now).rounded(.up)))
        return String(format: "%02d:%02d:%02d", seconds / 3600, seconds / 60 % 60, seconds % 60)
    }
}

/// Kept apart from the view that redraws every second, so the open menu is not rebuilt under the pointer.
private struct CityMenu: View {
    @ObservedObject var manager: PrayerTimesManager

    var body: some View {
        Menu {
            Button("All cities…") {
                SettingsNavigation.shared.tab = "PrayerTimes"
                // Let the menu finish closing first.
                DispatchQueue.main.async { SettingsWindowController.shared.showWindow() }
            }
            Divider()
            if !PrayerCity.all.contains(manager.city) { item(manager.city) }
            ForEach(PrayerCity.all) { item($0) }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "mappin.and.ellipse")
                Text(verbatim: manager.city.name).lineLimit(1)
                Image(systemName: "chevron.down").imageScale(.small)
            }
            .font(.caption.weight(.medium))
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(Capsule().fill(Color(nsColor: .secondarySystemFill)))
            .contentShape(Capsule())
        }
        .menuStyle(.button)
        .menuIndicator(.hidden)
        .buttonStyle(.plain)
        .fixedSize()
        .accessibilityLabel(Text("City"))
        .accessibilityValue(Text(verbatim: manager.city.name))
    }

    private func item(_ city: PrayerCity) -> some View {
        Toggle(isOn: Binding(get: { city == manager.city }, set: { if $0 { manager.select(city) } })) {
            Text(verbatim: city.name)
        }
    }
}
