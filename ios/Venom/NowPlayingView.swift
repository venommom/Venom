import SwiftUI

struct NowPlayingView: View {
    @EnvironmentObject var audio: AudioEngine
    @EnvironmentObject var library: LibraryStore
    @Environment(\.dismiss) private var dismiss

    @State private var showLyrics = false
    @State private var showQueue = false
    @State private var isDragging = false
    @State private var dragTime: Double = 0

    private var accent: Color { library.theme.color }

    var body: some View {
        ZStack {
            backgroundLayer
            VStack(spacing: 0) {
                headerBar
                    .padding(.top, 12)
                    .padding(.horizontal, 20)

                if showLyrics {
                    lyricsPane
                        .transition(.opacity)
                } else {
                    artworkPane
                        .transition(.opacity)
                }

                Spacer(minLength: 8)
                trackHeader
                    .padding(.horizontal, 24)
                progressSection
                    .padding(.horizontal, 24)
                    .padding(.top, 14)
                controlsRow
                    .padding(.horizontal, 24)
                    .padding(.top, 16)
                bottomActions
                    .padding(.horizontal, 30)
                    .padding(.top, 18)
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
    }

    private var backgroundLayer: some View {
        ZStack {
            Color(red: 0.03, green: 0.03, blue: 0.05).ignoresSafeArea()
            if let url = audio.currentTrack?.coverURL {
                AsyncImage(url: url) { phase in
                    if let img = phase.image {
                        img
                            .resizable()
                            .scaledToFill()
                            .blur(radius: 56)
                            .opacity(0.42)
                            .ignoresSafeArea()
                    }
                }
            }
            LinearGradient(
                colors: [
                    Color.black.opacity(0.35),
                    Color(red: 0.04, green: 0.04, blue: 0.06).opacity(0.88),
                    Color(red: 0.03, green: 0.03, blue: 0.04)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
        }
    }

    private var headerBar: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.down")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.white.opacity(0.85))
                    .frame(width: 36, height: 36)
                    .background(Color.white.opacity(0.08))
                    .clipShape(Circle())
            }

            Spacer()

            VStack(spacing: 2) {
                Text("NOW PLAYING")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.4)
                    .foregroundColor(.white.opacity(0.55))
                Text("Venom")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white)
            }

            Spacer()

            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    showLyrics.toggle()
                }
            } label: {
                Image(systemName: showLyrics ? "music.note" : "quote.bubble.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(showLyrics ? accent : .white.opacity(0.85))
                    .frame(width: 36, height: 36)
                    .background(showLyrics ? accent.opacity(0.18) : Color.white.opacity(0.08))
                    .clipShape(Circle())
            }
        }
    }

    private var artworkPane: some View {
        VStack {
            Spacer(minLength: 14)
            ArtworkImage(url: audio.currentTrack?.coverURL, cornerRadius: 20)
                .aspectRatio(1, contentMode: .fit)
                .frame(maxWidth: 330)
                .shadow(color: .black.opacity(0.55), radius: 28, y: 14)
                .scaleEffect(audio.isPlaying ? 1.0 : 0.93)
                .animation(.spring(response: 0.35, dampingFraction: 0.78), value: audio.isPlaying)
            Spacer(minLength: 14)
        }
        .padding(.horizontal, 28)
    }

    private var lyricsPane: some View {
        Group {
            if audio.lyricsLoading {
                VStack(spacing: 12) {
                    ProgressView().tint(accent)
                    Text("Loading synced lyrics...")
                        .font(.system(size: 14))
                        .foregroundColor(.white.opacity(0.6))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if !audio.syncedLyrics.isEmpty {
                let activeIdx = audio.activeLyricIndex()
                ScrollViewReader { proxy in
                    ScrollView(showsIndicators: false) {
                        LazyVStack(alignment: .leading, spacing: 18) {
                            Spacer().frame(height: 24)
                            ForEach(Array(audio.syncedLyrics.enumerated()), id: \.element.id) { idx, line in
                                let isActive = idx == activeIdx
                                Text(line.text)
                                    .font(.system(size: isActive ? 24 : 19, weight: isActive ? .bold : .semibold))
                                    .foregroundColor(isActive ? .white : .white.opacity(0.36))
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .scaleEffect(isActive ? 1.02 : 1.0, anchor: .leading)
                                    .animation(.easeOut(duration: 0.2), value: activeIdx)
                                    .id(idx)
                                    .onTapGesture {
                                        audio.seek(to: line.time)
                                    }
                            }
                            Spacer().frame(height: 60)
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
                        .font(.system(size: 17, weight: .medium))
                        .foregroundColor(.white.opacity(0.82))
                        .lineSpacing(8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(26)
                }
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "quote.bubble")
                        .font(.system(size: 32))
                        .foregroundColor(.white.opacity(0.35))
                    Text("No lyrics available for this track")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white.opacity(0.55))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .padding(.vertical, 10)
    }

    private var trackHeader: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(audio.currentTrack?.title ?? "Not Playing")
                    .font(.system(size: 21, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                Text(audio.currentTrack?.displayArtist ?? "Venom")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.white.opacity(0.65))
                    .lineLimit(1)
            }
            Spacer()
            if let track = audio.currentTrack {
                let liked = library.isLiked(track)
                Button {
                    library.toggleLike(track)
                } label: {
                    Image(systemName: liked ? "heart.fill" : "heart")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundColor(liked ? accent : .white.opacity(0.75))
                        .frame(width: 40, height: 40)
                }
            }
        }
    }

    private var progressSection: some View {
        let total = max(audio.duration, 1)
        let shown = isDragging ? dragTime : audio.currentTime
        return VStack(spacing: 6) {
            Slider(
                value: Binding(
                    get: { min(shown, total) },
                    set: { val in
                        isDragging = true
                        dragTime = val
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
            .tint(accent)

            HStack {
                Text(formatTime(shown))
                Spacer()
                Text(formatTime(audio.duration))
            }
            .font(.system(size: 11, weight: .medium).monospacedDigit())
            .foregroundColor(.white.opacity(0.55))
        }
    }

    private var controlsRow: some View {
        HStack(spacing: 24) {
            Button {
                audio.shuffleEnabled.toggle()
            } label: {
                Image(systemName: "shuffle")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(audio.shuffleEnabled ? accent : .white.opacity(0.65))
            }

            Spacer()

            Button {
                audio.previousTrack()
            } label: {
                Image(systemName: "backward.fill")
                    .font(.system(size: 26))
                    .foregroundColor(.white)
            }

            Button {
                audio.togglePlayPause()
            } label: {
                ZStack {
                    Circle()
                        .fill(Color.white)
                        .frame(width: 68, height: 68)
                        .shadow(color: .black.opacity(0.35), radius: 12, y: 4)
                    if audio.isBuffering {
                        ProgressView().tint(.black)
                    } else {
                        Image(systemName: audio.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundColor(.black)
                            .offset(x: audio.isPlaying ? 0 : 2)
                    }
                }
            }

            Button {
                audio.nextTrack()
            } label: {
                Image(systemName: "forward.fill")
                    .font(.system(size: 26))
                    .foregroundColor(.white)
            }

            Spacer()

            Button {
                audio.repeatMode = audio.repeatMode.next()
            } label: {
                Image(systemName: audio.repeatMode == .one ? "repeat.1" : "repeat")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(audio.repeatMode == .off ? .white.opacity(0.65) : accent)
            }
        }
    }

    private var bottomActions: some View {
        HStack {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    showLyrics.toggle()
                }
            } label: {
                Label("Lyrics", systemImage: "text.quote")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(showLyrics ? accent : .white.opacity(0.75))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Color.white.opacity(0.08))
                    .clipShape(Capsule())
            }

            Spacer()

            Button {
                showQueue = true
            } label: {
                Label("Queue (\(audio.queue.count))", systemImage: "list.bullet")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white.opacity(0.75))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Color.white.opacity(0.08))
                    .clipShape(Capsule())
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
                    Button {
                        audio.playAt(index: idx)
                    } label: {
                        HStack(spacing: 12) {
                            ArtworkImage(url: track.coverURL, cornerRadius: 8)
                                .frame(width: 44, height: 44)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(track.title)
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(isCurrent ? library.theme.color : .white)
                                    .lineLimit(1)
                                Text(track.displayArtist)
                                    .font(.system(size: 12))
                                    .foregroundColor(.white.opacity(0.6))
                                    .lineLimit(1)
                            }
                            Spacer()
                            if isCurrent {
                                Image(systemName: "waveform")
                                    .foregroundColor(library.theme.color)
                            }
                        }
                    }
                    .listRowBackground(Color(red: 0.08, green: 0.08, blue: 0.11))
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color(red: 0.05, green: 0.05, blue: 0.07))
            .navigationTitle("Up Next")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundColor(library.theme.color)
                }
            }
        }
    }
}
