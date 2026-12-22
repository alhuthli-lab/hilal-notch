//
//  AdhkarView.swift
//  boringNotch
//

import SwiftUI

struct AdhkarView: View {
    @ObservedObject private var manager = AdhkarManager.shared

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 6) {
                ForEach(AdhkarCategory.allCases) { category in
                    pill(category.name, selected: manager.category == category) { manager.select(category) }
                }
                Spacer()
                if manager.category == .tasbih {
                    iconButton("arrow.counterclockwise", label: "Reset") { manager.resetTasbih() }
                } else {
                    Text(verbatim: "\(manager.index + 1)/\(manager.category.adhkar.count)")
                        .font(.caption.weight(.medium))
                        .monospacedDigit()
                        .foregroundStyle(.gray)
                    iconButton("chevron.backward", label: "Previous") { manager.move(by: -1) }
                        .disabled(manager.index == 0)
                    iconButton("chevron.forward", label: "Next") { manager.move(by: 1) }
                        .disabled(manager.index + 1 >= manager.category.adhkar.count)
                    iconButton("arrow.counterclockwise", label: "Reset") { manager.restart() }
                }
            }

            HStack(spacing: 16) {
                counter
                if manager.category == .tasbih {
                    phrases
                } else {
                    dhikr
                }
            }
            .frame(maxHeight: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var counter: some View {
        let target = manager.category == .tasbih ? 33 : (manager.current?.count ?? 1)
        let done = manager.category == .tasbih ? manager.tasbihCount % 33 : manager.said
        return Button {
            manager.count()
        } label: {
            ZStack {
                Circle().fill(Color(nsColor: .secondarySystemFill))
                Circle()
                    .trim(from: 0, to: manager.finished ? 1 : Double(done) / Double(target))
                    .stroke(Color.white, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .padding(2)
                if manager.finished {
                    Image(systemName: "checkmark").font(.system(size: 24, weight: .semibold))
                } else {
                    VStack(spacing: 0) {
                        Text(verbatim: "\(manager.category == .tasbih ? manager.tasbihCount : manager.said)")
                            .font(.system(size: 24, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .minimumScaleFactor(0.4)
                            .lineLimit(1)
                        if manager.category != .tasbih {
                            Text(verbatim: "\u{200E}/ \(target)")
                                .font(.caption2)
                                .foregroundStyle(.gray)
                        }
                    }
                    .padding(8)
                }
            }
            .foregroundStyle(.white)
            .frame(width: 76, height: 76)
            // The ring fills clockwise from the top and numbers read "3 / 33" in every language.
            .environment(\.layoutDirection, .leftToRight)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Count"))
        .accessibilityValue(Text(verbatim: "\(manager.category == .tasbih ? manager.tasbihCount : manager.said)"))
    }

    @ViewBuilder private var dhikr: some View {
        if let current = manager.current {
            VStack(alignment: .leading, spacing: 4) {
                GeometryReader { area in
                    ScrollView {
                        Text(verbatim: current.text)
                            .font(.system(size: fontSize(for: current.text)))
                            .lineSpacing(3)
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, minHeight: area.size.height, alignment: .leading)
                    }
                    .id(current.id)
                }
                // The text is always Arabic, whatever the app language.
                .environment(\.layoutDirection, .rightToLeft)
                Text(verbatim: current.source)
                    .font(.caption)
                    .foregroundStyle(.gray)
                    .lineLimit(1)
            }
        }
    }

    private var phrases: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 3), spacing: 6) {
            ForEach(Array(AdhkarCategory.tasbihPhrases.enumerated()), id: \.offset) { index, phrase in
                let selected = manager.phraseIndex == index
                Button {
                    manager.selectPhrase(index)
                } label: {
                    Text(verbatim: phrase)
                        .font(.system(size: 14, weight: .medium))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .foregroundStyle(selected ? .black : .white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .padding(.horizontal, 6)
                        .background(Capsule().fill(selected ? Color.white : Color(nsColor: .secondarySystemFill)))
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }

    private func fontSize(for text: String) -> CGFloat {
        switch text.count {
        case ..<90: return 20
        case ..<220: return 16
        default: return 14
        }
    }

    private func pill(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(verbatim: title)
                .font(.caption.weight(.medium))
                .lineLimit(1)
                .foregroundStyle(selected ? .black : .white)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Capsule().fill(selected ? Color.white : Color(nsColor: .secondarySystemFill)))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func iconButton(_ icon: String, label: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 24, height: 22)
                .background(Capsule().fill(Color(nsColor: .secondarySystemFill)))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(label))
        .help(Text(label))
    }
}
