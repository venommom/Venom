import SwiftUI
import UIKit

struct VenomRootView: View {
    @EnvironmentObject var audio: AudioEngine
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var party: PartyEngine

    @State private var selectedTab: VenomTab = .home
    @State private var showNowPlaying = false
    @State private var showSettings = false
    @State private var showParty = false
    @State private var showReplay = false
    @State private var showPerformance = false
    @State private var performanceMode = 2
    @State private var selectedCollection: VenomTrack?

    var body: some View {
        Group {
            if !library.onboardingCompleted {
                OnboardingView()
                    .environmentObject(library)
            } else {
                mainShell
            }
        }
    }

    private var mainShell: some View {
        ZStack(alignment: .bottom) {
            ThemeBackdropView(theme: library.theme, showHeroMotif: selectedTab == .home)

            Group {
                switch selectedTab {
                case .home:
                    HomeTabView(
                        onOpenCollection: { selectedCollection = $0 },
                        onOpenSettings: { showSettings = true },
                        onOpenReplay: { showPerformance = true }
                    )
                case .explore:
                    ExploreTabView(
                        onOpenCollection: { selectedCollection = $0 },
                        onOpenSettings: { showSettings = true },
                        onOpenReplay: { showPerformance = true }
                    )
                case .radio:
                    RadioTabView(
                        onOpenSettings: { showSettings = true },
                        onOpenReplay: { showPerformance = true }
                    )
                case .library:
                    LibraryTabView(
                        onOpenSettings: { showSettings = true },
                        onOpenPerformance: { showPerformance = true }
                    )
                case .search:
                    SearchTabView(
                        onOpenCollection: { selectedCollection = $0 },
                        onOpenSettings: { showSettings = true },
                        onOpenReplay: { showPerformance = true }
                    )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            VStack(spacing: 8) {
                if audio.currentTrack != nil {
                    MiniPlayerBar { showNowPlaying = true }
                        .padding(.horizontal, 19)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                FloatingBottomBar(selected: $selectedTab, accent: library.theme.color, glass: library.liquidGlass)
                    .padding(.horizontal, 19)
                    .padding(.bottom, 6)
            }

            if showPerformance {
                PerformanceModeOverlay(
                    isPresented: $showPerformance,
                    selectedMode: $performanceMode,
                    onOpenPerformanceSettings: { showSettings = true }
                )
                .transition(.opacity)
                .zIndex(20)
            }
        }
        .fullScreenCover(isPresented: $showNowPlaying) {
            NowPlayingView()
                .environmentObject(audio)
                .environmentObject(library)
        }
        .fullScreenCover(isPresented: $showSettings) {
            SettingsSheet()
                .environmentObject(library)
                .environmentObject(audio)
                .environmentObject(party)
        }
        .sheet(isPresented: $showParty) {
            ListenTogetherSheet()
                .environmentObject(party)
                .environmentObject(library)
        }
        .sheet(isPresented: $showReplay) {
            ReplaySheet()
                .environmentObject(library)
                .environmentObject(audio)
        }
        .sheet(item: $selectedCollection) { col in
            CollectionDetailSheet(collection: col)
                .environmentObject(audio)
                .environmentObject(library)
        }
    }
}

struct FloatingBottomBar: View {
    @Binding var selected: VenomTab
    let accent: Color
    let glass: Bool
    @Namespace private var pillNS

    var body: some View {
        HStack(spacing: 4) {
            ForEach(VenomTab.allCases, id: \.rawValue) { tab in
                let isSelected = selected == tab
                Button {
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.76)) {
                        selected = tab
                    }
                } label: {
                    VStack(spacing: 2) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 19, weight: .semibold))
                        Text(tab.title)
                            .font(.system(size: 10, weight: isSelected ? .semibold : .medium))
                            .lineLimit(1)
                    }
                    .foregroundColor(isSelected ? accent : .white.opacity(0.65))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 7)
                    .background {
                        if isSelected {
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [Color.white.opacity(glass ? 0.18 : 0.11), accent.opacity(0.14)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .overlay(Capsule().stroke(Color.white.opacity(glass ? 0.24 : 0.08), lineWidth: 0.6))
                                .matchedGeometryEffect(id: "venomTabPill", in: pillNS)
                        }
                    }
                }
            }
        }
        .padding(4)
        .liquidGlass(enabled: glass, cornerRadius: 32, tint: accent)
        .shadow(color: .black.opacity(0.65), radius: 24, y: 10)
    }
}

struct ScreenHeader: View {
    let title: String
    var onSettings: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .center) {
            Text(title)
                .font(.system(size: 32, weight: .bold))
                .tracking(-0.4)
                .foregroundColor(.white)
            Spacer()
            if let onSettings {
                Button(action: onSettings) {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white.opacity(0.85))
                        .frame(width: 36, height: 36)
                        .background(VenomPalette.surfaceVariant)
                        .clipShape(Circle())
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 8)
    }
}

struct HomeTabView: View {
    @EnvironmentObject var audio: AudioEngine
    @EnvironmentObject var library: LibraryStore
    let onOpenCollection: (VenomTrack) -> Void
    let onOpenSettings: () -> Void
    let onOpenReplay: () -> Void

    @State private var sections: [HomeSection] = []
    @State private var loading = true
    @State private var errorMsg: String?

    private let greetingsMorning = ["Good morning", "Rise and shine", "Coffee first", "Up and at ’em", "Fresh start"]
    private let greetingsAfternoon = ["Good afternoon", "Post-lunch vibes", "Halfway there", "Still going strong", "Hey there"]
    private let greetingsEvening = ["Good evening", "Golden hour", "Kick back", "Wind-down time", "Lights low"]
    private let greetingsNight = ["Up late", "Night owl hours", "Still awake", "Burning the midnight oil", "Sleep can wait"]
    private let homeQuotes = [
        "Skip responsibly.",
        "Today’s forecast: 100% chance of bangers.",
        "Headphones on. World off.",
        "No skips were harmed in the making of this playlist.",
        "Some days you need one song. Some days, forty.",
        "Your taste is excellent. We checked.",
        "Volume up, worries down.",
        "It’s not a phase. It’s a playlist.",
        "Dance like the shuffle button is watching.",
        "Hydrate. Then press play.",
        "Life’s too short for bad playlists.",
        "One more song. Okay, one more.",
        "Music: cheaper than therapy, and it has a beat.",
        "Somewhere, a song is waiting to become your favourite.",
        "Breathe in. Press play. Breathe out.",
        "The aux cord believes in you.",
        "Plants grow better with music. So do people.",
        "Your neighbours called. They want the name of this song.",
        "Every great day has a soundtrack.",
        "Sing like nobody’s listening. Somebody probably is.",
    ]

    private var greetingSeed: Int {
        Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1
    }

    private var greetingTitle: String {
        let hour = Calendar.current.component(.hour, from: Date())
        let pool: [String]
        switch hour {
        case 5...11: pool = greetingsMorning
        case 12...16: pool = greetingsAfternoon
        case 17...21: pool = greetingsEvening
        default: pool = greetingsNight
        }
        let greeting = pool[abs(greetingSeed) % pool.count]
        let chosen = library.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        let raw = chosen.isEmpty ? (library.session?.displayName ?? "") : chosen
        let first = raw.split(separator: " ").first.map(String.init) ?? ""
        return first.isEmpty ? greeting : "\(greeting), \(first)"
    }

    private var homeQuote: String {
        homeQuotes[abs(greetingSeed * 7 + 3) % homeQuotes.count]
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 10) {
                        VenomMarkView(style: library.iconStyle, themeColor: library.theme.color, size: 44)

                        Button(action: onOpenReplay) {
                            HStack(spacing: 4) {
                                Text("REPLAY26")
                                    .font(.system(size: 10.5, weight: .heavy))
                                    .tracking(0.8)
                                Image(systemName: "play.fill")
                                    .font(.system(size: 8))
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(Color(red: 0xE5 / 255.0, green: 0x1B / 255.0, blue: 0x35 / 255.0))
                            .clipShape(Capsule())
                        }

                        Spacer()

                        HStack(spacing: 4) {
                            Button(action: onOpenReplay) {
                                Image(systemName: "gauge.with.dots.needle.67percent")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.white.opacity(0.88))
                                    .frame(width: 34, height: 34)
                                    .background(Color.white.opacity(0.08))
                                    .clipShape(Circle())
                            }
                            Button(action: onOpenSettings) {
                                Image(systemName: "person.fill")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.white.opacity(0.88))
                                    .frame(width: 34, height: 34)
                            }
                        }
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .liquidGlass(enabled: library.liquidGlass, cornerRadius: 22, tint: library.theme.color)
                    }

                    VStack(alignment: .leading, spacing: 5) {
                        Text(greetingTitle)
                            .font(.system(size: 31, weight: .bold))
                            .tracking(-0.5)
                            .foregroundColor(.white)
                            .shadow(color: library.theme.color.opacity(0.35), radius: 14, y: 2)
                        Text(homeQuote)
                            .font(.system(size: 14, weight: .regular))
                            .foregroundColor(.white.opacity(0.68))
                    }
                    .padding(.top, 6)
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 128)

                if library.session == nil {
                    signInBanner
                }

                if !topPickItems.isEmpty {
                    topPicksCarousel
                }

                if !library.history.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Recently Played")
                            .font(.system(size: 20, weight: .bold))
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
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundColor(.white)
                                            .lineLimit(2)
                                            .multilineTextAlignment(.leading)
                                        Spacer(minLength: 4)
                                    }
                                    .padding(6)
                                    .background(VenomPalette.surfaceVariant)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                }
                            }
                        }
                        .padding(.horizontal, 18)
                    }
                }

                if loading && sections.isEmpty {
                    VStack(spacing: 12) {
                        ProgressView().tint(library.theme.color).scaleEffect(1.1)
                        Text("Loading Venom...")
                            .font(.system(size: 13))
                            .foregroundColor(VenomPalette.onSurfaceVariant)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 64)
                } else if let err = errorMsg, sections.isEmpty {
                    VStack(spacing: 12) {
                        Text(err).font(.system(size: 14)).foregroundColor(VenomPalette.onSurfaceVariant)
                        Button("Retry") { Task { await loadHome() } }
                            .padding(.horizontal, 22)
                            .padding(.vertical, 9)
                            .background(library.theme.color)
                            .foregroundColor(.white)
                            .clipShape(Capsule())
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 60)
                } else {
                    ForEach(sections) { section in
                        homeShelfView(section)
                    }
                }
            }
            .padding(.bottom, audio.currentTrack == nil ? 96 : 168)
        }
        .refreshable { await loadHome() }
        .task { if sections.isEmpty { await loadHome() } }
    }

    private var signInBanner: some View {
        Button(action: onOpenSettings) {
            VStack(alignment: .leading, spacing: 0) {
                Text("VENOM × YOUTUBE MUSIC")
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .tracking(1.4)
                    .foregroundColor(.white.opacity(0.55))
                Text("Sign in to YouTube Music")
                    .font(.system(size: 21, weight: .heavy))
                    .foregroundColor(.white)
                    .padding(.top, 6)
                HStack(spacing: 8) {
                    GoogleGMark(size: 18)
                    Text("Sign in with Google")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.black)
                }
                .padding(.leading, 16)
                .padding(.trailing, 20)
                .padding(.vertical, 10)
                .background(Color.white)
                .clipShape(Capsule())
                .padding(.top, 16)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.vertical, 18)
            .background(
                ZStack {
                    LinearGradient(
                        colors: [Color(red: 0.10, green: 0.09, blue: 0.11), Color(red: 0.05, green: 0.05, blue: 0.06)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    RadialGradient(
                        colors: [library.theme.color.opacity(0.55), library.theme.color.opacity(0.10), .clear],
                        center: UnitPoint(x: 0.95, y: 0),
                        startRadius: 10,
                        endRadius: 320
                    )
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(Color.white.opacity(0.10), lineWidth: 0.7)
            )
        }
        .buttonStyle(PressScaleButtonStyle())
        .padding(.horizontal, 18)
    }

    private var topPickItems: [VenomTrack] {
        var out: [VenomTrack] = []
        var seen = Set<String>()
        for section in sections.prefix(5) {
            for item in section.items where item.isSong {
                if seen.insert(item.id).inserted { out.append(item) }
            }
        }
        return Array(out.prefix(10))
    }

    private var topPicksCarousel: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Top Picks for You")
                        .font(.system(size: 21, weight: .bold))
                        .tracking(-0.2)
                        .foregroundColor(.white)
                    Text("FROM YOUR VENOM CHARTS")
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .tracking(1.2)
                        .foregroundColor(VenomPalette.onSurfaceVariant)
                }
                Spacer()
                Text(String(format: "%02d", topPickItems.count))
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundColor(VenomPalette.onSurfaceVariant)
            }
            .padding(.horizontal, 18)

            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 14) {
                    ForEach(topPickItems) { item in
                        Button {
                            audio.play(track: item, inQueue: topPickItems)
                        } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                ArtworkImage(url: item.coverURL, cornerRadius: 16)
                                    .frame(width: 158, height: 158)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .stroke(Color.white.opacity(0.08), lineWidth: 0.6)
                                    )
                                Text(item.title)
                                    .font(.system(size: 14.5, weight: .semibold))
                                    .foregroundColor(.white)
                                    .lineLimit(1)
                                Text(item.displayArtist)
                                    .font(.system(size: 12.5))
                                    .foregroundColor(VenomPalette.onSurfaceVariant)
                                    .lineLimit(1)
                            }
                            .frame(width: 158, alignment: .leading)
                        }
                        .buttonStyle(PressScaleButtonStyle())
                    }
                }
                .padding(.horizontal, 18)
            }
        }
    }

    private func homeShelfView(_ section: HomeSection) -> some View {
        let isVideo = section.title.localizedCaseInsensitiveContains("video")
        let inferredSubtitle: String? = {
            if let s = section.subtitle, !s.isEmpty { return s }
            if section.title.localizedCaseInsensitiveContains("this year") { return "THE HITS OF 2026" }
            return nil
        }()
        return VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(section.title)
                    .font(.system(size: 21, weight: .bold))
                    .tracking(-0.2)
                    .foregroundColor(.white)
                if let sub = inferredSubtitle {
                    Text(sub.uppercased())
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .tracking(1.0)
                        .foregroundColor(VenomPalette.onSurfaceVariant)
                }
            }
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
                                ArtworkImage(url: item.coverURL, cornerRadius: 12)
                                    .frame(width: isVideo ? 248 : 152, height: isVideo ? 140 : 152)
                                Text(item.title)
                                    .font(.system(size: 14.5, weight: .semibold))
                                    .foregroundColor(.white)
                                    .lineLimit(1)
                                Text(item.displayArtist)
                                    .font(.system(size: 12.5))
                                    .foregroundColor(VenomPalette.onSurfaceVariant)
                                    .lineLimit(1)
                            }
                            .frame(width: isVideo ? 248 : 152, alignment: .leading)
                        }
                    }
                }
                .padding(.horizontal, 18)
            }
        }
    }

    private func loadHome() async {
        loading = true
        errorMsg = nil
        do {
            sections = try await VenomAPI.shared.fetchHome()
        } catch {
            errorMsg = "Could not load catalog."
        }
        loading = false
    }
}

struct CompactTopActionsPill: View {
    let accent: Color
    let glass: Bool
    let onOpenReplay: () -> Void
    let onOpenSettings: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            Button(action: onOpenReplay) {
                Image(systemName: "gauge.with.dots.needle.67percent")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white.opacity(0.88))
                    .frame(width: 34, height: 34)
                    .background(Color.white.opacity(0.08))
                    .clipShape(Circle())
            }
            Button(action: onOpenSettings) {
                Image(systemName: "person.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white.opacity(0.88))
                    .frame(width: 34, height: 34)
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 4)
        .liquidGlass(enabled: glass, cornerRadius: 22, tint: accent)
    }
}

enum MoodPalette {
    static func color(hex: String?) -> Color? {
        guard var value = hex?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty else { return nil }
        if value.hasPrefix("#") { value.removeFirst() }
        guard value.count == 6, let number = UInt32(value, radix: 16) else { return nil }
        return Color(
            red: Double((number >> 16) & 0xFF) / 255.0,
            green: Double((number >> 8) & 0xFF) / 255.0,
            blue: Double(number & 0xFF) / 255.0
        )
    }

    static func fallback(_ title: String) -> Color {
        let palette: [Color] = [
            Color(red: 0xCC / 255.0, green: 0x6A / 255.0, blue: 0x55 / 255.0),
            Color(red: 0xC0 / 255.0, green: 0x7A / 255.0, blue: 0x92 / 255.0),
            Color(red: 0x9C / 255.0, green: 0x8A / 255.0, blue: 0xC0 / 255.0),
            Color(red: 0x80 / 255.0, green: 0x90 / 255.0, blue: 0xC8 / 255.0),
            Color(red: 0xD0 / 255.0, green: 0xA0 / 255.0, blue: 0x60 / 255.0),
            Color(red: 0x6A / 255.0, green: 0x88 / 255.0, blue: 0xB0 / 255.0),
            Color(red: 0x7A / 255.0, green: 0xAE / 255.0, blue: 0xD0 / 255.0),
            Color(red: 0x86 / 255.0, green: 0xB8 / 255.0, blue: 0x90 / 255.0)
        ]
        let sum = title.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        return palette[sum % palette.count]
    }

    static func blend(_ base: Color, _ other: Color, _ amount: Double) -> Color {
        var a: (CGFloat, CGFloat, CGFloat) = (0, 0, 0)
        var b: (CGFloat, CGFloat, CGFloat) = (0, 0, 0)
        var r: CGFloat = 0, g: CGFloat = 0, bl: CGFloat = 0, al: CGFloat = 0
        UIColor(base).getRed(&r, green: &g, blue: &bl, alpha: &al)
        a = (r, g, bl)
        UIColor(other).getRed(&r, green: &g, blue: &bl, alpha: &al)
        b = (r, g, bl)
        let t = CGFloat(amount)
        return Color(
            red: Double(a.0 + (b.0 - a.0) * t),
            green: Double(a.1 + (b.1 - a.1) * t),
            blue: Double(a.2 + (b.2 - a.2) * t)
        )
    }
}

struct MoodSleeveCard: View {
    let title: String
    let thumb: URL?
    let base: Color
    var label: String? = nil
    var titleSize: CGFloat = 16
    var corner: CGFloat = 22

    var body: some View {
        GeometryReader { geo in
            let stripe = MoodPalette.blend(base, .black, 0.08)
            let shadow = MoodPalette.blend(base, .black, 0.55)
            let highlight = MoodPalette.blend(base, .white, 0.32)
            ZStack(alignment: .bottomLeading) {
                LinearGradient(colors: [stripe, shadow], startPoint: .topLeading, endPoint: .bottomTrailing)

                if let url = thumb {
                    AsyncImage(url: url) { phase in
                        if let image = phase.image {
                            image.resizable().scaledToFill()
                        } else {
                            Color.clear
                        }
                    }
                    .frame(width: geo.size.width * 0.72, height: geo.size.height)
                    .clipped()
                    .saturation(0)
                    .contrast(1.15)
                    .colorMultiply(highlight)
                    .opacity(0.55)
                    .mask(
                        LinearGradient(
                            stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.6)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
                }

                LinearGradient(
                    stops: [.init(color: .clear, location: 0.3), .init(color: .black.opacity(0.5), location: 1)],
                    startPoint: .top,
                    endPoint: .bottom
                )

                if let label {
                    Text(label)
                        .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                        .tracking(1.5)
                        .foregroundColor(.white.opacity(0.78))
                        .padding(.horizontal, 14)
                        .padding(.top, 12)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }

                Text(title)
                    .font(.system(size: titleSize, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(2)
                    .shadow(color: .black.opacity(0.35), radius: 6, y: 1)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
            }
            .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
        }
    }
}

struct ExploreTabView: View {
    @EnvironmentObject var audio: AudioEngine
    @EnvironmentObject var library: LibraryStore
    let onOpenCollection: (VenomTrack) -> Void
    let onOpenSettings: () -> Void
    let onOpenReplay: () -> Void

    private struct ExploreCard: Identifiable {
        let id: String
        let title: String
        let query: String
        let thumb: URL?
        let color: Color
    }

    private struct NumberedCard: Identifiable {
        let id: String
        let card: ExploreCard
        let label: String
    }

    private struct SectionModel: Identifiable {
        let id: String
        let title: String
        let items: [NumberedCard]
    }

    private struct FallbackMood {
        let id: String
        let title: String
        let query: String
        let c1: Color
    }

    private let fallbackMoods: [FallbackMood] = [
        FallbackMood(id: "commute", title: "Commute", query: "commute hits", c1: Color(red: 0.80, green: 0.42, blue: 0.33)),
        FallbackMood(id: "energize", title: "Energize", query: "energize workout hits", c1: Color(red: 0.75, green: 0.48, blue: 0.57)),
        FallbackMood(id: "feelgood", title: "Feel good", query: "feel good indie pop", c1: Color(red: 0.61, green: 0.54, blue: 0.75)),
        FallbackMood(id: "focus", title: "Focus", query: "deep focus instrumental", c1: Color(red: 0.50, green: 0.56, blue: 0.78)),
        FallbackMood(id: "party", title: "Party", query: "party club dance hits", c1: Color(red: 0.82, green: 0.63, blue: 0.38)),
        FallbackMood(id: "romance", title: "Romance", query: "romantic r&b ballads", c1: Color(red: 0.42, green: 0.53, blue: 0.69)),
        FallbackMood(id: "sleep", title: "Sleep", query: "ambient sleep piano", c1: Color(red: 0.48, green: 0.68, blue: 0.82)),
        FallbackMood(id: "workout", title: "Workout", query: "gym workout hip hop", c1: Color(red: 0.53, green: 0.72, blue: 0.56)),
    ]

    private let fallbackGenres: [FallbackMood] = [
        FallbackMood(id: "hiphop", title: "Hip-Hop", query: "hip hop rap hits", c1: Color(red: 0.61, green: 0.54, blue: 0.75)),
        FallbackMood(id: "pop", title: "Pop", query: "global pop hits 2026", c1: Color(red: 0.75, green: 0.48, blue: 0.57)),
        FallbackMood(id: "electronic", title: "Electronic", query: "electronic techno house", c1: Color(red: 0.48, green: 0.68, blue: 0.82)),
        FallbackMood(id: "rock", title: "Rock", query: "classic rock anthems", c1: Color(red: 0.80, green: 0.42, blue: 0.33)),
        FallbackMood(id: "jazz", title: "Jazz", query: "smooth jazz standards", c1: Color(red: 0.42, green: 0.53, blue: 0.69)),
        FallbackMood(id: "classical", title: "Classical", query: "classical piano masterpieces", c1: Color(red: 0.53, green: 0.72, blue: 0.56)),
        FallbackMood(id: "latin", title: "Latin", query: "latin reggaeton hits", c1: Color(red: 0.82, green: 0.63, blue: 0.38)),
    ]

    @State private var apiSections: [MoodSection] = []
    @State private var activeTitle: String?
    @State private var tracks: [VenomTrack] = []
    @State private var loading = false

    private var baseSections: [(title: String, items: [ExploreCard])] {
        if !apiSections.isEmpty {
            return apiSections.compactMap { section in
                let items = section.items.map { item in
                    ExploreCard(
                        id: item.id,
                        title: item.title,
                        query: item.title,
                        thumb: item.thumbnailURL,
                        color: MoodPalette.color(hex: item.stripeColor) ?? MoodPalette.fallback(item.title)
                    )
                }
                return items.isEmpty ? nil : (section.title, items)
            }
        }
        let moods = fallbackMoods.map { ExploreCard(id: $0.id, title: $0.title, query: $0.query, thumb: nil, color: $0.c1) }
        let genres = fallbackGenres.map { ExploreCard(id: $0.id, title: $0.title, query: $0.query, thumb: nil, color: $0.c1) }
        return [("Moods & moments", moods), ("Genres", genres)]
    }

    private var featured: ExploreCard? {
        baseSections.first?.items.first
    }

    private var sectionModels: [SectionModel] {
        var counter = 1
        let models: [SectionModel] = baseSections.enumerated().map { index, section in
            let rest = index == 0 ? Array(section.items.dropFirst()) : section.items
            let items = rest.map { card -> NumberedCard in
                let label = String(format: "%02d", counter)
                counter += 1
                return NumberedCard(id: card.id, card: card, label: label)
            }
            return SectionModel(id: section.title, title: section.title, items: items)
        }
        return models.filter { !$0.items.isEmpty }
    }

    private var totalCount: Int {
        baseSections.reduce(0) { $0 + $1.items.count }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("BROWSE · \(totalCount) MOODS & GENRES")
                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                            .tracking(1.6)
                            .foregroundColor(.white.opacity(0.55))
                        Text("Explore")
                            .font(.system(size: 38, weight: .regular))
                            .tracking(-0.6)
                            .foregroundColor(.white)
                    }
                    Spacer()
                    CompactTopActionsPill(
                        accent: library.theme.color,
                        glass: library.liquidGlass,
                        onOpenReplay: onOpenReplay,
                        onOpenSettings: onOpenSettings
                    )
                }
                .padding(.horizontal, 18)
                .padding(.top, 10)
                .padding(.bottom, 14)

                if let active = activeTitle {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Button { activeTitle = nil; tracks = [] } label: {
                                Label("All Moods", systemImage: "chevron.left")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(library.theme.color)
                            }
                            Spacer()
                            Text(active).font(.system(size: 17, weight: .bold)).foregroundColor(.white)
                        }
                        .padding(.horizontal, 18)

                        if loading {
                            ProgressView().tint(library.theme.color).frame(maxWidth: .infinity).padding(.vertical, 50)
                        } else {
                            LazyVStack(spacing: 6) {
                                ForEach(tracks) { item in
                                    TrackRow(item: item, accent: library.theme.color, isLiked: library.isLiked(item)) {
                                        if item.isSong { audio.play(track: item, inQueue: tracks.filter { $0.isSong }) }
                                        else { onOpenCollection(item) }
                                    } onLike: { library.toggleLike(item) }
                                }
                            }
                            .padding(.horizontal, 14)
                        }
                    }
                } else {
                    if let featured {
                        moodTile(featured, label: "FEATURED", titleSize: 30, corner: 26)
                            .aspectRatio(2.1, contentMode: .fit)
                            .padding(.horizontal, 18)
                            .padding(.bottom, 18)
                            .onTapGesture { openMood(title: featured.title, query: featured.query) }
                    }

                    ForEach(sectionModels) { section in
                        HStack(alignment: .bottom) {
                            Text(section.title)
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(.white)
                            Spacer()
                            Text(String(format: "%02d", section.items.count))
                                .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                                .tracking(1.5)
                                .foregroundColor(VenomPalette.onSurfaceVariant)
                        }
                        .padding(.horizontal, 18)
                        .padding(.top, 10)
                        .padding(.bottom, 12)

                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                            ForEach(section.items) { entry in
                                moodTile(entry.card, label: entry.label, titleSize: 16, corner: 22)
                                    .aspectRatio(1.72, contentMode: .fit)
                                    .onTapGesture { openMood(title: entry.card.title, query: entry.card.query) }
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.bottom, 12)
                    }
                }
            }
            .padding(.bottom, audio.currentTrack == nil ? 96 : 168)
        }
        .refreshable { await loadMoods() }
        .task { if apiSections.isEmpty { await loadMoods() } }
    }

    private func moodTile(_ card: ExploreCard, label: String?, titleSize: CGFloat, corner: CGFloat) -> some View {
        MoodSleeveCard(title: card.title, thumb: card.thumb, base: card.color, label: label, titleSize: titleSize, corner: corner)
    }

    private func loadMoods() async {
        loading = true
        let fetched = (try? await VenomAPI.shared.fetchMoods()) ?? []
        if !fetched.isEmpty { apiSections = fetched }
        loading = false
    }

    private func openMood(title: String, query: String) {
        activeTitle = title
        loading = true
        Task {
            tracks = (try? await VenomAPI.shared.search(query: query, type: "songs", limit: 25)) ?? []
            loading = false
        }
    }

    private var exploreSignInGate: some View {
        Button(action: onOpenSettings) {
            VStack(alignment: .leading, spacing: 0) {
                Text("VENOM × YOUTUBE MUSIC")
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .tracking(1.4)
                    .foregroundColor(.white.opacity(0.55))
                Text("Sign in to browse moods & genres")
                    .font(.system(size: 21, weight: .heavy))
                    .foregroundColor(.white)
                    .padding(.top, 6)
                HStack(spacing: 8) {
                    Image(systemName: "person.crop.circle.badge.checkmark")
                        .font(.system(size: 17, weight: .semibold))
                    Text("Sign in with Venom")
                        .font(.system(size: 15, weight: .bold))
                }
                .foregroundColor(.black)
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .background(Color.white)
                .clipShape(Capsule())
                .padding(.top, 16)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.vertical, 18)
            .background(
                ZStack {
                    LinearGradient(
                        colors: [Color(red: 0.10, green: 0.09, blue: 0.11), Color(red: 0.05, green: 0.05, blue: 0.06)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    RadialGradient(
                        colors: [library.theme.color.opacity(0.55), library.theme.color.opacity(0.10), .clear],
                        center: UnitPoint(x: 0.95, y: 0),
                        startRadius: 10,
                        endRadius: 320
                    )
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(Color.white.opacity(0.10), lineWidth: 0.7)
            )
            .padding(.horizontal, 18)
        }
        .buttonStyle(PressScaleButtonStyle())
    }
}

struct RadioTabView: View {
    @EnvironmentObject var audio: AudioEngine
    @EnvironmentObject var library: LibraryStore
    let onOpenSettings: () -> Void
    let onOpenReplay: () -> Void
    @State private var loadingId: String?
    @State private var mixSections: [MixSection] = []

    private let stations: [RadioStation] = [
        RadioStation(id: "hits", title: "Venom Hits", subtitle: "Non-stop chart toppers", query: "global top hits", icon: "flame.fill", colors: [Color(red: 0.98, green: 0.18, blue: 0.28), Color(red: 0.55, green: 0.08, blue: 0.22)]),
        RadioStation(id: "chill", title: "Late Night Chill", subtitle: "Ambient & R&B vibes", query: "late night chill r&b", icon: "moon.stars.fill", colors: [Color(red: 0.42, green: 0.20, blue: 0.85), Color(red: 0.14, green: 0.08, blue: 0.32)]),
        RadioStation(id: "rap", title: "Rap & Trap", subtitle: "Heavy 808s and bars", query: "rap trap hits", icon: "bolt.fill", colors: [Color(red: 0.90, green: 0.35, blue: 0.12), Color(red: 0.38, green: 0.12, blue: 0.06)]),
        RadioStation(id: "lofi", title: "Lo-Fi Focus", subtitle: "Study & coding beats", query: "lofi chill beats", icon: "headphones", colors: [Color(red: 0.12, green: 0.62, blue: 0.52), Color(red: 0.05, green: 0.24, blue: 0.26)]),
        RadioStation(id: "club", title: "Electronic Club", subtitle: "House, techno & dance", query: "electronic house dance", icon: "waveform.path.ecg", colors: [Color(red: 0.18, green: 0.45, blue: 0.96), Color(red: 0.08, green: 0.16, blue: 0.44)]),
        RadioStation(id: "classics", title: "Throwback Radio", subtitle: "Timeless anthems", query: "2000s 2010s throwback hits", icon: "sparkles", colors: [Color(red: 0.72, green: 0.24, blue: 0.62), Color(red: 0.28, green: 0.08, blue: 0.28)]),
    ]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("VENOM MIXES")
                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                            .tracking(1.6)
                            .foregroundColor(.white.opacity(0.55))
                        Text("Radio")
                            .font(.system(size: 34, weight: .bold))
                            .tracking(-0.5)
                            .foregroundColor(.white)
                    }
                    Spacer()
                    CompactTopActionsPill(
                        accent: library.theme.color,
                        glass: library.liquidGlass,
                        onOpenReplay: onOpenReplay,
                        onOpenSettings: onOpenSettings
                    )
                }
                .padding(.horizontal, 18)
                .padding(.top, 10)

                if library.session == nil {
                    radioSignIn
                } else {
                ForEach(mixSections) { sec in
                    VStack(alignment: .leading, spacing: 10) {
                        Text(sec.title)
                            .font(.system(size: 19, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 18)
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                            ForEach(sec.items.prefix(8)) { item in
                                Button {
                                    audio.play(track: item, inQueue: sec.items)
                                } label: {
                                    ZStack(alignment: .bottomLeading) {
                                        ArtworkImage(url: item.coverURL, cornerRadius: 22)
                                            .aspectRatio(1, contentMode: .fill)
                                        LinearGradient(colors: [.clear, .black.opacity(0.75)], startPoint: .center, endPoint: .bottom)
                                        Text(item.title)
                                            .font(.system(size: 13.5, weight: .bold))
                                            .foregroundColor(.white)
                                            .lineLimit(2)
                                            .multilineTextAlignment(.leading)
                                            .padding(10)
                                    }
                                    .aspectRatio(1, contentMode: .fit)
                                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                                }
                                .buttonStyle(PressScaleButtonStyle())
                            }
                        }
                        .padding(.horizontal, 18)
                    }
                }
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    ForEach(stations) { st in
                        Button {
                            Task { await startStation(st) }
                        } label: {
                            ZStack(alignment: .bottomLeading) {
                                LinearGradient(colors: st.colors, startPoint: .topLeading, endPoint: .bottomTrailing)
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack {
                                        Image(systemName: st.icon)
                                            .font(.system(size: 20, weight: .bold))
                                            .foregroundColor(.white)
                                        Spacer()
                                        if loadingId == st.id {
                                            ProgressView().tint(.white)
                                        } else {
                                            Image(systemName: "play.circle.fill")
                                                .font(.system(size: 24))
                                                .foregroundColor(.white.opacity(0.9))
                                        }
                                    }
                                    Spacer()
                                    Text(st.title)
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundColor(.white)
                                        .lineLimit(1)
                                    Text(st.subtitle)
                                        .font(.system(size: 12))
                                        .foregroundColor(.white.opacity(0.8))
                                        .lineLimit(1)
                                }
                                .padding(14)
                            }
                            .frame(height: 132)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                    }
                }
                .padding(.horizontal, 18)
                }
            }
            .padding(.bottom, audio.currentTrack == nil ? 96 : 168)
        }
        .task { await loadMixes() }
    }

    private var radioSignIn: some View {
        Button(action: onOpenSettings) {
            VStack(alignment: .leading, spacing: 0) {
                Text("VENOM × YOUTUBE MUSIC")
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .tracking(1.4)
                    .foregroundColor(.white.opacity(0.55))
                Text("Sign in to YouTube Music")
                    .font(.system(size: 21, weight: .heavy))
                    .foregroundColor(.white)
                    .padding(.top, 6)
                HStack(spacing: 8) {
                    GoogleGMark(size: 18)
                    Text("Sign in with Google")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.black)
                }
                .padding(.leading, 16)
                .padding(.trailing, 20)
                .padding(.vertical, 10)
                .background(Color.white)
                .clipShape(Capsule())
                .padding(.top, 16)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.vertical, 18)
            .background(
                ZStack {
                    LinearGradient(
                        colors: [Color(red: 0.10, green: 0.09, blue: 0.11), Color(red: 0.05, green: 0.05, blue: 0.06)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    RadialGradient(
                        colors: [library.theme.color.opacity(0.55), library.theme.color.opacity(0.10), .clear],
                        center: UnitPoint(x: 0.95, y: 0),
                        startRadius: 10,
                        endRadius: 320
                    )
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(Color.white.opacity(0.10), lineWidth: 0.7)
            )
            .padding(.horizontal, 18)
        }
        .buttonStyle(PressScaleButtonStyle())
    }

    private func loadMixes() async {
        guard library.session != nil, mixSections.isEmpty else { return }
        mixSections = (try? await VenomAPI.shared.fetchMixes()) ?? []
    }

    private func startStation(_ st: RadioStation) async {
        loadingId = st.id
        let items = (try? await VenomAPI.shared.search(query: st.query, type: "songs", limit: 25)) ?? []
        if let first = items.first {
            audio.play(track: first, inQueue: items)
        }
        loadingId = nil
    }
}

struct LibraryTabView: View {
    @EnvironmentObject var audio: AudioEngine
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var party: PartyEngine
    let onOpenSettings: () -> Void
    let onOpenPerformance: () -> Void

    @State private var filterText = ""
    @State private var activeSection: String?
    @State private var showPicker = false
    @State private var showNewPlaylist = false
    @State private var newPlaylistName = ""
    @State private var showRenamePass = false
    @State private var renameDraft = ""
    @State private var showAccount = false
    @State private var showParty = false
    @State private var showReplay = false
    @State private var showSpotify = false
    @State private var showAppleImport = false
    @State private var showAmazonImport = false

    private var holderName: String {
        let n = library.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        return n.isEmpty ? (library.session?.displayName ?? "Listener") : n
    }

    private var hoursPart: Int { library.totalMinutesListened / 60 }
    private var minsPart: Int { library.totalMinutesListened % 60 }
    private var uniqueArtists: Int { Set(library.stats.values.map { $0.track.displayArtist }).count }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Spacer()
                    HStack(spacing: 4) {
                        Button { showReplay = true } label: {
                            Image(systemName: "clock.arrow.circlepath")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.white.opacity(0.88))
                                .frame(width: 34, height: 34)
                        }
                        Button(action: onOpenPerformance) {
                            Image(systemName: "gauge.with.dots.needle.67percent")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.white.opacity(0.88))
                                .frame(width: 34, height: 34)
                                .background(Color.white.opacity(0.08))
                                .clipShape(Circle())
                        }
                        Button(action: onOpenSettings) {
                            Image(systemName: "person.fill")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.white.opacity(0.88))
                                .frame(width: 34, height: 34)
                        }
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .liquidGlass(enabled: library.liquidGlass, cornerRadius: 22, tint: library.theme.color)
                }
                .padding(.horizontal, 18)
                .padding(.top, 6)

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("YOUR LIBRARY")
                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                            .tracking(1.6)
                            .foregroundColor(.white.opacity(0.55))
                        Text(holderName)
                            .font(.system(size: 38, weight: .regular))
                            .tracking(-0.6)
                            .foregroundColor(.white)
                    }
                    Spacer()
                    Button { showAccount = true } label: {
                        Text("Account")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Color(red: 0.11, green: 0.12, blue: 0.15))
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(Color.white.opacity(0.08), lineWidth: 0.7))
                    }
                }
                .padding(.horizontal, 18)

                if let sec = activeSection {
                    sectionDetailView(sec)
                } else {
                    if library.session != nil {
                    VenomPassCardView(
                        name: holderName,
                        theme: library.theme,
                        iconStyle: library.iconStyle,
                        onEdit: {
                            renameDraft = holderName
                            showRenamePass = true
                        }
                    )
                    .padding(.horizontal, 18)

                    VStack(alignment: .leading, spacing: 14) {
                        HStack(alignment: .center) {
                            HStack(alignment: .firstTextBaseline, spacing: 10) {
                                HStack(alignment: .firstTextBaseline, spacing: 2) {
                                    Text("\(hoursPart)").font(.system(size: 38, weight: .regular)).foregroundColor(.white)
                                    Text("h").font(.system(size: 16)).foregroundColor(VenomPalette.onSurfaceVariant)
                                }
                                Rectangle().fill(Color.white.opacity(0.14)).frame(width: 1, height: 28)
                                HStack(alignment: .firstTextBaseline, spacing: 2) {
                                    Text("\(minsPart)").font(.system(size: 38, weight: .regular)).foregroundColor(.white)
                                    Text("m").font(.system(size: 16)).foregroundColor(VenomPalette.onSurfaceVariant)
                                }
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text("TOTAL LISTENING").font(.system(size: 10, weight: .semibold, design: .monospaced)).tracking(1.2)
                                Text("ALL TIME").font(.system(size: 10, weight: .semibold, design: .monospaced)).tracking(1.2)
                            }
                            .foregroundColor(VenomPalette.onSurfaceVariant)
                        }

                        Divider().background(Color.white.opacity(0.1))

                        HStack {
                            statCol(label: "PLAYS", value: "\(library.totalPlayCount)")
                            Spacer()
                            statCol(label: "ARTISTS", value: "\(uniqueArtists)")
                            Spacer()
                            statCol(label: "TOP ARTIST", value: library.totalPlayCount > 0 ? library.topArtist : "—")
                        }

                        Button { showReplay = true } label: {
                            HStack(spacing: 4) {
                                Text("View stats").font(.system(size: 13.5, weight: .semibold))
                                Image(systemName: "chevron.right").font(.system(size: 11, weight: .semibold))
                            }
                            .foregroundColor(.white.opacity(0.85))
                        }
                    }
                    .padding(18)
                    .background(Color(red: 0.08, green: 0.09, blue: 0.11).opacity(0.95))
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Color.white.opacity(0.06), lineWidth: 0.7))
                    .padding(.horizontal, 18)

                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass").foregroundColor(VenomPalette.onSurfaceVariant)
                        TextField("Search your library", text: $filterText).foregroundColor(.white)
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 44)
                    .background(Color(red: 0.09, green: 0.10, blue: 0.13))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color.white.opacity(0.06), lineWidth: 0.7))
                    .padding(.horizontal, 18)

                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                        quickTile(icon: "arrow.down.circle.fill", title: "Downloads", sub: "Downloaded songs", color: Color(red: 0.28, green: 0.44, blue: 0.88)) {
                            activeSection = "downloads"
                        }
                        quickTile(icon: "heart.fill", title: "Liked songs", sub: "Your favorite tracks", color: Color(red: 0.18, green: 0.68, blue: 0.44)) {
                            activeSection = "liked"
                        }
                        quickTile(icon: "folder.fill", title: "Local Music", sub: "Audio files on device", color: Color(red: 0.76, green: 0.50, blue: 0.22)) {
                            activeSection = "local"
                        }
                        quickTile(icon: "person.2.fill", title: "Listen together", sub: "Share a code and play", color: Color(red: 0.72, green: 0.28, blue: 0.48)) {
                            showParty = true
                        }
                    }
                    .padding(.horizontal, 18)
                    }

                    Button { showSpotify = true } label: {
                        HStack(spacing: 12) {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Color(red: 0.42, green: 0.36, blue: 0.78).opacity(0.45))
                                .frame(width: 42, height: 42)
                                .overlay(Image(systemName: "waveform.circle.fill").font(.system(size: 20)).foregroundColor(.white))
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Import Spotify").font(.system(size: 15, weight: .bold)).foregroundColor(.white)
                                Text("From a playlist link").font(.system(size: 12.5)).foregroundColor(.white.opacity(0.65))
                            }
                            Spacer()
                        }
                        .padding(14)
                        .background(
                            LinearGradient(
                                colors: [Color(red: 0.24, green: 0.22, blue: 0.42).opacity(0.92), Color(red: 0.15, green: 0.14, blue: 0.26).opacity(0.95)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color(red: 0.52, green: 0.46, blue: 0.88).opacity(0.32), lineWidth: 0.8))
                        .padding(.horizontal, 18)
                    }

                    importTile(
                        icon: "music.note.list",
                        title: "Import Apple Music",
                        sub: "From a playlist link",
                        colors: [Color(red: 0.86, green: 0.24, blue: 0.34), Color(red: 0.32, green: 0.08, blue: 0.14)]
                    ) { showAppleImport = true }

                    importTile(
                        icon: "cart.fill",
                        title: "Import Amazon Music",
                        sub: "From a pasted song list",
                        colors: [Color(red: 0.10, green: 0.44, blue: 0.86), Color(red: 0.04, green: 0.16, blue: 0.34)]
                    ) { showAmazonImport = true }

                    if library.session != nil {
                        collaborativeSection
                    }
                    playlistsSection

                    if library.session == nil {
                        librarySignInMessage
                    }
                }
            }
            .padding(.bottom, audio.currentTrack == nil ? 96 : 168)
        }
        .sheet(isPresented: $showPicker) { LocalAudioPicker { library.importLocalAudio(urls: $0) } }
        .sheet(isPresented: $showAccount) { AccountSheet().environmentObject(library) }
        .sheet(isPresented: $showParty) { ListenTogetherSheet().environmentObject(party).environmentObject(library) }
        .sheet(isPresented: $showReplay) { ReplaySheet().environmentObject(library).environmentObject(audio) }
        .sheet(isPresented: $showSpotify) { SpotifyImportSheet().environmentObject(library) }
        .sheet(isPresented: $showAppleImport) {
            AppleMusicImportSheet()
                .environmentObject(library)
        }
        .sheet(isPresented: $showAmazonImport) {
            PasteImportSheet(title: "Import Amazon Music", subtitle: "Paste one song per line: title and artist.")
                .environmentObject(library)
        }
        .alert("New Playlist", isPresented: $showNewPlaylist) {
            TextField("Playlist name", text: $newPlaylistName)
            Button("Create") { library.createPlaylist(name: newPlaylistName); newPlaylistName = "" }
            Button("Cancel", role: .cancel) { newPlaylistName = "" }
        }
        .alert("Edit Name", isPresented: $showRenamePass) {
            TextField("Your name", text: $renameDraft)
            Button("Save") {
                let clean = renameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                if !clean.isEmpty { library.displayName = clean }
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private var librarySignInMessage: some View {
        VStack(spacing: 16) {
            if library.theme == .space {
                Image(systemName: "circle.dashed")
                    .font(.system(size: 44, weight: .light))
                    .foregroundColor(library.theme.accent2)
            }
            Text("Sign in to your Google account to see your liked songs, playlists, and YouTube Music history.")
                .font(.system(size: 16))
                .foregroundColor(VenomPalette.onSurfaceVariant)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Button { showAccount = true } label: {
                Text("Sign in")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.black)
                    .padding(.horizontal, 30)
                    .frame(height: 44)
                    .background(library.theme.color)
                    .clipShape(Capsule())
            }
            .buttonStyle(PressScaleButtonStyle())
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 24)
        .padding(.vertical, 48)
    }

    private var collaborativeSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Collaborative Playlists")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
                Text("Create playlists with friends and see who added every song")
                    .font(.system(size: 13))
                    .foregroundColor(VenomPalette.onSurfaceVariant)
            }
            .padding(.horizontal, 18)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    collabCard(icon: "person.2.fill", title: "New Collaborative", sub: "Sign in with Venom") { showAccount = true }
                    collabCard(icon: "link", title: "Join via Invite", sub: "Paste an invite link or code") { showParty = true }
                    collabCard(icon: "person.crop.circle.badge.checkmark", title: "Collab Account", sub: "Configure sync & account") { showAccount = true }
                }
                .padding(.horizontal, 18)
            }
        }
    }

    private func collabCard(icon: String, title: String, sub: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 7) {
                ZStack(alignment: .bottomTrailing) {
                    Image(systemName: icon)
                        .font(.system(size: 62, weight: .bold))
                        .foregroundColor(.white.opacity(0.08))
                        .offset(x: 10, y: 12)
                    VStack(alignment: .leading) {
                        Circle()
                            .fill(Color.white.opacity(0.10))
                            .frame(width: 40, height: 40)
                            .overlay(Image(systemName: icon).font(.system(size: 17, weight: .semibold)).foregroundColor(Color(red: 0.90, green: 0.85, blue: 0.72)))
                        Spacer()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                    .padding(14)
                }
                .frame(width: 142, height: 142)
                .background(Color(red: 0.10, green: 0.11, blue: 0.13))
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color.white.opacity(0.06), lineWidth: 0.7))

                Text(title).font(.system(size: 14, weight: .semibold)).foregroundColor(.white).lineLimit(1)
                Text(sub).font(.system(size: 12)).foregroundColor(VenomPalette.onSurfaceVariant).lineLimit(1)
            }
            .frame(width: 142, alignment: .leading)
        }
    }

    private var playlistsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Playlists")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(.white)
                .padding(.horizontal, 18)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    Button { showNewPlaylist = true } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            ZStack(alignment: .topLeading) {
                                Color(red: 0.10, green: 0.11, blue: 0.13)
                                Circle()
                                    .fill(Color.white.opacity(0.10))
                                    .frame(width: 40, height: 40)
                                    .overlay(Image(systemName: "plus").font(.system(size: 18, weight: .semibold)).foregroundColor(.white.opacity(0.85)))
                                    .padding(14)
                            }
                            .frame(width: 138, height: 138)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color.white.opacity(0.06), lineWidth: 0.7))
                            Text("New playlist").font(.system(size: 14, weight: .semibold)).foregroundColor(.white)
                            Text("Create custom").font(.system(size: 12)).foregroundColor(VenomPalette.onSurfaceVariant)
                        }
                        .frame(width: 138, alignment: .leading)
                    }

                    Button { showSpotify = true } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            ZStack(alignment: .topLeading) {
                                LinearGradient(colors: [Color(red: 0.10, green: 0.24, blue: 0.16), Color(red: 0.08, green: 0.11, blue: 0.12)], startPoint: .topLeading, endPoint: .bottomTrailing)
                                Circle()
                                    .fill(Color.white.opacity(0.12))
                                    .frame(width: 40, height: 40)
                                    .overlay(Image(systemName: "waveform.circle.fill").font(.system(size: 20)).foregroundColor(.white))
                                    .padding(14)
                            }
                            .frame(width: 138, height: 138)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color.white.opacity(0.06), lineWidth: 0.7))
                            Text("Import Spotify").font(.system(size: 14, weight: .semibold)).foregroundColor(.white)
                            Text("From link").font(.system(size: 12)).foregroundColor(VenomPalette.onSurfaceVariant)
                        }
                        .frame(width: 138, alignment: .leading)
                    }

                    ForEach(library.playlists) { pl in
                        Button {
                            if let first = pl.tracks.first { audio.play(track: first, inQueue: pl.tracks) }
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .fill(LinearGradient(colors: [library.theme.color.opacity(0.42), Color(red: 0.10, green: 0.11, blue: 0.13)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .frame(width: 138, height: 138)
                                    .overlay(Image(systemName: "music.note.list").font(.system(size: 30)).foregroundColor(.white))
                                Text(pl.name).font(.system(size: 14, weight: .semibold)).foregroundColor(.white).lineLimit(1)
                                Text("\(pl.tracks.count) tracks").font(.system(size: 12)).foregroundColor(VenomPalette.onSurfaceVariant)
                            }
                            .frame(width: 138, alignment: .leading)
                        }
                    }
                }
                .padding(.horizontal, 18)
            }
        }
    }

    private func importTile(icon: String, title: String, sub: String, colors: [Color], action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.white.opacity(0.16))
                    .frame(width: 42, height: 42)
                    .overlay(Image(systemName: icon).font(.system(size: 19, weight: .semibold)).foregroundColor(.white))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.system(size: 15, weight: .bold)).foregroundColor(.white)
                    Text(sub).font(.system(size: 12.5)).foregroundColor(.white.opacity(0.7))
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white.opacity(0.55))
            }
            .padding(14)
            .background(
                LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
            )
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color.white.opacity(0.10), lineWidth: 0.8))
            .padding(.horizontal, 18)
        }
        .buttonStyle(PressScaleButtonStyle())
    }

    private func statCol(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label).font(.system(size: 9.5, weight: .semibold, design: .monospaced)).tracking(1.2).foregroundColor(VenomPalette.onSurfaceVariant)
            Text(value).font(.system(size: 15, weight: .bold)).foregroundColor(.white).lineLimit(1)
        }
    }

    private func quickTile(icon: String, title: String, sub: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(color.opacity(0.32))
                    .frame(width: 38, height: 38)
                    .overlay(Image(systemName: icon).font(.system(size: 16, weight: .semibold)).foregroundColor(.white.opacity(0.92)))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                    Text(sub)
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.66))
                        .lineLimit(1)
                }
                Spacer(minLength: 2)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 13)
            .background(
                LinearGradient(
                    colors: [color.opacity(0.34), color.opacity(0.14)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(color.opacity(0.38), lineWidth: 0.8)
            )
        }
    }

    private func sectionDetailView(_ sec: String) -> some View {
        let items: [VenomTrack] = sec == "downloads" ? library.downloads : (sec == "local" ? library.localTracks : library.liked)
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button { activeSection = nil } label: {
                    Label("Back to Library", systemImage: "chevron.left").font(.system(size: 14, weight: .semibold)).foregroundColor(library.theme.color)
                }
                Spacer()
                if sec == "local" {
                    Button { showPicker = true } label: {
                        Label("Import", systemImage: "plus").font(.system(size: 13.5, weight: .bold)).foregroundColor(library.theme.color)
                    }
                }
            }
            .padding(.horizontal, 18)

            if items.isEmpty {
                Text("No tracks here yet.").font(.system(size: 14.5)).foregroundColor(VenomPalette.onSurfaceVariant).frame(maxWidth: .infinity).padding(.vertical, 50)
            } else {
                LazyVStack(spacing: 6) {
                    ForEach(items) { item in
                        TrackRow(item: item, accent: library.theme.color, isLiked: library.isLiked(item)) {
                            audio.play(track: item, inQueue: items)
                        } onLike: { library.toggleLike(item) }
                    }
                }
                .padding(.horizontal, 14)
            }
        }
    }
}

struct SearchTabView: View {
    @EnvironmentObject var audio: AudioEngine
    @EnvironmentObject var library: LibraryStore
    let onOpenCollection: (VenomTrack) -> Void
    let onOpenSettings: () -> Void
    let onOpenReplay: () -> Void

    @State private var query = ""
    @State private var filter = "all"
    @State private var source = 0
    @State private var suggestions: [String] = []
    @State private var results: [VenomTrack] = []
    @State private var searching = false
    @State private var submitted = false
    @State private var searchTask: Task<Void, Never>?
    @State private var programmaticQuery = false
    @State private var browseCategories: [MoodCategory] = []

    private struct ResultSection: Identifiable {
        let id: String
        let items: [VenomTrack]
    }

    private let filters = [
        ("all", "All"),
        ("songs", "Songs"),
        ("videos", "Videos"),
        ("albums", "Albums"),
        ("artists", "Artists"),
        ("playlists", "Playlists"),
    ]
    private let sources = ["YouTube", "Library", "Addons"]
    private let quickMoods: [(String, String, Color, Color)] = [
        ("Chill", "chill lofi beats", Color(red: 0.40, green: 0.52, blue: 0.72), Color(red: 0.16, green: 0.22, blue: 0.34)),
        ("Workout", "workout hip hop gym", Color(red: 0.80, green: 0.40, blue: 0.14), Color(red: 0.26, green: 0.12, blue: 0.04)),
        ("Focus", "deep focus instrumental", Color(red: 0.44, green: 0.46, blue: 0.50), Color(red: 0.14, green: 0.15, blue: 0.18)),
        ("Party", "party club dance hits", Color(red: 0.58, green: 0.28, blue: 0.82), Color(red: 0.18, green: 0.08, blue: 0.28)),
        ("Hip-Hop", "rap trap hits 2026", Color(red: 0.82, green: 0.18, blue: 0.34), Color(red: 0.28, green: 0.05, blue: 0.12)),
        ("Pop", "global pop hits 2026", Color(red: 0.14, green: 0.64, blue: 0.54), Color(red: 0.05, green: 0.22, blue: 0.20)),
    ]

    private struct BrowseItem: Identifiable {
        let id: String
        let title: String
        let thumb: URL?
        let color: Color
    }

    private var browseItems: [BrowseItem] {
        if !browseCategories.isEmpty {
            return browseCategories.map {
                BrowseItem(
                    id: $0.id,
                    title: $0.title,
                    thumb: $0.thumbnailURL,
                    color: MoodPalette.color(hex: $0.stripeColor) ?? MoodPalette.fallback($0.title)
                )
            }
        }
        return quickMoods.map { BrowseItem(id: $0.0, title: $0.0, thumb: nil, color: $0.2) }
    }

    private func loadBrowseCategories() async {
        guard browseCategories.isEmpty else { return }
        let sections = (try? await VenomAPI.shared.fetchMoods()) ?? []
        let flat = sections.flatMap { $0.items }
        if !flat.isEmpty { browseCategories = flat }
    }

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var topResult: VenomTrack? {
        source == 0 && filter == "all" ? results.first : nil
    }

    private var resultSections: [ResultSection] {
        let rest = topResult == nil ? results : Array(results.dropFirst())
        var order: [String] = []
        var buckets: [String: [VenomTrack]] = [:]
        for item in rest {
            let key: String
            switch (item.type ?? "song").lowercased() {
            case "song", "local", "video": key = "Songs"
            case "artist": key = "Artists"
            case "album": key = "Albums"
            case "playlist": key = "Playlists"
            default: key = "More"
            }
            if buckets[key] == nil { order.append(key) }
            buckets[key, default: []].append(item)
        }
        return order.map { ResultSection(id: $0, items: buckets[$0] ?? []) }
    }

    private var libraryMatches: [VenomTrack] {
        var pool: [VenomTrack] = []
        pool.append(contentsOf: library.liked)
        pool.append(contentsOf: library.downloads)
        pool.append(contentsOf: library.localTracks)
        pool.append(contentsOf: library.history)
        for playlist in library.playlists {
            pool.append(contentsOf: playlist.tracks)
        }
        var seen = Set<String>()
        let unique = pool.filter { seen.insert($0.id).inserted }
        let needle = trimmedQuery.lowercased()
        guard !needle.isEmpty else { return unique }
        return unique.filter {
            $0.title.lowercased().contains(needle) || $0.artist.lowercased().contains(needle)
        }
    }

    var body: some View {
        VStack(spacing: 10) {
            searchTopBar

            if source == 0 && submitted && !trimmedQuery.isEmpty {
                filterPillRow
            }

            if trimmedQuery.isEmpty {
                sourceSwitcher
                emptySearchScroll
            } else if source == 2 {
                addonsEmptyState
            } else if source == 1 {
                libraryResultsScroll
            } else if !submitted {
                typeaheadScroll
            } else if searching {
                searchSkeleton
                Spacer()
            } else {
                submittedResultsScroll
            }
        }
        .padding(.top, 8)
        .task { await loadBrowseCategories() }
        .onChange(of: query) { newVal in
            if programmaticQuery {
                programmaticQuery = false
                return
            }
            let trimmed = newVal.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty {
                searchTask?.cancel()
                submitted = false
                suggestions = []
                results = []
                searching = false
            } else if source == 0 {
                submitted = false
                runSearch(immediate: false)
            }
        }
    }

    private var searchTopBar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.white.opacity(0.62))
                TextField(
                    source == 1 ? "Songs, Artists and Albums" : (source == 2 ? "Search your addons" : "Artists, Songs, Lyrics and More"),
                    text: $query
                )
                .font(.system(size: 15.5))
                .foregroundColor(.white)
                .submitLabel(.search)
                .onSubmit {
                    submitted = true
                    if source == 0 {
                        library.recordSearch(query)
                        runSearch(immediate: true)
                    }
                }
                if !query.isEmpty {
                    Button {
                        query = ""
                        suggestions = []
                        results = []
                        submitted = false
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.white.opacity(0.68))
                            .frame(width: 24, height: 24)
                    }
                    .buttonStyle(.plain)
                }
                Image(systemName: "waveform")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white.opacity(0.75))
            }
            .padding(.horizontal, 14)
            .frame(height: 46)
            .background(Color(red: 0.10, green: 0.11, blue: 0.14).opacity(0.92))
            .overlay(Capsule().stroke(Color.white.opacity(0.09), lineWidth: 0.7))
            .clipShape(Capsule())

            CompactTopActionsPill(
                accent: library.theme.color,
                glass: library.liquidGlass,
                onOpenReplay: onOpenReplay,
                onOpenSettings: onOpenSettings
            )
        }
        .padding(.horizontal, 16)
    }

    private var sourceSwitcher: some View {
        HStack(spacing: 0) {
            ForEach(Array(sources.enumerated()), id: \.offset) { idx, label in
                Button {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                        source = idx
                    }
                    suggestions = []
                    results = []
                    submitted = false
                    searching = false
                    if idx == 0 && !trimmedQuery.isEmpty {
                        searchFor(trimmedQuery)
                    }
                } label: {
                    Text(label)
                        .font(.system(size: 13.5, weight: idx == source ? .semibold : .medium))
                        .foregroundColor(idx == source ? .white : .white.opacity(0.66))
                        .frame(maxWidth: .infinity)
                        .frame(height: 34)
                        .background(
                            Capsule().fill(idx == source ? Color.white.opacity(0.16) : Color.clear)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(Color.white.opacity(0.07))
        .clipShape(Capsule())
        .padding(.horizontal, 16)
    }

    private var filterPillRow: some View {
        HStack(spacing: 0) {
            ForEach(filters, id: \.0) { key, label in
                Button {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                        filter = key
                    }
                    runSearch(immediate: true)
                } label: {
                    Text(label)
                        .font(.system(size: 12.5, weight: filter == key ? .semibold : .medium))
                        .foregroundColor(filter == key ? .white : .white.opacity(0.66))
                        .lineLimit(1)
                        .frame(maxWidth: .infinity)
                        .frame(height: 32)
                        .background(
                            Capsule().fill(filter == key ? Color.white.opacity(0.18) : Color.clear)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(Color.white.opacity(0.07))
        .clipShape(Capsule())
        .padding(.horizontal, 16)
    }

    private var emptySearchScroll: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                if !library.searchHistory.isEmpty {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text("Recent searches")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(.white)
                            Spacer()
                            Button("Clear") {
                                library.searchHistory.removeAll()
                            }
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(library.theme.color)
                        }
                        .padding(.horizontal, 18)
                        .padding(.top, 6)

                        ForEach(library.searchHistory, id: \.self) { term in
                            HStack(spacing: 10) {
                                Button {
                                    programmaticQuery = true
                                    query = term
                                    submitted = true
                                    library.recordSearch(term)
                                    searchFor(term)
                                } label: {
                                    HStack(spacing: 14) {
                                        Image(systemName: "clock.arrow.circlepath")
                                            .font(.system(size: 16))
                                            .foregroundColor(VenomPalette.onSurfaceVariant)
                                        Text(term)
                                            .font(.system(size: 15.5, weight: .medium))
                                            .foregroundColor(.white)
                                            .lineLimit(1)
                                        Spacer(minLength: 6)
                                    }
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                Button {
                                    library.searchHistory.removeAll { $0 == term }
                                } label: {
                                    Image(systemName: "xmark")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(.white.opacity(0.5))
                                        .frame(width: 28, height: 28)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 18)
                            .padding(.vertical, 7)
                        }
                    }
                } else {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("What do you want to hear?")
                            .font(.system(size: 26, weight: .bold))
                            .tracking(-0.4)
                            .foregroundColor(.white)
                        Text("Search millions of songs on YouTube Music.")
                            .font(.system(size: 15))
                            .foregroundColor(VenomPalette.onSurfaceVariant)
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 14)
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("Browse categories")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 18)

                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        ForEach(browseItems) { item in
                            Button {
                                programmaticQuery = true
                                source = 0
                                query = item.title
                                submitted = true
                                searchFor(item.title)
                            } label: {
                                MoodSleeveCard(title: item.title, thumb: item.thumb, base: item.color, titleSize: 15, corner: 16)
                                    .aspectRatio(1.72, contentMode: .fit)
                            }
                            .buttonStyle(PressScaleButtonStyle())
                        }
                    }
                    .padding(.horizontal, 18)
                }
            }
            .padding(.bottom, audio.currentTrack == nil ? 96 : 168)
        }
    }

    private var searchSkeleton: some View {
        VStack(spacing: 12) {
            ForEach(0..<6, id: \.self) { _ in
                HStack(spacing: 14) {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.white.opacity(0.07))
                        .frame(width: 52, height: 52)
                    VStack(alignment: .leading, spacing: 7) {
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(Color.white.opacity(0.07))
                            .frame(width: 172, height: 11)
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(Color.white.opacity(0.05))
                            .frame(width: 104, height: 9)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 18)
            }
        }
        .modifier(ShimmerPulse())
        .padding(.top, 6)
    }

    private var addonsEmptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "puzzlepiece.extension")
                .font(.system(size: 26, weight: .medium))
                .foregroundColor(.white.opacity(0.4))
            Text("Addon sources are not available on iOS yet")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.white.opacity(0.82))
                .multilineTextAlignment(.center)
            Text("Search YouTube or your library instead.")
                .font(.system(size: 13.5))
                .foregroundColor(VenomPalette.onSurfaceVariant)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 30)
    }

    private var libraryResultsScroll: some View {
        let matches = libraryMatches
        return ScrollView(showsIndicators: false) {
            LazyVStack(alignment: .leading, spacing: 0) {
                if matches.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Nothing in your library")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(.white)
                        Text("Songs, albums and playlists you save appear here.")
                            .font(.system(size: 14))
                            .foregroundColor(VenomPalette.onSurfaceVariant)
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 18)
                } else {
                    ForEach(Array(matches.enumerated()), id: \.element.id) { idx, item in
                        SearchCleanRow(item: item) {
                            if item.isSong {
                                audio.play(track: item, inQueue: matches.filter { $0.isSong })
                            } else {
                                onOpenCollection(item)
                            }
                        }
                        if idx < matches.count - 1 {
                            Divider()
                                .background(Color.white.opacity(0.08))
                                .padding(.leading, 84)
                        }
                    }
                }
            }
            .padding(.bottom, audio.currentTrack == nil ? 96 : 168)
        }
    }

    private var typeaheadScroll: some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(spacing: 0) {
                ForEach(suggestions, id: \.self) { term in
                    HStack(spacing: 14) {
                        Button {
                            programmaticQuery = true
                            query = term
                            submitted = true
                            library.recordSearch(term)
                            searchFor(term)
                        } label: {
                            HStack(spacing: 14) {
                                Image(systemName: "magnifyingglass")
                                    .font(.system(size: 16))
                                    .foregroundColor(.white.opacity(0.6))
                                Text(term)
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(.white)
                                    .lineLimit(1)
                                Spacer()
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        Button {
                            query = term
                        } label: {
                            Image(systemName: "arrow.up.left")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundColor(.white.opacity(0.55))
                                .frame(width: 34, height: 34)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 7)
                }

                if !suggestions.isEmpty && !results.isEmpty {
                    Divider()
                        .background(Color.white.opacity(0.10))
                        .padding(.horizontal, 18)
                        .padding(.vertical, 6)
                }

                ForEach(results.prefix(12)) { item in
                    SearchCleanRow(item: item) {
                        library.recordSearch(query)
                        if item.isSong {
                            audio.play(track: item, inQueue: results.filter { $0.isSong })
                        } else {
                            onOpenCollection(item)
                        }
                    }
                }
            }
            .padding(.bottom, audio.currentTrack == nil ? 96 : 168)
        }
    }

    private var submittedResultsScroll: some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(alignment: .leading, spacing: 0) {
                if let top = topResult {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Top result")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundColor(.white.opacity(0.78))

                        HStack(spacing: 14) {
                            ArtworkImage(url: top.coverURL, cornerRadius: 10)
                                .frame(width: 72, height: 72)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(top.title)
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundColor(.white)
                                    .lineLimit(2)
                                Text(top.displayArtist)
                                    .font(.system(size: 14))
                                    .foregroundColor(VenomPalette.onSurfaceVariant)
                                    .lineLimit(1)
                            }
                            Spacer()
                            Image(systemName: "ellipsis")
                                .rotationEffect(.degrees(90))
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(.white.opacity(0.65))
                                .frame(width: 30, height: 30)
                        }

                        HStack(spacing: 10) {
                            Button {
                                library.recordSearch(query)
                                if top.isSong {
                                    audio.play(track: top, inQueue: results.filter { $0.isSong })
                                } else {
                                    onOpenCollection(top)
                                }
                            } label: {
                                Label("Play", systemImage: "play.fill")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 22)
                                    .padding(.vertical, 10)
                                    .background(Color.white.opacity(0.09))
                                    .overlay(Capsule().stroke(Color.white.opacity(0.18), lineWidth: 0.8))
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)

                            Button {
                                audio.addToQueue(top)
                            } label: {
                                Label("Playlist", systemImage: "text.badge.plus")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 20)
                                    .padding(.vertical, 10)
                                    .background(Color.white.opacity(0.05))
                                    .overlay(Capsule().stroke(Color.white.opacity(0.16), lineWidth: 0.8))
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 10)
                    .padding(.bottom, 10)
                }

                ForEach(resultSections) { section in
                    Text(section.id)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 18)
                        .padding(.top, 14)
                        .padding(.bottom, 6)

                    ForEach(Array(section.items.enumerated()), id: \.element.id) { idx, item in
                        SearchCleanRow(item: item, showMore: true) {
                            library.recordSearch(query)
                            if item.isSong {
                                audio.play(track: item, inQueue: results.filter { $0.isSong })
                            } else {
                                onOpenCollection(item)
                            }
                        }
                        if idx < section.items.count - 1 {
                            Divider()
                                .background(Color.white.opacity(0.08))
                                .padding(.leading, 84)
                        }
                    }
                }
            }
            .padding(.bottom, audio.currentTrack == nil ? 96 : 168)
        }
    }

    private func searchFor(_ term: String) {
        searchTask?.cancel()
        let trimmed = term.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else {
            results = []
            suggestions = []
            searching = false
            return
        }
        searching = true
        searchTask = Task {
            async let sug = VenomAPI.shared.fetchSuggestions(query: trimmed)
            async let items = (try? await VenomAPI.shared.search(query: trimmed, type: filter)) ?? []
            let (s, r) = await (sug, items)
            if Task.isCancelled { return }
            suggestions = s
            results = r
            searching = false
        }
    }

    private func runSearch(immediate: Bool) {
        guard source == 0 else { return }
        searchTask?.cancel()
        let term = trimmedQuery
        guard term.count >= 2 else {
            results = []
            suggestions = []
            searching = false
            return
        }
        searchTask = Task {
            if !immediate { try? await Task.sleep(nanoseconds: 240_000_000) }
            if Task.isCancelled { return }
            if submitted { searching = true }
            async let sug = VenomAPI.shared.fetchSuggestions(query: term)
            async let items = (try? await VenomAPI.shared.search(query: term, type: filter)) ?? []
            let (s, r) = await (sug, items)
            if Task.isCancelled { return }
            suggestions = s
            results = r
            searching = false
        }
    }
}

private struct ShimmerPulse: ViewModifier {
    @State private var dim = false

    func body(content: Content) -> some View {
        content
            .opacity(dim ? 0.5 : 1)
            .onAppear {
                withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                    dim = true
                }
            }
    }
}

struct SearchCleanRow: View {
    let item: VenomTrack
    var showMore: Bool = false
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 14) {
                ArtworkImage(url: item.coverURL, cornerRadius: 8)
                    .frame(width: 52, height: 52)
                VStack(alignment: .leading, spacing: 3) {
                    Text(item.title)
                        .font(.system(size: 15.5, weight: .semibold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                    Text(item.displayArtist)
                        .font(.system(size: 13.5))
                        .foregroundColor(VenomPalette.onSurfaceVariant)
                        .lineLimit(1)
                }
                Spacer(minLength: 6)
                if showMore {
                    Image(systemName: "ellipsis")
                        .rotationEffect(.degrees(90))
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white.opacity(0.55))
                        .frame(width: 28, height: 28)
                } else if !item.isSong {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(VenomPalette.onSurfaceVariant)
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 7)
            .contentShape(Rectangle())
        }
    }
}

struct TrackRow: View {
    @EnvironmentObject var audio: AudioEngine
    @EnvironmentObject var library: LibraryStore
    let item: VenomTrack
    let accent: Color
    let isLiked: Bool
    let onTap: () -> Void
    let onLike: () -> Void
    @State private var showPlaylistPicker = false

    var body: some View {
        HStack(spacing: 12) {
            ArtworkImage(url: item.coverURL, cornerRadius: 8)
                .frame(width: 50, height: 50)

            VStack(alignment: .leading, spacing: 2.5) {
                Text(item.title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                HStack(spacing: 5) {
                    Text(item.displayArtist).lineLimit(1)
                    if let d = item.duration, !d.isEmpty { Text("• \(d)") }
                }
                .font(.system(size: 13))
                .foregroundColor(VenomPalette.onSurfaceVariant)
            }

            Spacer(minLength: 6)

            if item.isSong {
                Button(action: onLike) {
                    Image(systemName: isLiked ? "star.fill" : "star")
                        .font(.system(size: 15))
                        .foregroundColor(isLiked ? accent : VenomPalette.onSurfaceVariant)
                        .frame(width: 30, height: 30)
                }

                Menu {
                    Button { audio.playNext(item) } label: { Label("Play Next", systemImage: "text.insert") }
                    Button { audio.addToQueue(item) } label: { Label("Add to Queue", systemImage: "text.append") }
                    Button { showPlaylistPicker = true } label: { Label("Add to Playlist", systemImage: "text.badge.plus") }
                    if !item.isLocal {
                        if library.isDownloaded(item) {
                            Button(role: .destructive) { library.removeDownload(item) } label: { Label("Remove Download", systemImage: "trash") }
                        } else {
                            Button { library.downloadTrack(item) } label: { Label("Download Offline", systemImage: "arrow.down.circle") }
                        }
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(VenomPalette.onSurfaceVariant)
                        .frame(width: 30, height: 30)
                }
            } else {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(VenomPalette.onSurfaceVariant)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .liquidGlass(enabled: library.liquidGlass, cornerRadius: 14, tint: library.theme.color)
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
        .sheet(isPresented: $showPlaylistPicker) {
            PlaylistPickerSheet(track: item)
                .environmentObject(library)
                .presentationDetents([.medium])
        }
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
                    ArtworkImage(url: collection.coverURL, cornerRadius: 14)
                        .frame(width: 196, height: 196)
                        .shadow(color: .black.opacity(0.6), radius: 22, y: 10)
                        .padding(.top, 12)

                    VStack(spacing: 4) {
                        Text(collection.title)
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)
                        Text(collection.displayArtist)
                            .font(.system(size: 14))
                            .foregroundColor(VenomPalette.onSurfaceVariant)
                    }
                    .padding(.horizontal, 20)

                    if let first = tracks.first {
                        Button {
                            audio.play(track: first, inQueue: tracks)
                            dismiss()
                        } label: {
                            Label("Play", systemImage: "play.fill")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 36)
                                .padding(.vertical, 12)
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
            .background(Color.black.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }.foregroundColor(library.theme.color)
                }
            }
        }
        .task {
            tracks = (try? await VenomAPI.shared.fetchCollection(track: collection)) ?? []
            loading = false
        }
    }
}
