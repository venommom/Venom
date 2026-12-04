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
