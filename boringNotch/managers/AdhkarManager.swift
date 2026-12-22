//
//  AdhkarManager.swift
//  boringNotch
//

import Combine
import Defaults
import Foundation

extension Defaults.Keys {
    static let tasbihCounts = Key<[String: Int]>("tasbihCounts", default: [:])
    static let tasbihPhrase = Key<Int>("tasbihPhrase", default: 0)
}

@MainActor
final class AdhkarManager: ObservableObject {
    static let shared = AdhkarManager()

    @Published private(set) var category: AdhkarCategory
    @Published private(set) var index = 0
    /// How many times the current dhikr has been said.
    @Published private(set) var said = 0
    @Published private(set) var finished = false
    @Published private(set) var phraseIndex: Int
    @Published private(set) var tasbihCounts: [String: Int]

    init(now: Date = .now) {
        category = .suggested(hour: Calendar.current.component(.hour, from: now))
        phraseIndex = min(max(Defaults[.tasbihPhrase], 0), AdhkarCategory.tasbihPhrases.count - 1)
        tasbihCounts = Defaults[.tasbihCounts]
    }

    var current: Dhikr? {
        category.adhkar.indices.contains(index) ? category.adhkar[index] : nil
    }

    var phrase: String { AdhkarCategory.tasbihPhrases[phraseIndex] }
    var tasbihCount: Int { tasbihCounts[String(phraseIndex)] ?? 0 }

    func select(_ newCategory: AdhkarCategory) {
        guard newCategory != category else { return }
        category = newCategory
        restart()
    }

    func restart() {
        index = 0
        said = 0
        finished = false
    }

    /// Counts once; after the last repetition moves to the next dhikr.
    func count() {
        guard category != .tasbih else {
            tasbihCounts[String(phraseIndex), default: 0] += 1
            Defaults[.tasbihCounts] = tasbihCounts
            return
        }
        guard !finished, let current else { return }
        said += 1
        guard said >= current.count else { return }
        if index + 1 < category.adhkar.count {
            move(by: 1)
        } else {
            finished = true
        }
    }

    func move(by offset: Int) {
        let target = index + offset
        guard category.adhkar.indices.contains(target) else { return }
        index = target
        said = 0
        finished = false
    }

    func selectPhrase(_ newIndex: Int) {
        guard AdhkarCategory.tasbihPhrases.indices.contains(newIndex) else { return }
        phraseIndex = newIndex
        Defaults[.tasbihPhrase] = newIndex
    }

    func resetTasbih() {
        tasbihCounts[String(phraseIndex)] = 0
        Defaults[.tasbihCounts] = tasbihCounts
    }
}
