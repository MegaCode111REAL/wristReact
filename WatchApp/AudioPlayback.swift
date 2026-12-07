import AVFoundation
import Foundation
import WatchKit

@MainActor
final class AudioPlayback: ObservableObject {
    @Published private(set) var playingID: String?
    @Published private(set) var playbackError: String?

    private var localPlayer: AVAudioPlayer?
    private var streamPlayer: AVPlayer?

    private func prepareAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            playbackError = error.localizedDescription
        }
    }

    func playLocal(url: URL, id: String) {
        stop()
        prepareAudioSession()
        do {
            localPlayer = try AVAudioPlayer(contentsOf: url)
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

    func playStream(url: URL, id: String) {
        stop()
        prepareAudioSession()
        let player = AVPlayer(url: url)
        streamPlayer = player
        playingID = id
        playbackError = nil
        player.play()
        WKInterfaceDevice.current().play(.click)
    }

    func stop() {
        localPlayer?.stop()
        localPlayer = nil
        streamPlayer?.pause()
        streamPlayer = nil
        playingID = nil
    }
}
