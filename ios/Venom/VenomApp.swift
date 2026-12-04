import AVFoundation
import SwiftUI

@main
struct VenomApp: App {
    @StateObject private var library = LibraryStore()
    @StateObject private var audio = AudioEngine()
    @StateObject private var party = PartyEngine()

    init() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [])
        try? session.setActive(true)
    }

    var body: some Scene {
        WindowGroup {
            VenomRootView()
                .environmentObject(audio)
                .environmentObject(library)
                .environmentObject(party)
                .preferredColorScheme(.dark)
                .onAppear {
                    audio.library = library
                    party.audio = audio
                }
        }
    }
}
