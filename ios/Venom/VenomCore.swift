import AVFoundation
import Combine
import CryptoKit
import Foundation
import MediaPlayer
import SwiftUI
import UIKit

enum VenomPalette {
    static let background = Color.black
    static let surface = Color(red: 0x0D / 255.0, green: 0x0D / 255.0, blue: 0x0F / 255.0)
    static let surfaceVariant = Color(red: 0x1C / 255.0, green: 0x1C / 255.0, blue: 0x1E / 255.0)
    static let onSurfaceVariant = Color(red: 0x8E / 255.0, green: 0x8E / 255.0, blue: 0x93 / 255.0)
    static let outline = Color(red: 0x2C / 255.0, green: 0x2C / 255.0, blue: 0x2E / 255.0)
}

enum VenomTheme: String, CaseIterable, Identifiable {
    case red = "Venom Red"
    case purple = "Venom Purple"
    case emerald = "Emerald"
    case ocean = "Ocean Blue"
    case mono = "Monochrome"

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .red: return Color(red: 0xFA / 255.0, green: 0x2D / 255.0, blue: 0x48 / 255.0)
        case .purple: return Color(red: 0x9D / 255.0, green: 0x4E / 255.0, blue: 0xDD / 255.0)
        case .emerald: return Color(red: 0x22 / 255.0, green: 0xC5 / 255.0, blue: 0x5E / 255.0)
        case .ocean: return Color(red: 0x3B / 255.0, green: 0x82 / 255.0, blue: 0xF6 / 255.0)
        case .mono: return Color.white
        }
    }
}

enum VenomTab: Int, CaseIterable {
    case home = 0
    case explore = 1
    case radio = 2
    case library = 3
    case search = 4

    var title: String {
        switch self {
        case .home: return "Home"
        case .explore: return "Explore"
        case .radio: return "Radio"
        case .library: return "Library"
        case .search: return "Search"
        }
    }

    var icon: String {
        switch self {
        case .home: return "house.fill"
        case .explore: return "square.grid.2x2.fill"
        case .radio: return "dot.radiowaves.left.and.right"
        case .library: return "music.note.list"
        case .search: return "magnifyingglass"
        }
    }
}

enum RepeatMode: Int, CaseIterable {
    case off = 0
    case all = 1
    case one = 2

    func next() -> RepeatMode {
        RepeatMode(rawValue: (rawValue + 1) % 3) ?? .off
    }
}

struct VenomTrack: Identifiable, Codable, Equatable, Hashable {
    let id: String
    let videoId: String?
    let browseId: String?
    let playlistId: String?
    let title: String
    let artist: String
    let cover: String?
    let duration: String?
    let type: String?
    let audioUrl: String?

    var playableId: String? {
        if let v = videoId, !v.isEmpty { return v }
        if type == nil || type == "song" { return id.isEmpty ? nil : id }
        return nil
    }

    var isSong: Bool {
        playableId != nil && (type == nil || type == "song")
    }

    var coverURL: URL? {
        guard let c = cover, !c.isEmpty else { return nil }
        return URL(string: c)
    }

    var displayArtist: String {
        artist.isEmpty ? "Venom" : artist
    }
}

struct HomeSection: Identifiable, Codable {
    var id: String { title }
    let title: String
    let items: [VenomTrack]
}

struct HomeResponse: Codable {
    let sections: [HomeSection]
}

struct SearchResponse: Codable {
    let items: [VenomTrack]
}

struct CollectionResponse: Codable {
    let title: String?
    let artist: String?
    let cover: String?
    let items: [VenomTrack]?
    let tracks: [VenomTrack]?

    var allTracks: [VenomTrack] {
        items ?? tracks ?? []
    }
}

struct LyricLine: Identifiable, Equatable {
    let id = UUID()
    let time: Double
    let text: String
}

struct LrcLibResponse: Codable {
    let syncedLyrics: String?
    let plainLyrics: String?
}

struct RadioStation: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let query: String
    let icon: String
    let colors: [Color]
}

final class LibraryStore: ObservableObject {
    @Published var liked: [VenomTrack] = []
    @Published var history: [VenomTrack] = []
    @Published var searchHistory: [String] = []
    @Published var theme: VenomTheme = .red {
        didSet { UserDefaults.standard.set(theme.rawValue, forKey: themeKey) }
    }

    private let likedKey = "venom_ios_liked_v1"
    private let historyKey = "venom_ios_history_v1"
    private let searchKey = "venom_ios_searches_v1"
    private let themeKey = "venom_ios_theme_v2"

    init() {
        if let raw = UserDefaults.standard.data(forKey: likedKey),
           let decoded = try? JSONDecoder().decode([VenomTrack].self, from: raw) {
            liked = decoded
        }
        if let raw = UserDefaults.standard.data(forKey: historyKey),
           let decoded = try? JSONDecoder().decode([VenomTrack].self, from: raw) {
            history = decoded
        }
        if let saved = UserDefaults.standard.stringArray(forKey: searchKey) {
            searchHistory = saved
        }
        if let t = UserDefaults.standard.string(forKey: themeKey),
           let parsed = VenomTheme(rawValue: t) {
            theme = parsed
        }
    }

    func isLiked(_ track: VenomTrack) -> Bool {
        liked.contains { $0.id == track.id }
    }

    func toggleLike(_ track: VenomTrack) {
        if let idx = liked.firstIndex(where: { $0.id == track.id }) {
            liked.remove(at: idx)
        } else {
            liked.insert(track, at: 0)
        }
        persist(liked, key: likedKey)
    }

    func recordPlay(_ track: VenomTrack) {
        history.removeAll { $0.id == track.id }
        history.insert(track, at: 0)
        if history.count > 50 {
            history = Array(history.prefix(50))
        }
        persist(history, key: historyKey)
    }

    func recordSearch(_ term: String) {
        let clean = term.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        searchHistory.removeAll { $0.caseInsensitiveCompare(clean) == .orderedSame }
        searchHistory.insert(clean, at: 0)
        if searchHistory.count > 12 {
            searchHistory = Array(searchHistory.prefix(12))
        }
        UserDefaults.standard.set(searchHistory, forKey: searchKey)
    }

    func clearHistory() {
        history = []
        searchHistory = []
        UserDefaults.standard.removeObject(forKey: historyKey)
        UserDefaults.standard.removeObject(forKey: searchKey)
    }

    private func persist(_ items: [VenomTrack], key: String) {
        if let encoded = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(encoded, forKey: key)
        }
    }
}

final class VenomAPI {
    static let shared = VenomAPI()

    let baseURL = "https://venom.mom"
    private let appKey = "vnm_live_9f8e7d6c5b4a39281716f5e4d3c2b1a0987654321fedcba0"
    private let clientId = "venom-ios"

    private let session: URLSession = {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 18
        cfg.timeoutIntervalForResource = 30
        return URLSession(configuration: cfg)
    }()

    func streamURL(for videoId: String) -> URL? {
        URL(string: "\(baseURL)/api/music/stream/\(videoId)")
    }

    private func signedRequest(method: String, pathWithQuery: String) -> URLRequest? {
        guard let url = URL(string: baseURL + pathWithQuery) else { return nil }
        let cleanPath = pathWithQuery.split(separator: "?", maxSplits: 1).first.map(String.init) ?? pathWithQuery
        let ts = String(Int64(Date().timeIntervalSince1970 * 1000))
        let payload = "\(method.uppercased()):\(cleanPath):\(ts)"
        let key = SymmetricKey(data: Data(appKey.utf8))
        let mac = HMAC<SHA256>.authenticationCode(for: Data(payload.utf8), using: key)
        let sig = mac.map { String(format: "%02x", $0) }.joined()

        var req = URLRequest(url: url)
        req.httpMethod = method.uppercased()
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        req.setValue(clientId, forHTTPHeaderField: "X-Venom-Client")
        req.setValue(ts, forHTTPHeaderField: "X-Venom-Timestamp")
        req.setValue(sig, forHTTPHeaderField: "X-Venom-Signature")
        return req
    }

    func fetchHome() async throws -> [HomeSection] {
        guard let req = signedRequest(method: "GET", pathWithQuery: "/api/music/home") else { return [] }
        let (data, _) = try await session.data(for: req)
        return try JSONDecoder().decode(HomeResponse.self, from: data).sections
    }

    func search(query: String, type: String = "songs", limit: Int = 25) async throws -> [VenomTrack] {
        let q = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        guard let req = signedRequest(method: "GET", pathWithQuery: "/api/music/search?q=\(q)&type=\(type)&limit=\(limit)") else { return [] }
        let (data, _) = try await session.data(for: req)
        return try JSONDecoder().decode(SearchResponse.self, from: data).items
    }

    func fetchRelated(videoId: String) async throws -> [VenomTrack] {
        guard let req = signedRequest(method: "GET", pathWithQuery: "/api/music/related/\(videoId)") else { return [] }
        let (data, _) = try await session.data(for: req)
        return try JSONDecoder().decode(SearchResponse.self, from: data).items.filter { $0.isSong }
    }

    func fetchCollection(track: VenomTrack) async throws -> [VenomTrack] {
        let path: String
        if let b = track.browseId, !b.isEmpty, track.type == "album" {
            path = "/api/music/album/\(b)"
        } else if let p = track.playlistId, !p.isEmpty {
            path = "/api/music/playlist/\(p)"
        } else if let b = track.browseId, !b.isEmpty {
            path = "/api/music/playlist/\(b)"
        } else {
            return []
        }
        guard let req = signedRequest(method: "GET", pathWithQuery: path) else { return [] }
        let (data, _) = try await session.data(for: req)
        return try JSONDecoder().decode(CollectionResponse.self, from: data).allTracks.filter { $0.isSong }
    }

    func fetchLyrics(title: String, artist: String) async -> ([LyricLine], String?) {
        var comps = URLComponents(string: "https://lrclib.net/api/get")
        comps?.queryItems = [
            URLQueryItem(name: "track_name", value: title),
            URLQueryItem(name: "artist_name", value: artist),
        ]
        guard let url = comps?.url else { return ([], nil) }
        var req = URLRequest(url: url)
        req.setValue("Venom-iOS/2.1.58", forHTTPHeaderField: "User-Agent")
        do {
            let (data, resp) = try await session.data(for: req)
            guard (resp as? HTTPURLResponse)?.statusCode == 200 else { return ([], nil) }
            let res = try JSONDecoder().decode(LrcLibResponse.self, from: data)
            if let synced = res.syncedLyrics, !synced.isEmpty {
                let parsed = parseLRC(synced)
                if !parsed.isEmpty { return (parsed, res.plainLyrics) }
            }
            return ([], res.plainLyrics)
        } catch {
            return ([], nil)
        }
    }

    private func parseLRC(_ lrc: String) -> [LyricLine] {
        var lines: [LyricLine] = []
        let pattern = #"\[(\d{1,2}):(\d{2})(?:\.(\d{1,3}))?\]\s*(.*)"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        for raw in lrc.components(separatedBy: .newlines) {
            let ns = raw as NSString
            if let match = regex.firstMatch(in: raw, range: NSRange(location: 0, length: ns.length)) {
                let min = Double(ns.substring(with: match.range(at: 1))) ?? 0
                let sec = Double(ns.substring(with: match.range(at: 2))) ?? 0
                var frac: Double = 0
                if match.range(at: 3).location != NSNotFound {
                    let rawFrac = ns.substring(with: match.range(at: 3))
                    if rawFrac.count == 2 { frac = (Double(rawFrac) ?? 0) / 100.0 }
                    else if rawFrac.count == 3 { frac = (Double(rawFrac) ?? 0) / 1000.0 }
                    else { frac = (Double(rawFrac) ?? 0) / 10.0 }
                }
                let txt = ns.substring(with: match.range(at: 4)).trimmingCharacters(in: .whitespaces)
                if !txt.isEmpty { lines.append(LyricLine(time: min * 60.0 + sec + frac, text: txt)) }
            }
        }
        return lines.sorted { $0.time < $1.time }
    }
}

@MainActor
final class AudioEngine: ObservableObject {
    @Published var currentTrack: VenomTrack?
    @Published var queue: [VenomTrack] = []
    @Published var currentIndex: Int = -1
    @Published var isPlaying: Bool = false
    @Published var isBuffering: Bool = false
    @Published var currentTime: Double = 0
    @Published var duration: Double = 0
    @Published var shuffleEnabled: Bool = false
    @Published var repeatMode: RepeatMode = .off
    @Published var syncedLyrics: [LyricLine] = []
    @Published var plainLyrics: String?
    @Published var lyricsLoading: Bool = false

    weak var library: LibraryStore?

    private let player = AVPlayer()
    private var timeObserver: Any?
    private var endObserver: NSObjectProtocol?
    private var artworkTask: Task<Void, Never>?
    private var lyricsTask: Task<Void, Never>?
    private var relatedTask: Task<Void, Never>?

    init() {
        player.automaticallyWaitsToMinimizeStalling = true
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [])
        try? session.setActive(true)
        setupRemoteCommands()
        setupTimeObserver()
    }

    private func setupTimeObserver() {
        let interval = CMTime(seconds: 0.25, preferredTimescale: CMTimeScale(NSEC_PER_SEC))
        timeObserver = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            guard let self else { return }
            let sec = CMTimeGetSeconds(time)
            if sec.isFinite && sec >= 0 { self.currentTime = sec }
            if let item = self.player.currentItem {
                let dur = CMTimeGetSeconds(item.duration)
                if dur.isFinite && dur > 0 { self.duration = dur }
                self.isBuffering = item.isPlaybackBufferEmpty && self.isPlaying
            }
            self.updateNowPlayingPlayback()
        }
    }

    private func setupRemoteCommands() {
        let cc = MPRemoteCommandCenter.shared()
        cc.playCommand.addTarget { [weak self] _ in Task { @MainActor in self?.resume() }; return .success }
        cc.pauseCommand.addTarget { [weak self] _ in Task { @MainActor in self?.pause() }; return .success }
        cc.togglePlayPauseCommand.addTarget { [weak self] _ in Task { @MainActor in self?.togglePlayPause() }; return .success }
        cc.nextTrackCommand.addTarget { [weak self] _ in Task { @MainActor in self?.nextTrack() }; return .success }
        cc.previousTrackCommand.addTarget { [weak self] _ in Task { @MainActor in self?.previousTrack() }; return .success }
        cc.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let posEvent = event as? MPChangePlaybackPositionCommandEvent else { return .commandFailed }
            Task { @MainActor in self?.seek(to: posEvent.positionTime) }
            return .success
        }
    }

    func play(track: VenomTrack, inQueue list: [VenomTrack]? = nil) {
        let songs = (list ?? [track]).filter { $0.isSong }
        if !songs.isEmpty {
            queue = songs
            currentIndex = songs.firstIndex(where: { $0.id == track.id }) ?? 0
        } else {
            queue = [track]
            currentIndex = 0
        }
        startCurrentTrack()
        if queue.count <= 1, let vid = track.playableId {
            loadRelatedQueue(videoId: vid)
        }
    }

    func playAt(index: Int) {
        guard index >= 0 && index < queue.count else { return }
        currentIndex = index
        startCurrentTrack()
    }

    func dismissPlayer() {
        player.pause()
        player.replaceCurrentItem(with: nil)
        currentTrack = nil
        isPlaying = false
        isBuffering = false
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
    }

    private func startCurrentTrack() {
        guard currentIndex >= 0 && currentIndex < queue.count else { return }
        let track = queue[currentIndex]
        guard let vid = track.playableId, let url = VenomAPI.shared.streamURL(for: vid) else { return }

        currentTrack = track
        currentTime = 0
        duration = 0
        isBuffering = true
        library?.recordPlay(track)

        if let endObserver { NotificationCenter.default.removeObserver(endObserver) }
        let item = AVPlayerItem(url: url)
        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.handleTrackEnded() }
        }

        player.replaceCurrentItem(with: item)
        player.play()
        isPlaying = true
        updateNowPlayingMetadata(track: track)
        fetchLyricsFor(track: track)
    }

    private func handleTrackEnded() {
        if repeatMode == .one {
            seek(to: 0)
            player.play()
            isPlaying = true
            return
        }
        nextTrack(autoAdvance: true)
    }

    func togglePlayPause() { isPlaying ? pause() : resume() }

    func pause() {
        player.pause()
        isPlaying = false
        updateNowPlayingPlayback()
    }

    func resume() {
        guard currentTrack != nil else { return }
        player.play()
        isPlaying = true
        updateNowPlayingPlayback()
    }

    func seek(to seconds: Double) {
        let clamped = max(0, min(seconds, max(duration, seconds)))
        player.seek(to: CMTime(seconds: clamped, preferredTimescale: CMTimeScale(NSEC_PER_SEC)), toleranceBefore: .zero, toleranceAfter: .zero)
        currentTime = clamped
        updateNowPlayingPlayback()
    }

    func nextTrack(autoAdvance: Bool = false) {
        guard !queue.isEmpty else { return }
        if shuffleEnabled && queue.count > 1 {
            var nextIdx = Int.random(in: 0..<queue.count)
            if nextIdx == currentIndex { nextIdx = (currentIndex + 1) % queue.count }
            currentIndex = nextIdx
            startCurrentTrack()
            return
        }
        if currentIndex + 1 < queue.count {
            currentIndex += 1
            startCurrentTrack()
        } else if repeatMode == .all || !autoAdvance {
            currentIndex = 0
            startCurrentTrack()
        } else {
            isPlaying = false
        }
    }

    func previousTrack() {
        if currentTime > 3.0 { seek(to: 0); return }
        guard !queue.isEmpty else { return }
        currentIndex = currentIndex > 0 ? currentIndex - 1 : queue.count - 1
        startCurrentTrack()
    }

    func activeLyricIndex() -> Int? {
        guard !syncedLyrics.isEmpty else { return nil }
        var idx: Int?
        for (i, line) in syncedLyrics.enumerated() {
            if line.time <= currentTime + 0.15 { idx = i } else { break }
        }
        return idx
    }

    private func fetchLyricsFor(track: VenomTrack) {
        lyricsTask?.cancel()
        syncedLyrics = []
        plainLyrics = nil
        lyricsLoading = true
        lyricsTask = Task {
            let (synced, plain) = await VenomAPI.shared.fetchLyrics(title: track.title, artist: track.displayArtist)
            if Task.isCancelled { return }
            self.syncedLyrics = synced
            self.plainLyrics = plain
            self.lyricsLoading = false
        }
    }

    private func loadRelatedQueue(videoId: String) {
        relatedTask?.cancel()
        relatedTask = Task {
            guard let items = try? await VenomAPI.shared.fetchRelated(videoId: videoId), !Task.isCancelled else { return }
            let existingIds = Set(self.queue.map { $0.id })
            let extra = items.filter { !existingIds.contains($0.id) }
            if !extra.isEmpty { self.queue.append(contentsOf: extra) }
        }
    }

    private func updateNowPlayingMetadata(track: VenomTrack) {
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: track.title,
            MPMediaItemPropertyArtist: track.displayArtist,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: currentTime,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0,
        ]
        if duration > 0 { info[MPMediaItemPropertyPlaybackDuration] = duration }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info

        artworkTask?.cancel()
        guard let url = track.coverURL else { return }
        artworkTask = Task {
            guard let (data, _) = try? await URLSession.shared.data(from: url),
                  let image = UIImage(data: data),
                  !Task.isCancelled else { return }
            let artwork = MPMediaItemArtwork(boundsSize: image.size) { _ in image }
            var current = MPNowPlayingInfoCenter.default().nowPlayingInfo ?? [:]
            current[MPMediaItemPropertyArtwork] = artwork
            MPNowPlayingInfoCenter.default().nowPlayingInfo = current
        }
    }

    private func updateNowPlayingPlayback() {
        guard var info = MPNowPlayingInfoCenter.default().nowPlayingInfo else { return }
        info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = currentTime
        info[MPNowPlayingInfoPropertyPlaybackRate] = isPlaying ? 1.0 : 0.0
        if duration > 0 { info[MPMediaItemPropertyPlaybackDuration] = duration }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }
}
