//
//  ClipboardHistoryView.swift
//  boringNotch
//

import SwiftUI

struct ClipboardHistoryView: View {
    @ObservedObject var manager = ClipboardHistoryManager.shared
    @State private var copiedID: UUID?

    var body: some View {
        Group {
            switch manager.status {
            case .off:
                message(
                    "Keep what you copy within reach",
                    "Saves the last 30 texts and images until you quit the app. Nothing is written to disk or sent anywhere.",
                    button: "Turn on", action: manager.turnOn
                )
            case .needsPermission:
                message(
                    "Allow access to the clipboard",
                    "In System Settings, under Privacy & Security, open Paste from Other Apps and choose Allow for Hilal Notch.",
                    button: "Open System Settings", action: manager.openPermissionSettings, canTurnOff: true
                )
            case .on:
                history
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var history: some View {
        VStack(spacing: 8) {
            HStack(spacing: 6) {
                Text("Click an item to copy it again")
                    .font(.caption)
                    .foregroundStyle(.gray)
                Spacer()
                pill("Clear", icon: "trash", action: manager.clear)
                    .disabled(manager.items.isEmpty)
                pill("Turn off", icon: "power", action: manager.turnOff)
            }
            if manager.items.isEmpty {
                Text("Nothing copied yet")
                    .font(.subheadline)
                    .foregroundStyle(.gray)
                    .frame(maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 3), spacing: 6) {
                        ForEach(manager.items) { item in
                            ClipboardCard(item: item, copied: copiedID == item.id) { copy(item) } remove: { manager.remove(item) }
                        }
                    }
                }
                .scrollIndicators(.hidden)
            }
        }
    }

    private func copy(_ item: ClipboardItem) {
        manager.copy(item)
        copiedID = item.id
        Task {
            try? await Task.sleep(for: .seconds(1.2))
            if copiedID == item.id { copiedID = nil }
        }
    }

    private func message(
        _ title: LocalizedStringKey, _ detail: LocalizedStringKey, button: LocalizedStringKey,
        action: @escaping () -> Void, canTurnOff: Bool = false
    ) -> some View {
        VStack(spacing: 8) {
            Text(title)
                .font(.headline)
                .foregroundStyle(.white)
            Text(detail)
                .font(.caption)
                .foregroundStyle(.gray)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 6) {
                pill(button, highlighted: true, action: action)
                if canTurnOff { pill("Turn off", action: manager.turnOff) }
            }
        }
        .padding(.horizontal, 40)
    }

    private func pill(
        _ title: LocalizedStringKey, icon: String? = nil, highlighted: Bool = false, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let icon { Image(systemName: icon) }
                Text(title)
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
}

private struct ClipboardCard: View {
    let item: ClipboardItem
    let copied: Bool
    let copy: () -> Void
    let remove: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: copy) {
            content
                .frame(maxWidth: .infinity, minHeight: 44, maxHeight: 44, alignment: .leading)
                .padding(.horizontal, 10)
                .background(RoundedRectangle(cornerRadius: 10).fill(style.color.opacity(copied ? 0.7 : hovering ? 0.42 : 0.28)))
                .contentShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .overlay(alignment: .topTrailing) {
            if hovering && !copied {
                Button(action: remove) {
                    Image(systemName: "xmark.circle.fill")
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(.white, .black)
                        .padding(3)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("Delete"))
            }
        }
        .onHover { hovering = $0 }
        .accessibilityLabel(item.title.isEmpty ? Text("Image") : Text(verbatim: item.title))
    }

    private var style: (color: Color, icon: String) {
        switch item.kind {
        case .text: (.blue, "text.alignleft")
        case .link: (.green, "link")
        case .email: (.pink, "envelope.fill")
        case .number: (.orange, "number")
        case .image: (.purple, "photo.fill")
        }
    }

    @ViewBuilder private var content: some View {
        if copied {
            Label("Copied", systemImage: "checkmark")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
        } else {
            HStack(spacing: 8) {
                Image(systemName: style.icon)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 24, height: 24)
                    .background(RoundedRectangle(cornerRadius: 7).fill(style.color.gradient))
                if let preview = item.preview {
                    Image(nsImage: preview)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                        .frame(height: 36)
                } else {
                    Text(verbatim: item.title)
                        .font(.caption)
                        .foregroundStyle(.white)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
            }
        }
    }
}
