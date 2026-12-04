import SwiftUI

struct VenomRootView: View {
    @EnvironmentObject var audio: AudioEngine
    @EnvironmentObject var library: LibraryStore

    @State private var selectedTab: VenomTab = .home
    @State private var showNowPlaying = false
    @State private var selectedCollection: VenomTrack?

    var body: some View {
        ZStack(alignment: .bottom) {
            Color(red: 0.03, green: 0.03, blue: 0.05).ignoresSafeArea()

            Group {
                switch selectedTab {
                case .home:
                    HomeTabView(onOpenCollection: { selectedCollection = $0 })
                case .search:
                    SearchTabView(onOpenCollection: { selectedCollection = $0 })
                case .library:
                    LibraryTabView()
                case .settings:
                    SettingsTabView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            VStack(spacing: 10) {
                if audio.currentTrack != nil {
                    MiniPlayerBar {
                        showNowPlaying = true
                    }
                    .padding(.horizontal, 14)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                FloatingTabBar(selected: $selectedTab, accent: library.theme.color)
                    .padding(.horizontal, 18)
                    .padding(.bottom, 6)
            }
        }
        .fullScreenCover(isPresented: $showNowPlaying) {
            NowPlayingView()
                .environmentObject(audio)
                .environmentObject(library)
        }
        .sheet(item: $selectedCollection) { col in
            CollectionDetailSheet(collection: col)
                .environmentObject(audio)
                .environmentObject(library)
        }
    }
}

struct ArtworkImage: View {
    let url: URL?
    var cornerRadius: CGFloat = 12

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(Color(red: 0.12, green: 0.12, blue: 0.16))
            if let url {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFill()
                    default:
                        Image(systemName: "music.note")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundColor(.white.opacity(0.28))
                    }
                }
            } else {
                Image(systemName: "music.note")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundColor(.white.opacity(0.28))
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }
}

struct MiniPlayerBar: View {
    @EnvironmentObject var audio: AudioEngine
    @EnvironmentObject var library: LibraryStore
    let onTap: () -> Void

    var body: some View {
        let track = audio.currentTrack
        let progress = audio.duration > 0 ? min(max(audio.currentTime / audio.duration, 0), 1) : 0

        VStack(spacing: 0) {
            HStack(spacing: 12) {
                ArtworkImage(url: track?.coverURL, cornerRadius: 9)
                    .frame(width: 42, height: 42)

                VStack(alignment: .leading, spacing: 2) {
                    Text(track?.title ?? "")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                    Text(track?.displayArtist ?? "Venom")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white.opacity(0.62))
                        .lineLimit(1)
                }

                Spacer(minLength: 6)

                Button {
                    audio.togglePlayPause()
                } label: {
                    if audio.isBuffering {
                        ProgressView().tint(.white).frame(width: 34, height: 34)
                    } else {
                        Image(systemName: audio.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 34, height: 34)
                    }
                }

                Button {
                    audio.nextTrack()
                } label: {
                    Image(systemName: "forward.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white.opacity(0.85))
                        .frame(width: 32, height: 32)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Rectangle().fill(Color.white.opacity(0.08))
                    Rectangle()
                        .fill(library.theme.color)
                        .frame(width: geo.size.width * progress)
                }
            }
            .frame(height: 2.5)
        }
        .background(.ultraThinMaterial)
        .background(Color(red: 0.09, green: 0.09, blue: 0.13).opacity(0.82))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.55), radius: 18, y: 8)
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
    }
}

struct FloatingTabBar: View {
    @Binding var selected: VenomTab
    let accent: Color

    var body: some View {
        HStack(spacing: 4) {
            ForEach(VenomTab.allCases, id: \.rawValue) { tab in
                let isSelected = selected == tab
                Button {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                        selected = tab
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 18, weight: .semibold))
                        Text(tab.title)
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .foregroundColor(isSelected ? accent : .white.opacity(0.55))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(isSelected ? accent.opacity(0.14) : Color.clear)
                    .clipShape(Capsule())
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial)
        .background(Color(red: 0.08, green: 0.08, blue: 0.11).opacity(0.86))
        .clipShape(Capsule())
        .overlay(
            Capsule().stroke(Color.white.opacity(0.1), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.6), radius: 22, y: 8)
    }
}

struct HomeTabView: View {
    @EnvironmentObject var audio: AudioEngine
    @EnvironmentObject var library: LibraryStore
    let onOpenCollection: (VenomTrack) -> Void

    @State private var sections: [HomeSection] = []
    @State private var loading = true
    @State private var errorMsg: String?

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour < 12 { return "Good morning" }
        if hour < 18 { return "Good afternoon" }
        return "Good evening"
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 24) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(greeting)
                            .font(.system(size: 26, weight: .bold))
                            .foregroundColor(.white)
                        Text("Venom Music")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(library.theme.color)
                    }
                    Spacer()
                    Circle()
                        .fill(library.theme.color.opacity(0.18))
                        .frame(width: 38, height: 38)
                        .overlay(
                            Image(systemName: "waveform")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(library.theme.color)
                        )
                }
                .padding(.horizontal, 18)
                .padding(.top, 10)

                if !library.history.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Jump Back In")
                            .font(.system(size: 19, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 18)

                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                            ForEach(Array(library.history.prefix(6))) { item in
                                Button {
                                    audio.play(track: item, inQueue: library.history)
                                } label: {
                                    HStack(spacing: 10) {
                                        ArtworkImage(url: item.coverURL, cornerRadius: 8)
                                            .frame(width: 48, height: 48)
                                        Text(item.title)
                                            .font(.system(size: 12.5, weight: .semibold))
                                            .foregroundColor(.white)
                                            .lineLimit(2)
                                            .multilineTextAlignment(.leading)
                                        Spacer(minLength: 4)
                                    }
                                    .padding(6)
                                    .background(Color(red: 0.10, green: 0.10, blue: 0.14))
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                }
                            }
                        }
                        .padding(.horizontal, 18)
                    }
                }

                if loading && sections.isEmpty {
                    VStack(spacing: 14) {
                        ProgressView().tint(library.theme.color).scaleEffect(1.1)
                        Text("Loading charts & recommendations...")
                            .font(.system(size: 13))
                            .foregroundColor(.white.opacity(0.55))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 60)
                } else if let err = errorMsg, sections.isEmpty {
                    VStack(spacing: 12) {
                        Text(err)
                            .font(.system(size: 14))
                            .foregroundColor(.white.opacity(0.7))
                        Button("Retry") {
                            Task { await loadHome() }
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 9)
                        .background(library.theme.color)
                        .foregroundColor(.white)
                        .clipShape(Capsule())
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 60)
                } else {
                    ForEach(sections) { section in
                        VStack(alignment: .leading, spacing: 12) {
                            Text(section.title)
                                .font(.system(size: 19, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 18)

                            ScrollView(.horizontal, showsIndicators: false) {
                                LazyHStack(spacing: 14) {
                                    ForEach(section.items) { item in
                                        Button {
                                            if item.isSong {
                                                audio.play(track: item, inQueue: section.items.filter { $0.isSong })
                                            } else {
                                                onOpenCollection(item)
                                            }
                                        } label: {
                                            VStack(alignment: .leading, spacing: 7) {
                                                ArtworkImage(url: item.coverURL, cornerRadius: 14)
                                                    .frame(width: 146, height: 146)
                                                Text(item.title)
                                                    .font(.system(size: 13.5, weight: .semibold))
                                                    .foregroundColor(.white)
                                                    .lineLimit(1)
                                                Text(item.displayArtist)
                                                    .font(.system(size: 12))
                                                    .foregroundColor(.white.opacity(0.58))
                                                    .lineLimit(1)
                                            }
                                            .frame(width: 146)
                                        }
                                    }
                                }
                                .padding(.horizontal, 18)
                            }
                        }
                    }
                }
            }
            .padding(.bottom, audio.currentTrack == nil ? 96 : 168)
        }
        .refreshable {
            await loadHome()
        }
        .task {
            if sections.isEmpty {
                await loadHome()
            }
        }
    }

    private func loadHome() async {
        loading = true
        errorMsg = nil
        do {
            let fetched = try await VenomAPI.shared.fetchHome()
            sections = fetched
        } catch {
            errorMsg = "Could not load Venom catalog."
        }
        loading = false
    }
}

struct SearchTabView: View {
    @EnvironmentObject var audio: AudioEngine
    @EnvironmentObject var library: LibraryStore
    let onOpenCollection: (VenomTrack) -> Void

    @State private var query = ""
    @State private var filter = "songs"
    @State private var results: [VenomTrack] = []
    @State private var searching = false
    @State private var searchTask: Task<Void, Never>?

    private let filters = [("songs", "Songs"), ("albums", "Albums"), ("playlists", "Playlists")]

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                Text("Search")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundColor(.white)
                Spacer()
            }
            .padding(.horizontal, 18)
            .padding(.top, 10)

            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.white.opacity(0.5))
                TextField("Artists, songs, albums...", text: $query)
                    .foregroundColor(.white)
                    .submitLabel(.search)
                    .onSubmit {
                        library.recordSearch(query)
                        runSearch(immediate: true)
                    }
                if !query.isEmpty {
                    Button {
                        query = ""
                        results = []
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.white.opacity(0.45))
                    }
                }
            }
            .padding(.horizontal, 14)
            .frame(height: 46)
            .background(Color(red: 0.11, green: 0.11, blue: 0.15))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
            )
            .padding(.horizontal, 18)
            .onChange(of: query) { _ in runSearch(immediate: false) }

            HStack(spacing: 8) {
                ForEach(filters, id: \.0) { key, label in
                    let active = filter == key
                    Button {
                        filter = key
                        runSearch(immediate: true)
                    } label: {
                        Text(label)
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundColor(active ? .white : .white.opacity(0.65))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(active ? library.theme.color : Color(red: 0.11, green: 0.11, blue: 0.15))
                            .clipShape(Capsule())
                    }
                }
                Spacer()
            }
            .padding(.horizontal, 18)

            if searching {
                Spacer()
                ProgressView().tint(library.theme.color)
                Spacer()
            } else if query.trimmingCharacters(in: .whitespaces).isEmpty {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 12) {
                        if !library.searchHistory.isEmpty {
                            Text("Recent Searches")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(.white.opacity(0.85))
                                .padding(.horizontal, 18)
                            ForEach(library.searchHistory, id: \.self) { term in
                                Button {
                                    query = term
                                    runSearch(immediate: true)
                                } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: "clock.arrow.circlepath")
                                            .foregroundColor(.white.opacity(0.45))
                                        Text(term)
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundColor(.white)
                                        Spacer()
                                    }
                                    .padding(.horizontal, 18)
                                    .padding(.vertical, 8)
                                }
                            }
                        } else {
                            VStack(spacing: 10) {
                                Image(systemName: "music.quarternote.3")
                                    .font(.system(size: 36))
                                    .foregroundColor(.white.opacity(0.25))
                                Text("Search millions of tracks on Venom")
                                    .font(.system(size: 14))
                                    .foregroundColor(.white.opacity(0.5))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.top, 70)
                        }
                    }
                    .padding(.bottom, audio.currentTrack == nil ? 96 : 168)
                }
            } else {
                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 6) {
                        ForEach(results) { item in
                            TrackRow(item: item, accent: library.theme.color, isLiked: library.isLiked(item)) {
                                library.recordSearch(query)
                                if item.isSong {
                                    audio.play(track: item, inQueue: results.filter { $0.isSong })
                                } else {
                                    onOpenCollection(item)
                                }
                            } onLike: {
                                library.toggleLike(item)
                            }
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.bottom, audio.currentTrack == nil ? 96 : 168)
                }
            }
        }
    }

    private func runSearch(immediate: Bool) {
        searchTask?.cancel()
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard term.count >= 2 else {
            results = []
            searching = false
            return
        }
        searchTask = Task {
            if !immediate {
                try? await Task.sleep(nanoseconds: 350_000_000)
            }
            if Task.isCancelled { return }
            searching = true
            let items = (try? await VenomAPI.shared.search(query: term, type: filter)) ?? []
            if Task.isCancelled { return }
            results = items
            searching = false
        }
    }
}

struct LibraryTabView: View {
    @EnvironmentObject var audio: AudioEngine
    @EnvironmentObject var library: LibraryStore
    @State private var segment = 0

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                Text("Library")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundColor(.white)
                Spacer()
                let list = segment == 0 ? library.liked : library.history
                if let first = list.first {
                    Button {
                        audio.play(track: first, inQueue: list)
                    } label: {
                        Label("Play", systemImage: "play.fill")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(library.theme.color)
                            .clipShape(Capsule())
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 10)

            HStack(spacing: 8) {
                Button { segment = 0 } label: {
                    Text("Liked Songs (\(library.liked.count))")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(segment == 0 ? .white : .white.opacity(0.6))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(segment == 0 ? library.theme.color : Color(red: 0.11, green: 0.11, blue: 0.15))
                        .clipShape(Capsule())
                }
                Button { segment = 1 } label: {
                    Text("Recent (\(library.history.count))")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(segment == 1 ? .white : .white.opacity(0.6))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(segment == 1 ? library.theme.color : Color(red: 0.11, green: 0.11, blue: 0.15))
                        .clipShape(Capsule())
                }
                Spacer()
            }
            .padding(.horizontal, 18)

            let items = segment == 0 ? library.liked : library.history
            if items.isEmpty {
                Spacer()
                VStack(spacing: 10) {
                    Image(systemName: segment == 0 ? "heart" : "clock")
                        .font(.system(size: 34))
                        .foregroundColor(.white.opacity(0.28))
                    Text(segment == 0 ? "No liked songs yet" : "No listening history yet")
                        .font(.system(size: 14))
                        .foregroundColor(.white.opacity(0.55))
                }
                Spacer()
            } else {
                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 6) {
                        ForEach(items) { item in
                            TrackRow(item: item, accent: library.theme.color, isLiked: library.isLiked(item)) {
                                audio.play(track: item, inQueue: items)
                            } onLike: {
                                library.toggleLike(item)
                            }
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.bottom, audio.currentTrack == nil ? 96 : 168)
                }
            }
        }
    }
}

struct SettingsTabView: View {
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var audio: AudioEngine

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                Text("Settings")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 18)
                    .padding(.top, 10)

                VStack(alignment: .leading, spacing: 12) {
                    Text("Accent Theme")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white.opacity(0.75))

                    ForEach(VenomTheme.allCases) { item in
                        Button {
                            library.theme = item
                        } label: {
                            HStack(spacing: 12) {
                                Circle()
                                    .fill(item.color)
                                    .frame(width: 22, height: 22)
                                Text(item.rawValue)
                                    .font(.system(size: 14.5, weight: .medium))
                                    .foregroundColor(.white)
                                Spacer()
                                if library.theme == item {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(item.color)
                                }
                            }
                            .padding(.vertical, 8)
                        }
                    }
                }
                .padding(16)
                .background(Color(red: 0.09, green: 0.09, blue: 0.13))
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .padding(.horizontal, 18)

                VStack(alignment: .leading, spacing: 12) {
                    Text("Storage & History")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white.opacity(0.75))
                    Button {
                        library.clearHistory()
                    } label: {
                        HStack {
                            Text("Clear Listening & Search History")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(.red.opacity(0.9))
                            Spacer()
                            Image(systemName: "trash")
                                .foregroundColor(.red.opacity(0.8))
                        }
                        .padding(.vertical, 6)
                    }
                }
                .padding(16)
                .background(Color(red: 0.09, green: 0.09, blue: 0.13))
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .padding(.horizontal, 18)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Venom iOS")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.white)
                    Text("Version 2.1.57 (Build 57) • Native SwiftUI")
                        .font(.system(size: 12.5))
                        .foregroundColor(.white.opacity(0.55))
                    Text("AltStore Source: https://venom.mom/altstore/source.json")
                        .font(.system(size: 12))
                        .foregroundColor(library.theme.color)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(Color(red: 0.09, green: 0.09, blue: 0.13))
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .padding(.horizontal, 18)
            }
            .padding(.bottom, audio.currentTrack == nil ? 96 : 168)
        }
    }
}

struct TrackRow: View {
    let item: VenomTrack
    let accent: Color
    let isLiked: Bool
    let onTap: () -> Void
    let onLike: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            ArtworkImage(url: item.coverURL, cornerRadius: 9)
                .frame(width: 50, height: 50)

            VStack(alignment: .leading, spacing: 3) {
                Text(item.title)
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                HStack(spacing: 6) {
                    Text(item.displayArtist)
                        .lineLimit(1)
                    if let d = item.duration, !d.isEmpty {
                        Text("• \(d)")
                    }
                }
                .font(.system(size: 12))
                .foregroundColor(.white.opacity(0.58))
            }

            Spacer(minLength: 8)

            if item.isSong {
                Button(action: onLike) {
                    Image(systemName: isLiked ? "heart.fill" : "heart")
                        .font(.system(size: 16))
                        .foregroundColor(isLiked ? accent : .white.opacity(0.45))
                        .frame(width: 34, height: 34)
                }
            } else {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white.opacity(0.4))
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(Color(red: 0.08, green: 0.08, blue: 0.11).opacity(0.65))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
    }
}

struct CollectionDetailSheet: View {
    @EnvironmentObject var audio: AudioEngine
    @EnvironmentObject var library: LibraryStore
    @Environment(\.dismiss) private var dismiss

    let collection: VenomTrack
    @State private var tracks: [VenomTrack] = []
    @State private var loading = true

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    ArtworkImage(url: collection.coverURL, cornerRadius: 18)
                        .frame(width: 190, height: 190)
                        .shadow(color: .black.opacity(0.5), radius: 20, y: 8)
                        .padding(.top, 12)

                    VStack(spacing: 4) {
                        Text(collection.title)
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)
                        Text(collection.displayArtist)
                            .font(.system(size: 14))
                            .foregroundColor(.white.opacity(0.6))
                    }
                    .padding(.horizontal, 20)

                    if let first = tracks.first {
                        Button {
                            audio.play(track: first, inQueue: tracks)
                            dismiss()
                        } label: {
                            Label("Play All", systemImage: "play.fill")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 28)
                                .padding(.vertical, 11)
                                .background(library.theme.color)
                                .clipShape(Capsule())
                        }
                    }

                    if loading {
                        ProgressView().tint(library.theme.color).padding(.top, 24)
                    } else {
                        LazyVStack(spacing: 6) {
                            ForEach(tracks) { item in
                                TrackRow(item: item, accent: library.theme.color, isLiked: library.isLiked(item)) {
                                    audio.play(track: item, inQueue: tracks)
                                } onLike: {
                                    library.toggleLike(item)
                                }
                            }
                        }
                        .padding(.horizontal, 14)
                    }
                }
                .padding(.bottom, 32)
            }
            .background(Color(red: 0.04, green: 0.04, blue: 0.06).ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                        .foregroundColor(library.theme.color)
                }
            }
        }
        .task {
            tracks = (try? await VenomAPI.shared.fetchCollection(track: collection)) ?? []
            loading = false
        }
    }
}
