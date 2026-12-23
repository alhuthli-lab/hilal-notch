//
//  UpdateChecker.swift
//  boringNotch
//

import AppKit
import Defaults
import Foundation

extension Defaults.Keys {
    static let checkForNewVersions = Key<Bool>("checkForNewVersions", default: true)
    static let lastUpdateCheck = Key<Date?>("lastUpdateCheck", default: nil)
    static let latestKnownVersion = Key<String>("latestKnownVersion", default: "")
}

/// Asks GitHub once a day whether a newer release exists. It only tells the user: nothing is downloaded or installed.
@MainActor
final class UpdateChecker: ObservableObject {
    static let shared = UpdateChecker()

    enum Status: Equatable { case idle, checking, upToDate, failed }

    /// The newer version, if there is one.
    @Published private(set) var availableVersion: String?
    @Published private(set) var status: Status = .idle

    private let currentVersion: String
    private let feed: URL
    private let interval: TimeInterval = 24 * 60 * 60
    private var loop: Task<Void, Never>?

    init(
        currentVersion: String = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0",
        feed: URL = URL(string: "https://api.github.com/repos/alhuthli-lab/hilal-notch/releases/latest")!
    ) {
        self.currentVersion = currentVersion
        self.feed = feed
        apply(Defaults[.latestKnownVersion])
    }

    func start() {
        guard loop == nil else { return }
        loop = Task { [weak self] in
            while !Task.isCancelled {
                await self?.checkIfDue()
                try? await Task.sleep(for: .seconds(60 * 60))
            }
        }
    }

    func checkIfDue(now: Date = .now) async {
        guard Defaults[.checkForNewVersions] else { return }
        // A date in the future means the clock was changed, so check again.
        if let last = Defaults[.lastUpdateCheck], last <= now, now.timeIntervalSince(last) < interval { return }
        await check()
    }

    func check() async {
        guard status != .checking else { return }
        status = .checking
        guard let version = await fetchLatestVersion() else {
            status = .failed
            return
        }
        Defaults[.lastUpdateCheck] = .now
        Defaults[.latestKnownVersion] = version
        apply(version)
        status = availableVersion == nil ? .upToDate : .idle
    }

    func openDownloadPage() {
        NSWorkspace.shared.open(URL(string: "https://github.com/alhuthli-lab/hilal-notch/releases/latest")!)
    }

    private func apply(_ version: String) {
        availableVersion = Self.isNewer(version, than: currentVersion) ? version : nil
    }

    private func fetchLatestVersion() async -> String? {
        struct Release: Decodable { let tag_name: String }
        var request = URLRequest(url: feed, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let tag = try? JSONDecoder().decode(Release.self, from: data).tag_name
        else { return nil }
        let version = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
        return Self.numbers(version) == nil ? nil : version
    }

    /// "1.10.0" → [1, 10, 0]; nil unless every part is a number.
    private static func numbers(_ version: String) -> [Int]? {
        let parts = version.split(separator: ".", omittingEmptySubsequences: false).map { Int($0) }
        return parts.isEmpty || parts.contains(nil) ? nil : parts.compactMap { $0 }
    }

    static func isNewer(_ candidate: String, than current: String) -> Bool {
        guard var a = numbers(candidate), var b = numbers(current) else { return false }
        while a.count < b.count { a.append(0) }
        while b.count < a.count { b.append(0) }
        return b.lexicographicallyPrecedes(a)
    }
}
