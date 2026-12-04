import AVFoundation
import Combine
import MediaPlayer
import SwiftUI
import UIKit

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
    private var statusCancellable: AnyCancellable?
    private var artworkTask: Task<Void, Never>?
    private var lyricsTask: Task<Void, Never>?
    private var relatedTask: Task<Void, Never>?

    init() {
        player.automaticallyWaitsToMinimizeStalling = true
        setupAudioSession()
        setupRemoteCommands()
        setupTimeObserver()
    }

    private func setupAudioSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [])
        try? session.setActive(true)
    }

    private func setupTimeObserver() {
        let interval = CMTime(seconds: 0.25, preferredTimescale: CMTimeScale(NSEC_PER_SEC))
        timeObserver = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            guard let self else { return }
            let sec = CMTimeGetSeconds(time)
            if sec.isFinite && sec >= 0 {
                self.currentTime = sec
            }
            if let item = self.player.currentItem {
                let dur = CMTimeGetSeconds(item.duration)
                if dur.isFinite && dur > 0 {
                    self.duration = dur
                }
                self.isBuffering = item.isPlaybackBufferEmpty && self.isPlaying
            }
            self.updateNowPlayingPlayback()
        }
    }

    private func setupRemoteCommands() {
        let cc = MPRemoteCommandCenter.shared()
        cc.playCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.resume() }
            return .success
        }
        cc.pauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.pause() }
            return .success
        }
        cc.togglePlayPauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.togglePlayPause() }
            return .success
        }
        cc.nextTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.nextTrack() }
            return .success
        }
        cc.previousTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.previousTrack() }
            return .success
        }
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

    private func startCurrentTrack() {
        guard currentIndex >= 0 && currentIndex < queue.count else { return }
        let track = queue[currentIndex]
        guard let vid = track.playableId, let url = VenomAPI.shared.streamURL(for: vid) else { return }

        currentTrack = track
        currentTime = 0
        duration = 0
        isBuffering = true
        library?.recordPlay(track)

        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
        }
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

    func togglePlayPause() {
        if isPlaying {
            pause()
        } else {
            resume()
        }
    }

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
        let cm = CMTime(seconds: clamped, preferredTimescale: CMTimeScale(NSEC_PER_SEC))
        player.seek(to: cm, toleranceBefore: .zero, toleranceAfter: .zero)
        currentTime = clamped
        updateNowPlayingPlayback()
    }

    func nextTrack(autoAdvance: Bool = false) {
        guard !queue.isEmpty else { return }
        if shuffleEnabled && queue.count > 1 {
            var nextIdx = Int.random(in: 0..<queue.count)
            if nextIdx == currentIndex {
                nextIdx = (currentIndex + 1) % queue.count
            }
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
        if currentTime > 3.0 {
            seek(to: 0)
            return
        }
        guard !queue.isEmpty else { return }
        if currentIndex > 0 {
            currentIndex -= 1
        } else {
            currentIndex = queue.count - 1
        }
        startCurrentTrack()
    }

    func activeLyricIndex() -> Int? {
        guard !syncedLyrics.isEmpty else { return nil }
        var idx: Int?
        for (i, line) in syncedLyrics.enumerated() {
            if line.time <= currentTime + 0.15 {
                idx = i
            } else {
                break
            }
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
            if !extra.isEmpty {
                self.queue.append(contentsOf: extra)
            }
        }
    }

    private func updateNowPlayingMetadata(track: VenomTrack) {
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: track.title,
            MPMediaItemPropertyArtist: track.displayArtist,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: currentTime,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0,
        ]
        if duration > 0 {
            info[MPMediaItemPropertyPlaybackDuration] = duration
        }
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
        if duration > 0 {
            info[MPMediaItemPropertyPlaybackDuration] = duration
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }
}
