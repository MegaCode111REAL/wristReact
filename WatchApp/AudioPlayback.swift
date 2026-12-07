import AVFoundation
import Combine
import Foundation
import WatchKit

@MainActor
final class AudioPlayback: ObservableObject {
    @Published private(set) var playingID: String?
    @Published private(set) var playbackError: String?

    private var localPlayer: AVAudioPlayer?
    private let speechSynthesizer = AVSpeechSynthesizer()

    private let builtInPhrases: [String: (text: String, pitch: Float, rate: Float)] = [
        "bruh": ("Bruh.", 0.62, 0.43),
        "oh-my-god": ("Oh my God!", 1.12, 0.52),
        "what-the-hell": ("What the hell?", 0.92, 0.5),
        "hee-hee": ("Hee hee!", 1.65, 0.58),
        "no-way": ("No way!", 1.28, 0.54),
        "wow": ("Wow!", 1.35, 0.48),
        "alarm": ("Alarm! Alarm!", 1.0, 0.48),
        "brain-fart": ("Brain fart!", 0.82, 0.48),
        "oof": ("Oof!", 0.72, 0.46),
        "gasp": ("Gasp!", 1.8, 0.55),
        "laugh": ("Ha ha ha!", 1.45, 0.62),
        "dramatic": ("Dun dun duuun!", 0.78, 0.5),
        "suspense": ("Something is happening...", 0.78, 0.38),
        "victory": ("Victory!", 1.22, 0.58),
        "fail": ("Failure.", 0.72, 0.42),
        "silence": ("Well... this is awkward.", 0.9, 0.4),
        "bruh-again": ("Bruh. Bruh.", 0.58, 0.44),
        "lets-go": ("Let's go!", 1.32, 0.62)
    ]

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

    func playBuiltIn(audioPath: String, id: String, volume: Double = 1) {
        guard audioPath.hasPrefix("builtin:") else {
            showError("This built-in sound identifier is invalid.")
            return
        }
        let key = String(audioPath.dropFirst("builtin:".count))
        guard let clip = builtInPhrases[key] else {
            showError("This built-in sound isn't available.")
            return
        }

        stop()
        prepareAudioSession()
        let utterance = AVSpeechUtterance(string: clip.text)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-AU") ?? AVSpeechSynthesisVoice(language: "en-US")
        utterance.pitchMultiplier = clip.pitch
        utterance.rate = clip.rate
        utterance.volume = Float(min(1, max(0, volume)))
        speechSynthesizer.speak(utterance)
        playingID = id
        playbackError = nil
        WKInterfaceDevice.current().play(key == "alarm" ? .notification : .click)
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
        speechSynthesizer.stopSpeaking(at: .immediate)
        playingID = nil
    }
}
