import AVFoundation
import SwiftUI

@main
struct VenomApp: App {
    init() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [])
        try? session.setActive(true)
    }

    var body: some Scene {
        WindowGroup {
            VenomRootView()
                .preferredColorScheme(.dark)
        }
    }
}
