//
//  QuranRadioManager.swift
//  boringNotch
//
//  Plays the live Holy Quran radio stations.
//

import AVFoundation
import Combine
import Defaults
import Foundation

struct QuranRadioStation: Identifiable, Equatable {
    /// Saved in the preferences, so it must not change.
    let id: String
    let streamURL: URL
    private let nameResource: LocalizedStringResource

    var name: String { String(localized: nameResource) }
    var isReciter: Bool { Self.reciters.contains(self) }

    static func == (lhs: QuranRadioStation, rhs: QuranRadioStation) -> Bool { lhs.id == rhs.id }

    private init(id: String, name: LocalizedStringResource, url: String) {
        self.id = id
        self.nameResource = name
        self.streamURL = URL(string: url)!
    }

    private init(reciter id: String, _ name: LocalizedStringResource) {
        self.init(id: id, name: name, url: "https://backup.qurango.net/radio/\(id)")
    }

    static let cairo = QuranRadioStation(
        id: "cairo", name: "Holy Quran Radio from Cairo", url: "https://stream.radiojar.com/8s5u5tpdtwzuv")
    static let saudi = QuranRadioStation(
        id: "saudi", name: "Holy Quran Radio from Saudi Arabia", url: "https://stream.radiojar.com/0tpy1h0kxtzuv")

    /// One continuous broadcast per reciter, provided by mp3quran.net.
    static let reciters: [QuranRadioStation] = [
        .init(reciter: "abdulbasit_abdulsamad", "Abdulbasit Abdulsamad"),
        .init(reciter: "abdulbasit_abdulsamad_mojawwad", "Abdulbasit (Mujawwad)"),
        .init(reciter: "mohammed_siddiq_alminshawi", "Al-Minshawi"),
        .init(reciter: "mohammed_siddiq_alminshawi_mojawwad", "Al-Minshawi (Mujawwad)"),
        .init(reciter: "mahmoud_khalil_alhussary", "Al-Hussary"),
        .init(reciter: "mustafa_ismail", "Mustafa Ismail"),
        .init(reciter: "mahmoud_ali__albanna", "Mahmoud Ali Al-Banna"),
        .init(reciter: "mohammad_altablaway", "Al-Tablawi"),
        .init(reciter: "mohammed_jibreel", "Mohammed Jibreel"),
        .init(reciter: "abdulrahman_alsudaes", "Abdulrahman Al-Sudais"),
        .init(reciter: "saud_alshuraim", "Saud Al-Shuraim"),
        .init(reciter: "maher", "Maher Al-Muaiqly"),
        .init(reciter: "yasser_aldosari", "Yasser Al-Dosari"),
        .init(reciter: "abdullah_aljohany", "Abdullah Al-Juhany"),
        .init(reciter: "bandar_balilah", "Bandar Baleela"),
        .init(reciter: "saad_alghamdi", "Saad Al-Ghamdi"),
        .init(reciter: "ahmad_alajmy", "Ahmad Al-Ajmy"),
        .init(reciter: "mishary_alafasi", "Mishary Alafasy"),
        .init(reciter: "shaik_abu_bakr_al_shatri", "Abu Bakr Al-Shatri"),
        .init(reciter: "idrees_abkr", "Idrees Abkar"),
        .init(reciter: "nasser_alqatami", "Nasser Al-Qatami"),
        .init(reciter: "mohammed_ayyub", "Mohammed Ayyub"),
        .init(reciter: "ali_alhuthaifi", "Ali Al-Huthaifi"),
        .init(reciter: "ali_jaber", "Ali Jaber"),
        .init(reciter: "fares_abbad", "Fares Abbad"),
        .init(reciter: "salah_albudair", "Salah Al-Budair"),
        .init(reciter: "khalid_aljileel", "Khalid Al-Jaleel"),
        .init(reciter: "abdullah_basfer", "Abdullah Basfar"),
    ]

    static func find(_ id: String) -> QuranRadioStation {
        ([cairo, saudi] + reciters).first { $0.id == id } ?? cairo
    }
}

extension Defaults.Keys {
    static let quranRadioStation = Key<String>("quranRadioStation", default: QuranRadioStation.cairo.id)
}

@MainActor
final class QuranRadioManager: ObservableObject {
    static let shared = QuranRadioManager()

    enum State: Equatable {
        case stopped
        case connecting
        case playing
        case failed
    }

    @Published private(set) var state: State = .stopped
    @Published private(set) var station: QuranRadioStation = .find(Defaults[.quranRadioStation])
    /// When the radio will stop by itself, if a sleep timer is set.
    @Published private(set) var sleepDate: Date?

    private static let sleepChoices = [15, 30, 60, 90]
    private var sleepMinutes: Int?
    private var sleepTask: Task<Void, Never>?

    /// True while the user wants the radio on, including while (re)connecting.
    var isActive: Bool { state == .connecting || state == .playing }

    private let player = AVPlayer()
    private var playerObserver: AnyCancellable?
    private var itemObservers: Set<AnyCancellable> = []
    private var reconnectTask: Task<Void, Never>?
    private var failedAttempts = 0

    private let maxAttempts = 4
    private let connectionTimeout: Duration = .seconds(15)
    private let retryDelay: Duration = .seconds(2)

    private init() {
        playerObserver = player.publisher(for: \.timeControlStatus)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                MainActor.assumeIsolated { self?.playbackStatusChanged() }
            }
    }

    func toggle() {
        isActive ? stop() : play()
    }

    func play() {
        failedAttempts = 0
        connect()
    }

    func stop() {
        state = .stopped
        cancelSleepTimer()
        tearDown()
    }

    /// Off → 15 → 30 → 60 → 90 minutes → off.
    func cycleSleepTimer() {
        guard isActive else { return }
        let next = sleepMinutes.map { current in Self.sleepChoices.first { $0 > current } } ?? Self.sleepChoices.first
        guard let next else {
            cancelSleepTimer()
            return
        }
        sleepMinutes = next
        startSleepTimer(after: TimeInterval(next * 60))
    }

    func startSleepTimer(after seconds: TimeInterval) {
        sleepTask?.cancel()
        sleepDate = Date.now.addingTimeInterval(seconds)
        sleepTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled else { return }
            self?.stop()
        }
    }

    private func cancelSleepTimer() {
        sleepTask?.cancel()
        sleepTask = nil
        sleepMinutes = nil
        sleepDate = nil
    }

    func select(_ newStation: QuranRadioStation) {
        guard newStation != station else { return }
        station = newStation
        Defaults[.quranRadioStation] = newStation.id
        if isActive {
            play()
        } else {
            state = .stopped
        }
    }

    /// Always starts from a fresh item so playback joins the live broadcast
    /// instead of resuming from an old buffer.
    private func connect() {
        tearDown()
        state = .connecting

        let item = AVPlayerItem(url: station.streamURL)
        item.publisher(for: \.status)
            .filter { $0 == .failed }
            .map { _ in () }
            .merge(
                with: NotificationCenter.default
                    .publisher(for: AVPlayerItem.failedToPlayToEndTimeNotification, object: item).map { _ in () },
                NotificationCenter.default
                    .publisher(for: AVPlayerItem.didPlayToEndTimeNotification, object: item).map { _ in () }
            )
            .receive(on: DispatchQueue.main)
            .sink { [weak self, weak item] _ in
                MainActor.assumeIsolated {
                    guard let self, let item, self.player.currentItem === item else { return }
                    self.connectionLost()
                }
            }
            .store(in: &itemObservers)

        player.replaceCurrentItem(with: item)
        player.play()
        startTimeout()
    }

    private func tearDown() {
        reconnectTask?.cancel()
        reconnectTask = nil
        itemObservers.removeAll()
        player.pause()
        player.replaceCurrentItem(with: nil)
    }

    private func playbackStatusChanged() {
        guard isActive, player.currentItem != nil else { return }
        switch player.timeControlStatus {
        case .playing:
            reconnectTask?.cancel()
            reconnectTask = nil
            failedAttempts = 0
            state = .playing
        case .waitingToPlayAtSpecifiedRate:
            if state == .playing {
                state = .connecting
                startTimeout()
            }
        case .paused:
            // Paused from outside the app, e.g. the audio device disappeared.
            if state == .playing { stop() }
        @unknown default:
            break
        }
    }

    private func startTimeout() {
        reconnectTask?.cancel()
        reconnectTask = Task { [weak self, connectionTimeout] in
            try? await Task.sleep(for: connectionTimeout)
            guard !Task.isCancelled else { return }
            self?.connectionLost()
        }
    }

    private func connectionLost() {
        guard isActive else { return }
        failedAttempts += 1
        tearDown()
        guard failedAttempts < maxAttempts else {
            state = .failed
            cancelSleepTimer()
            return
        }
        state = .connecting
        reconnectTask = Task { [weak self, retryDelay] in
            try? await Task.sleep(for: retryDelay)
            guard !Task.isCancelled else { return }
            self?.connect()
        }
    }
}
