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

    @State private var showLyrics = false
    @State private var showQueue = false
    @State private var showEQ = false
    @State private var showLyricsShare = false
    @State private var showPlaylistPicker = false
    @State private var isDragging = false
    @State private var dragTime: Double = 0

    private var accent: Color { library.theme.color }

    var body: some View {
        ZStack {
            backgroundLayer
            VStack(spacing: 0) {
                Capsule()
                    .fill(Color.white.opacity(0.32))
                    .frame(width: 40, height: 4.5)
                    .padding(.top, 10)
                    .onTapGesture { dismiss() }

                if showLyrics {
                    HStack(spacing: 12) {
                        ArtworkImage(url: audio.currentTrack?.coverURL, cornerRadius: 8)
                            .frame(width: 46, height: 46)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(audio.currentTrack?.title ?? "")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(.white)
                                .lineLimit(1)
                            Text(audio.currentTrack?.displayArtist ?? "")
                                .font(.system(size: 13.5))
                                .foregroundColor(.white.opacity(0.65))
                                .lineLimit(1)
                        }
                        Spacer()
                        Button { dismiss() } label: {
                            Image(systemName: "chevron.down")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(.white.opacity(0.8))
                                .frame(width: 32, height: 32)
                                .background(Color.white.opacity(0.1))
                                .clipShape(Circle())
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 14)

                    lyricsPane
                        .transition(.opacity)
                } else {
                    Spacer(minLength: 18)
                    ArtworkImage(url: audio.currentTrack?.coverURL, cornerRadius: 16)
                        .aspectRatio(1, contentMode: .fit)
                        .frame(maxWidth: 340)
                        .shadow(color: .black.opacity(0.6), radius: 30, y: 16)
                        .scaleEffect(audio.isPlaying ? 1.0 : 0.88)
                        .animation(.spring(response: 0.38, dampingFraction: 0.78), value: audio.isPlaying)
                        .padding(.horizontal, 28)
                    Spacer(minLength: 18)

                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(audio.currentTrack?.title ?? "Not Playing")
                                .font(.system(size: 21, weight: .bold))
                                .foregroundColor(.white)
                                .lineLimit(1)
                            Text(audio.currentTrack?.displayArtist ?? "Venom")
                                .font(.system(size: 16, weight: .regular))
                                .foregroundColor(.white.opacity(0.65))
                                .lineLimit(1)
                        }
                        Spacer()
                        if let track = audio.currentTrack {
                            let liked = library.isLiked(track)
                            let downloaded = library.isDownloaded(track)
                            let downloading = library.downloadingIds.contains(track.playableId ?? "")
                            HStack(spacing: 8) {
                                if !track.isLocal {
                                    Button {
                                        if downloaded { library.removeDownload(track) } else { library.downloadTrack(track) }
                                    } label: {
                                        if downloading {
                                            ProgressView().tint(.white).frame(width: 34, height: 34)
                                        } else {
                                            Image(systemName: downloaded ? "arrow.down.circle.fill" : "arrow.down.circle")
                                                .font(.system(size: 18, weight: .semibold))
                                                .foregroundColor(downloaded ? accent : .white.opacity(0.8))
                                                .frame(width: 34, height: 34)
                                                .background(Color.white.opacity(0.1))
                                                .clipShape(Circle())
                                        }
                                    }
                                }
                                Button {
                                    library.toggleLike(track)
                                } label: {
                                    Image(systemName: liked ? "star.fill" : "star")
                                        .font(.system(size: 18, weight: .semibold))
                                        .foregroundColor(liked ? accent : .white.opacity(0.8))
                                        .frame(width: 34, height: 34)
                                        .background(Color.white.opacity(0.1))
                                        .clipShape(Circle())
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 26)
                }

                progressSection
                    .padding(.horizontal, 26)
                    .padding(.top, 16)

                controlsRow
                    .padding(.horizontal, 30)
                    .padding(.top, 18)

                bottomBar
                    .padding(.horizontal, 36)
                    .padding(.top, 22)
                    .padding(.bottom, 26)
            }
        }
        .sheet(isPresented: $showQueue) {
            QueueSheet()
                .environmentObject(audio)
                .environmentObject(library)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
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

    private var backgroundLayer: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let url = audio.currentTrack?.coverURL {
                AsyncImage(url: url) { phase in
                    if let img = phase.image {
                        img.resizable().scaledToFill()
                            .blur(radius: 64)
                            .opacity(0.48)
                            .ignoresSafeArea()
                    }
                }
            }
            LinearGradient(
                colors: [Color.black.opacity(0.28), Color.black.opacity(0.78), Color.black.opacity(0.95)],
                startPoint: .top,
                endPoint: .bottom
            ).ignoresSafeArea()
        }
    }

    private var lyricsPane: some View {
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
                        LazyVStack(alignment: .leading, spacing: 20) {
                            Spacer().frame(height: 22)
                            ForEach(Array(audio.syncedLyrics.enumerated()), id: \.element.id) { idx, line in
                                let isActive = idx == activeIdx
                                Text(line.text)
                                    .font(.system(size: isActive ? 25 : 20, weight: .bold))
                                    .foregroundColor(isActive ? .white : .white.opacity(0.32))
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .animation(.easeOut(duration: 0.2), value: activeIdx)
                                    .id(idx)
                                    .onTapGesture { audio.seek(to: line.time) }
                            }
                            Spacer().frame(height: 50)
                        }
                        .padding(.horizontal, 26)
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
        .padding(.vertical, 8)
    }

    private var progressSection: some View {
        let total = max(audio.duration, 1)
        let shown = isDragging ? dragTime : audio.currentTime
        return VStack(spacing: 4) {
            Slider(
                value: Binding(
                    get: { min(shown, total) },
                    set: { val in isDragging = true; dragTime = val }
                ),
                in: 0...total,
                onEditingChanged: { editing in
                    if !editing { isDragging = false; audio.seek(to: dragTime) }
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
        HStack {
            Button { audio.shuffleEnabled.toggle() } label: {
                Image(systemName: "shuffle")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(audio.shuffleEnabled ? accent : .white.opacity(0.55))
            }
            Spacer()
            Button { audio.previousTrack() } label: {
                Image(systemName: "backward.fill")
                    .font(.system(size: 30))
                    .foregroundColor(.white)
            }
            Spacer()
            Button { audio.togglePlayPause() } label: {
                if audio.isBuffering {
                    ProgressView().tint(.white).scaleEffect(1.3).frame(width: 58, height: 58)
                } else {
                    Image(systemName: audio.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 44, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 58, height: 58)
                }
            }
            Spacer()
            Button { audio.nextTrack() } label: {
                Image(systemName: "forward.fill")
                    .font(.system(size: 30))
                    .foregroundColor(.white)
            }
            Spacer()
            Button { audio.repeatMode = audio.repeatMode.next() } label: {
                Image(systemName: audio.repeatMode == .one ? "repeat.1" : "repeat")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(audio.repeatMode == .off ? .white.opacity(0.55) : accent)
            }
        }
    }

    private var bottomBar: some View {
        HStack {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) { showLyrics.toggle() }
            } label: {
                Image(systemName: "quote.bubble.fill")
                    .font(.system(size: 20))
                    .foregroundColor(showLyrics ? .white : .white.opacity(0.55))
                    .frame(width: 38, height: 38)
                    .background(showLyrics ? Color.white.opacity(0.18) : Color.clear)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            Spacer()

            AirPlayRouteButton()
                .frame(width: 38, height: 38)

            Spacer()

            Button { showEQ = true } label: {
                Image(systemName: "slider.vertical.3")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundColor(library.eqPreset == .flat ? .white.opacity(0.65) : accent)
                    .frame(width: 38, height: 38)
            }

            Spacer()

            Button { showLyricsShare = true } label: {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundColor(.white.opacity(0.7))
                    .frame(width: 38, height: 38)
            }

            Spacer()

            Button { showPlaylistPicker = true } label: {
                Image(systemName: "text.badge.plus")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundColor(.white.opacity(0.7))
                    .frame(width: 38, height: 38)
            }

            Spacer()

            Button { showQueue = true } label: {
                Image(systemName: "list.bullet")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(.white.opacity(0.7))
                    .frame(width: 38, height: 38)
            }
        }
    }

    private func formatTime(_ sec: Double) -> String {
        guard sec.isFinite && sec >= 0 else { return "0:00" }
        let total = Int(sec)
        return String(format: "%d:%02d", total / 60, total % 60)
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

    @State private var showAccount = false
    @State private var showParty = false
    @State private var showReplay = false
    @State private var showEQ = false
    @State private var showDownloads = false
    @State private var showDiscord = false
    @State private var showSpotify = false
    @State private var showBackup = false

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    VenomPassCardView(
                        name: library.displayName.isEmpty ? (library.session?.displayName ?? "Listener") : library.displayName,
                        theme: library.theme,
                        iconStyle: library.iconStyle
                    )

                    VStack(spacing: 2) {
                        settingsRow(icon: "person.crop.circle.fill", title: library.session?.displayName ?? "Venom Account", subtitle: library.session != nil ? "@\(library.session!.username) • Synced" : "Sign in to sync likes & history") {
                            showAccount = true
                        }
                        Divider().background(VenomPalette.outline)
                        settingsRow(icon: "person.2.wave.2.fill", title: "Listen Together", subtitle: party.partyCode != nil ? "Connected: \(party.partyCode!)" : "Real-time listening rooms") {
                            showParty = true
                        }
                        Divider().background(VenomPalette.outline)
                        settingsRow(icon: "chart.bar.fill", title: "Venom Replay", subtitle: "\(library.totalMinutesListened) min • \(library.totalPlayCount) plays") {
                            showReplay = true
                        }
                        Divider().background(VenomPalette.outline)
                        settingsRow(icon: "slider.vertical.3", title: "Audio & Equalizer", subtitle: "\(library.eqPreset.rawValue) • Crossfade \(Int(library.crossfadeSeconds))s") {
                            showEQ = true
                        }
                        Divider().background(VenomPalette.outline)
                        settingsRow(icon: "arrow.down.circle.fill", title: "Offline Downloads", subtitle: String(format: "%d tracks • %.1f MB", library.downloads.count, library.downloadsSizeMB)) {
                            showDownloads = true
                        }
                        Divider().background(VenomPalette.outline)
                        settingsRow(icon: "gamecontroller.fill", title: "Discord RPC", subtitle: library.discordRpcEnabled ? "Enabled" : "Show live track on Discord") {
                            showDiscord = true
                        }
                        Divider().background(VenomPalette.outline)
                        settingsRow(icon: "square.and.arrow.down.on.square.fill", title: "Spotify Import", subtitle: "Import public Spotify playlists") {
                            showSpotify = true
                        }
                        Divider().background(VenomPalette.outline)
                        settingsRow(icon: "icloud.and.arrow.up.fill", title: "Backup & Restore", subtitle: "Export or restore via Files / iCloud") {
                            showBackup = true
                        }
                        Divider().background(VenomPalette.outline)
                        settingsRow(icon: "sparkles", title: "Welcome & Venom Pass", subtitle: "Re-open onboarding setup") {
                            dismiss()
                            library.onboardingCompleted = false
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(VenomPalette.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(VenomPalette.outline, lineWidth: 0.6))

                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("THEMES")
                                .font(.system(size: 11, weight: .bold))
                                .tracking(1.2)
                                .foregroundColor(VenomPalette.onSurfaceVariant)
                            Spacer()
                            Toggle("Liquid Glass", isOn: $library.liquidGlass)
                                .labelsHidden()
                                .tint(library.theme.color)
                            Text("Glass")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(VenomPalette.onSurfaceVariant)
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(VenomTheme.allCases) { item in
                                    let active = library.theme == item
                                    Button {
                                        withAnimation(.spring(response: 0.32, dampingFraction: 0.8)) {
                                            library.theme = item
                                        }
                                    } label: {
                                        VStack(alignment: .leading, spacing: 6) {
                                            ZStack(alignment: .topTrailing) {
                                                LinearGradient(colors: [item.backdropColors[0], item.color.opacity(0.45), Color.black], startPoint: .topLeading, endPoint: .bottomTrailing)
                                                    .frame(width: 118, height: 64)
                                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                                if active {
                                                    Image(systemName: "checkmark.circle.fill")
                                                        .font(.system(size: 16))
                                                        .foregroundColor(.white)
                                                        .padding(6)
                                                }
                                            }
                                            Text(item.rawValue)
                                                .font(.system(size: 13.5, weight: .bold))
                                                .foregroundColor(.white)
                                            Text(item.tagline)
                                                .font(.system(size: 10.5))
                                                .foregroundColor(VenomPalette.onSurfaceVariant)
                                                .lineLimit(1)
                                        }
                                        .frame(width: 118)
                                        .padding(8)
                                        .background(active ? item.color.opacity(0.16) : VenomPalette.surfaceVariant)
                                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                                .stroke(active ? item.color : Color.white.opacity(0.08), lineWidth: active ? 1.5 : 0.7)
                                        )
                                    }
                                }
                            }
                        }
                    }
                    .padding(16)
                    .liquidGlass(enabled: library.liquidGlass, cornerRadius: 18, tint: library.theme.color)

                    VStack(alignment: .leading, spacing: 12) {
                        Text("APP ICON")
                            .font(.system(size: 11, weight: .bold))
                            .tracking(1.2)
                            .foregroundColor(VenomPalette.onSurfaceVariant)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(VenomIconStyle.allCases) { style in
                                    let active = library.iconStyle == style
                                    Button {
                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.78)) {
                                            library.iconStyle = style
                                        }
                                    } label: {
                                        VStack(spacing: 6) {
                                            VenomMarkView(style: style, themeColor: style.ringColor, size: 46)
                                            Text(style.rawValue)
                                                .font(.system(size: 11, weight: active ? .bold : .medium))
                                                .foregroundColor(active ? library.theme.color : .white.opacity(0.75))
                                                .lineLimit(1)
                                        }
                                        .frame(width: 74)
                                        .padding(.vertical, 8)
                                        .background(active ? library.theme.color.opacity(0.14) : Color.clear)
                                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .stroke(active ? library.theme.color : Color.clear, lineWidth: 1.2)
                                        )
                                    }
                                }
                            }
                        }
                    }
                    .padding(16)
                    .liquidGlass(enabled: library.liquidGlass, cornerRadius: 18, tint: library.theme.color)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("STORAGE")
                            .font(.system(size: 11, weight: .bold))
                            .tracking(1.1)
                            .foregroundColor(VenomPalette.onSurfaceVariant)
                        Button { library.clearHistory() } label: {
                            HStack {
                                Text("Clear Listening & Search History")
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundColor(.red)
                                Spacer()
                                Image(systemName: "trash").foregroundColor(.red.opacity(0.85))
                            }
                            .padding(.vertical, 6)
                        }
                    }
                    .padding(16)
                    .background(VenomPalette.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(VenomPalette.outline, lineWidth: 0.6))

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Venom iOS")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.white)
                        Text("Version 2.1.62 (Build 62)")
                            .font(.system(size: 13))
                            .foregroundColor(VenomPalette.onSurfaceVariant)
                        Text("https://venom.mom/altstore/source.json")
                            .font(.system(size: 12))
                            .foregroundColor(library.theme.color)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(VenomPalette.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(VenomPalette.outline, lineWidth: 0.6))
                }
                .padding(18)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }.foregroundColor(library.theme.color)
                }
            }
            .sheet(isPresented: $showAccount) { AccountSheet().environmentObject(library) }
            .sheet(isPresented: $showParty) { ListenTogetherSheet().environmentObject(party).environmentObject(library) }
            .sheet(isPresented: $showReplay) { ReplaySheet().environmentObject(library).environmentObject(audio) }
            .sheet(isPresented: $showEQ) { EqualizerSheet().environmentObject(library).environmentObject(audio) }
            .sheet(isPresented: $showDownloads) { DownloadManagerSheet().environmentObject(library).environmentObject(audio) }
            .sheet(isPresented: $showDiscord) { DiscordSheet().environmentObject(library).environmentObject(audio) }
            .sheet(isPresented: $showSpotify) { SpotifyImportSheet().environmentObject(library) }
            .sheet(isPresented: $showBackup) { BackupSheet().environmentObject(library) }
        }
    }

    private func settingsRow(icon: String, title: String, subtitle: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 19))
                    .foregroundColor(library.theme.color)
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.system(size: 15, weight: .semibold)).foregroundColor(.white)
                    Text(subtitle).font(.system(size: 12.5)).foregroundColor(VenomPalette.onSurfaceVariant)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundColor(VenomPalette.onSurfaceVariant)
            }
            .padding(.vertical, 10)
        }
    }
}
