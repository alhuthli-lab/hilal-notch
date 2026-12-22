//
//  PrayerTimesView.swift
//  boringNotch
//

import SwiftUI

struct PrayerTimesView: View {
    @ObservedObject private var manager = PrayerTimesManager.shared
    @State private var choosingCity = false

    var body: some View {
        Group {
            if choosingCity {
                cityPicker
            } else {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    schedule(at: context.date)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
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
                        pill(manager.city.name, icon: "mappin.and.ellipse", highlighted: false) {
                            choosingCity = true
                        }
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
            Text(verbatim: timeText(entry.date))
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

    private var cityPicker: some View {
        VStack(spacing: 8) {
            HStack {
                Text("Choose a city")
                    .font(.headline)
                    .foregroundStyle(.white)
                Spacer()
                pill(String(localized: "Back"), icon: "xmark", highlighted: false) { choosingCity = false }
            }
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 5), spacing: 6) {
                    ForEach(PrayerCity.all) { city in
                        let selected = city == manager.city
                        Button {
                            manager.select(city)
                            choosingCity = false
                        } label: {
                            Text(verbatim: city.name)
                                .font(.subheadline)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                                .foregroundStyle(selected ? .black : .white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(
                                    selected ? Color.white : Color(nsColor: .secondarySystemFill)))
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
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

    private func timeText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = PrayerSchedule.displayLocale
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = manager.city.timeZone
        formatter.setLocalizedDateFormatFromTemplate("jmm")
        return formatter.string(from: date)
    }

    private func countdown(to date: Date, from now: Date) -> String {
        let seconds = max(0, Int(date.timeIntervalSince(now).rounded(.up)))
        return String(format: "%02d:%02d:%02d", seconds / 3600, seconds / 60 % 60, seconds % 60)
    }
}
