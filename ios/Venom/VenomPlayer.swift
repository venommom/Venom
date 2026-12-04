import AVKit
import SwiftUI

struct ArtworkImage: View {
    let url: URL?
    var cornerRadius: CGFloat = 10

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(VenomPalette.surfaceVariant)
            if let url {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFill()
                    default:
                        Image(systemName: "music.note")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundColor(VenomPalette.onSurfaceVariant.opacity(0.45))
                    }
                }
            } else {
                Image(systemName: "music.note")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(VenomPalette.onSurfaceVariant.opacity(0.45))
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .stroke(Color.white.opacity(0.06), lineWidth: 0.5)
        )
    }
}

struct AirPlayRouteButton: UIViewRepresentable {
    func makeUIView(context: Context) -> AVRoutePickerView {
        let picker = AVRoutePickerView()
        picker.activeTintColor = UIColor.white
        picker.tintColor = UIColor(white: 0.78, alpha: 1.0)
        picker.prioritizesVideoDevices = false
        return picker
    }

    func updateUIView(_ uiView: AVRoutePickerView, context: Context) {}
}

struct MiniPlayerBar: View {
    @EnvironmentObject var audio: AudioEngine
    @EnvironmentObject var library: LibraryStore
    let onExpand: () -> Void

    @State private var dragX: CGFloat = 0

    var body: some View {
        let track = audio.currentTrack
        let progress = audio.duration > 0 ? min(max(audio.currentTime / audio.duration, 0), 1) : 0

        VStack(spacing: 0) {
            HStack(spacing: 12) {
                ArtworkImage(url: track?.coverURL, cornerRadius: 8)
                    .frame(width: 42, height: 42)

                VStack(alignment: .leading, spacing: 2) {
                    Text(track?.title ?? "")
                        .font(.system(size: 14.5, weight: .semibold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                    Text(track?.displayArtist ?? "Venom")
                        .font(.system(size: 12.5, weight: .regular))
                        .foregroundColor(VenomPalette.onSurfaceVariant)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                Button {
                    audio.togglePlayPause()
                } label: {
                    if audio.isBuffering {
                        ProgressView().tint(.white).frame(width: 36, height: 36)
                    } else {
                        Image(systemName: audio.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 19, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 36, height: 36)
                    }
                }

                Button {
                    audio.nextTrack()
                } label: {
                    Image(systemName: "forward.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.white.opacity(0.9))
                        .frame(width: 34, height: 34)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Rectangle().fill(Color.white.opacity(0.08))
                    Rectangle()
                        .fill(library.theme.color)
                        .frame(width: geo.size.width * progress)
                }
            }
            .frame(height: 2)
        }
        .liquidGlass(enabled: library.liquidGlass, cornerRadius: 20, tint: library.theme.color)
        .shadow(color: .black.opacity(0.6), radius: 18, y: 8)
        .offset(x: dragX * 0.25)
        .contentShape(Rectangle())
        .onTapGesture(perform: onExpand)
        .gesture(
            DragGesture(minimumDistance: 20)
                .onChanged { val in
                    if abs(val.translation.width) > abs(val.translation.height) {
                        dragX = val.translation.width
                    }
                }
                .onEnded { val in
                    if val.translation.width < -65 {
                        audio.nextTrack()
                    } else if val.translation.width > 65 {
                        audio.previousTrack()
                    } else if val.translation.height < -45 {
                        onExpand()
                    }
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.78)) {
                        dragX = 0
                    }
                }
        )
    }
}

struct NowPlayingView: View {
    @EnvironmentObject var audio: AudioEngine
    @EnvironmentObject var library: LibraryStore
    @Environment(\.dismiss) private var dismiss

    private enum PlayerDeck: String {
        case lyrics
        case queue
    }

    @State private var deck: PlayerDeck?
    @State private var showEQ = false
    @State private var showLyricsShare = false
    @State private var showPlaylistPicker = false
    @State private var isDragging = false
    @State private var dragTime: Double = 0
    @State private var deckDrag: CGFloat = 0
    @State private var infoDrag: CGFloat = 0
    @State private var showTranslation = false
    @State private var translatedLine = ""

    private let gutter: CGFloat = 26

    private var accent: Color { library.theme.color }

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width > geo.size.height && geo.size.width >= 560
            ZStack {
                backdrop
                if wide {
                    wideLayout(geo)
                } else {
                    portraitLayout(geo)
                }
            }
        }
        .sheet(isPresented: $showEQ) {
            EqualizerSheet()
                .environmentObject(audio)
                .environmentObject(library)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showLyricsShare) {
            LyricsShareSheet()
                .environmentObject(audio)
                .environmentObject(library)
        }
        .sheet(isPresented: $showPlaylistPicker) {
            if let track = audio.currentTrack {
                PlaylistPickerSheet(track: track)
                    .environmentObject(library)
                    .presentationDetents([.medium])
            }
        }
    }

    private func portraitLayout(_ geo: GeometryProxy) -> some View {
        ZStack(alignment: .top) {
            if deck == nil {
                heroArtwork(width: geo.size.width)
                    .transition(.opacity)
            }
            VStack(spacing: 0) {
                header(compact: deck != nil)
                    .padding(.top, 6)
                if let deck {
                    deckPane(deck)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .offset(y: max(0, deckDrag))
                        .gesture(deckDismissGesture)
                        .transition(.move(edge: .bottom))
                    footerControls
                } else {
                    Spacer(minLength: 0)
                    mainInfo
                    lyricsPreview
                    progressSection
                        .padding(.horizontal, gutter)
                        .padding(.top, 18)
                    controlsRow
                        .padding(.horizontal, 30)
                        .padding(.top, 20)
                    bottomBar
                        .padding(.horizontal, 24)
                        .padding(.top, 24)
                        .padding(.bottom, 28)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func wideLayout(_ geo: GeometryProxy) -> some View {
        let artSide = min(geo.size.width * 0.34, geo.size.height * 0.42)
        return HStack(spacing: 20) {
            VStack(spacing: 0) {
                header(compact: false)
                    .padding(.top, 4)
                Spacer(minLength: 8)
                ArtworkImage(url: audio.currentTrack?.coverURL, cornerRadius: 16)
                    .frame(width: artSide, height: artSide)
                    .shadow(color: .black.opacity(0.55), radius: 26, y: 12)
                Spacer(minLength: 14)
                mainInfo
                progressSection
                    .padding(.horizontal, gutter)
                    .padding(.top, 14)
                controlsRow
                    .padding(.horizontal, 22)
                    .padding(.top, 16)
                bottomBar
                    .padding(.horizontal, 18)
                    .padding(.top, 18)
                    .padding(.bottom, 20)
            }
            .frame(width: max(geo.size.width * 0.46, 330))
            deckPane(deck ?? .lyrics)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.black.opacity(0.3))
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .padding(.vertical, 18)
                .padding(.trailing, 18)
        }
        .frame(maxWidth: 1100, maxHeight: .infinity)
    }

    private var backdrop: some View {
        ZStack {
            Color.black
            if let url = audio.currentTrack?.coverURL {
                AsyncImage(url: url) { phase in
                    if let image = phase.image {
                        image.resizable()
                            .scaledToFill()
                            .blur(radius: 90)
                            .opacity(0.55)
                    }
                }
            }
            RadialGradient(colors: [accent.opacity(0.3), .clear], center: .topTrailing, startRadius: 10, endRadius: 620)
            RadialGradient(colors: [library.theme.accent2.opacity(0.16), .clear], center: .bottomLeading, startRadius: 10, endRadius: 560)
            LinearGradient(
                colors: [Color.black.opacity(0.16), Color.black.opacity(0.7), Color.black.opacity(0.96)],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .ignoresSafeArea()
    }

    private func heroArtwork(width: CGFloat) -> some View {
        let side = min(width, 640)
        return ArtworkImage(url: audio.currentTrack?.coverURL, cornerRadius: 0)
            .frame(width: width, height: side)
            .mask(
                LinearGradient(
                    stops: [
                        .init(color: .black, location: 0),
                        .init(color: .black, location: 0.56),
                        .init(color: .black.opacity(0.45), location: 0.82),
                        .init(color: .clear, location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .ignoresSafeArea(edges: .top)
    }

    private func header(compact: Bool) -> some View {
        VStack(spacing: 10) {
            Capsule()
                .fill(Color.white.opacity(0.32))
                .frame(width: 40, height: 4.5)
                .padding(.vertical, 8)
                .padding(.horizontal, 60)
                .contentShape(Rectangle())
                .onTapGesture { dismiss() }
                .gesture(
                    DragGesture(minimumDistance: 14)
                        .onEnded { value in
                            if value.translation.height > 44 { dismiss() }
                        }
                )
            if compact {
                compactHeaderRow
            } else {
                HStack {
                    Text("PLAYING FROM VENOM")
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .tracking(1.4)
                        .foregroundColor(.white.opacity(0.62))
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, gutter)
            }
        }
    }

    private var compactHeaderRow: some View {
        HStack(spacing: 12) {
            ArtworkImage(url: audio.currentTrack?.coverURL, cornerRadius: 8)
                .frame(width: 54, height: 54)
            VStack(alignment: .leading, spacing: 2) {
                Text(audio.currentTrack?.title ?? "")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                Text(audio.currentTrack?.displayArtist ?? "")
                    .font(.system(size: 13.5))
                    .foregroundColor(.white.opacity(0.68))
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            playerMoreMenu
        }
        .padding(.horizontal, gutter)
    }

    private var mainInfo: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(audio.currentTrack?.title ?? "Not Playing")
                    .font(.system(size: 23, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                Text(audio.currentTrack?.displayArtist ?? "Venom")
                    .font(.system(size: 16.5))
                    .foregroundColor(.white.opacity(0.68))
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            playerMoreMenu
        }
        .padding(.horizontal, gutter)
        .offset(x: infoDrag)
        .contentShape(Rectangle())
        .gesture(skipGesture)
    }

    private var skipGesture: some Gesture {
        DragGesture(minimumDistance: 24)
            .onChanged { value in
                if abs(value.translation.width) > abs(value.translation.height) {
                    infoDrag = value.translation.width * 0.35
                }
            }
            .onEnded { value in
                if value.translation.width <= -72 {
                    audio.nextTrack()
                } else if value.translation.width >= 72 {
                    audio.previousTrack()
                }
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    infoDrag = 0
                }
            }
    }

    private var lyricsPreview: some View {
        Button { toggleDeck(.lyrics) } label: {
            HStack(spacing: 6) {
                Image(systemName: "music.note")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white.opacity(0.88))
                ALyricSweepLine(
                    text: lyricPreviewText,
                    progress: lyricPreviewProgress,
                    size: 14,
                    weight: .semibold,
                    dimAlpha: 0.55
                )
                .lineLimit(1)
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.white.opacity(0.5))
                Spacer(minLength: 0)
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, gutter)
        .padding(.top, 14)
    }

    private var lyricPreviewProgress: CGFloat {
        guard let idx = audio.activeLyricIndex() else { return 0 }
        return lyricProgress(idx)
    }

    private func lyricProgress(_ idx: Int) -> CGFloat {
        guard audio.syncedLyrics.indices.contains(idx) else { return 0 }
        let line = audio.syncedLyrics[idx]
        let next = idx + 1 < audio.syncedLyrics.count ? audio.syncedLyrics[idx + 1].time : line.time + 3.0
        let span = max(next - line.time, 0.4)
        return CGFloat(min(max((audio.currentTime - line.time) / span, 0), 1))
    }

    private var activeLyricText: String {
        guard let idx = audio.activeLyricIndex(), audio.syncedLyrics.indices.contains(idx) else { return "" }
        return audio.syncedLyrics[idx].text
    }

    private var lyricPreviewText: String {
        if audio.lyricsLoading { return "Loading synced lyrics..." }
        if let index = audio.activeLyricIndex(), audio.syncedLyrics.indices.contains(index) {
            return audio.syncedLyrics[index].text
        }
        if let plain = audio.plainLyrics,
           let first = plain.components(separatedBy: .newlines).first(where: { !$0.trimmingCharacters(in: .whitespaces).isEmpty }) {
            return first
        }
        return "No lyrics available"
    }

    private var progressSection: some View {
        let total = max(audio.duration, 1)
        let shown = isDragging ? dragTime : audio.currentTime
        return VStack(spacing: 2) {
            Slider(
                value: Binding(
                    get: { min(max(shown, 0), total) },
                    set: { value in
                        isDragging = true
                        dragTime = value
                    }
                ),
                in: 0...total,
                onEditingChanged: { editing in
                    if !editing {
                        isDragging = false
                        audio.seek(to: dragTime)
                    }
                }
            )
            .tint(.white)
            HStack {
                Text(formatTime(shown))
                Spacer()
                Text("-\(formatTime(max(0, audio.duration - shown)))")
            }
            .font(.system(size: 11, weight: .semibold).monospacedDigit())
            .foregroundColor(.white.opacity(0.55))
        }
    }

    private var controlsRow: some View {
        HStack(spacing: 0) {
            ATransportGlyph(system: "backward.fill") { audio.previousTrack() }
            Spacer(minLength: 0)
            APlayDisc(isPlaying: audio.isPlaying, isLoading: audio.isBuffering) {
                audio.togglePlayPause()
            }
            Spacer(minLength: 0)
            ATransportGlyph(system: "forward.fill") { audio.nextTrack() }
        }
    }

    private var bottomBar: some View {
        HStack(spacing: 0) {
            actionGlyph(icon: "quote.bubble.fill", active: deck == .lyrics) { toggleDeck(.lyrics) }
            Spacer(minLength: 8)
            HStack(spacing: 0) {
                if deck == .queue {
                    pillIconButton(icon: "shuffle", active: audio.shuffleEnabled) {
                        audio.shuffleEnabled.toggle()
                    }
                    pillDivider
                    pillIconButton(
                        icon: audio.repeatMode == .one ? "repeat.1" : "repeat",
                        active: audio.repeatMode != .off
                    ) {
                        audio.repeatMode = audio.repeatMode.next()
                    }
                } else {
                    AirPlayRouteButton()
                        .frame(width: 23, height: 23)
                        .frame(width: 64, height: 44)
                    pillDivider
                    Button { showEQ = true } label: {
                        Image(systemName: "slider.vertical.3")
                            .font(.system(size: 21, weight: .semibold))
                            .foregroundColor(library.eqPreset != .flat ? .white : .white.opacity(0.75))
                            .frame(width: 64, height: 44)
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(height: 44)
            .background(Color.white.opacity(0.12))
            .clipShape(Capsule())
            .overlay(Capsule().stroke(Color.white.opacity(0.10), lineWidth: 0.5))
            Spacer(minLength: 8)
            actionGlyph(icon: "list.bullet", active: deck == .queue) { toggleDeck(.queue) }
        }
    }

    private var pillDivider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.20))
            .frame(width: 1, height: 44)
    }

    private func pillIconButton(icon: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 21, weight: .semibold))
                .foregroundColor(active ? .white : .white.opacity(0.75))
                .frame(width: 64, height: 44)
                .background(active ? Color.white.opacity(0.14) : Color.clear)
        }
        .buttonStyle(.plain)
    }

    private func actionGlyph(icon: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(active ? Color.white.opacity(0.62) : Color.clear)
                    .frame(width: 35, height: 35)
                Image(systemName: icon)
                    .font(.system(size: 26, weight: .regular))
                    .foregroundColor(active ? .black : .white.opacity(0.92))
            }
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var footerControls: some View {
        VStack(spacing: 0) {
            progressSection
                .padding(.horizontal, gutter)
                .padding(.top, 8)
            controlsRow
                .padding(.horizontal, 26)
                .padding(.top, 10)
            bottomBar
                .padding(.horizontal, 22)
                .padding(.top, 14)
                .padding(.bottom, 22)
        }
    }

    @ViewBuilder
    private func deckPane(_ deck: PlayerDeck) -> some View {
        switch deck {
        case .lyrics:
            lyricsPane
        case .queue:
            queuePane
        }
    }

    private var queuePane: some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(spacing: 4) {
                ForEach(Array(audio.queue.enumerated()), id: \.element.id) { index, track in
                    Button {
                        audio.playAt(index: index)
                    } label: {
                        queueRow(track, isCurrent: index == audio.currentIndex)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, gutter)
            .padding(.top, 8)
            .padding(.bottom, 12)
        }
    }

    private func queueRow(_ track: VenomTrack, isCurrent: Bool) -> some View {
        HStack(spacing: 12) {
            ArtworkImage(url: track.coverURL, cornerRadius: 8)
                .frame(width: 44, height: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(track.title)
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundColor(isCurrent ? accent : .white)
                    .lineLimit(1)
                Text(track.displayArtist)
                    .font(.system(size: 12.5))
                    .foregroundColor(VenomPalette.onSurfaceVariant)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            if isCurrent {
                Image(systemName: "waveform")
                    .foregroundColor(accent)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(isCurrent ? Color.white.opacity(0.06) : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .contentShape(Rectangle())
    }

    private var deckDismissGesture: some Gesture {
        DragGesture(minimumDistance: 20)
            .onChanged { value in
                if value.translation.height > 0 {
                    deckDrag = value.translation.height
                }
            }
            .onEnded { value in
                if value.translation.height > 90 {
                    withAnimation(.spring(response: 0.36, dampingFraction: 0.9)) {
                        deck = nil
                        deckDrag = 0
                    }
                } else {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.85)) {
                        deckDrag = 0
                    }
                }
            }
    }

    private func toggleDeck(_ target: PlayerDeck) {
        withAnimation(.spring(response: 0.42, dampingFraction: 0.88)) {
            deck = deck == target ? nil : target
            deckDrag = 0
        }
    }

    private var playerMoreMenu: some View {
        Menu {
            if let track = audio.currentTrack {
                let liked = library.isLiked(track)
                Button {
                    library.toggleLike(track)
                } label: {
                    Label(liked ? "Remove from Liked" : "Like Song", systemImage: liked ? "star.fill" : "star")
                }
                if !track.isLocal {
                    let downloaded = library.isDownloaded(track)
                    Button {
                        if downloaded { library.removeDownload(track) } else { library.downloadTrack(track) }
                    } label: {
                        Label(downloaded ? "Remove Download" : "Download Offline", systemImage: downloaded ? "trash" : "arrow.down.circle")
                    }
                }
                Button { showPlaylistPicker = true } label: { Label("Add to Playlist", systemImage: "text.badge.plus") }
            }
            Button { showEQ = true } label: { Label("Equalizer & Sleep Timer", systemImage: "slider.horizontal.3") }
            Button { showLyricsShare = true } label: { Label("Share Lyrics Card", systemImage: "square.and.arrow.up") }
            Button { dismiss() } label: { Label("Minimize Player", systemImage: "chevron.down") }
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.white.opacity(0.88))
                .frame(width: 34, height: 34)
                .background(Color.white.opacity(0.14))
                .clipShape(Circle())
        }
    }

    private var lyricsPane: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Spacer(minLength: 0)
                Button {
                    showTranslation.toggle()
                    if !showTranslation { translatedLine = "" }
                } label: {
                    Image(systemName: "character.bubble")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(showTranslation ? .black : .white.opacity(0.85))
                        .frame(width: 34, height: 34)
                        .background(
                            Circle().fill(showTranslation ? Color.white : Color.white.opacity(0.14))
                        )
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 4)

            Group {
            if audio.lyricsLoading {
                VStack(spacing: 10) {
                    ProgressView().tint(.white)
                    Text("Loading synced lyrics...")
                        .font(.system(size: 13.5))
                        .foregroundColor(.white.opacity(0.6))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if !audio.syncedLyrics.isEmpty {
                let activeIdx = audio.activeLyricIndex()
                ScrollViewReader { proxy in
                    ScrollView(showsIndicators: false) {
                        LazyVStack(alignment: .leading, spacing: 0) {
                            Spacer().frame(height: 22)
                            ForEach(Array(audio.syncedLyrics.enumerated()), id: \.element.id) { idx, line in
                                let isActive = idx == activeIdx
                                ALyricSweepLine(
                                    text: line.text,
                                    progress: isActive ? lyricProgress(idx) : 0,
                                    size: isActive ? 34 : 30,
                                    weight: .bold,
                                    dimAlpha: isActive ? 1 : 0.45,
                                    spacing: isActive ? 7 : 8,
                                    glow: isActive ? library.theme.color : nil
                                )
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .animation(.easeOut(duration: 0.22), value: activeIdx)
                                .padding(.vertical, 7)
                                .contentShape(Rectangle())
                                .id(idx)
                                .onTapGesture { audio.seek(to: line.time) }
                            }
                            Spacer().frame(height: 48)
                        }
                        .padding(.horizontal, 24)
                    }
                    .onChange(of: activeIdx) { newVal in
                        if let idx = newVal {
                            withAnimation(.easeInOut(duration: 0.35)) {
                                proxy.scrollTo(idx, anchor: .center)
                            }
                        }
                    }
                }
            } else if let plain = audio.plainLyrics, !plain.isEmpty {
                ScrollView(showsIndicators: false) {
                    Text(plain)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.white.opacity(0.84))
                        .lineSpacing(8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(26)
                }
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "quote.bubble")
                        .font(.system(size: 30))
                        .foregroundColor(.white.opacity(0.3))
                    Text("No lyrics available")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white.opacity(0.5))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
            if showTranslation, !translatedLine.isEmpty {
                Text(translatedLine)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(.white.opacity(0.72))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 10)
                    .background(Color.black.opacity(0.32))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding(.horizontal, 18)
                    .padding(.bottom, 8)
            }
        }
        .padding(.vertical, 8)
        .task(id: "\(activeLyricText)|\(showTranslation)") {
            guard showTranslation, !activeLyricText.isEmpty else { return }
            let target = Locale.current.language.languageCode?.identifier ?? "en"
            translatedLine = await ALyricsTranslation.translate(activeLyricText, to: target) ?? ""
        }
    }

    private func formatTime(_ sec: Double) -> String {
        guard sec.isFinite && sec >= 0 else { return "0:00" }
        let total = Int(sec)
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

struct ALyricSweepLine: View {
    let text: String
    let progress: CGFloat
    var size: CGFloat = 30
    var weight: Font.Weight = .bold
    var dimAlpha: CGFloat = 0.45
    var spacing: CGFloat = 8
    var glow: Color? = nil

    private var clipped: CGFloat { min(max(progress, 0), 1) }

    var body: some View {
        ZStack(alignment: .leading) {
            Text(text)
                .font(.system(size: size, weight: weight))
                .lineSpacing(spacing)
                .foregroundColor(.white.opacity(dimAlpha))
            Text(text)
                .font(.system(size: size, weight: weight))
                .lineSpacing(spacing)
                .foregroundColor(.white)
                .shadow(color: (glow ?? .clear).opacity(glow == nil ? 0 : 0.62), radius: glow == nil ? 0 : 6)
                .mask(
                    GeometryReader { geo in
                        LinearGradient(
                            stops: [
                                .init(color: .black, location: 0),
                                .init(color: .black, location: max(0, clipped - 0.04)),
                                .init(color: .clear, location: max(0.001, clipped))
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .frame(width: geo.size.width, height: geo.size.height)
                    }
                )
        }
    }
}

enum ALyricsTranslation {
    static func translate(_ text: String, to target: String) async -> String? {
        var comps = URLComponents(string: "https://translate.googleapis.com/translate_a/single")
        comps?.queryItems = [
            URLQueryItem(name: "client", value: "gtx"),
            URLQueryItem(name: "sl", value: "auto"),
            URLQueryItem(name: "tl", value: target),
            URLQueryItem(name: "dt", value: "t"),
            URLQueryItem(name: "q", value: text),
        ]
        guard let url = comps?.url else { return nil }
        var req = URLRequest(url: url)
        req.timeoutInterval = 8
        guard let (data, resp) = try? await URLSession.shared.data(for: req),
              (resp as? HTTPURLResponse)?.statusCode == 200,
              let root = try? JSONSerialization.jsonObject(with: data) as? [Any],
              let segments = root.first as? [Any] else { return nil }
        var out = ""
        for segment in segments {
            if let pair = segment as? [Any], let part = pair.first as? String { out += part }
        }
        let clean = out.trimmingCharacters(in: .whitespacesAndNewlines)
        return clean.isEmpty ? nil : clean
    }
}

struct ATransportGlyph: View {
    let system: String
    var size: CGFloat = 53
    var enabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: system)
                .font(.system(size: size * 0.58, weight: .bold))
                .scaleEffect(x: 1, y: 0.85)
                .foregroundColor(.white.opacity(enabled ? 1 : 0.3))
                .frame(width: size, height: size)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }
}

struct APlayDisc: View {
    let isPlaying: Bool
    let isLoading: Bool
    var discSize: CGFloat = 76
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle().fill(Color.white)
                if isLoading {
                    ProgressView()
                        .tint(.black)
                        .scaleEffect(1.1)
                } else {
                    Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: discSize * 0.42, weight: .bold))
                        .foregroundColor(.black)
                        .offset(x: isPlaying ? 0 : discSize * 0.03)
                }
            }
            .frame(width: discSize, height: discSize)
            .shadow(color: .black.opacity(0.4), radius: 18, y: 8)
        }
        .buttonStyle(ADiscPressStyle())
        .disabled(isLoading)
    }
}

struct ADiscPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.9 : 1)
            .animation(.spring(response: 0.28, dampingFraction: 0.55), value: configuration.isPressed)
    }
}

struct QueueSheet: View {
    @EnvironmentObject var audio: AudioEngine
    @EnvironmentObject var library: LibraryStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(Array(audio.queue.enumerated()), id: \.element.id) { idx, track in
                    let isCurrent = idx == audio.currentIndex
                    Button { audio.playAt(index: idx) } label: {
                        HStack(spacing: 12) {
                            ArtworkImage(url: track.coverURL, cornerRadius: 8)
                                .frame(width: 44, height: 44)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(track.title)
                                    .font(.system(size: 14.5, weight: .semibold))
                                    .foregroundColor(isCurrent ? library.theme.color : .white)
                                    .lineLimit(1)
                                Text(track.displayArtist)
                                    .font(.system(size: 12.5))
                                    .foregroundColor(VenomPalette.onSurfaceVariant)
                                    .lineLimit(1)
                            }
                            Spacer()
                            if isCurrent {
                                Image(systemName: "waveform").foregroundColor(library.theme.color)
                            }
                        }
                    }
                    .listRowBackground(VenomPalette.surface)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.black)
            .navigationTitle("Playing Next")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }.foregroundColor(library.theme.color)
                }
            }
        }
    }
}

struct SettingsSheet: View {
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var audio: AudioEngine
    @EnvironmentObject var party: PartyEngine
    @Environment(\.dismiss) private var dismiss

    @State private var searchQuery = ""
    @State private var directStream = true
    @State private var showAccount = false
    @State private var showParty = false
    @State private var showReplay = false
    @State private var showEQ = false
    @State private var showDownloads = false
    @State private var showAppearance = false
    @State private var showDiscord = false
    @State private var showSpotify = false
    @State private var showBackup = false
    @State private var showLocalPicker = false

    private struct CategoryTile: Identifiable {
        let id: String
        let title: String
        let icon: String
        let color: Color
    }

    private let categories: [CategoryTile] = [
        CategoryTile(id: "downloads", title: "Downloads", icon: "arrow.down.circle.fill", color: Color(red: 0.25, green: 0.52, blue: 0.96)),
        CategoryTile(id: "playback", title: "Playback", icon: "play.circle.fill", color: Color(red: 0.92, green: 0.25, blue: 0.42)),
        CategoryTile(id: "content", title: "Content Preferences", icon: "video.fill", color: Color(red: 0.95, green: 0.52, blue: 0.18)),
        CategoryTile(id: "appearance", title: "Appearance", icon: "paintbrush.fill", color: Color(red: 0.52, green: 0.36, blue: 0.92)),
        CategoryTile(id: "performance", title: "Performance", icon: "gauge.with.dots.needle.67percent", color: Color(red: 0.92, green: 0.72, blue: 0.18)),
        CategoryTile(id: "local", title: "Local Music", icon: "music.note.house.fill", color: Color(red: 0.88, green: 0.24, blue: 0.55)),
        CategoryTile(id: "storage", title: "Storage", icon: "internaldrive.fill", color: Color(red: 0.55, green: 0.58, blue: 0.64)),
        CategoryTile(id: "backup", title: "Backup and Restore", icon: "archivebox.fill", color: Color(red: 0.14, green: 0.74, blue: 0.72)),
        CategoryTile(id: "misc", title: "Miscellaneous", icon: "ellipsis.circle.fill", color: Color(red: 0.55, green: 0.58, blue: 0.64)),
        CategoryTile(id: "language", title: "Language", icon: "globe", color: Color(red: 0.24, green: 0.54, blue: 0.96)),
    ]

    private var filteredCategories: [CategoryTile] {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if q.isEmpty { return categories }
        return categories.filter { $0.title.lowercased().contains(q) }
    }

    var body: some View {
        ZStack {
            ThemeBackdropView(theme: library.theme)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    HStack {
                        Button { dismiss() } label: {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.white)
                                .frame(width: 38, height: 38)
                                .liquidGlass(enabled: library.liquidGlass, cornerRadius: 19, tint: library.theme.color)
                        }
                        Spacer()
                    }
                    .padding(.top, 8)

                    Text("Settings")
                        .font(AType.displayLarge)
                        .tracking(-0.5)
                        .foregroundColor(.white)

                    HStack(spacing: 4) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundColor(VenomPalette.onSurfaceVariant)
                            .frame(width: 32, height: 32)
                        TextField("Search settings", text: $searchQuery)
                            .font(AType.bodyLarge)
                            .foregroundColor(.white)
                    }
                    .padding(.leading, 8)
                    .padding(.trailing, 12)
                    .frame(height: 46)
                    .background(VenomPalette.surfaceVariant)
                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))

                    VStack(spacing: 0) {
                        Button { showAccount = true } label: {
                            HStack(spacing: 14) {
                                Circle()
                                    .fill(Color.white.opacity(0.14))
                                    .frame(width: 48, height: 48)
                                    .overlay(Image(systemName: "person").font(.system(size: 20)).foregroundColor(.white.opacity(0.85)))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(library.session?.displayName ?? "Not signed in")
                                        .font(AType.titleMedium)
                                        .foregroundColor(.white)
                                    Text(library.session != nil ? "@\(library.session!.username) • Synced" : "Tap to sign in to Venom")
                                        .font(AType.bodyMedium)
                                        .foregroundColor(VenomPalette.onSurfaceVariant)
                                    Text("ACCOUNT & INTEGRATIONS")
                                        .font(AType.mono)
                                        .tracking(1.5)
                                        .foregroundColor(VenomPalette.onSurfaceVariant)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundColor(VenomPalette.onSurfaceVariant)
                            }
                            .padding(14)
                        }

                        Divider().background(Color.white.opacity(0.08)).padding(.leading, 62)

                        Button { showParty = true } label: {
                            HStack(spacing: 14) {
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .fill(Color(red: 0.16, green: 0.76, blue: 0.36))
                                    .frame(width: 36, height: 36)
                                    .overlay(Image(systemName: "person.2.fill").font(.system(size: 17)).foregroundColor(.white))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Listen together")
                                        .font(AType.titleMedium)
                                        .foregroundColor(.white)
                                    Text(party.partyCode != nil ? "Room \(party.partyCode!) active" : "Share a code and play the same music, in time")
                                        .font(AType.bodyMedium)
                                        .foregroundColor(VenomPalette.onSurfaceVariant)
                                        .lineLimit(1)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundColor(VenomPalette.onSurfaceVariant)
                            }
                            .padding(14)
                        }
                    }
                    .background(VenomPalette.surfaceVariant)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Color.white.opacity(0.08), lineWidth: 0.5))

                    VStack(alignment: .leading, spacing: 8) {
                        Text("AUDIO QUALITY")
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .tracking(1.6)
                            .foregroundColor(VenomPalette.onSurfaceVariant)
                            .padding(.leading, 4)

                        VStack(spacing: 0) {
                            Button { showEQ = true } label: {
                                HStack(spacing: 14) {
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .fill(Color(red: 0.62, green: 0.31, blue: 0.87))
                                        .frame(width: 32, height: 32)
                                        .overlay(Image(systemName: "puzzlepiece.extension.fill").font(.system(size: 15)).foregroundColor(.white))
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Sources & Equalizer").font(AType.titleMedium).foregroundColor(.white)
                                        Text("Venom stream • \(library.eqPreset.rawValue) EQ").font(.system(size: 12.5)).foregroundColor(VenomPalette.onSurfaceVariant)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right").font(.system(size: 13)).foregroundColor(VenomPalette.onSurfaceVariant)
                                }
                                .padding(14)
                            }
                            Divider().background(Color.white.opacity(0.08))
                            HStack {
                                Text("Direct Source Stream").font(.system(size: 15.5, weight: .medium)).foregroundColor(.white)
                                Spacer()
                                Toggle("", isOn: $directStream).labelsHidden().tint(library.theme.color)
                            }
                            .padding(.horizontal, 14).padding(.vertical, 10)
                            Divider().background(Color.white.opacity(0.08))
                            HStack(spacing: 12) {
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .fill(Color(red: 0.22, green: 0.50, blue: 0.96))
                                    .frame(width: 30, height: 30)
                                    .overlay(Image(systemName: "wifi").font(.system(size: 14)).foregroundColor(.white))
                                Text("On Wi-Fi").font(.system(size: 15, weight: .medium)).foregroundColor(.white)
                                Text("CONNECTED")
                                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                    .foregroundColor(library.theme.color)
                                    .padding(.horizontal, 7).padding(.vertical, 3)
                                    .background(library.theme.color.opacity(0.18))
                                    .clipShape(Capsule())
                                Spacer()
                                Text("Lossless").font(.system(size: 14)).foregroundColor(VenomPalette.onSurfaceVariant)
                            }
                            .padding(14)
                            Divider().background(Color.white.opacity(0.08))
                            HStack(spacing: 12) {
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .fill(Color(red: 0.16, green: 0.76, blue: 0.36))
                                    .frame(width: 30, height: 30)
                                    .overlay(Image(systemName: "cellularbars").font(.system(size: 14)).foregroundColor(.white))
                                Text("On mobile data").font(.system(size: 15, weight: .medium)).foregroundColor(.white)
                                Spacer()
                                Text("Lossless").font(.system(size: 14)).foregroundColor(VenomPalette.onSurfaceVariant)
                            }
                            .padding(14)
                        }
                        .background(VenomPalette.surfaceVariant)
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Color.white.opacity(0.08), lineWidth: 0.5))
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("SETTINGS")
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .tracking(1.6)
                            .foregroundColor(VenomPalette.onSurfaceVariant)
                            .padding(.leading, 4)

                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                            ForEach(filteredCategories) { tile in
                                Button {
                                    handleCategoryTap(tile.id)
                                } label: {
                                    ZStack(alignment: .bottomTrailing) {
                                        Image(systemName: tile.icon)
                                            .font(.system(size: 62, weight: .bold))
                                            .foregroundColor(tile.color.opacity(0.14))
                                            .offset(x: 10, y: 12)

                                        VStack(alignment: .leading, spacing: 0) {
                                            Circle()
                                                .fill(tile.color.opacity(0.22))
                                                .frame(width: 34, height: 34)
                                                .overlay(Image(systemName: tile.icon).font(.system(size: 15, weight: .semibold)).foregroundColor(tile.color))
                                            Spacer()
                                            Text(tile.title)
                                                .font(.system(size: 15, weight: .semibold))
                                                .foregroundColor(.white)
                                                .lineLimit(1)
                                        }
                                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                                        .padding(14)
                                    }
                                    .frame(height: 106)
                                    .background(VenomPalette.surfaceVariant)
                                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                                    .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Color.white.opacity(0.08), lineWidth: 0.5))
                                }
                            }
                        }
                    }

                    VStack(spacing: 6) {
                        VenomMarkView(style: library.iconStyle, themeColor: library.theme.color, size: 34)
                        Text("Venom 2.1.84")
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundColor(VenomPalette.onSurfaceVariant)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 36)
            }
        }
        .sheet(isPresented: $showAccount) { AccountSheet().environmentObject(library) }
        .sheet(isPresented: $showParty) { ListenTogetherSheet().environmentObject(party).environmentObject(library) }
        .sheet(isPresented: $showReplay) { ReplaySheet().environmentObject(library).environmentObject(audio) }
        .sheet(isPresented: $showEQ) { EqualizerSheet().environmentObject(library).environmentObject(audio) }
        .sheet(isPresented: $showDownloads) { DownloadManagerSheet().environmentObject(library).environmentObject(audio) }
        .sheet(isPresented: $showAppearance) { AppearanceSheet().environmentObject(library) }
        .sheet(isPresented: $showDiscord) { DiscordSheet().environmentObject(library).environmentObject(audio) }
        .sheet(isPresented: $showSpotify) { SpotifyImportSheet().environmentObject(library) }
        .sheet(isPresented: $showBackup) { BackupSheet().environmentObject(library) }
        .sheet(isPresented: $showLocalPicker) { LocalAudioPicker { library.importLocalAudio(urls: $0) } }
    }

    private func handleCategoryTap(_ id: String) {
        switch id {
        case "downloads", "storage": showDownloads = true
        case "playback", "performance": showEQ = true
        case "appearance": showAppearance = true
        case "local": showLocalPicker = true
        case "backup": showBackup = true
        case "content": showSpotify = true
        case "misc": showDiscord = true
        case "language":
            dismiss()
            library.onboardingCompleted = false
        default: showAppearance = true
        }
    }
}

struct AppearanceSheet: View {
    @EnvironmentObject var library: LibraryStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    APageHeader(title: "Appearance", subtitle: "Themes, glass and app icon")
                    VenomPassCardView(
                        name: library.displayName.isEmpty ? (library.session?.displayName ?? "Listener") : library.displayName,
                        theme: library.theme,
                        iconStyle: library.iconStyle
                    )

                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("THEMES").font(.system(size: 11, weight: .bold, design: .monospaced)).tracking(1.2).foregroundColor(VenomPalette.onSurfaceVariant)
                            Spacer()
                            Toggle("Liquid Glass", isOn: $library.liquidGlass).labelsHidden().tint(library.theme.color)
                            Text("Glass").font(.system(size: 12, weight: .semibold)).foregroundColor(VenomPalette.onSurfaceVariant)
                        }
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(VenomTheme.allCases) { item in
                                    let active = library.theme == item
                                    Button {
                                        withAnimation(.spring(response: 0.32, dampingFraction: 0.8)) { library.theme = item }
                                    } label: {
                                        VStack(alignment: .leading, spacing: 6) {
                                            LinearGradient(colors: [item.backdropColors[0], item.color.opacity(0.45), Color.black], startPoint: .topLeading, endPoint: .bottomTrailing)
                                                .frame(width: 118, height: 64)
                                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                            Text(item.rawValue).font(.system(size: 13.5, weight: .bold)).foregroundColor(.white)
                                            Text(item.tagline).font(.system(size: 10.5)).foregroundColor(VenomPalette.onSurfaceVariant).lineLimit(1)
                                        }
                                        .frame(width: 118).padding(8)
                                        .background(active ? item.color.opacity(0.16) : VenomPalette.surfaceVariant)
                                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(active ? item.color : Color.white.opacity(0.08), lineWidth: active ? 1.5 : 0.7))
                                    }
                                }
                            }
                        }
                    }
                    .padding(16)
                    .liquidGlass(enabled: library.liquidGlass, cornerRadius: 18, tint: library.theme.color)

                    VStack(alignment: .leading, spacing: 12) {
                        Text("APP ICON").font(.system(size: 11, weight: .bold, design: .monospaced)).tracking(1.2).foregroundColor(VenomPalette.onSurfaceVariant)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(VenomIconStyle.allCases) { style in
                                    let active = library.iconStyle == style
                                    Button {
                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.78)) { library.iconStyle = style }
                                    } label: {
                                        VStack(spacing: 6) {
                                            VenomMarkView(style: style, themeColor: style.ringColor, size: 46)
                                            Text(style.rawValue).font(.system(size: 11, weight: active ? .bold : .medium)).foregroundColor(active ? library.theme.color : .white.opacity(0.75)).lineLimit(1)
                                        }
                                        .frame(width: 74).padding(.vertical, 8)
                                        .background(active ? library.theme.color.opacity(0.14) : Color.clear)
                                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(active ? library.theme.color : Color.clear, lineWidth: 1.2))
                                    }
                                }
                            }
                        }
                    }
                    .padding(16)
                    .liquidGlass(enabled: library.liquidGlass, cornerRadius: 18, tint: library.theme.color)
                }
                .padding(18)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationBarHidden(true)
        }
    }
}
