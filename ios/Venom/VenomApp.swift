import AVFoundation
import SwiftUI

@main
struct VenomApp: App {
    @StateObject private var library = LibraryStore()
    @StateObject private var audio = AudioEngine()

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
                .preferredColorScheme(.dark)
                .onAppear {
                    audio.library = library
                }
        }
    }
}
