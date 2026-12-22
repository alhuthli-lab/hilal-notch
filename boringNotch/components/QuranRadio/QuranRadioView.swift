//
//  QuranRadioView.swift
//  boringNotch
//

import SwiftUI

struct QuranRadioView: View {
    @ObservedObject private var radio = QuranRadioManager.shared
    @State private var choosingReciter = false

    init(choosingReciter: Bool = false) {
        _choosingReciter = State(initialValue: choosingReciter)
    }

    var body: some View {
        if choosingReciter {
            reciterPicker
        } else {
            player
        }
    }

    private var player: some View {
        HStack(spacing: 20) {
            playButton

            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(verbatim: radio.station.name)
                        .font(.headline)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(verbatim: statusText)
                        .font(.subheadline)
                        .foregroundStyle(radio.state == .failed ? .red : .gray)
                }

                HStack(spacing: 8) {
                    stationButton(.cairo, title: Text("Cairo"))
                    stationButton(.saudi, title: Text("Saudi Arabia"))
                    pill(Text("Reciters"), selected: radio.station.isReciter) { choosingReciter = true }
                    sleepButton
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var playButton: some View {
        Button {
            radio.toggle()
        } label: {
            Circle()
                .fill(Color(nsColor: .secondarySystemFill))
                .frame(width: 72, height: 72)
                .overlay {
                    if radio.state == .connecting {
                        ProgressView().controlSize(.small)
                    } else {
                        Image(systemName: radio.isActive ? "stop.fill" : "play.fill")
                            .font(.system(size: 28))
                            .foregroundStyle(.white)
                            // The play triangle should not mirror in right-to-left layout.
                            .environment(\.layoutDirection, .leftToRight)
                    }
                }
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(radio.isActive ? Text("Stop") : Text("Play"))
    }

    private var sleepButton: some View {
        Button {
            radio.cycleSleepTimer()
        } label: {
            HStack(spacing: 5) {
                Image(systemName: radio.sleepDate == nil ? "timer" : "moon.zzz.fill")
                if let date = radio.sleepDate {
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        Text(verbatim: remaining(until: date, from: context.date)).monospacedDigit()
                    }
                } else {
                    Text("Sleep timer")
                }
            }
            .font(.subheadline.weight(.medium))
            .foregroundStyle(radio.sleepDate == nil ? .white : .black)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Capsule().fill(radio.sleepDate == nil ? Color(nsColor: .secondarySystemFill) : .white))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .disabled(!radio.isActive)
        .opacity(radio.isActive ? 1 : 0.5)
        .accessibilityLabel(Text("Sleep timer"))
        .help(Text("Sleep timer"))
    }

    private func remaining(until date: Date, from now: Date) -> String {
        let seconds = max(0, Int(date.timeIntervalSince(now).rounded(.up)))
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }

    private func stationButton(_ station: QuranRadioStation, title: Text) -> some View {
        pill(title, selected: radio.station == station) { radio.select(station) }
            .accessibilityLabel(Text(verbatim: station.name))
    }

    private func pill(_ title: Text, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            title
                .font(.subheadline.weight(.medium))
                .lineLimit(1)
                .foregroundStyle(selected ? .black : .white)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(Capsule().fill(selected ? Color.white : Color(nsColor: .secondarySystemFill)))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var reciterPicker: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Text("Choose a reciter")
                    .font(.headline)
                    .foregroundStyle(.white)
                Text(verbatim: "mp3quran.net")
                    .font(.caption)
                    .foregroundStyle(.gray)
                Spacer()
                pill(Text("Back"), selected: false) { choosingReciter = false }
            }
            ScrollViewReader { proxy in
                ScrollView {
                    // Not lazy: a lazy grid can come up blank when scrolled to the selected reciter.
                    Grid(horizontalSpacing: 6, verticalSpacing: 6) {
                        ForEach(Array(stride(from: 0, to: QuranRadioStation.reciters.count, by: 4)), id: \.self) { start in
                            GridRow {
                                ForEach(QuranRadioStation.reciters.dropFirst(start).prefix(4)) { reciter in
                                    reciterButton(reciter).id(reciter.id)
                                }
                            }
                        }
                    }
                }
                .onAppear { proxy.scrollTo(radio.station.id, anchor: .center) }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func reciterButton(_ reciter: QuranRadioStation) -> some View {
        let selected = radio.station == reciter
        return Button {
            radio.select(reciter)
            // Picking a reciter means wanting to hear them.
            if !radio.isActive { radio.play() }
            choosingReciter = false
        } label: {
            Text(verbatim: reciter.name)
                .font(.subheadline)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .foregroundStyle(selected ? .black : .white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .padding(.horizontal, 8)
                .background(Capsule().fill(selected ? Color.white : Color(nsColor: .secondarySystemFill)))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var statusText: String {
        switch radio.state {
        case .stopped: return String(localized: "Stopped")
        case .connecting: return String(localized: "Connecting…")
        case .playing: return String(localized: "Live")
        case .failed: return String(localized: "Could not connect. Press to try again.")
        }
    }
}
