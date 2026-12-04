import Foundation
import SwiftUI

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

enum RepeatMode: Int, CaseIterable {
    case off = 0
    case all = 1
    case one = 2

    func next() -> RepeatMode {
        RepeatMode(rawValue: (rawValue + 1) % 3) ?? .off
    }
}

enum VenomTab: Int, CaseIterable {
    case home = 0
    case search = 1
    case library = 2
    case settings = 3

    var title: String {
        switch self {
        case .home: return "Home"
        case .search: return "Search"
        case .library: return "Library"
        case .settings: return "Settings"
        }
    }

    var icon: String {
        switch self {
        case .home: return "house.fill"
        case .search: return "magnifyingglass"
        case .library: return "music.note.list"
        case .settings: return "gearshape.fill"
        }
    }
}

enum VenomTheme: String, CaseIterable, Identifiable {
    case purple = "Venom Purple"
    case crimson = "Crimson"
    case emerald = "Emerald"
    case ocean = "Ocean Blue"
    case mono = "Monochrome"

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .purple: return Color(red: 0.616, green: 0.306, blue: 0.867)
        case .crimson: return Color(red: 0.910, green: 0.235, blue: 0.353)
        case .emerald: return Color(red: 0.133, green: 0.773, blue: 0.369)
        case .ocean: return Color(red: 0.231, green: 0.510, blue: 0.965)
        case .mono: return Color.white
        }
    }
}

final class LibraryStore: ObservableObject {
    @Published var liked: [VenomTrack] = []
    @Published var history: [VenomTrack] = []
    @Published var searchHistory: [String] = []
    @Published var theme: VenomTheme = .purple {
        didSet { UserDefaults.standard.set(theme.rawValue, forKey: themeKey) }
    }

    private let likedKey = "venom_ios_liked_v1"
    private let historyKey = "venom_ios_history_v1"
    private let searchKey = "venom_ios_searches_v1"
    private let themeKey = "venom_ios_theme_v1"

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
