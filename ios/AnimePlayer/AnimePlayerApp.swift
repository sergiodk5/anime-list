import AVFoundation
import SwiftUI

@main
struct AnimePlayerApp: App {
    init() {
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
    }

    var body: some Scene {
        WindowGroup {
            PlayerScreen()
        }
    }
}
