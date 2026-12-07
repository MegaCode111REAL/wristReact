import AppIntents
import AVFoundation
import Foundation

struct WristReactSoundEntity: AppEntity, Identifiable {
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Sound")
    static var defaultQuery = WristReactSoundQuery()

    let id: String
    let name: String
    let audio: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "(name)")
    }
}

struct WristReactSoundQuery: EntityStringQuery {
    func entities(for identifiers: [String]) async throws -> [WristReactSoundEntity] {
        let byID = Dictionary(uniqueKeysWithValues: Self.availableSounds().map { ($0.id, $0) })
        return identifiers.compactMap { byID[$0] }
    }

    func suggestedEntities() async throws -> [WristReactSoundEntity] {
        Self.availableSounds()
    }

    func entities(matching string: String) async throws -> [WristReactSoundEntity] {
        let query = string.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
        return Self.availableSounds().filter {
            $0.name.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current).contains(query)
        }
    }

    private static func availableSounds() -> [WristReactSoundEntity] {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let manifest = documents
            .appendingPathComponent("SoundLibrary", isDirectory: true)
            .appendingPathComponent("sounds.json")

        let pages: [SoundPage]
        if let data = try? Data(contentsOf: manifest),
           let library = try? JSONDecoder().decode(SoundLibrary.self, from: data) {
            pages = library.pages
        } else {
            pages = LibraryStore.builtInLibrary.pages
        }

        return pages.flatMap(\.sounds).map {
            WristReactSoundEntity(id: $0.id, name: $0.name, audio: $0.audio)
        }
    }
}

struct PlayWristReactSoundIntent: AppIntent {
    static var title: LocalizedStringResource = "Play a wristReact Sound"
    static var description = IntentDescription("Plays a sound from your wristReact soundboard.")
    static var openAppWhenRun = true

    @Parameter(title: "Sound")
    var sound: WristReactSoundEntity

    init() {}

    func perform() async throws -> some IntentResult & ProvidesDialog {
        try await SiriSoundPlayer.shared.play(sound)
        return .result(dialog: "Playing \(sound.name).")
    }
}

struct WristReactShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: PlayWristReactSoundIntent(),
            phrases: [
                "Sound \(\\.$sound) in \\(.applicationName)",
                "Play \(\\.$sound) in \\(.applicationName)",
                "In \\(.applicationName), sound \(\\.$sound)"
            ],
            shortTitle: "Play a Sound",
            systemImageName: "waveform"
        )
    }
}

@MainActor
private final class SiriSoundPlayer: NSObject, AVAudioPlayerDelegate, AVSpeechSynthesizerDelegate {
    static let shared = SiriSoundPlayer()

    private var audioPlayer: AVAudioPlayer?
    private let speechSynthesizer = AVSpeechSynthesizer()
    private var sessionIsActive = false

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

    func play(_ sound: WristReactSoundEntity) async throws {
        stopCurrentPlayback()

        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback, mode: .default, options: [])
        try session.setActive(true)
        sessionIsActive = true

        if sound.audio.hasPrefix("builtin:") {
            let key = String(sound.audio.dropFirst("builtin:".count))
            guard let clip = builtInPhrases[key] else {
                finishAudioSession()
                throw IntentError("That built-in sound is unavailable.")
            }

            let utterance = AVSpeechUtterance(string: clip.text)
            utterance.voice = AVSpeechSynthesisVoice(language: "en-AU") ?? AVSpeechSynthesisVoice(language: "en-US")
            utterance.pitchMultiplier = clip.pitch
            utterance.rate = clip.rate
            speechSynthesizer.delegate = self
            speechSynthesizer.speak(utterance)
            return
        }

        guard GitHubClient.isSafeAssetPath(sound.audio) else {
            finishAudioSession()
            throw IntentError("That sound has an invalid file path.")
        }

        let fileURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("SoundLibrary", isDirectory: true)
            .appendingPathComponent(sound.audio)

        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            finishAudioSession()
            throw IntentError("That sound isn't downloaded. Open wristReact and sync your library first.")
        }

        do {
            audioPlayer = try AVAudioPlayer(contentsOf: fileURL)
            audioPlayer?.delegate = self
            audioPlayer?.volume = 1
            audioPlayer?.prepareToPlay()
            guard audioPlayer?.play() == true else {
                finishAudioSession()
                throw IntentError("The watch couldn't start that sound.")
            }
        } catch let error as IntentError {
            throw error
        } catch {
            finishAudioSession()
            throw IntentError("Couldn't play that sound: \(error.localizedDescription)")
        }
    }

    private func stopCurrentPlayback() {
        audioPlayer?.stop()
        audioPlayer = nil
        speechSynthesizer.stopSpeaking(at: .immediate)
        finishAudioSession()
    }

    private func finishAudioSession() {
        guard sessionIsActive else { return }
        sessionIsActive = false
        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        audioPlayer = nil
        finishAudioSession()
    }

    func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
        audioPlayer = nil
        finishAudioSession()
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        finishAudioSession()
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        finishAudioSession()
    }
}

private struct IntentError: LocalizedError {
    let message: String

    init(_ message: String) {
        self.message = message
    }

    var errorDescription: String? { message }
}
