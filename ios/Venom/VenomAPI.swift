import CryptoKit
import Foundation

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
        guard let req = signedRequest(method: "GET", pathWithQuery: "/api/music/home") else {
            return []
        }
        let (data, _) = try await session.data(for: req)
        let decoded = try JSONDecoder().decode(HomeResponse.self, from: data)
        return decoded.sections
    }

    func search(query: String, type: String = "songs", limit: Int = 25) async throws -> [VenomTrack] {
        let q = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        let path = "/api/music/search?q=\(q)&type=\(type)&limit=\(limit)"
        guard let req = signedRequest(method: "GET", pathWithQuery: path) else {
            return []
        }
        let (data, _) = try await session.data(for: req)
        let decoded = try JSONDecoder().decode(SearchResponse.self, from: data)
        return decoded.items
    }

    func fetchRelated(videoId: String) async throws -> [VenomTrack] {
        guard let req = signedRequest(method: "GET", pathWithQuery: "/api/music/related/\(videoId)") else {
            return []
        }
        let (data, _) = try await session.data(for: req)
        let decoded = try JSONDecoder().decode(SearchResponse.self, from: data)
        return decoded.items.filter { $0.isSong }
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
        guard let req = signedRequest(method: "GET", pathWithQuery: path) else {
            return []
        }
        let (data, _) = try await session.data(for: req)
        let decoded = try JSONDecoder().decode(CollectionResponse.self, from: data)
        return decoded.allTracks.filter { $0.isSong }
    }

    func fetchLyrics(title: String, artist: String) async -> ([LyricLine], String?) {
        var comps = URLComponents(string: "https://lrclib.net/api/get")
        comps?.queryItems = [
            URLQueryItem(name: "track_name", value: title),
            URLQueryItem(name: "artist_name", value: artist),
        ]
        guard let url = comps?.url else { return ([], nil) }
        var req = URLRequest(url: url)
        req.setValue("Venom-iOS/2.1.57", forHTTPHeaderField: "User-Agent")
        do {
            let (data, resp) = try await session.data(for: req)
            guard (resp as? HTTPURLResponse)?.statusCode == 200 else { return ([], nil) }
            let res = try JSONDecoder().decode(LrcLibResponse.self, from: data)
            if let synced = res.syncedLyrics, !synced.isEmpty {
                let parsed = parseLRC(synced)
                if !parsed.isEmpty {
                    return (parsed, res.plainLyrics)
                }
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
            let range = NSRange(location: 0, length: ns.length)
            if let match = regex.firstMatch(in: raw, range: range) {
                let min = Double(ns.substring(with: match.range(at: 1))) ?? 0
                let sec = Double(ns.substring(with: match.range(at: 2))) ?? 0
                var frac: Double = 0
                if match.range(at: 3).location != NSNotFound {
                    let rawFrac = ns.substring(with: match.range(at: 3))
                    if rawFrac.count == 2 {
                        frac = (Double(rawFrac) ?? 0) / 100.0
                    } else if rawFrac.count == 3 {
                        frac = (Double(rawFrac) ?? 0) / 1000.0
                    } else {
                        frac = (Double(rawFrac) ?? 0) / 10.0
                    }
                }
                let txt = ns.substring(with: match.range(at: 4)).trimmingCharacters(in: .whitespaces)
                if !txt.isEmpty {
                    lines.append(LyricLine(time: min * 60.0 + sec + frac, text: txt))
                }
            }
        }
        return lines.sorted { $0.time < $1.time }
    }
}
