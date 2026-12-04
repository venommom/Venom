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
    case venom = "Venom"
    case vice = "Vice"
    case doom = "Doom"
    case winter = "Winter"
    case space = "Space"

    var id: String { rawValue }

    var tagline: String {
        switch self {
        case .space: return "Event horizon & starlight"
        case .venom: return "Pure OLED & crimson"
        case .vice: return "Neon sunset & synthwave"
        case .doom: return "Forged emerald & steel"
        case .winter: return "Glacier glass & snow"
        }
    }

    var color: Color {
        switch self {
        case .space: return Color(red: 0xF4 / 255.0, green: 0xE3 / 255.0, blue: 0xC1 / 255.0)
        case .venom: return Color(red: 0xFF / 255.0, green: 0x2D / 255.0, blue: 0x55 / 255.0)
        case .vice: return Color(red: 0xFF / 255.0, green: 0x3E / 255.0, blue: 0xA5 / 255.0)
        case .doom: return Color(red: 0x2B / 255.0, green: 0xE0 / 255.0, blue: 0x7F / 255.0)
        case .winter: return Color(red: 0x9F / 255.0, green: 0xDC / 255.0, blue: 0xFF / 255.0)
        }
    }

    var accent2: Color {
        switch self {
        case .space: return Color(red: 0xF2 / 255.0, green: 0xF4 / 255.0, blue: 0xF8 / 255.0)
        case .venom: return Color(red: 0xFF / 255.0, green: 0x6B / 255.0, blue: 0x81 / 255.0)
        case .vice: return Color(red: 0xFF / 255.0, green: 0x8A / 255.0, blue: 0x3D / 255.0)
        case .doom: return Color(red: 0xC9 / 255.0, green: 0xA7 / 255.0, blue: 0x5A / 255.0)
        case .winter: return Color(red: 0x5C / 255.0, green: 0xF2 / 255.0, blue: 0xB5 / 255.0)
        }
    }

    var accent3: Color {
        switch self {
        case .space: return Color(red: 0xA9 / 255.0, green: 0xB0 / 255.0, blue: 0xBC / 255.0)
        case .venom: return Color(red: 0xFF / 255.0, green: 0x9A / 255.0, blue: 0xAB / 255.0)
        case .vice: return Color(red: 0x2D / 255.0, green: 0xE2 / 255.0, blue: 0xE6 / 255.0)
        case .doom: return Color(red: 0xA9 / 255.0, green: 0xB6 / 255.0, blue: 0xC1 / 255.0)
        case .winter: return Color(red: 0xDD / 255.0, green: 0xF3 / 255.0, blue: 0xFF / 255.0)
        }
    }

    var accentDeep: Color {
        switch self {
        case .space: return Color(red: 0x10 / 255.0, green: 0x12 / 255.0, blue: 0x18 / 255.0)
        case .venom: return Color(red: 0x5C / 255.0, green: 0x0A / 255.0, blue: 0x1C / 255.0)
        case .vice: return Color(red: 0x3B / 255.0, green: 0x0A / 255.0, blue: 0x45 / 255.0)
        case .doom: return Color(red: 0x0A / 255.0, green: 0x33 / 255.0, blue: 0x20 / 255.0)
        case .winter: return Color(red: 0x0B / 255.0, green: 0x2A / 255.0, blue: 0x4A / 255.0)
        }
    }

    var backdropColors: [Color] {
        switch self {
        case .space: return [Color(red: 0.04, green: 0.03, blue: 0.02), Color.black, Color.black]
        case .venom: return [Color(red: 0.14, green: 0.02, blue: 0.05), Color.black, Color.black]
        case .vice: return [Color(red: 0.18, green: 0.05, blue: 0.28), Color(red: 0.07, green: 0.03, blue: 0.14), Color.black]
        case .doom: return [Color(red: 0.03, green: 0.12, blue: 0.07), Color(red: 0.02, green: 0.05, blue: 0.04), Color.black]
        case .winter: return [Color(red: 0.04, green: 0.12, blue: 0.20), Color(red: 0.02, green: 0.05, blue: 0.09), Color.black]
        }
    }
}

enum VenomIconStyle: String, CaseIterable, Identifiable {
    case classic = "Default"
    case monochrome = "Monochrome"
    case liquidGlass = "Liquid Glass"
    case neonViolet = "Neon Violet"
    case neonCyan = "Neon Cyan"
    case space = "Space"
    case vice = "Vice"
    case doom = "Doom"
    case winter = "Winter"

    var id: String { rawValue }

    var ringColor: Color {
        switch self {
        case .classic: return Color.white.opacity(0.25)
        case .monochrome: return Color.white.opacity(0.6)
        case .liquidGlass: return Color.white.opacity(0.55)
        case .neonViolet: return Color(red: 0.62, green: 0.31, blue: 0.87)
        case .neonCyan: return Color(red: 0.0, green: 0.92, blue: 1.0)
        case .space: return VenomTheme.space.color
        case .vice: return VenomTheme.vice.color
        case .doom: return VenomTheme.doom.color
        case .winter: return VenomTheme.winter.color
        }
    }

    var tintColor: Color? {
        switch self {
        case .classic: return nil
        case .monochrome: return Color.white
        case .liquidGlass: return Color.white.opacity(0.22)
        case .neonViolet: return Color(red: 0.62, green: 0.31, blue: 0.87).opacity(0.32)
        case .neonCyan: return Color(red: 0.0, green: 0.92, blue: 1.0).opacity(0.28)
        case .space: return VenomTheme.space.color.opacity(0.28)
        case .vice: return VenomTheme.vice.color.opacity(0.32)
        case .doom: return VenomTheme.doom.color.opacity(0.30)
        case .winter: return VenomTheme.winter.color.opacity(0.28)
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
    func next() -> RepeatMode { RepeatMode(rawValue: (rawValue + 1) % 3) ?? .off }
}

enum EQPreset: String, CaseIterable, Identifiable {
    case flat = "Flat"
    case bass = "Bass Boost"
    case pop = "Pop"
    case rock = "Rock"
    case vocal = "Vocal"
    case electronic = "Electronic"
    case lateNight = "Late Night"

    var id: String { rawValue }

    var bands: [Double] {
        switch self {
        case .flat: return [0, 0, 0, 0, 0]
        case .bass: return [6, 4, 0, -1, 1]
        case .pop: return [2, 3, 1, 3, 2]
        case .rock: return [4, 2, -1, 3, 4]
        case .vocal: return [-2, 1, 4, 3, 1]
        case .electronic: return [5, 3, 0, 2, 5]
        case .lateNight: return [3, 2, 1, -1, -2]
        }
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
    var localFileName: String?

    var playableId: String? {
        if let v = videoId, !v.isEmpty { return v }
        if type == nil || type == "song" || type == "local" { return id.isEmpty ? nil : id }
        return nil
    }

    var isSong: Bool {
        playableId != nil && (type == nil || type == "song" || type == "local")
    }

    var isLocal: Bool {
        type == "local" || (localFileName != nil && !(localFileName ?? "").isEmpty)
    }

    var coverURL: URL? {
        guard let c = cover, !c.isEmpty else { return nil }
        return URL(string: c)
    }

    var displayArtist: String {
        artist.isEmpty ? "Venom" : artist
    }
}

struct VenomPlaylist: Identifiable, Codable, Equatable {
    let id: String
    var name: String
    var tracks: [VenomTrack]
    var createdAt: Date
}

struct VenomSession: Codable {
    let token: String
    let username: String
    let displayName: String
    let email: String?
}

struct HomeSection: Identifiable, Codable {
    var id: String { title }
    let title: String
    let subtitle: String?
    let items: [VenomTrack]
}

struct HomeResponse: Codable { let sections: [HomeSection] }

struct MoodCategory: Identifiable, Codable, Hashable {
    var id: String { params + title }
    let title: String
    let params: String
    let thumbnailUrl: String?
    let stripeColor: String?

    var thumbnailURL: URL? {
        guard let thumbnailUrl, let url = URL(string: thumbnailUrl) else { return nil }
        return url
    }
}

struct MoodSection: Identifiable, Codable {
    var id: String { title }
    let title: String
    let items: [MoodCategory]
}

struct MoodResponse: Codable { let sections: [MoodSection] }

struct MixSection: Identifiable, Codable {
    var id: String { title }
    let title: String
    let items: [VenomTrack]
}

struct MixResponse: Codable { let sections: [MixSection] }
struct SearchResponse: Codable { let items: [VenomTrack] }

struct CollectionResponse: Codable {
    let title: String?
    let artist: String?
    let cover: String?
    let items: [VenomTrack]?
    let tracks: [VenomTrack]?
    var allTracks: [VenomTrack] { items ?? tracks ?? [] }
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

struct AuthAPIUser: Codable {
    let username: String?
    let displayName: String?
    let email: String?
}

struct AuthAPIResponse: Codable {
    let token: String?
    let user: AuthAPIUser?
    let message: String?
}

struct PartyMemberInfo: Identifiable, Codable {
    let userId: String
    let displayName: String
    let isHost: Bool?
    var id: String { userId }
}

struct PlayStatEntry: Codable {
    let track: VenomTrack
    var playCount: Int
    var totalSeconds: Double
}

@MainActor
final class LibraryStore: ObservableObject {
    @Published var liked: [VenomTrack] = []
    @Published var history: [VenomTrack] = []
    @Published var downloads: [VenomTrack] = []
    @Published var localTracks: [VenomTrack] = []
    @Published var playlists: [VenomPlaylist] = []
    @Published var searchHistory: [String] = []
    @Published var downloadingIds: Set<String> = []
    @Published var stats: [String: PlayStatEntry] = [:]
    @Published var session: VenomSession?
    @Published var eqPreset: EQPreset = .flat {
        didSet {
            eqBands = eqPreset.bands
            UserDefaults.standard.set(eqPreset.rawValue, forKey: eqKey)
        }
    }
    @Published var eqBands: [Double] = [0, 0, 0, 0, 0]
    @Published var crossfadeSeconds: Double = 0 {
        didSet { UserDefaults.standard.set(crossfadeSeconds, forKey: crossfadeKey) }
    }
    @Published var theme: VenomTheme = .space {
        didSet { UserDefaults.standard.set(theme.rawValue, forKey: themeKey) }
    }
    @Published var iconStyle: VenomIconStyle = .classic {
        didSet { UserDefaults.standard.set(iconStyle.rawValue, forKey: iconKey) }
    }
    @Published var liquidGlass: Bool = true {
        didSet { UserDefaults.standard.set(liquidGlass, forKey: glassKey) }
    }
    @Published var displayName: String = "" {
        didSet { UserDefaults.standard.set(displayName, forKey: nameKey) }
    }
    @Published var onboardingCompleted: Bool = false {
        didSet { UserDefaults.standard.set(onboardingCompleted, forKey: onboardKey) }
    }
    @Published var autoPlayRelated: Bool = true {
        didSet { UserDefaults.standard.set(autoPlayRelated, forKey: autoPlayKey) }
    }
    @Published var discordToken: String = "" {
        didSet { UserDefaults.standard.set(discordToken, forKey: discordTokenKey) }
    }
    @Published var discordRpcEnabled: Bool = false {
        didSet { UserDefaults.standard.set(discordRpcEnabled, forKey: discordEnabledKey) }
    }

    private let likedKey = "venom_ios_liked_v1"
    private let historyKey = "venom_ios_history_v1"
    private let downloadsKey = "venom_ios_downloads_v1"
    private let localKey = "venom_ios_local_v1"
    private let playlistsKey = "venom_ios_playlists_v1"
    private let searchKey = "venom_ios_searches_v1"
    private let statsKey = "venom_ios_stats_v1"
    private let sessionKey = "venom_ios_session_v1"
    private let themeKey = "venom_ios_theme_v3"
    private let iconKey = "venom_ios_icon_v1"
    private let glassKey = "venom_ios_glass_v1"
    private let nameKey = "venom_ios_name_v1"
    private let onboardKey = "venom_ios_onboard_v1"
    private let autoPlayKey = "venom_ios_autoplay_v1"
    private let discordTokenKey = "venom_ios_discord_token_v1"
    private let discordEnabledKey = "venom_ios_discord_enabled_v1"
    private let eqKey = "venom_ios_eq_v1"
    private let crossfadeKey = "venom_ios_crossfade_v1"

    var downloadsDirectory: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("VenomDownloads", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    var localAudioDirectory: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("VenomLocalAudio", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    init() {
        liked = loadJSON([VenomTrack].self, key: likedKey) ?? []
        history = loadJSON([VenomTrack].self, key: historyKey) ?? []
        downloads = loadJSON([VenomTrack].self, key: downloadsKey) ?? []
        localTracks = loadJSON([VenomTrack].self, key: localKey) ?? []
        playlists = loadJSON([VenomPlaylist].self, key: playlistsKey) ?? []
        stats = loadJSON([String: PlayStatEntry].self, key: statsKey) ?? [:]
        session = loadJSON(VenomSession.self, key: sessionKey)
        searchHistory = UserDefaults.standard.stringArray(forKey: searchKey) ?? []
        if let t = UserDefaults.standard.string(forKey: themeKey), let parsed = VenomTheme(rawValue: t) { theme = parsed }
        if let ic = UserDefaults.standard.string(forKey: iconKey), let parsed = VenomIconStyle(rawValue: ic) { iconStyle = parsed }
        if UserDefaults.standard.object(forKey: glassKey) != nil { liquidGlass = UserDefaults.standard.bool(forKey: glassKey) }
        displayName = UserDefaults.standard.string(forKey: nameKey) ?? ""
        onboardingCompleted = UserDefaults.standard.bool(forKey: onboardKey)
        if UserDefaults.standard.object(forKey: autoPlayKey) != nil { autoPlayRelated = UserDefaults.standard.bool(forKey: autoPlayKey) }
        discordToken = UserDefaults.standard.string(forKey: discordTokenKey) ?? ""
        discordRpcEnabled = UserDefaults.standard.bool(forKey: discordEnabledKey)
        if let e = UserDefaults.standard.string(forKey: eqKey), let parsed = EQPreset(rawValue: e) {
            eqPreset = parsed
            eqBands = parsed.bands
        }
        crossfadeSeconds = UserDefaults.standard.double(forKey: crossfadeKey)
    }

    func localFileURL(for track: VenomTrack) -> URL? {
        if let fname = track.localFileName, !fname.isEmpty {
            let p1 = downloadsDirectory.appendingPathComponent(fname)
            if FileManager.default.fileExists(atPath: p1.path) { return p1 }
            let p2 = localAudioDirectory.appendingPathComponent(fname)
            if FileManager.default.fileExists(atPath: p2.path) { return p2 }
        }
        if let vid = track.playableId {
            let p = downloadsDirectory.appendingPathComponent("\(vid).m4a")
            if FileManager.default.fileExists(atPath: p.path) { return p }
        }
        return nil
    }

    func isDownloaded(_ track: VenomTrack) -> Bool {
        localFileURL(for: track) != nil
    }

    func downloadTrack(_ track: VenomTrack) {
        guard let vid = track.playableId, !downloadingIds.contains(vid), !isDownloaded(track) else { return }
        guard let url = VenomAPI.shared.streamURL(for: vid) else { return }
        downloadingIds.insert(vid)
        Task {
            defer { downloadingIds.remove(vid) }
            do {
                let (tempURL, _) = try await URLSession.shared.download(from: url)
                let fname = "\(vid).m4a"
                let dest = downloadsDirectory.appendingPathComponent(fname)
                try? FileManager.default.removeItem(at: dest)
                try FileManager.default.moveItem(at: tempURL, to: dest)
                var saved = track
                saved.localFileName = fname
                downloads.removeAll { $0.id == saved.id }
                downloads.insert(saved, at: 0)
                saveJSON(downloads, key: downloadsKey)
            } catch {}
        }
    }

    func removeDownload(_ track: VenomTrack) {
        if let url = localFileURL(for: track) {
            try? FileManager.default.removeItem(at: url)
        }
        downloads.removeAll { $0.id == track.id }
        saveJSON(downloads, key: downloadsKey)
    }

    func clearDownloads() {
        for t in downloads {
            if let url = localFileURL(for: t) { try? FileManager.default.removeItem(at: url) }
        }
        downloads = []
        saveJSON(downloads, key: downloadsKey)
    }

    var downloadsSizeMB: Double {
        let total = downloads.reduce(Int64(0)) { acc, t in
            guard let u = localFileURL(for: t),
                  let attrs = try? FileManager.default.attributesOfItem(atPath: u.path),
                  let sz = attrs[.size] as? Int64 else { return acc }
            return acc + sz
        }
        return Double(total) / 1_048_576.0
    }

    func importLocalAudio(urls: [URL]) {
        for url in urls {
            let accessing = url.startAccessingSecurityScopedResource()
            defer { if accessing { url.stopAccessingSecurityScopedResource() } }
            let cleanName = url.lastPathComponent
            let dest = localAudioDirectory.appendingPathComponent(cleanName)
            do {
                try? FileManager.default.removeItem(at: dest)
                try FileManager.default.copyItem(at: url, to: dest)
                let title = url.deletingPathExtension().lastPathComponent
                let track = VenomTrack(
                    id: "local_\(cleanName)",
                    videoId: nil,
                    browseId: nil,
                    playlistId: nil,
                    title: title,
                    artist: "Local Audio",
                    cover: nil,
                    duration: nil,
                    type: "local",
                    audioUrl: nil,
                    localFileName: cleanName
                )
                localTracks.removeAll { $0.id == track.id }
                localTracks.insert(track, at: 0)
                saveJSON(localTracks, key: localKey)
            } catch {}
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
        saveJSON(liked, key: likedKey)
        if let tok = session?.token, track.isSong {
            Task { await VenomAPI.shared.syncToggleLike(track: track, token: tok) }
        }
    }

    func recordPlay(_ track: VenomTrack) {
        history.removeAll { $0.id == track.id }
        history.insert(track, at: 0)
        if history.count > 60 { history = Array(history.prefix(60)) }
        saveJSON(history, key: historyKey)

        var entry = stats[track.id] ?? PlayStatEntry(track: track, playCount: 0, totalSeconds: 0)
        entry.playCount += 1
        entry.totalSeconds += 195
        stats[track.id] = entry
        saveJSON(stats, key: statsKey)

        if let tok = session?.token, track.isSong {
            Task { await VenomAPI.shared.syncHistory(track: track, token: tok) }
        }
    }

    func createPlaylist(name: String) {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        let pl = VenomPlaylist(id: UUID().uuidString, name: clean, tracks: [], createdAt: Date())
        playlists.insert(pl, at: 0)
        saveJSON(playlists, key: playlistsKey)
    }

    func addTrack(_ track: VenomTrack, to playlistId: String) {
        guard let idx = playlists.firstIndex(where: { $0.id == playlistId }) else { return }
        if !playlists[idx].tracks.contains(where: { $0.id == track.id }) {
            playlists[idx].tracks.append(track)
            saveJSON(playlists, key: playlistsKey)
        }
    }

    func deletePlaylist(id: String) {
        playlists.removeAll { $0.id == id }
        saveJSON(playlists, key: playlistsKey)
    }

    func recordSearch(_ term: String) {
        let clean = term.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        searchHistory.removeAll { $0.caseInsensitiveCompare(clean) == .orderedSame }
        searchHistory.insert(clean, at: 0)
        if searchHistory.count > 12 { searchHistory = Array(searchHistory.prefix(12)) }
        UserDefaults.standard.set(searchHistory, forKey: searchKey)
    }

    func setSession(_ newSession: VenomSession?) {
        session = newSession
        if let s = newSession {
            saveJSON(s, key: sessionKey)
        } else {
            UserDefaults.standard.removeObject(forKey: sessionKey)
        }
    }

    func clearHistory() {
        history = []
        searchHistory = []
        stats = [:]
        UserDefaults.standard.removeObject(forKey: historyKey)
        UserDefaults.standard.removeObject(forKey: searchKey)
        UserDefaults.standard.removeObject(forKey: statsKey)
    }

    var totalPlayCount: Int { stats.values.reduce(0) { $0 + $1.playCount } }
    var totalMinutesListened: Int { Int(stats.values.reduce(0.0) { $0 + $1.totalSeconds } / 60.0) }
    var topTracks: [PlayStatEntry] { stats.values.sorted { $0.playCount > $1.playCount } }
    var topArtist: String {
        var counts: [String: Int] = [:]
        for e in stats.values { counts[e.track.displayArtist, default: 0] += e.playCount }
        return counts.max(by: { $0.value < $1.value })?.key ?? "Venom"
    }

    func exportBackupFile() -> URL? {
        struct BackupPayload: Codable {
            let version: Int
            let displayName: String
            let theme: String
            let liked: [VenomTrack]
            let history: [VenomTrack]
            let playlists: [VenomPlaylist]
        }
        let payload = BackupPayload(
            version: 1,
            displayName: displayName,
            theme: theme.rawValue,
            liked: liked,
            history: history,
            playlists: playlists
        )
        guard let data = try? JSONEncoder().encode(payload) else { return nil }
        let out = FileManager.default.temporaryDirectory.appendingPathComponent("Venom-Backup.json")
        do {
            try data.write(to: out, options: .atomic)
            return out
        } catch {
            return nil
        }
    }

    func importBackupFile(url: URL) -> Bool {
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }
        struct BackupPayload: Codable {
            let version: Int?
            let displayName: String?
            let theme: String?
            let liked: [VenomTrack]?
            let history: [VenomTrack]?
            let playlists: [VenomPlaylist]?
        }
        guard let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(BackupPayload.self, from: data) else {
            return false
        }
        if let n = decoded.displayName, !n.isEmpty { displayName = n }
        if let t = decoded.theme, let parsed = VenomTheme(rawValue: t) { theme = parsed }
        if let l = decoded.liked { liked = l; saveJSON(liked, key: likedKey) }
        if let h = decoded.history { history = h; saveJSON(history, key: historyKey) }
        if let p = decoded.playlists { playlists = p; saveJSON(playlists, key: playlistsKey) }
        return true
    }

    private func loadJSON<T: Decodable>(_ type: T.Type, key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    private func saveJSON<T: Encodable>(_ value: T, key: String) {
        if let data = try? JSONEncoder().encode(value) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}

final class VenomAPI {
    static let shared = VenomAPI()

    let baseURL = "https://venom.mom"
    let wsBaseURL = "wss://venom.mom"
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

    func signedHeaders(method: String, path: String, token: String? = nil) -> [String: String] {
        let cleanPath = path.split(separator: "?", maxSplits: 1).first.map(String.init) ?? path
        let ts = String(Int64(Date().timeIntervalSince1970 * 1000))
        let payload = "\(method.uppercased()):\(cleanPath):\(ts)"
        let key = SymmetricKey(data: Data(appKey.utf8))
        let mac = HMAC<SHA256>.authenticationCode(for: Data(payload.utf8), using: key)
        let sig = mac.map { String(format: "%02x", $0) }.joined()
        var h: [String: String] = [
            "Accept": "application/json",
            "Content-Type": "application/json",
            "X-Venom-Client": clientId,
            "X-Venom-Timestamp": ts,
            "X-Venom-Signature": sig,
        ]
        if let tok = token, !tok.isEmpty { h["Authorization"] = "Bearer \(tok)" }
        return h
    }

    private func signedRequest(method: String, pathWithQuery: String, token: String? = nil, body: [String: Any]? = nil) -> URLRequest? {
        guard let url = URL(string: baseURL + pathWithQuery) else { return nil }
        var req = URLRequest(url: url)
        req.httpMethod = method.uppercased()
        for (k, v) in signedHeaders(method: method, path: pathWithQuery, token: token) {
            req.setValue(v, forHTTPHeaderField: k)
        }
        if let body {
            req.httpBody = try? JSONSerialization.data(withJSONObject: body)
        }
        return req
    }

    func fetchMixes() async throws -> [MixSection] {
        guard let req = signedRequest(method: "GET", pathWithQuery: "/api/music/mixes") else { return [] }
        let (data, _) = try await session.data(for: req)
        return try JSONDecoder().decode(MixResponse.self, from: data).sections
    }

    func fetchMoods() async throws -> [MoodSection] {
        guard let req = signedRequest(method: "GET", pathWithQuery: "/api/music/moods") else { return [] }
        let (data, _) = try await session.data(for: req)
        return try JSONDecoder().decode(MoodResponse.self, from: data).sections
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

    func fetchSuggestions(query: String) async -> [String] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2,
              let q = trimmed.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://suggestqueries.google.com/complete/search?client=firefox&ds=yt&q=\(q)") else { return [] }
        do {
            let (data, _) = try await session.data(from: url)
            if let arr = try JSONSerialization.jsonObject(with: data) as? [Any],
               arr.count >= 2,
               let list = arr[1] as? [String] {
                return Array(list.prefix(4))
            }
        } catch {}
        return []
    }

    func fetchRelated(videoId: String) async throws -> [VenomTrack] {
        guard let req = signedRequest(method: "GET", pathWithQuery: "/api/music/related/\(videoId)") else { return [] }
        let (data, _) = try await session.data(for: req)
        return try JSONDecoder().decode(SearchResponse.self, from: data).items.filter { $0.isSong }
    }

    func fetchCollection(track: VenomTrack) async throws -> [VenomTrack] {
        let path: String
        if let b = track.browseId, !b.isEmpty, track.type == "album" { path = "/api/music/album/\(b)" }
        else if let p = track.playlistId, !p.isEmpty { path = "/api/music/playlist/\(p)" }
        else if let b = track.browseId, !b.isEmpty { path = "/api/music/playlist/\(b)" }
        else { return [] }
        guard let req = signedRequest(method: "GET", pathWithQuery: path) else { return [] }
        let (data, _) = try await session.data(for: req)
        return try JSONDecoder().decode(CollectionResponse.self, from: data).allTracks.filter { $0.isSong }
    }

    func login(identifier: String, password: String) async throws -> VenomSession {
        guard let req = signedRequest(method: "POST", pathWithQuery: "/api/auth/login", body: ["identifier": identifier, "password": password]) else {
            throw URLError(.badURL)
        }
        let (data, resp) = try await session.data(for: req)
        let decoded = try JSONDecoder().decode(AuthAPIResponse.self, from: data)
        guard (resp as? HTTPURLResponse)?.statusCode == 200, let tok = decoded.token else {
            throw NSError(domain: "VenomAuth", code: 401, userInfo: [NSLocalizedDescriptionKey: decoded.message ?? "Login failed"])
        }
        let uname = decoded.user?.username ?? identifier
        return VenomSession(token: tok, username: uname, displayName: decoded.user?.displayName ?? uname, email: decoded.user?.email)
    }

    func register(email: String, username: String, password: String) async throws -> VenomSession {
        let body: [String: Any] = ["email": email, "username": username, "password": password, "displayName": username]
        guard let req = signedRequest(method: "POST", pathWithQuery: "/api/auth/register", body: body) else {
            throw URLError(.badURL)
        }
        let (data, resp) = try await session.data(for: req)
        let decoded = try JSONDecoder().decode(AuthAPIResponse.self, from: data)
        let status = (resp as? HTTPURLResponse)?.statusCode ?? 500
        guard (200...299).contains(status), let tok = decoded.token else {
            throw NSError(domain: "VenomAuth", code: status, userInfo: [NSLocalizedDescriptionKey: decoded.message ?? "Registration failed"])
        }
        let uname = decoded.user?.username ?? username
        return VenomSession(token: tok, username: uname, displayName: decoded.user?.displayName ?? uname, email: email)
    }

    func syncToggleLike(track: VenomTrack, token: String) async {
        let body: [String: Any] = ["trackId": track.id, "title": track.title, "artist": track.displayArtist, "cover": track.cover ?? ""]
        guard let req = signedRequest(method: "POST", pathWithQuery: "/api/library/likes/toggle", token: token, body: body) else { return }
        _ = try? await session.data(for: req)
    }

    func syncHistory(track: VenomTrack, token: String) async {
        let body: [String: Any] = ["trackId": track.id, "title": track.title, "artist": track.displayArtist, "cover": track.cover ?? ""]
        guard let req = signedRequest(method: "POST", pathWithQuery: "/api/library/history", token: token, body: body) else { return }
        _ = try? await session.data(for: req)
    }

    func createParty(displayName: String) async throws -> (String, String) {
        let body: [String: Any] = ["displayName": displayName]
        guard let req = signedRequest(method: "POST", pathWithQuery: "/api/parties", body: body) else { throw URLError(.badURL) }
        let (data, resp) = try await session.data(for: req)
        guard let obj = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              (200...299).contains((resp as? HTTPURLResponse)?.statusCode ?? 500),
              let code = obj["code"] as? String,
              let token = obj["token"] as? String else {
            throw NSError(domain: "VenomParty", code: 500, userInfo: [NSLocalizedDescriptionKey: "Could not create party"])
        }
        return (code, token)
    }

    func joinParty(code: String, displayName: String) async throws -> (String, String) {
        let clean = code.uppercased().trimmingCharacters(in: .whitespacesAndNewlines)
        let body: [String: Any] = ["displayName": displayName]
        guard let req = signedRequest(method: "POST", pathWithQuery: "/api/parties/\(clean)/join", body: body) else { throw URLError(.badURL) }
        let (data, resp) = try await session.data(for: req)
        guard let obj = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              (200...299).contains((resp as? HTTPURLResponse)?.statusCode ?? 500),
              let joinedCode = obj["code"] as? String,
              let token = obj["token"] as? String else {
            throw NSError(domain: "VenomParty", code: 404, userInfo: [NSLocalizedDescriptionKey: "Party not found"])
        }
        return (joinedCode, token)
    }

    func fetchLyrics(title: String, artist: String) async -> ([LyricLine], String?) {
        var comps = URLComponents(string: "https://lrclib.net/api/get")
        comps?.queryItems = [
            URLQueryItem(name: "track_name", value: title),
            URLQueryItem(name: "artist_name", value: artist),
        ]
        guard let url = comps?.url else { return ([], nil) }
        var req = URLRequest(url: url)
        req.setValue("Venom-iOS/2.1.59", forHTTPHeaderField: "User-Agent")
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
final class PartyEngine: ObservableObject {
    @Published var partyCode: String?
    @Published var isConnected: Bool = false
    @Published var members: [PartyMemberInfo] = []
    @Published var statusMessage: String = ""

    weak var audio: AudioEngine?
    private var wsTask: URLSessionWebSocketTask?
    private var receiveTask: Task<Void, Never>?

    func createRoom(displayName: String) async {
        statusMessage = "Creating room..."
        do {
            let (code, token) = try await VenomAPI.shared.createParty(displayName: displayName)
            connect(code: code, token: token)
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    func joinRoom(code: String, displayName: String) async {
        statusMessage = "Joining room..."
        do {
            let (joined, token) = try await VenomAPI.shared.joinParty(code: code, displayName: displayName)
            connect(code: joined, token: token)
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    private func connect(code: String, token: String) {
        leaveRoom()
        partyCode = code
        let wsPath = "/ws/parties/\(code)"
        guard let url = URL(string: "\(VenomAPI.shared.wsBaseURL)\(wsPath)?token=\(token)") else { return }
        var req = URLRequest(url: url)
        for (k, v) in VenomAPI.shared.signedHeaders(method: "GET", path: wsPath) {
            req.setValue(v, forHTTPHeaderField: k)
        }
        let task = URLSession.shared.webSocketTask(with: req)
        wsTask = task
        task.resume()
        isConnected = true
        statusMessage = "Connected to \(code)"
        receiveTask = Task { [weak self] in
            await self?.listenLoop()
        }
    }

    func leaveRoom() {
        receiveTask?.cancel()
        wsTask?.cancel(with: .goingAway, reason: nil)
        wsTask = nil
        partyCode = nil
        isConnected = false
        members = []
        statusMessage = ""
    }

    func sendControl(action: String, extra: [String: Any] = [:]) {
        guard isConnected, let wsTask else { return }
        var frame: [String: Any] = ["type": "control", "action": action]
        for (k, v) in extra { frame[k] = v }
        if let data = try? JSONSerialization.data(withJSONObject: frame),
           let str = String(data: data, encoding: .utf8) {
            wsTask.send(.string(str)) { _ in }
        }
    }

    private func listenLoop() async {
        while let wsTask, !Task.isCancelled {
            do {
                let msg = try await wsTask.receive()
                if case .string(let text) = msg,
                   let data = text.data(using: .utf8),
                   let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let type = obj["type"] as? String {
                    handleFrame(type: type, obj: obj)
                }
            } catch {
                isConnected = false
                statusMessage = "Disconnected"
                break
            }
        }
    }

    private func handleFrame(type: String, obj: [String: Any]) {
        if type == "welcome", let party = obj["party"] as? [String: Any], let mems = party["members"] as? [[String: Any]] {
            parseMembers(mems)
        } else if type == "members", let mems = obj["members"] as? [[String: Any]] {
            parseMembers(mems)
        } else if type == "state", let state = obj["state"] as? [String: Any] {
            if let playing = state["isPlaying"] as? Bool {
                if playing { audio?.resume() } else { audio?.pause() }
            }
            if let posMs = state["positionMs"] as? Double {
                let sec = posMs / 1000.0
                if let cur = audio?.currentTime, abs(cur - sec) > 2.5 {
                    audio?.seek(to: sec)
                }
            }
        }
    }

    private func parseMembers(_ raw: [[String: Any]]) {
        members = raw.compactMap { m in
            guard let id = m["userId"] as? String else { return nil }
            return PartyMemberInfo(
                userId: id,
                displayName: (m["displayName"] as? String) ?? "Listener",
                isHost: m["isHost"] as? Bool
            )
        }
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
    @Published var sleepTimerMinutes: Int = 0

    weak var library: LibraryStore?

    func updateDiscordPresence(track: VenomTrack?, isPlaying: Bool) {
        guard let lib = library, lib.discordRpcEnabled, !lib.discordToken.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            discordTask?.cancel()
            discordWS?.cancel(with: .goingAway, reason: nil)
            discordWS = nil
            return
        }
        let tok = lib.discordToken.trimmingCharacters(in: .whitespacesAndNewlines)
        if discordWS == nil {
            guard let url = URL(string: "wss://gateway.discord.gg/?v=10&encoding=json") else { return }
            let ws = URLSession.shared.webSocketTask(with: url)
            discordWS = ws
            ws.resume()
            let identify: [String: Any] = [
                "op": 2,
                "d": [
                    "token": tok,
                    "intents": 0,
                    "properties": ["os": "iOS", "browser": "Venom", "device": "iPhone"],
                ],
            ]
            if let d = try? JSONSerialization.data(withJSONObject: identify), let s = String(data: d, encoding: .utf8) {
                ws.send(.string(s)) { _ in }
            }
            discordTask = Task { [weak self] in
                while !Task.isCancelled {
                    try? await Task.sleep(nanoseconds: 38_000_000_000)
                    guard let w = self?.discordWS else { break }
                    w.send(.string("{\"op\":1,\"d\":null}")) { _ in }
                }
            }
        }
        var activities: [[String: Any]] = []
        if let t = track, isPlaying {
            activities.append([
                "name": "Venom",
                "type": 2,
                "details": t.title,
                "state": "by \(t.displayArtist)",
            ])
        }
        let presence: [String: Any] = [
            "op": 3,
            "d": [
                "since": NSNull(),
                "activities": activities,
                "status": "online",
                "afk": false,
            ],
        ]
        if let d = try? JSONSerialization.data(withJSONObject: presence), let s = String(data: d, encoding: .utf8) {
            discordWS?.send(.string(s)) { _ in }
        }
    }

    private let player = AVPlayer()
    private var discordWS: URLSessionWebSocketTask?
    private var discordTask: Task<Void, Never>?
    private var timeObserver: Any?
    private var endObserver: NSObjectProtocol?
    private var artworkTask: Task<Void, Never>?
    private var lyricsTask: Task<Void, Never>?
    private var relatedTask: Task<Void, Never>?
    private var sleepTask: Task<Void, Never>?

    init() {
        player.automaticallyWaitsToMinimizeStalling = true
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [])
        try? session.setActive(true)
        setupRemoteCommands()
        setupTimeObserver()
    }

    func setSleepTimer(minutes: Int) {
        sleepTask?.cancel()
        sleepTimerMinutes = minutes
        guard minutes > 0 else { return }
        sleepTask = Task {
            try? await Task.sleep(nanoseconds: UInt64(minutes) * 60_000_000_000)
            if !Task.isCancelled {
                pause()
                sleepTimerMinutes = 0
            }
        }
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
        if queue.count <= 1, !track.isLocal, let vid = track.playableId {
            loadRelatedQueue(videoId: vid)
        }
    }

    func playAt(index: Int) {
        guard index >= 0 && index < queue.count else { return }
        currentIndex = index
        startCurrentTrack()
    }

    func playNext(_ track: VenomTrack) {
        guard track.isSong else { return }
        if queue.isEmpty || currentIndex < 0 {
            play(track: track)
            return
        }
        let insertIdx = min(currentIndex + 1, queue.count)
        queue.insert(track, at: insertIdx)
    }

    func addToQueue(_ track: VenomTrack) {
        guard track.isSong else { return }
        if queue.isEmpty || currentIndex < 0 {
            play(track: track)
            return
        }
        queue.append(track)
    }

    private func startCurrentTrack() {
        guard currentIndex >= 0 && currentIndex < queue.count else { return }
        let track = queue[currentIndex]

        let resolvedURL: URL?
        if let offline = library?.localFileURL(for: track) {
            resolvedURL = offline
        } else if let vid = track.playableId {
            resolvedURL = VenomAPI.shared.streamURL(for: vid)
        } else {
            resolvedURL = nil
        }
        guard let url = resolvedURL else { return }

        currentTrack = track
        currentTime = 0
        duration = 0
        isBuffering = !url.isFileURL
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
        if let cf = library?.crossfadeSeconds, cf > 0 {
            player.volume = 0.05
            player.play()
            Task {
                for step in 1...10 {
                    try? await Task.sleep(nanoseconds: UInt64((cf / 10.0) * 1_000_000_000))
                    player.volume = Float(step) / 10.0
                }
            }
        } else {
            player.volume = 1.0
            player.play()
        }
        isPlaying = true
        updateNowPlayingMetadata(track: track)
        updateDiscordPresence(track: track, isPlaying: true)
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
        updateDiscordPresence(track: currentTrack, isPlaying: false)
    }

    func resume() {
        guard currentTrack != nil else { return }
        player.play()
        isPlaying = true
        updateNowPlayingPlayback()
        updateDiscordPresence(track: currentTrack, isPlaying: true)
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
