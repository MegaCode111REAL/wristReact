import AVFoundation
import Combine
import Foundation
import WatchKit

@MainActor
final class AudioPlayback: ObservableObject {
    @Published private(set) var playingID: String?
    @Published private(set) var playbackError: String?

    private var localPlayer: AVAudioPlayer?

    private func prepareAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            playbackError = error.localizedDescription
        }
    }

    func playLocal(url: URL, id: String, volume: Double = 1) {
        stop()
        prepareAudioSession()
        do {
            localPlayer = try AVAudioPlayer(contentsOf: url)
            localPlayer?.volume = Float(min(1, max(0, volume)))
            localPlayer?.prepareToPlay()
            guard localPlayer?.play() == true else {
                playbackError = "The watch couldn't start this sound."
                return
            }
            playingID = id
            playbackError = nil
            WKInterfaceDevice.current().play(.click)
        } catch {
            playbackError = error.localizedDescription
        }
    }

    func showError(_ message: String) {
        playbackError = message
    }

    func clearError() {
        playbackError = nil
    }

    func stop() {
        localPlayer?.stop()
        localPlayer = nil
        playingID = nil
    }
}
