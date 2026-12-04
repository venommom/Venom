import SwiftUI
import UniformTypeIdentifiers

struct AccountSheet: View {
    @EnvironmentObject var library: LibraryStore
    @Environment(\.dismiss) private var dismiss

    @State private var isRegister = false
    @State private var identifier = ""
    @State private var username = ""
    @State private var password = ""
    @State private var loading = false
    @State private var errorMsg = ""

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    if let sess = library.session {
                        VStack(spacing: 12) {
                            Circle()
                                .fill(library.theme.color.opacity(0.2))
                                .frame(width: 72, height: 72)
                                .overlay(
                                    Text(String(sess.displayName.prefix(1)).uppercased())
                                        .font(.system(size: 30, weight: .bold))
                                        .foregroundColor(library.theme.color)
                                )
                            Text(sess.displayName)
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(.white)
                            Text("@\(sess.username) • Synced with venom.mom")
                                .font(.system(size: 13))
                                .foregroundColor(VenomPalette.onSurfaceVariant)

                            Button {
                                library.setSession(nil)
                            } label: {
                                Text("Sign Out")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(.red)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(VenomPalette.surfaceVariant)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                            .padding(.top, 10)
                        }
                        .padding(22)
                        .background(VenomPalette.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    } else {
                        VStack(alignment: .leading, spacing: 14) {
                            Text(isRegister ? "Create Venom Account" : "Sign in to Venom")
                                .font(.system(size: 22, weight: .bold))
                                .foregroundColor(.white)

                            TextField(isRegister ? "Email address" : "Email or username", text: $identifier)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .padding(13)
                                .background(VenomPalette.surfaceVariant)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .foregroundColor(.white)

                            if isRegister {
                                TextField("Username", text: $username)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                                    .padding(13)
                                    .background(VenomPalette.surfaceVariant)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    .foregroundColor(.white)
                            }

                            SecureField("Password", text: $password)
                                .padding(13)
                                .background(VenomPalette.surfaceVariant)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .foregroundColor(.white)

                            if !errorMsg.isEmpty {
                                Text(errorMsg)
                                    .font(.system(size: 13))
                                    .foregroundColor(.red)
                            }

                            Button {
                                Task { await submitAuth() }
                            } label: {
                                HStack {
                                    if loading { ProgressView().tint(.white) }
                                    Text(isRegister ? "Create Account" : "Sign In")
                                        .font(.system(size: 15, weight: .bold))
                                }
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(library.theme.color)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                            .disabled(loading || identifier.isEmpty || password.isEmpty)

                            Button {
                                isRegister.toggle()
                                errorMsg = ""
                            } label: {
                                Text(isRegister ? "Already have an account? Sign in" : "New to Venom? Create account")
                                    .font(.system(size: 13.5, weight: .medium))
                                    .foregroundColor(library.theme.color)
                                    .frame(maxWidth: .infinity)
                                    .padding(.top, 4)
                            }
                        }
                        .padding(20)
                        .background(VenomPalette.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                }
                .padding(18)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Venom Account")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }.foregroundColor(library.theme.color)
                }
            }
        }
    }

    private func submitAuth() async {
        loading = true
        errorMsg = ""
        do {
            let sess: VenomSession
            if isRegister {
                let uname = username.isEmpty ? (identifier.split(separator: "@").first.map(String.init) ?? "venom") : username
                sess = try await VenomAPI.shared.register(email: identifier, username: uname, password: password)
            } else {
                sess = try await VenomAPI.shared.login(identifier: identifier, password: password)
            }
            library.setSession(sess)
        } catch {
            errorMsg = error.localizedDescription
        }
        loading = false
    }
}

struct ListenTogetherSheet: View {
    @EnvironmentObject var party: PartyEngine
    @EnvironmentObject var library: LibraryStore
    @Environment(\.dismiss) private var dismiss

    @State private var displayName = ""
    @State private var joinCode = ""
    @State private var copied = false

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    if let code = party.partyCode {
                        VStack(spacing: 14) {
                            Text("ROOM CODE")
                                .font(.system(size: 11, weight: .bold))
                                .tracking(1.6)
                                .foregroundColor(VenomPalette.onSurfaceVariant)
                            Text(code)
                                .font(.system(size: 36, weight: .heavy).monospaced())
                                .foregroundColor(.white)
                            Text(party.isConnected ? "Live Sync Active" : party.statusMessage)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(party.isConnected ? .green : VenomPalette.onSurfaceVariant)

                            HStack(spacing: 10) {
                                Button {
                                    UIPasteboard.general.string = code
                                    copied = true
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { copied = false }
                                } label: {
                                    Label(copied ? "Copied" : "Copy Code", systemImage: "doc.on.doc")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 11)
                                        .background(library.theme.color)
                                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                }

                                Button {
                                    party.leaveRoom()
                                } label: {
                                    Text("Leave")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(.red)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 11)
                                        .background(VenomPalette.surfaceVariant)
                                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                }
                            }
                        }
                        .padding(20)
                        .background(VenomPalette.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                        if !party.members.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("LISTENERS (\(party.members.count))")
                                    .font(.system(size: 11, weight: .bold))
                                    .tracking(1.2)
                                    .foregroundColor(VenomPalette.onSurfaceVariant)
                                ForEach(party.members) { m in
                                    HStack {
                                        Circle().fill(library.theme.color.opacity(0.25)).frame(width: 30, height: 30)
                                            .overlay(Text(String(m.displayName.prefix(1)).uppercased()).font(.system(size: 13, weight: .bold)).foregroundColor(library.theme.color))
                                        Text(m.displayName).font(.system(size: 15, weight: .medium)).foregroundColor(.white)
                                        Spacer()
                                        if m.isHost == true {
                                            Text("HOST").font(.system(size: 10, weight: .bold)).foregroundColor(library.theme.color)
                                        }
                                    }
                                }
                            }
                            .padding(16)
                            .background(VenomPalette.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 14) {
                            Text("Listen Together")
                                .font(.system(size: 22, weight: .bold))
                                .foregroundColor(.white)
                            Text("Sync playback in real time with friends on iOS, Android, Desktop, and Web.")
                                .font(.system(size: 13.5))
                                .foregroundColor(VenomPalette.onSurfaceVariant)

                            TextField("Your display name", text: $displayName)
                                .padding(13)
                                .background(VenomPalette.surfaceVariant)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .foregroundColor(.white)

                            Button {
                                let name = displayName.isEmpty ? (library.session?.displayName ?? "Listener") : displayName
                                Task { await party.createRoom(displayName: name) }
                            } label: {
                                Label("Start New Room", systemImage: "waveform.badge.plus")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 13)
                                    .background(library.theme.color)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }

                            Divider().background(VenomPalette.outline)

                            HStack(spacing: 10) {
                                TextField("Room code (e.g. ABCD)", text: $joinCode)
                                    .textInputAutocapitalization(.characters)
                                    .autocorrectionDisabled()
                                    .padding(13)
                                    .background(VenomPalette.surfaceVariant)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    .foregroundColor(.white)

                                Button {
                                    let name = displayName.isEmpty ? (library.session?.displayName ?? "Listener") : displayName
                                    Task { await party.joinRoom(code: joinCode, displayName: name) }
                                } label: {
                                    Text("Join")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 22)
                                        .padding(.vertical, 13)
                                        .background(VenomPalette.surfaceVariant)
                                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                }
                                .disabled(joinCode.trimmingCharacters(in: .whitespaces).count < 3)
                            }

                            if !party.statusMessage.isEmpty {
                                Text(party.statusMessage)
                                    .font(.system(size: 13))
                                    .foregroundColor(library.theme.color)
                            }
                        }
                        .padding(20)
                        .background(VenomPalette.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                }
                .padding(18)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Listen Together")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }.foregroundColor(library.theme.color)
                }
            }
        }
    }
}

struct DiscordSheet: View {
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var audio: AudioEngine
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    Toggle("Enable Discord Rich Presence", isOn: $library.discordRpcEnabled)
                        .tint(library.theme.color)
                        .foregroundColor(.white)
                        .padding(16)
                        .liquidGlass(enabled: library.liquidGlass, cornerRadius: 16, tint: library.theme.color)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("DISCORD TOKEN")
                            .font(.system(size: 11, weight: .bold))
                            .tracking(1.2)
                            .foregroundColor(VenomPalette.onSurfaceVariant)
                        SecureField("Paste Discord token", text: $library.discordToken)
                            .padding(12)
                            .background(VenomPalette.surfaceVariant)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .foregroundColor(.white)
                        Text("Shows 'Listening to <Track> on Venom' live on your Discord profile.")
                            .font(.system(size: 12.5))
                            .foregroundColor(VenomPalette.onSurfaceVariant)
                    }
                    .padding(16)
                    .liquidGlass(enabled: library.liquidGlass, cornerRadius: 16, tint: library.theme.color)

                    Button {
                        audio.updateDiscordPresence(track: audio.currentTrack, isPlaying: audio.isPlaying)
                        dismiss()
                    } label: {
                        Text("Save & Connect")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(library.theme.color)
                            .clipShape(Capsule())
                    }
                }
                .padding(18)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Discord RPC")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }.foregroundColor(library.theme.color)
                }
            }
        }
    }
}

struct SpotifyImportSheet: View {
    @EnvironmentObject var library: LibraryStore
    @Environment(\.dismiss) private var dismiss

    @State private var urlInput = ""
    @State private var importing = false
    @State private var status = ""

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text("Paste a public Spotify playlist URL to import its tracks directly into a Venom playlist.")
                    .font(.system(size: 13.5))
                    .foregroundColor(VenomPalette.onSurfaceVariant)

                TextField("https://open.spotify.com/playlist/...", text: $urlInput)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding(13)
                    .background(VenomPalette.surfaceVariant)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .foregroundColor(.white)

                Button {
                    Task { await runImport() }
                } label: {
                    HStack {
                        if importing { ProgressView().tint(.white) }
                        Text(importing ? "Importing..." : "Import Playlist")
                            .font(.system(size: 15, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(library.theme.color)
                    .clipShape(Capsule())
                }
                .disabled(importing || !urlInput.contains("spotify.com/playlist/"))

                if !status.isEmpty {
                    Text(status)
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundColor(library.theme.color)
                }
                Spacer()
            }
            .padding(20)
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Spotify Import")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }.foregroundColor(library.theme.color)
                }
            }
        }
    }

    private func runImport() async {
        importing = true
        status = "Fetching Spotify playlist..."
        defer { importing = false }
        guard let range = urlInput.range(of: "playlist/") else {
            status = "Invalid Spotify playlist link."
            return
        }
        let tail = String(urlInput[range.upperBound...])
        let pid = tail.split(separator: "?").first.map(String.init) ?? tail
        guard let embedURL = URL(string: "https://open.spotify.com/embed/playlist/\(pid)") else { return }
        do {
            let (data, _) = try await URLSession.shared.data(from: embedURL)
            let html = String(data: data, encoding: .utf8) ?? ""
            let pattern = #"\"title\":\"([^\"]+)\",\"subtitle\":\"([^\"]+)\""#
            guard let regex = try? NSRegularExpression(pattern: pattern) else { return }
            let ns = html as NSString
            let matches = regex.matches(in: html, range: NSRange(location: 0, length: ns.length))
            if matches.isEmpty {
                status = "No tracks found (ensure the playlist is public)."
                return
            }
            library.createPlaylist(name: "Spotify Import")
            guard let plId = library.playlists.first?.id else { return }
            var added = 0
            for m in matches.prefix(25) {
                let title = ns.substring(with: m.range(at: 1))
                let artist = ns.substring(with: m.range(at: 2))
                status = "Matching \(added + 1)/\(min(matches.count, 25)): \(title)..."
                if let found = try? await VenomAPI.shared.search(query: "\(title) \(artist)", type: "songs", limit: 1).first {
                    library.addTrack(found, to: plId)
                    added += 1
                }
            }
            status = "Imported \(added) tracks into 'Spotify Import'!"
        } catch {
            status = "Could not load Spotify playlist."
        }
    }
}

struct AppleMusicImportSheet: View {
    @EnvironmentObject var library: LibraryStore
    @Environment(\.dismiss) private var dismiss

    @State private var urlInput = ""
    @State private var importing = false
    @State private var status = ""

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text("Paste a public Apple Music playlist link to import its tracks directly into a Venom playlist.")
                    .font(.system(size: 13.5))
                    .foregroundColor(VenomPalette.onSurfaceVariant)

                TextField("https://music.apple.com/.../playlist/...", text: $urlInput)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                    .padding(13)
                    .background(VenomPalette.surfaceVariant)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .foregroundColor(.white)

                Button {
                    Task { await runImport() }
                } label: {
                    HStack {
                        if importing { ProgressView().tint(.white) }
                        Text(importing ? "Importing..." : "Import Playlist")
                            .font(.system(size: 15, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(library.theme.color)
                    .clipShape(Capsule())
                }
                .disabled(importing || !urlInput.contains("music.apple.com"))

                if !status.isEmpty {
                    Text(status)
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundColor(library.theme.color)
                }
                Spacer()
            }
            .padding(20)
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Apple Music Import")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }.foregroundColor(library.theme.color)
                }
            }
        }
    }

    private func runImport() async {
        importing = true
        status = "Fetching Apple Music playlist..."
        defer { importing = false }
        guard let url = URL(string: urlInput.trimmingCharacters(in: .whitespacesAndNewlines)),
              urlInput.contains("music.apple.com") else {
            status = "Invalid Apple Music link."
            return
        }
        do {
            var request = URLRequest(url: url)
            request.setValue(
                "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15",
                forHTTPHeaderField: "User-Agent"
            )
            let (data, _) = try await URLSession.shared.data(for: request)
            let html = String(data: data, encoding: .utf8) ?? ""
            let pattern = #""name":"([^"]+)","byArtist":\{"name":"([^"]+)"#
            guard let regex = try? NSRegularExpression(pattern: pattern) else { return }
            let ns = html as NSString
            let matches = regex.matches(in: html, range: NSRange(location: 0, length: ns.length))
            if matches.isEmpty {
                status = "No tracks found (ensure the playlist is public)."
                return
            }
            library.createPlaylist(name: "Apple Music Import")
            guard let playlistId = library.playlists.first?.id else { return }
            var added = 0
            var seen = Set<String>()
            for match in matches.prefix(40) {
                guard added < 25 else { break }
                let title = ns.substring(with: match.range(at: 1))
                let artist = ns.substring(with: match.range(at: 2))
                let key = "\(title)|\(artist)"
                if !seen.insert(key).inserted { continue }
                status = "Matching \(added + 1)/\(min(matches.count, 25)): \(title)..."
                if let found = try? await VenomAPI.shared.search(query: "\(title) \(artist)", type: "songs", limit: 1).first {
                    library.addTrack(found, to: playlistId)
                    added += 1
                }
            }
            status = "Imported \(added) tracks into 'Apple Music Import'!"
        } catch {
            status = "Could not load Apple Music playlist."
        }
    }
}
struct BackupSheet: View {
    @EnvironmentObject var library: LibraryStore
    @Environment(\.dismiss) private var dismiss

    @State private var backupURL: URL?
    @State private var showImporter = false
    @State private var message = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Backup & Restore")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.white)
                    Text("Export your Favorites, Playlists, History, and Theme to Files or iCloud Drive, or restore a previous Venom backup.")
                        .font(.system(size: 13.5))
                        .foregroundColor(VenomPalette.onSurfaceVariant)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .liquidGlass(enabled: library.liquidGlass, cornerRadius: 16, tint: library.theme.color)

                if let url = backupURL {
                    ShareLink(item: url) {
                        Label("Export Backup to Files / iCloud", systemImage: "square.and.arrow.up")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(library.theme.color)
                            .clipShape(Capsule())
                    }
                }

                Button { showImporter = true } label: {
                    Label("Restore from Backup File (.json)", systemImage: "arrow.down.doc.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .liquidGlass(enabled: library.liquidGlass, cornerRadius: 24, tint: library.theme.color)
                }

                if !message.isEmpty {
                    Text(message).font(.system(size: 13.5, weight: .semibold)).foregroundColor(library.theme.color)
                }
                Spacer()
            }
            .padding(18)
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Backup & Restore")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }.foregroundColor(library.theme.color)
                }
            }
            .onAppear { backupURL = library.exportBackupFile() }
            .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json]) { res in
                if case .success(let url) = res {
                    message = library.importBackupFile(url: url) ? "Backup restored successfully!" : "Invalid backup file."
                }
            }
        }
    }
}

struct ReplaySheet: View {
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var audio: AudioEngine
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    ZStack(alignment: .bottomLeading) {
                        LinearGradient(
                            colors: [library.theme.color, library.theme.color.opacity(0.35), Color.black],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        VStack(alignment: .leading, spacing: 8) {
                            Text("VENOM REPLAY")
                                .font(.system(size: 11, weight: .heavy))
                                .tracking(1.6)
                                .foregroundColor(.white.opacity(0.8))
                            Text("\(library.totalMinutesListened) min")
                                .font(.system(size: 40, weight: .heavy))
                                .foregroundColor(.white)
                            Text("\(library.totalPlayCount) tracks played • Top Artist: \(library.topArtist)")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.white.opacity(0.85))
                        }
                        .padding(22)
                    }
                    .frame(height: 170)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))

                    VStack(alignment: .leading, spacing: 10) {
                        Text("TOP TRACKS")
                            .font(.system(size: 11, weight: .bold))
                            .tracking(1.2)
                            .foregroundColor(VenomPalette.onSurfaceVariant)
                        if library.topTracks.isEmpty {
                            Text("Play some tracks to build your Venom Replay.")
                                .font(.system(size: 14))
                                .foregroundColor(VenomPalette.onSurfaceVariant)
                                .padding(.vertical, 12)
                        } else {
                            ForEach(Array(library.topTracks.prefix(10).enumerated()), id: \.element.track.id) { idx, entry in
                                Button {
                                    audio.play(track: entry.track, inQueue: library.topTracks.map { $0.track })
                                } label: {
                                    HStack(spacing: 12) {
                                        Text("\(idx + 1)")
                                            .font(.system(size: 15, weight: .bold).monospacedDigit())
                                            .foregroundColor(library.theme.color)
                                            .frame(width: 22)
                                        ArtworkImage(url: entry.track.coverURL, cornerRadius: 8)
                                            .frame(width: 44, height: 44)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(entry.track.title).font(.system(size: 14.5, weight: .semibold)).foregroundColor(.white).lineLimit(1)
                                            Text(entry.track.displayArtist).font(.system(size: 12.5)).foregroundColor(VenomPalette.onSurfaceVariant).lineLimit(1)
                                        }
                                        Spacer()
                                        Text("\(entry.playCount)x")
                                            .font(.system(size: 12, weight: .bold))
                                            .foregroundColor(VenomPalette.onSurfaceVariant)
                                    }
                                    .padding(.vertical, 4)
                                }
                            }
                        }
                    }
                    .padding(16)
                    .background(VenomPalette.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .padding(18)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Venom Replay")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }.foregroundColor(library.theme.color)
                }
            }
        }
    }
}

struct EqualizerSheet: View {
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var audio: AudioEngine
    @Environment(\.dismiss) private var dismiss

    private let labels = ["60Hz", "230Hz", "910Hz", "3.6kHz", "14kHz"]
    private let sleepOptions = [0, 15, 30, 45, 60]

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("EQ PRESETS")
                            .font(.system(size: 11, weight: .bold))
                            .tracking(1.2)
                            .foregroundColor(VenomPalette.onSurfaceVariant)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(EQPreset.allCases) { p in
                                    let active = library.eqPreset == p
                                    Button { library.eqPreset = p } label: {
                                        Text(p.rawValue)
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundColor(active ? .white : .white.opacity(0.7))
                                            .padding(.horizontal, 14)
                                            .padding(.vertical, 8)
                                            .background(active ? library.theme.color : VenomPalette.surfaceVariant)
                                            .clipShape(Capsule())
                                    }
                                }
                            }
                        }
                        ForEach(0..<5, id: \.self) { i in
                            HStack(spacing: 12) {
                                Text(labels[i])
                                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                                    .foregroundColor(VenomPalette.onSurfaceVariant)
                                    .frame(width: 46, alignment: .leading)
                                Slider(value: $library.eqBands[i], in: -12...12, step: 1)
                                    .tint(library.theme.color)
                                Text("\(Int(library.eqBands[i]))dB")
                                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                                    .foregroundColor(.white)
                                    .frame(width: 42, alignment: .trailing)
                            }
                        }
                    }
                    .padding(16)
                    .background(VenomPalette.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("CROSSFADE")
                                .font(.system(size: 11, weight: .bold))
                                .tracking(1.2)
                                .foregroundColor(VenomPalette.onSurfaceVariant)
                            Spacer()
                            Text(library.crossfadeSeconds == 0 ? "Off" : "\(Int(library.crossfadeSeconds))s")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(library.theme.color)
                        }
                        Slider(value: $library.crossfadeSeconds, in: 0...12, step: 1)
                            .tint(library.theme.color)
                    }
                    .padding(16)
                    .background(VenomPalette.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                    VStack(alignment: .leading, spacing: 10) {
                        Text("SLEEP TIMER")
                            .font(.system(size: 11, weight: .bold))
                            .tracking(1.2)
                            .foregroundColor(VenomPalette.onSurfaceVariant)
                        HStack(spacing: 8) {
                            ForEach(sleepOptions, id: \.self) { mins in
                                let active = audio.sleepTimerMinutes == mins
                                Button { audio.setSleepTimer(minutes: mins) } label: {
                                    Text(mins == 0 ? "Off" : "\(mins)m")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundColor(active ? .white : .white.opacity(0.75))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 9)
                                        .background(active ? library.theme.color : VenomPalette.surfaceVariant)
                                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                }
                            }
                        }
                    }
                    .padding(16)
                    .background(VenomPalette.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .padding(18)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Audio & Equalizer")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }.foregroundColor(library.theme.color)
                }
            }
        }
    }
}

struct LocalAudioPicker: UIViewControllerRepresentable {
    let onPick: ([URL]) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onPick: onPick) }

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.audio, .mp3, .mpeg4Audio, .wav], asCopy: false)
        picker.allowsMultipleSelection = true
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        let onPick: ([URL]) -> Void
        init(onPick: @escaping ([URL]) -> Void) { self.onPick = onPick }
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            onPick(urls)
        }
    }
}

struct AnimatedVenomMarkView: View {
    let style: VenomIconStyle
    var size: CGFloat = 250
    var startDelay: Double = 0.18

    @State private var revealed = false
    @State private var breath = false

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color(red: 0.95, green: 0.18, blue: 0.25).opacity(0.34 * (revealed ? 1 : 0)), .clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: size * 0.62
                    )
                )
                .frame(width: size, height: size)

            Image("VenomLogo")
                .resizable()
                .scaledToFill()
                .saturation(style == .monochrome ? 0 : 1)
                .frame(width: size * 0.76, height: size * 0.76)
                .clipShape(Circle())
                .opacity(revealed ? 1 : 0)
                .scaleEffect((revealed ? 1 : 0.86) * (breath ? 1.018 : 1))
        }
        .frame(width: size, height: size)
        .onAppear {
            withAnimation(.timingCurve(0.2, 0, 0, 1, duration: 0.72).delay(startDelay)) {
                revealed = true
            }
            withAnimation(.easeInOut(duration: 2.1).repeatForever(autoreverses: true)) {
                breath = true
            }
        }
    }
}

struct VenomMarkView: View {
    let style: VenomIconStyle
    let themeColor: Color
    var size: CGFloat = 42

    @State private var breathe = false

    var body: some View {
        ZStack {
            Circle()
                .fill(RadialGradient(colors: [themeColor.opacity(0.45), .clear], center: .center, startRadius: 4, endRadius: size * 0.72))
                .frame(width: size * 1.4, height: size * 1.4)
                .scaleEffect(breathe ? 1.06 : 0.96)

            ZStack {
                Image("VenomLogo")
                    .resizable()
                    .scaledToFill()
                    .saturation(style == .monochrome ? 0 : 1)
                if let tint = style.tintColor {
                    Circle().fill(tint).blendMode(.plusLighter)
                }
            }
            .frame(width: size, height: size)
            .clipShape(Circle())
            .overlay(
                Circle().stroke(
                    LinearGradient(
                        colors: [Color.white.opacity(style == .liquidGlass ? 0.65 : 0.35), style.ringColor, Color.white.opacity(0.08)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: style == .liquidGlass ? 1.6 : 1.1
                )
            )
            .shadow(color: style.ringColor.opacity(0.45), radius: 10, y: 3)
        }
        .frame(width: size, height: size)
        .onAppear {
            withAnimation(.easeInOut(duration: 2.6).repeatForever(autoreverses: true)) {
                breathe = true
            }
        }
    }
}

struct ThemeBackdropView: View {
    let theme: VenomTheme
    var showHeroMotif: Bool = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: theme == .space
                    ? [Color(red: 0.02, green: 0.02, blue: 0.03), Color(red: 0.01, green: 0.01, blue: 0.02), .black]
                    : theme.backdropColors,
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            if theme == .space && showHeroMotif {
                GargantuaHeroView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .allowsHitTesting(false)
            }

            TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                Canvas { ctx, size in
                    switch theme {
                    case .space:
                        drawSpaceStars(ctx: &ctx, size: size, t: t)
                    case .vice:
                        drawViceScene(ctx: &ctx, size: size, t: t)
                    case .doom:
                        drawDoomScene(ctx: &ctx, size: size, t: t)
                    case .winter:
                        drawWinterScene(ctx: &ctx, size: size, t: t)
                    case .venom:
                        drawVenomScene(ctx: &ctx, size: size, t: t)
                    }
                }
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
        }
    }

    private func drawSpaceStars(ctx: inout GraphicsContext, size: CGSize, t: Double) {
        for i in 0..<85 {
            let seed = Double(i * 73 + 19)
            let x = (sin(seed * 1.37) * 0.5 + 0.5) * size.width
            let y = (cos(seed * 2.13) * 0.5 + 0.5) * size.height
            let twinkle = 0.16 + 0.45 * (sin(t * 1.2 + seed) * 0.5 + 0.5)
            let r = (i % 7 == 0) ? 1.5 : 0.85
            ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r * 2, height: r * 2)), with: .color(Color.white.opacity(twinkle)))
        }
    }

    private func drawViceScene(ctx: inout GraphicsContext, size: CGSize, t: Double) {
        let cx = size.width * 0.74
        let cy = size.height * 0.21
        let r = min(size.width, 400) * 0.22
        let sun = Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
        ctx.fill(sun, with: .linearGradient(
            Gradient(colors: [VenomTheme.vice.accent2.opacity(0.65), VenomTheme.vice.color.opacity(0.55), VenomTheme.vice.accent3.opacity(0.1)]),
            startPoint: CGPoint(x: cx, y: cy - r),
            endPoint: CGPoint(x: cx, y: cy + r)
        ))
        let step: CGFloat = 28
        let shift = CGFloat((t * 14).truncatingRemainder(dividingBy: Double(step)))
        var y = size.height * 0.24 + shift
        while y < size.height * 0.56 {
            var p = Path()
            p.move(to: CGPoint(x: 0, y: y))
            p.addLine(to: CGPoint(x: size.width, y: y))
            ctx.stroke(p, with: .color(VenomTheme.vice.accent3.opacity(0.11)), lineWidth: 0.7)
            y += step
        }
    }

    private func drawDoomScene(ctx: inout GraphicsContext, size: CGSize, t: Double) {
        let cx = size.width * 0.72
        let cy = size.height * 0.20
        let pulse = 1.0 + 0.08 * sin(t * 1.5)
        let r = min(size.width, 400) * 0.38 * pulse
        let glow = Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
        ctx.fill(glow, with: .radialGradient(
            Gradient(colors: [VenomTheme.doom.color.opacity(0.32), VenomTheme.doom.accent2.opacity(0.12), .clear]),
            center: CGPoint(x: cx, y: cy),
            startRadius: 10,
            endRadius: r
        ))
    }

    private func drawWinterScene(ctx: inout GraphicsContext, size: CGSize, t: Double) {
        let aurora = Path(ellipseIn: CGRect(x: -40, y: 20, width: size.width + 80, height: 220))
        ctx.fill(aurora, with: .radialGradient(
            Gradient(colors: [VenomTheme.winter.color.opacity(0.28), VenomTheme.winter.accent2.opacity(0.12), .clear]),
            center: CGPoint(x: size.width * 0.65, y: 120),
            startRadius: 10,
            endRadius: size.width * 0.65
        ))
        for i in 0..<42 {
            let seed = Double(i * 47 + 13)
            let x = ((sin(seed) * 0.5 + 0.5) * size.width + sin(t * 0.6 + seed) * 14).truncatingRemainder(dividingBy: size.width)
            let y = ((t * (16 + Double(i % 12)) + seed * 19).truncatingRemainder(dividingBy: Double(size.height * 0.55)))
            let r = (i % 4 == 0) ? 2.2 : 1.3
            ctx.fill(Path(ellipseIn: CGRect(x: max(0, x), y: y, width: r * 2, height: r * 2)), with: .color(Color.white.opacity(0.55)))
        }
    }

    private func drawVenomScene(ctx: inout GraphicsContext, size: CGSize, t: Double) {
        let cx = size.width * 0.78
        let cy = size.height * 0.16
        let r = min(size.width, 400) * 0.42
        let glow = Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
        ctx.fill(glow, with: .radialGradient(
            Gradient(colors: [VenomTheme.venom.color.opacity(0.28 + 0.05 * sin(t)), .clear]),
            center: CGPoint(x: cx, y: cy),
            startRadius: 8,
            endRadius: r
        ))
    }
}

struct LiquidGlassStyle: ViewModifier {
    let enabled: Bool
    let cornerRadius: CGFloat
    let tint: Color

    func body(content: Content) -> some View {
        content
            .background {
                if enabled {
                    ZStack {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(.ultraThinMaterial)
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.11), tint.opacity(0.06), Color.black.opacity(0.45)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    }
                } else {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(VenomPalette.surface)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [Color.white.opacity(enabled ? 0.28 : 0.08), Color.white.opacity(0.05), tint.opacity(enabled ? 0.22 : 0.04)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: enabled ? 0.9 : 0.6
                    )
            )
    }
}

extension View {
    func liquidGlass(enabled: Bool = true, cornerRadius: CGFloat = 18, tint: Color = .white) -> some View {
        modifier(LiquidGlassStyle(enabled: enabled, cornerRadius: cornerRadius, tint: tint))
    }
}

struct GargantuaHeroView: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color(red: 0.96, green: 0.72, blue: 0.36).opacity(0.42), Color(red: 0.52, green: 0.30, blue: 0.12).opacity(0.18), .clear],
                        center: .center,
                        startRadius: 36,
                        endRadius: 175
                    )
                )
                .frame(width: 340, height: 340)
                .blur(radius: 14)

            Circle()
                .stroke(
                    LinearGradient(
                        colors: [Color(red: 1.0, green: 0.92, blue: 0.76), Color(red: 0.92, green: 0.62, blue: 0.28).opacity(0.85), Color(red: 0.45, green: 0.25, blue: 0.10).opacity(0.35)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 18
                )
                .frame(width: 138, height: 138)
                .blur(radius: 6)

            Ellipse()
                .stroke(
                    LinearGradient(
                        colors: [.clear, Color(red: 1.0, green: 0.94, blue: 0.80), Color(red: 0.96, green: 0.70, blue: 0.34), Color(red: 0.75, green: 0.42, blue: 0.14).opacity(0.5)],
                        startPoint: .leading,
                        endPoint: .trailing
                    ),
                    lineWidth: 22
                )
                .frame(width: 320, height: 54)
                .rotationEffect(.degrees(-8))
                .blur(radius: 7)

            Ellipse()
                .stroke(
                    LinearGradient(
                        colors: [.clear, Color.white.opacity(0.95), Color(red: 1.0, green: 0.85, blue: 0.56), Color(red: 0.92, green: 0.58, blue: 0.24)],
                        startPoint: .leading,
                        endPoint: .trailing
                    ),
                    lineWidth: 5
                )
                .frame(width: 300, height: 42)
                .rotationEffect(.degrees(-8))
                .blur(radius: 1.5)

            Circle()
                .fill(Color.black)
                .frame(width: 112, height: 112)
                .overlay(
                    Circle()
                        .stroke(Color(red: 1.0, green: 0.92, blue: 0.78).opacity(0.85), lineWidth: 1.8)
                        .blur(radius: 0.8)
                )
        }
        .offset(x: 92, y: 122)
    }
}

struct PerformanceModeOverlay: View {
    @Binding var isPresented: Bool
    @Binding var selectedMode: Int
    let onOpenPerformanceSettings: () -> Void

    private let modes: [(Int, String, String, String)] = [
        (0, "Data Saver", "Less data", "plus.circle.dashed"),
        (1, "Low Power", "Saves battery", "battery.75"),
        (2, "High\nPerformance", "Smoothest", "gauge.with.dots.needle.67percent"),
    ]

    var body: some View {
        ZStack {
            Rectangle()
                .fill(.ultraThinMaterial)
                .overlay(Color.black.opacity(0.52))
                .ignoresSafeArea()
                .onTapGesture {
                    withAnimation(.easeOut(duration: 0.2)) { isPresented = false }
                }

            VStack(spacing: 22) {
                HStack(alignment: .top, spacing: 14) {
                    ForEach(modes, id: \.0) { mode in
                        let active = selectedMode == mode.0
                        Button {
                            selectedMode = mode.0
                        } label: {
                            VStack(spacing: 8) {
                                Circle()
                                    .fill(active ? Color.white.opacity(0.22) : Color.white.opacity(0.10))
                                    .frame(width: 56, height: 56)
                                    .overlay(
                                        Image(systemName: mode.3)
                                            .font(.system(size: 21, weight: .medium))
                                            .foregroundColor(.white)
                                    )
                                    .overlay(
                                        Circle().stroke(active ? Color.white.opacity(0.45) : Color.clear, lineWidth: 1.2)
                                    )
                                Text(mode.1)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(.white)
                                    .multilineTextAlignment(.center)
                                Text(mode.2)
                                    .font(.system(size: 11.5))
                                    .foregroundColor(.white.opacity(0.55))
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                }

                Button {
                    isPresented = false
                    onOpenPerformanceSettings()
                } label: {
                    HStack(spacing: 5) {
                        Text("Performance settings")
                            .font(.system(size: 14, weight: .medium))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundColor(.white.opacity(0.78))
                }
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 26)
            .background(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(Color(red: 0.11, green: 0.11, blue: 0.13).opacity(0.92))
                    .overlay(
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .stroke(Color.white.opacity(0.12), lineWidth: 0.8)
                    )
            )
            .padding(.horizontal, 36)
            .shadow(color: .black.opacity(0.55), radius: 28, y: 12)
        }
    }
}

struct VenomPassCardView: View {
    let name: String
    let theme: VenomTheme
    let iconStyle: VenomIconStyle
    var onEdit: (() -> Void)? = nil

    private var passId: String {
        let hash = abs(name.hashValue) % 100_000_000
        let digits = String(format: "%08d", hash)
        return "SNR \(digits.prefix(4)) \(digits.suffix(4))"
    }

    private var memberSince: String {
        let fmt = DateFormatter()
        fmt.dateFormat = "MMM yyyy"
        return fmt.string(from: Date()).uppercased()
    }

    var body: some View {
        ZStack {
            passBackground
            passContent
        }
        .aspectRatio(1.62, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [Color.white.opacity(0.24), Color.white.opacity(0.08), Color.white.opacity(0.05)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.9
                )
        )
        .shadow(color: .black.opacity(0.6), radius: 22, y: 10)
    }

    private var passBackground: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.06, green: 0.08, blue: 0.11),
                    Color(red: 0.12, green: 0.11, blue: 0.16),
                    Color(red: 0.05, green: 0.06, blue: 0.08),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            RadialGradient(
                colors: [Color(red: 0.56, green: 0.48, blue: 0.38).opacity(0.45), .clear],
                center: .topTrailing,
                startRadius: 10,
                endRadius: 220
            )
            RadialGradient(
                colors: [Color(red: 0.16, green: 0.34, blue: 0.36).opacity(0.24), .clear],
                center: .topLeading,
                startRadius: 10,
                endRadius: 200
            )
            Image("VenomLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 132, height: 132)
                .opacity(0.09)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
                .padding(.trailing, 14)
        }
    }

    private var passContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            passHeaderRow
            Spacer()
            passHolderRow
            Spacer()
            passFooterRow
        }
        .padding(20)
    }

    private var passHeaderRow: some View {
        HStack(spacing: 8) {
            VenomMarkView(style: iconStyle, themeColor: theme.color, size: 22)
            Text("VENOM PASS")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .tracking(1.6)
                .foregroundColor(.white.opacity(0.85))
            Spacer()
            Text(passId)
                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                .foregroundColor(.white.opacity(0.62))
        }
    }

    private var passHolderRow: some View {
        let displayHolder = name.isEmpty ? "Listener" : name
        let initial = String(displayHolder.prefix(1)).uppercased()
        return HStack(spacing: 14) {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [Color(red: 0.96, green: 0.92, blue: 0.82), Color(red: 0.64, green: 0.56, blue: 0.44)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 52, height: 52)
                .overlay(Text(initial).font(.system(size: 22, weight: .medium)).foregroundColor(.white))
                .overlay(Circle().stroke(Color.white.opacity(0.35), lineWidth: 0.8))

            VStack(alignment: .leading, spacing: 3) {
                Text("HOLDER")
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .tracking(1.4)
                    .foregroundColor(.white.opacity(0.5))
                Text(displayHolder)
                    .font(.system(size: 21, weight: .medium))
                    .foregroundColor(.white)
                    .lineLimit(1)
            }
            Spacer()
            if let onEdit {
                Button(action: onEdit) {
                    Image(systemName: "pencil")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white.opacity(0.85))
                        .frame(width: 34, height: 34)
                        .background(Color.white.opacity(0.14))
                        .clipShape(Circle())
                }
            }
        }
    }

    private func barHeight(for index: Int) -> CGFloat {
        CGFloat(7 + ((index * 7 + name.count * 3) % 15))
    }

    private var passFooterRow: some View {
        HStack(alignment: .bottom, spacing: 10) {
            HStack(spacing: 2.5) {
                ForEach(0..<30, id: \.self) { i in
                    Capsule()
                        .fill(Color.white.opacity(0.75))
                        .frame(width: 2.1, height: barHeight(for: i))
                }
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 2) {
                Text("MEMBER SINCE")
                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                    .tracking(1.0)
                    .foregroundColor(.white.opacity(0.45))
                Text(memberSince)
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(.white.opacity(0.88))
            }
        }
    }
}

struct GoogleGMark: View {
    var size: CGFloat = 18

    private let blue = Color(red: 0.259, green: 0.522, blue: 0.957)
    private let green = Color(red: 0.204, green: 0.659, blue: 0.325)
    private let yellow = Color(red: 0.984, green: 0.737, blue: 0.020)
    private let red = Color(red: 0.918, green: 0.263, blue: 0.208)

    var body: some View {
        Canvas { ctx, canvasSize in
            let s = min(canvasSize.width, canvasSize.height)
            let line = s * 0.23
            let radius = (s - line) / 2
            let center = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
            let arcs: [(Double, Double, Color)] = [
                (-40, 45, blue),
                (45, 135, green),
                (135, 215, yellow),
                (215, 320, red),
            ]
            for arc in arcs {
                var path = Path()
                path.addArc(center: center, radius: radius, startAngle: .degrees(arc.0), endAngle: .degrees(arc.1), clockwise: false)
                ctx.stroke(path, with: .color(arc.2), style: StrokeStyle(lineWidth: line, lineCap: .butt))
            }
            var bar = Path()
            bar.move(to: CGPoint(x: center.x, y: center.y))
            bar.addLine(to: CGPoint(x: center.x + radius + line / 2, y: center.y))
            ctx.stroke(bar, with: .color(blue), style: StrokeStyle(lineWidth: line, lineCap: .butt))
        }
        .frame(width: size, height: size)
    }
}

struct PressScaleButtonStyle: ButtonStyle {
    var pressedScale: CGFloat = 0.97

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? pressedScale : 1)
            .animation(.spring(response: 0.26, dampingFraction: 0.72), value: configuration.isPressed)
    }
}

private enum OnboardingColors {
    static let ink = Color(red: 0.02, green: 0.02, blue: 0.03)
    static let pill = Color(red: 0xED / 255.0, green: 0xE0 / 255.0, blue: 0xC2 / 255.0)
    static let ember = Color(red: 0.90, green: 0.15, blue: 0.20)
    static let emberDeep = Color(red: 0.42, green: 0.04, blue: 0.10)
}

private struct OnboardingReveal: ViewModifier {
    let order: Int
    let rise: CGFloat
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown ? 0 : rise)
            .onAppear {
                withAnimation(.easeOut(duration: 0.55).delay(Double(order) * 0.07)) {
                    shown = true
                }
            }
    }
}

private extension View {
    func onboardingReveal(order: Int, rise: CGFloat = 18) -> some View {
        modifier(OnboardingReveal(order: order, rise: rise))
    }
}

private struct OnboardingPill: View {
    @EnvironmentObject var library: LibraryStore

    let label: String
    var primary: Bool = true
    var enabled: Bool = true
    var leading: AnyView? = nil
    let action: () -> Void

    private var themed: Bool { library.theme != .venom }
    private var fill: Color {
        guard primary else { return Color.white.opacity(0.16) }
        return themed ? library.theme.color : .white
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                if let leading { leading }
                Text(label)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(primary ? .black : .white)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(fill)
            .clipShape(Capsule())
            .opacity(enabled ? 1 : 0.4)
        }
        .buttonStyle(PressScaleButtonStyle())
        .disabled(!enabled)
    }
}

struct OnboardingView: View {
    @EnvironmentObject var library: LibraryStore
    @State private var step = 0
    @State private var nameInput = ""
    @State private var showAccount = false
    @State private var showThemePicker = true
    @State private var emberAnchor: CGFloat = 0.82
    @State private var tilt: Double = -3
    @State private var forward = true

    private let nameLimit = 40

    var body: some View {
        GeometryReader { geo in
            ZStack {
                OnboardingColors.ink.ignoresSafeArea()
                backdrop(size: geo.size)

                ZStack {
                    switch step {
                    case 0:
                        welcomeStep
                    case 1:
                        nameStep
                    default:
                        connectStep
                    }
                }
                .id(step)
                .transition(.asymmetric(
                    insertion: .opacity.combined(with: .offset(x: forward ? geo.size.width / 3 : -geo.size.width / 3)),
                    removal: .opacity.combined(with: .offset(x: forward ? -geo.size.width / 3 : geo.size.width / 3))
                ))

                VStack {
                    topControls
                    Spacer()
                }
            }
        }
        .onAppear {
            nameInput = library.displayName
        }
        .sheet(isPresented: $showAccount) {
            AccountSheet().environmentObject(library)
        }
    }

    private func backdrop(size: CGSize) -> some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let anchor = emberAnchor + 0.08 * CGFloat(sin(t * 0.45))
            let radius = size.width * 0.95
            ZStack {
                Circle()
                    .fill(RadialGradient(
                        colors: [OnboardingColors.ember.opacity(0.42), OnboardingColors.emberDeep.opacity(0.22), .clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: radius
                    ))
                    .frame(width: radius * 2, height: radius * 2)
                    .position(x: size.width * anchor, y: size.height * (0.16 + 0.05 * CGFloat(sin(t * 0.9))))
                LinearGradient(
                    colors: [.clear, .clear, OnboardingColors.ink.opacity(0.9)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    private var topControls: some View {
        HStack {
            Spacer()
            HStack(spacing: 6) {
                if showThemePicker {
                    ForEach(VenomTheme.allCases) { item in
                        let active = library.theme == item
                        Button {
                            withAnimation(.easeInOut(duration: 0.25)) { library.theme = item }
                        } label: {
                            Circle()
                                .fill(LinearGradient(colors: [item.color, item.accent2, item.accentDeep], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 36, height: 36)
                                .overlay(Circle().stroke(active ? Color.white : Color.clear, lineWidth: 2))
                        }
                        .buttonStyle(.plain)
                    }
                }
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        showThemePicker.toggle()
                    }
                } label: {
                    Image(systemName: "paintpalette.fill")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundColor(.white.opacity(0.9))
                        .frame(width: 36, height: 36)
                }
                .buttonStyle(.plain)
            }
            .padding(.leading, showThemePicker ? 8 : 0)
            .padding(.trailing, 4)
            .padding(.vertical, 4)
            .background(Color.white.opacity(0.10))
            .clipShape(Capsule())
            .overlay(Capsule().stroke(Color.white.opacity(0.16), lineWidth: 0.5))
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private var appVersionLabel: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "2.1.67"
        return "VENOM · V\(version)"
    }

    private var welcomeStep: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                Spacer().frame(height: 36)
                Text(appVersionLabel)
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .tracking(1.6)
                    .foregroundColor(.white.opacity(0.55))
                    .onboardingReveal(order: 0, rise: 12)

                Spacer()
                HStack {
                    Spacer()
                    AnimatedVenomMarkView(style: library.iconStyle, size: 250)
                        .onboardingReveal(order: 0, rise: 24)
                    Spacer()
                }
                Spacer()

                Text("Welcome to")
                    .font(.system(size: 30, weight: .bold))
                    .tracking(-0.6)
                    .foregroundColor(.white.opacity(0.72))
                    .onboardingReveal(order: 1)
                Text("Venom")
                    .font(.system(size: 84, weight: .heavy))
                    .tracking(-3.6)
                    .foregroundColor(.white)
                    .onboardingReveal(order: 2, rise: 26)
                Text("Millions of songs, lyrics that move with them, and a library that is yours.")
                    .font(.system(size: 17))
                    .lineSpacing(3)
                    .foregroundColor(.white.opacity(0.66))
                    .padding(.top, 10)
                    .onboardingReveal(order: 3)
                Spacer().frame(height: 30)
            }
            .padding(.horizontal, 28)
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
            .onTapGesture { go(1) }

            VStack(spacing: 0) {
                OnboardingPill(label: "Get started") { go(1) }
                Text("TAP ANYWHERE TO BEGIN")
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .tracking(1.5)
                    .foregroundColor(.white.opacity(0.4))
                    .frame(maxWidth: .infinity)
                    .padding(.top, 12)
                Spacer().frame(height: 16)
            }
            .padding(.horizontal, 28)
        }
    }

    private var nameStep: some View {
        let trimmed = nameInput.trimmingCharacters(in: .whitespacesAndNewlines)
        return VStack(alignment: .leading, spacing: 0) {
            Spacer().frame(height: 48)
            Text("Make it yours")
                .font(.system(size: 40, weight: .bold))
                .tracking(-1.2)
                .foregroundColor(.white)
            Text("Your name goes on your Venom Pass.")
                .font(.system(size: 17))
                .foregroundColor(.white.opacity(0.66))
                .padding(.top, 8)

            Spacer(minLength: 12)

            VenomPassCardView(
                name: trimmed.isEmpty ? "Listener" : trimmed,
                theme: library.theme,
                iconStyle: library.iconStyle
            )
            .rotationEffect(.degrees(tilt))
            .onboardingReveal(order: 1, rise: 40)

            Spacer(minLength: 12)

            Text("What should we call you?")
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(.white.opacity(0.78))
                .padding(.leading, 4)
            TextField("Your name", text: $nameInput)
                .font(.system(size: 26, weight: .medium))
                .tracking(-0.6)
                .foregroundColor(.white)
                .padding(.horizontal, 24)
                .frame(height: 64)
                .background(Color.white.opacity(0.14))
                .clipShape(Capsule())
                .padding(.top, 12)
                .onChange(of: nameInput) { value in
                    if value.count > nameLimit {
                        nameInput = String(value.prefix(nameLimit))
                        return
                    }
                    withAnimation(.spring(response: 0.22, dampingFraction: 0.4)) {
                        tilt = value.count % 2 == 0 ? -1.6 : -4.4
                    }
                    Task { @MainActor in
                        try? await Task.sleep(nanoseconds: 120_000_000)
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.5)) { tilt = -3 }
                    }
                }
            Text("Friends see this when you Listen Together. You can change it later in Settings.")
                .font(.system(size: 13))
                .foregroundColor(.white.opacity(0.5))
                .padding(.horizontal, 4)
                .padding(.top, 10)
            Spacer().frame(height: 24)
            OnboardingPill(label: "Next", enabled: !trimmed.isEmpty) {
                library.displayName = trimmed
                if library.session != nil {
                    finishOnboarding()
                } else {
                    go(2)
                }
            }
            Spacer().frame(height: 16)
        }
        .padding(.horizontal, 28)
    }

    private var connectStep: some View {
        let holder = nameInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let shownName = holder.isEmpty ? "Listener" : holder
        return VStack(alignment: .leading, spacing: 0) {
            Spacer().frame(height: 16)
            Button { go(1) } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 40, height: 40)
                    .background(Color.white.opacity(0.16))
                    .clipShape(Circle())
            }
            .buttonStyle(PressScaleButtonStyle())

            Spacer().frame(height: 20)

            if !holder.isEmpty {
                Text("HELLO, \(shownName.uppercased()).")
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .tracking(1.4)
                    .foregroundColor(library.theme.accent2)
                Spacer().frame(height: 8)
            }

            Text("Connect your YouTube account")
                .font(.system(size: 40, weight: .bold))
                .tracking(-1.2)
                .fixedSize(horizontal: false, vertical: true)
                .foregroundColor(.white)
                .onboardingReveal(order: 0, rise: 14)
            Text("Bring your library, playlists and mixes with you, and start a Listen Together party with friends.")
                .font(.system(size: 17))
                .lineSpacing(3)
                .foregroundColor(.white.opacity(0.72))
                .padding(.top, 14)
                .onboardingReveal(order: 1, rise: 12)

            Spacer(minLength: 12)

            VenomPassCardView(name: shownName, theme: library.theme, iconStyle: library.iconStyle)
                .scaleEffect(0.86)
                .rotationEffect(.degrees(4))
                .onboardingReveal(order: 1, rise: 60)

            Spacer(minLength: 12)

            OnboardingPill(label: "Sign in with Google", leading: AnyView(GoogleGMark(size: 20))) {
                showAccount = true
            }
            OnboardingPill(label: "Skip sign in", primary: false) {
                finishOnboarding()
            }
            .padding(.top, 12)
            Spacer().frame(height: 16)
        }
        .padding(.horizontal, 28)
    }

    private func go(_ next: Int) {
        forward = next > step
        withAnimation(.timingCurve(0.2, 0, 0, 1, duration: 0.46)) {
            step = next
            emberAnchor = next == 0 ? 0.82 : (next == 1 ? 0.25 : 0.7)
        }
    }

    private func finishOnboarding() {
        let clean = nameInput.trimmingCharacters(in: .whitespacesAndNewlines)
        if !clean.isEmpty { library.displayName = clean }
        withAnimation(.easeInOut(duration: 0.3)) {
            library.onboardingCompleted = true
        }
    }
}

struct PasteImportSheet: View {
    @EnvironmentObject var library: LibraryStore
    @Environment(\.dismiss) private var dismiss

    let title: String
    let subtitle: String

    @State private var text = ""
    @State private var playlistName = ""
    @State private var busy = false
    @State private var done = 0
    @State private var total = 0

    private var lines: [String] {
        text.split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                Text(subtitle)
                    .font(.system(size: 13.5))
                    .foregroundColor(VenomPalette.onSurfaceVariant)

                TextField("Playlist name", text: $playlistName)
                    .padding(13)
                    .background(VenomPalette.surfaceVariant)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .foregroundColor(.white)

                TextEditor(text: $text)
                    .font(.system(size: 14, design: .monospaced))
                    .scrollContentBackground(.hidden)
                    .padding(10)
                    .frame(maxWidth: .infinity, minHeight: 190)
                    .background(VenomPalette.surfaceVariant)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                if busy && total > 0 {
                    ProgressView(value: Double(done), total: Double(total))
                        .tint(library.theme.color)
                }

                Button {
                    Task { await run() }
                } label: {
                    Text(busy ? "Importing \(done)/\(total)…" : "Import")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(library.theme.color.opacity(busy ? 0.5 : 1))
                        .clipShape(Capsule())
                }
                .disabled(busy || lines.isEmpty)

                Spacer()
            }
            .padding(18)
            .background(Color.black.ignoresSafeArea())
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }.foregroundColor(library.theme.color)
                }
            }
        }
    }

    private func run() async {
        busy = true
        total = lines.count
        done = 0
        var found: [VenomTrack] = []
        for line in lines {
            if let hit = (try? await VenomAPI.shared.search(query: line, type: "songs", limit: 1))?.first {
                found.append(hit)
            }
            done += 1
        }
        let cleanName = playlistName.trimmingCharacters(in: .whitespacesAndNewlines)
        library.createPlaylist(name: cleanName.isEmpty ? title : cleanName)
        if let created = library.playlists.first {
            for track in found {
                library.addTrack(track, to: created.id)
            }
        }
        busy = false
        dismiss()
    }
}

struct LyricsShareSheet: View {
    @EnvironmentObject var audio: AudioEngine
    @EnvironmentObject var library: LibraryStore
    @Environment(\.dismiss) private var dismiss

    @State private var selectedIndices: [Int] = []
    @State private var renderedImage: UIImage?

    private var selectedLines: [String] {
        selectedIndices.sorted().compactMap { idx in
            guard idx >= 0 && idx < audio.syncedLyrics.count else { return nil }
            return audio.syncedLyrics[idx].text
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                shareCardView
                    .padding(.horizontal, 20)
                    .padding(.top, 8)

                if !audio.syncedLyrics.isEmpty {
                    Text("Tap up to 4 lyric lines to include")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundColor(VenomPalette.onSurfaceVariant)

                    List {
                        ForEach(Array(audio.syncedLyrics.enumerated()), id: \.element.id) { idx, line in
                            let isPicked = selectedIndices.contains(idx)
                            Button {
                                if isPicked {
                                    selectedIndices.removeAll { $0 == idx }
                                } else if selectedIndices.count < 4 {
                                    selectedIndices.append(idx)
                                }
                                renderCard()
                            } label: {
                                HStack {
                                    Text(line.text)
                                        .font(.system(size: 14, weight: isPicked ? .bold : .regular))
                                        .foregroundColor(isPicked ? library.theme.color : .white)
                                    Spacer()
                                    if isPicked {
                                        Image(systemName: "checkmark.circle.fill").foregroundColor(library.theme.color)
                                    }
                                }
                            }
                            .listRowBackground(VenomPalette.surface)
                        }
                    }
                    .scrollContentBackground(.hidden)
                }

                if let img = renderedImage {
                    ShareLink(
                        item: Image(uiImage: img),
                        preview: SharePreview(audio.currentTrack?.title ?? "Venom Lyrics", image: Image(uiImage: img))
                    ) {
                        Label("Share Lyrics Card", systemImage: "square.and.arrow.up")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(library.theme.color)
                            .clipShape(Capsule())
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 12)
                }
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Share Lyrics")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }.foregroundColor(library.theme.color)
                }
            }
            .onAppear {
                if selectedIndices.isEmpty, let active = audio.activeLyricIndex() {
                    selectedIndices = [active]
                }
                renderCard()
            }
        }
    }

    private var shareCardView: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                ArtworkImage(url: audio.currentTrack?.coverURL, cornerRadius: 8)
                    .frame(width: 42, height: 42)
                VStack(alignment: .leading, spacing: 2) {
                    Text(audio.currentTrack?.title ?? "Venom")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                    Text(audio.currentTrack?.displayArtist ?? "")
                        .font(.system(size: 12.5))
                        .foregroundColor(.white.opacity(0.72))
                        .lineLimit(1)
                }
                Spacer()
                Image("VenomLogo")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 24, height: 24)
                    .clipShape(Circle())
            }

            VStack(alignment: .leading, spacing: 6) {
                let lines = selectedLines.isEmpty ? ["Listening on Venom"] : selectedLines
                ForEach(lines, id: \.self) { line in
                    Text(line)
                        .font(.system(size: 20, weight: .heavy))
                        .foregroundColor(.white)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            HStack {
                Text("VENOM MUSIC")
                    .font(.system(size: 10, weight: .bold).monospaced())
                    .tracking(1.6)
                    .foregroundColor(.white.opacity(0.6))
                Spacer()
                Text("venom.mom")
                    .font(.system(size: 10, weight: .semibold).monospaced())
                    .foregroundColor(.white.opacity(0.5))
            }
        }
        .padding(20)
        .background(
            LinearGradient(
                colors: [library.theme.color.opacity(0.75), library.theme.backdropColors[0], Color.black],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Color.white.opacity(0.18), lineWidth: 1))
    }

    @MainActor
    private func renderCard() {
        let renderer = ImageRenderer(content: shareCardView.frame(width: 360))
        renderer.scale = 3.0
        renderedImage = renderer.uiImage
    }
}

struct PlaylistPickerSheet: View {
    @EnvironmentObject var library: LibraryStore
    @Environment(\.dismiss) private var dismiss

    let track: VenomTrack
    @State private var newName = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                HStack(spacing: 10) {
                    TextField("New playlist name...", text: $newName)
                        .padding(12)
                        .background(VenomPalette.surfaceVariant)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .foregroundColor(.white)
                    Button("Create") {
                        library.createPlaylist(name: newName)
                        if let first = library.playlists.first {
                            library.addTrack(track, to: first.id)
                        }
                        newName = ""
                        dismiss()
                    }
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(library.theme.color)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                .padding(.horizontal, 18)
                .padding(.top, 10)

                List {
                    ForEach(library.playlists) { pl in
                        Button {
                            library.addTrack(track, to: pl.id)
                            dismiss()
                        } label: {
                            HStack {
                                Text(pl.name).font(.system(size: 15, weight: .semibold)).foregroundColor(.white)
                                Spacer()
                                Text("\(pl.tracks.count) tracks").font(.system(size: 12.5)).foregroundColor(VenomPalette.onSurfaceVariant)
                            }
                        }
                        .listRowBackground(VenomPalette.surface)
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Add to Playlist")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }.foregroundColor(library.theme.color)
                }
            }
        }
    }
}

struct DownloadManagerSheet: View {
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var audio: AudioEngine
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(library.downloads.count) Offline Tracks")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(.white)
                        Text(String(format: "%.1f MB stored on iPhone", library.downloadsSizeMB))
                            .font(.system(size: 13))
                            .foregroundColor(VenomPalette.onSurfaceVariant)
                    }
                    Spacer()
                    if !library.downloads.isEmpty {
                        Button("Clear All") { library.clearDownloads() }
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundColor(.red)
                    }
                }
                .padding(16)
                .liquidGlass(enabled: library.liquidGlass, cornerRadius: 16, tint: library.theme.color)
                .padding(.horizontal, 18)
                .padding(.top, 8)

                if library.downloads.isEmpty {
                    Spacer()
                    Text("No downloaded tracks yet.")
                        .font(.system(size: 14.5))
                        .foregroundColor(VenomPalette.onSurfaceVariant)
                    Spacer()
                } else {
                    List {
                        ForEach(library.downloads) { track in
                            HStack(spacing: 12) {
                                ArtworkImage(url: track.coverURL, cornerRadius: 8).frame(width: 44, height: 44)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(track.title).font(.system(size: 14.5, weight: .semibold)).foregroundColor(.white).lineLimit(1)
                                    Text(track.displayArtist).font(.system(size: 12.5)).foregroundColor(VenomPalette.onSurfaceVariant).lineLimit(1)
                                }
                                Spacer()
                                Button { audio.play(track: track, inQueue: library.downloads) } label: {
                                    Image(systemName: "play.fill").foregroundColor(library.theme.color)
                                }
                                Button { library.removeDownload(track) } label: {
                                    Image(systemName: "trash").foregroundColor(.red.opacity(0.85))
                                }
                            }
                            .listRowBackground(VenomPalette.surface)
                        }
                    }
                    .scrollContentBackground(.hidden)
                }
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Downloads")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }.foregroundColor(library.theme.color)
                }
            }
        }
    }
}
