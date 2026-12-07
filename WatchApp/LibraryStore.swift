import Foundation
import SwiftUI

@MainActor
final class LibraryStore: ObservableObject {
    @Published private(set) var library: SoundLibrary?
    @Published var repositoryInput: String
    @Published var branch: String
    @Published var token: String
    @Published var isSyncing = false
    @Published var status = "Built-in soundboard ready"
    @Published var errorMessage: String?
    @Published var lastSynced: Date?

    private let defaults = UserDefaults.standard
    private let libraryFolder: URL

    static let builtInLibrary = SoundLibrary(
        version: 1,
        name: "wristReact Classics",
        pages: [
            SoundPage(id: "builtin-reactions", name: "Reactions", sounds: [
                SoundItem(id: "builtin-bruh", name: "Bruh", audio: "builtin:bruh", icon: "symbol:face.dashed"),
                SoundItem(id: "builtin-oh-my-god", name: "Oh My God", audio: "builtin:oh-my-god", icon: "symbol:exclamationmark.bubble"),
                SoundItem(id: "builtin-what-the-hell", name: "What the Hell", audio: "builtin:what-the-hell", icon: "symbol:questionmark.bubble"),
                SoundItem(id: "builtin-hee-hee", name: "Hee Hee", audio: "builtin:hee-hee", icon: "symbol:face.smiling"),
                SoundItem(id: "builtin-no-way", name: "No Way", audio: "builtin:no-way", icon: "symbol:hand.raised"),
                SoundItem(id: "builtin-wow", name: "Wow", audio: "builtin:wow", icon: "symbol:sparkles")
            ]),
            SoundPage(id: "builtin-chaos", name: "Chaos", sounds: [
                SoundItem(id: "builtin-alarm", name: "Alarm", audio: "builtin:alarm", icon: "symbol:alarm"),
                SoundItem(id: "builtin-brain-fart", name: "Brain Fart", audio: "builtin:brain-fart", icon: "symbol:brain.head.profile"),
                SoundItem(id: "builtin-oof", name: "Oof", audio: "builtin:oof", icon: "symbol:bolt"),
                SoundItem(id: "builtin-gasp", name: "Gasp", audio: "builtin:gasp", icon: "symbol:wind"),
                SoundItem(id: "builtin-laugh", name: "Laugh", audio: "builtin:laugh", icon: "symbol:face.smiling.inverse"),
                SoundItem(id: "builtin-dramatic", name: "Dramatic", audio: "builtin:dramatic", icon: "symbol:theatermasks")
            ]),
            SoundPage(id: "builtin-misc", name: "Misc", sounds: [
                SoundItem(id: "builtin-suspense", name: "Suspense", audio: "builtin:suspense", icon: "symbol:hourglass"),
                SoundItem(id: "builtin-victory", name: "Victory", audio: "builtin:victory", icon: "symbol:trophy"),
                SoundItem(id: "builtin-fail", name: "Fail", audio: "builtin:fail", icon: "symbol:xmark.circle"),
                SoundItem(id: "builtin-silence", name: "Awkward Silence", audio: "builtin:silence", icon: "symbol:moon.zzz"),
                SoundItem(id: "builtin-bruh-again", name: "Bruh Again", audio: "builtin:bruh-again", icon: "symbol:arrow.counterclockwise"),
                SoundItem(id: "builtin-lets-go", name: "Let's Go", audio: "builtin:lets-go", icon: "symbol:flame")
            ])
        ]
    )

    var pages: [SoundPage] { library?.pages ?? Self.builtInLibrary.pages }
    var libraryName: String { library?.name ?? Self.builtInLibrary.name }
    var shouldAutoSync: Bool {
        guard !repositoryInput.isEmpty else { return false }
        guard let lastSynced else { return true }
        return Date().timeIntervalSince(lastSynced) > 6 * 60 * 60
    }

    init() {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        libraryFolder = documents.appendingPathComponent("SoundLibrary", isDirectory: true)
        repositoryInput = UserDefaults.standard.string(forKey: "library.repository") ?? ""
        branch = UserDefaults.standard.string(forKey: "library.branch") ?? "main"
        token = KeychainStore.readToken()
        loadCachedLibrary()
    }

    func configure(repository: String, branch: String, token: String) {
        let newRepository = repository.trimmingCharacters(in: .whitespacesAndNewlines)
        let newBranch = branch.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "main" : branch.trimmingCharacters(in: .whitespacesAndNewlines)
        if newRepository != repositoryInput || newBranch != self.branch {
            library = nil
            lastSynced = nil
            defaults.removeObject(forKey: "library.lastSynced")
        }
        repositoryInput = newRepository
        self.branch = newBranch
        self.token = token.trimmingCharacters(in: .whitespacesAndNewlines)
        defaults.set(repositoryInput, forKey: "library.repository")
        defaults.set(self.branch, forKey: "library.branch")
        KeychainStore.saveToken(self.token)
        status = repositoryInput.isEmpty ? "Built-in soundboard ready" : "Repository saved"
        errorMessage = nil
    }

    func sync() async {
        guard !isSyncing else { return }
        let pieces = repositoryInput.split(separator: "/", omittingEmptySubsequences: false)
        guard pieces.count == 2 else {
            errorMessage = WristReactError.invalidRepository.localizedDescription
            return
        }

        let owner = String(pieces[0])
        let repository = String(pieces[1])
        isSyncing = true
        errorMessage = nil
        status = "Checking GitHub…"
        defer { isSyncing = false }

        do {
            let manifestData = try await GitHubClient.fetchManifest(
                owner: owner,
                repository: repository,
                branch: branch,
                token: token
            )
            let decoded: SoundLibrary
            do {
                decoded = try JSONDecoder().decode(SoundLibrary.self, from: manifestData)
            } catch {
                throw WristReactError.invalidManifest(error.localizedDescription)
            }

            guard decoded.version == 1 else {
                throw WristReactError.invalidManifest("Unsupported version. Expected version 1.")
            }
            guard !decoded.pages.isEmpty else {
                throw WristReactError.invalidManifest("Add at least one page.")
            }

            var ids = Set<String>()
            for page in decoded.pages {
                guard page.sounds.count <= 6 else {
                    throw WristReactError.invalidManifest("Page “\\(page.name)” has more than six sounds.")
                }
                for sound in page.sounds {
                    guard ids.insert(sound.id).inserted else {
                        throw WristReactError.invalidManifest("Duplicate sound ID: \\(sound.id).")
                    }
                    guard GitHubClient.isSafeAssetPath(sound.audio),
                          GitHubClient.isSafeAssetPath(sound.icon) else {
                        throw WristReactError.invalidAssetPath
                    }
                }
            }

            try FileManager.default.createDirectory(at: libraryFolder, withIntermediateDirectories: true)
            let allSounds = decoded.pages.flatMap(\\.sounds)
            let total = allSounds.count * 2
            var completed = 0

            for sound in allSounds {
                for assetPath in [sound.audio, sound.icon] {
                    let assetData = try await GitHubClient.downloadAsset(
                        path: assetPath,
                        owner: owner,
                        repository: repository,
                        branch: branch,
                        token: token
                    )
                    let destination = try localURL(for: assetPath)
                    try FileManager.default.createDirectory(
                        at: destination.deletingLastPathComponent(),
                        withIntermediateDirectories: true
                    )
                    try assetData.write(to: destination, options: .atomic)
                    completed += 1
                    status = total == 0 ? "Finishing…" : "Downloading \\(completed)/\\(total)"
                }
            }

            try manifestData.write(to: libraryFolder.appendingPathComponent("sounds.json"), options: .atomic)
            library = decoded
            lastSynced = Date()
            defaults.set(lastSynced, forKey: "library.lastSynced")
            status = "\\(decoded.name) · Synced"
        } catch {
            errorMessage = error.localizedDescription
            status = library == nil ? "Built-in sounds available · Sync failed" : "Sync failed"
        }
    }

    func localURL(for path: String) throws -> URL {
        guard GitHubClient.isSafeAssetPath(path) else { throw WristReactError.invalidAssetPath }
        return libraryFolder.appendingPathComponent(path)
    }

    private func loadCachedLibrary() {
        lastSynced = defaults.object(forKey: "library.lastSynced") as? Date
        let manifest = libraryFolder.appendingPathComponent("sounds.json")
        guard let data = try? Data(contentsOf: manifest),
              let decoded = try? JSONDecoder().decode(SoundLibrary.self, from: data) else {
            status = "Built-in soundboard ready"
            return
        }
        library = decoded
        status = "\\(decoded.name) · Offline"
    }
}
