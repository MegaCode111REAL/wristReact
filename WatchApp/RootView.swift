import SwiftUI

struct RootView: View {
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var audio: AudioPlayback
    @EnvironmentObject private var favoriteSounds: FavoriteSoundStore
    @State private var selectedPageID: String?

    var body: some View {
        NavigationStack {
            SoundboardView(selectedPageID: $selectedPageID)
        }
        .task {
            if library.shouldAutoSync {
                await library.sync()
            }
            if selectedPageID == nil {
                selectedPageID = library.pages.first?.id
            }
        }
        .onOpenURL { url in
            guard url.scheme == "wristreact",
                  url.host == "favorite",
                  let slot = Int(url.pathComponents.last ?? ""),
                  (1...6).contains(slot) else { return }
            Task {
                if library.pages.isEmpty && !library.repositoryInput.isEmpty {
                    await library.sync()
                }
                guard let favorite = favoriteSounds.favorite(for: slot) else { return }
                guard let page = library.pages.first(where: { $0.sounds.contains(where: { $0.id == favorite.id }) }) else {
                    audio.showError("This favourite is no longer in your library. Sync your sounds and set it again.")
                    return
                }
                guard let sound = page.sounds.first(where: { $0.id == favorite.id }) else { return }
                selectedPageID = page.id
                if sound.audio.hasPrefix("builtin:") {
                    audio.playBuiltIn(audioPath: sound.audio, id: sound.id, volume: favoriteSounds.widgetPlayVolume)
                    return
                }
                do {
                    let fileURL = try library.localURL(for: sound.audio)
                    guard FileManager.default.fileExists(atPath: fileURL.path) else {
                        throw WristReactError.missingLocalFile
                    }
                    audio.playLocal(url: fileURL, id: sound.id, volume: favoriteSounds.widgetPlayVolume)
                } catch {
                    audio.showError(error.localizedDescription)
                }
            }
        }
    }
}
