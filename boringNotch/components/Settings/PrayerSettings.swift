//
//  PrayerSettings.swift
//  boringNotch
//

import SwiftUI

/// Lets other parts of the app open Settings on a given page.
@MainActor
final class SettingsNavigation: ObservableObject {
    static let shared = SettingsNavigation()
    @Published var tab = "General"
}

struct PrayerSettings: View {
    @ObservedObject private var manager = PrayerTimesManager.shared
    @State private var countries: [CityCountry] = []
    @State private var countryID = ""

    var body: some View {
        Form {
            Section {
                Picker("Country", selection: $countryID) {
                    ForEach(countries) { Text(verbatim: $0.name).tag($0.id) }
                }
                LabeledContent("City") {
                    CityDropdown(country: countries.first { $0.id == countryID }, selected: manager.city) {
                        manager.select(PrayerCity.with(id: $0.id))
                    }
                }
            } footer: {
                Text("City data from GeoNames (CC BY 4.0) and Wikidata")
            }

            Section {
                Picker("Calculation method", selection: Binding(get: { manager.method }, set: { manager.select($0) })) {
                    Text("Automatic (\(manager.cityDefaults.method.name))").tag(PrayerMethod?.none)
                    Divider()
                    ForEach(PrayerMethod.allCases) { Text(verbatim: $0.name).tag(PrayerMethod?.some($0)) }
                }
                Picker("Asr time", selection: Binding(get: { manager.asr }, set: { manager.select($0) })) {
                    ForEach(AsrChoice.allCases) { Text(verbatim: $0.name).tag($0) }
                }
            } footer: {
                Text("If the times differ from your mosque, try another method.")
            }

            Section {
                let entries = PrayerSchedule.day(containing: .now, in: manager.city)
                if entries.isEmpty {
                    Text("Prayer times cannot be calculated here today.").foregroundStyle(.secondary)
                }
                ForEach(entries) { entry in
                    LabeledContent { Text(verbatim: PrayerSchedule.timeText(entry.date, in: manager.city)).monospacedDigit() }
                        label: { Text(verbatim: entry.name) }
                }
            } header: {
                Text("Times for \(manager.city.name)")
            }
        }
        .navigationTitle("Prayer Times")
        .task {
            countries = await CityDatabase.countries()
            showCountryOfSelection()
        }
        .onChange(of: manager.city) { showCountryOfSelection() }
    }

    private func showCountryOfSelection() {
        let id = manager.city.id
        if let country = countries.first(where: { $0.cities.contains { $0.id == id } }) { countryID = country.id }
    }
}

/// A drop-down with a search field, because some countries have thousands of cities.
private struct CityDropdown: View {
    let country: CityCountry?
    let selected: PrayerCity
    let choose: (CityEntry) -> Void

    @State private var isOpen = false
    @State private var query = ""
    @FocusState private var searching: Bool

    private var title: String {
        guard let country, country.cities.contains(where: { $0.id == selected.id }) else {
            return String(localized: "Choose a city")
        }
        return selected.name
    }

    var body: some View {
        Button { isOpen = true } label: {
            HStack(spacing: 6) {
                Text(verbatim: title)
                Image(systemName: "chevron.up.chevron.down").imageScale(.small).foregroundStyle(.secondary)
            }
        }
        .disabled(country == nil)
        .popover(isPresented: $isOpen, arrowEdge: .bottom) {
            if let country { list(country.search(query)) }
        }
        .onChange(of: isOpen) { query = "" }
    }

    private func list(_ cities: [CityEntry]) -> some View {
        VStack(spacing: 0) {
            TextField("Search for a city", text: $query)
                .textFieldStyle(.roundedBorder)
                .focused($searching)
                .onSubmit { if !query.isEmpty, let first = cities.first { pick(first) } }
                .padding(10)
            Divider()
            if cities.isEmpty {
                Text("No matching city. Choose the nearest one.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(cities) { row($0) }
                    }
                    .padding(6)
                }
                .id(query)
            }
        }
        .frame(width: 280, height: 320)
        .onAppear { searching = true }
    }

    private func row(_ city: CityEntry) -> some View {
        Button { pick(city) } label: {
            HStack(spacing: 6) {
                Image(systemName: "checkmark").opacity(city.id == selected.id ? 1 : 0)
                Text(verbatim: city.name).lineLimit(1)
                Spacer(minLength: 0)
                if let detail = city.detail {
                    Text(verbatim: detail).font(.caption).foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(city.id == selected.id ? .isSelected : [])
    }

    private func pick(_ city: CityEntry) {
        choose(city)
        isOpen = false
    }
}
