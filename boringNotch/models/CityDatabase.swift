//
//  CityDatabase.swift
//  boringNotch
//
//  Reads cities.tsv: cities over 15,000 people from GeoNames (CC BY 4.0), with names from Wikidata (CC0).
//  Columns: id, country, latitude, longitude, time zone, name, plain name, ar, fr, es, de, tr, zh, US state.
//  Lines are sorted by population, largest first.
//

import Foundation

struct CityEntry: Identifiable, Sendable {
    let id: String
    let country: String
    let latitude: Double
    let longitude: Double
    let timeZoneID: String
    /// In the app's language, or the local name when there is no translation.
    let name: String
    /// Tells apart cities of the same name in one country.
    fileprivate(set) var detail: String?
    fileprivate let state: String
    fileprivate let otherNames: String

    fileprivate init?(_ line: Substring, nameColumn: Int?) {
        let columns = line.split(separator: "\t", omittingEmptySubsequences: false)
        guard columns.count == 14, let latitude = Double(columns[2]), let longitude = Double(columns[3]) else { return nil }
        id = String(columns[0])
        country = String(columns[1])
        self.latitude = latitude
        self.longitude = longitude
        timeZoneID = String(columns[4])
        let translated = nameColumn.map { columns[$0] } ?? ""
        name = String(translated.isEmpty ? columns[5] : translated)
        otherNames = [columns[5], columns[6], columns[7]].joined(separator: "\n")
        state = String(columns[13])
    }

    var coordinates: String { String(format: "%.2f°, %.2f°", latitude, longitude) }
}

struct CityCountry: Identifiable, Sendable {
    let id: String
    let name: String
    /// Sorted by name.
    let cities: [CityEntry]
    /// Largest first.
    private let ranked: [(entry: CityEntry, keys: [String])]

    fileprivate init(id: String, name: String, bySize entries: [CityEntry]) {
        let counts = Dictionary(grouping: entries, by: \.name).mapValues(\.count)
        let labelled = entries.map { entry in
            var entry = entry
            if counts[entry.name, default: 0] > 1 { entry.detail = entry.state.isEmpty ? entry.coordinates : entry.state }
            return entry
        }
        self.id = id
        self.name = name
        cities = labelled.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        ranked = labelled.map { entry in
            (entry, ([entry.name] + entry.otherNames.split(separator: "\n").map(String.init)).map(CityDatabase.searchKey))
        }
    }

    /// Names starting with the text come first, then names containing it; larger cities first.
    func search(_ text: String) -> [CityEntry] {
        let key = CityDatabase.searchKey(text)
        guard !key.isEmpty else { return cities }
        var starts: [CityEntry] = [], contains: [CityEntry] = []
        for (entry, keys) in ranked {
            if keys.contains(where: { $0.hasPrefix(key) || $0.hasPrefix("ال" + key) }) {
                starts.append(entry)
            } else if keys.contains(where: { $0.contains(key) }) {
                contains.append(entry)
            }
        }
        return starts + contains
    }
}

enum CityDatabase {
    static func countries() async -> [CityCountry] { await loaded.value }

    private static let loaded = Task.detached(priority: .userInitiated) { () -> [CityCountry] in
        let column = nameColumn
        let entries = text.split(separator: "\n").compactMap { CityEntry($0, nameColumn: column) }
        let locale = Locale(identifier: language)
        return Dictionary(grouping: entries, by: \.country)
            .map { code, entries in
                let name = code == "PS" ? String(localized: "Palestine") : locale.localizedString(forRegionCode: code)
                return CityCountry(id: code, name: name ?? code, bySize: entries)
            }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    /// Finds one city without parsing the whole list.
    static func entry(id: String) -> CityEntry? {
        let text = text
        let start: String.Index
        if text.hasPrefix(id + "\t") {
            start = text.startIndex
        } else if let match = text.range(of: "\n" + id + "\t", options: .literal) {
            start = text.index(after: match.lowerBound)
        } else {
            return nil
        }
        return CityEntry(text[start...].prefix { $0 != "\n" }, nameColumn: nameColumn)
    }

    static func firstEntry(where matches: (CityEntry) -> Bool) -> CityEntry? {
        let column = nameColumn
        return text.split(separator: "\n").lazy.compactMap { CityEntry($0, nameColumn: column) }.first(where: matches)
    }

    /// Ignores case, accents, and the Arabic spelling differences people usually skip when typing.
    static func searchKey(_ text: String) -> String {
        let folded = text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
        var key = ""
        for scalar in folded.unicodeScalars {
            switch scalar {
            case "أ", "إ", "آ", "ٱ": key.unicodeScalars.append("ا")
            case "ة": key.unicodeScalars.append("ه")
            case "ى": key.unicodeScalars.append("ي")
            case "ؤ": key.unicodeScalars.append("و")
            case "ئ": key.unicodeScalars.append("ي")
            case "ـ", "'", "’", "‘", "`", "-", " ": continue
            default: key.unicodeScalars.append(scalar)
            }
        }
        return key
    }

    private static var text: String {
        guard let url = Bundle.main.url(forResource: "cities", withExtension: "tsv") else { return "" }
        return (try? String(contentsOf: url, encoding: .utf8)) ?? ""
    }

    private static var language: String { Bundle.main.preferredLocalizations.first ?? "en" }

    private static var nameColumn: Int? {
        ["ar": 7, "fr": 8, "es": 9, "de": 10, "tr": 11, "zh": 12][String(language.prefix(2))]
    }
}
