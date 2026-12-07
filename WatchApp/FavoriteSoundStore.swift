import Combine
import Foundation
import WidgetKit

@MainActor
final class FavoriteSoundStore: ObservableObject {
    static let appGroupID = "group.com.megacode111real.wristreact"
    private let defaults = UserDefaults(suiteName: appGroupID)
    private let favoritesKey = "widget.favoriteSounds"
    private let volumeKey = "widget_play_vol"

    @Published private(set) var favorites: [WidgetFavoriteSnapshot] = []
    @Published var widgetPlayVolume: Double {
        didSet {
            defaults?.set(min(1, max(0, widgetPlayVolume)), forKey: volumeKey)
        }
    }
    @Published var errorMessage: String?

    init() {
        if let saved = defaults?.data(forKey: favoritesKey),
           let decoded = try? JSONDecoder().decode([WidgetFavoriteSnapshot].self, from: saved) {
            favorites = decoded
        } else {
            favorites = []
        }
        widgetPlayVolume = defaults?.object(forKey: volumeKey) as? Double ?? 0.8
    }

    func favorite(for slot: Int) -> WidgetFavoriteSnapshot? {
        favorites.first { $0.slot == slot }
    }

    func setFavorite(_ sound: SoundItem, page: SoundPage, slot: Int, library: LibraryStore) {
        guard (1...6).contains(slot) else { return }
        do {
            let filename = sound.audio.hasPrefix("builtin:") ? "" : "favorite-\\(slot).png"
            if !sound.audio.hasPrefix("builtin:") {
                let source = try library.localURL(for: sound.icon)
                let folder = try widgetAssetsFolder()
                let destination = folder.appendingPathComponent(filename)
                guard FileManager.default.fileExists(atPath: source.path) else {
                    throw WristReactError.missingLocalFile
                }
                if FileManager.default.fileExists(atPath: destination.path) {
                    try FileManager.default.removeItem(at: destination)
                }
                try FileManager.default.copyItem(at: source, to: destination)
            }

            let snapshot = WidgetFavoriteSnapshot(
                slot: slot,
                id: sound.id,
                name: sound.name,
                audio: sound.audio,
                iconFilename: filename,
                pageID: page.id,
                pageName: page.name
            )
            favorites.removeAll { $0.slot == slot }
            favorites.append(snapshot)
            save()
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func removeFavorite(slot: Int) {
        favorites.removeAll { $0.slot == slot }
        if let folder = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Self.appGroupID)?
            .appendingPathComponent("WidgetAssets", isDirectory: true) {
            try? FileManager.default.removeItem(at: folder.appendingPathComponent("favorite-\\(slot).png"))
        }
        save()
    }

    private func widgetAssetsFolder() throws -> URL {
        guard let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Self.appGroupID) else {
            throw NSError(domain: "wristReact", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "The wristReact App Group isn't available. Check the App Group capability for both watch targets."
            ])
        }
        let folder = container.appendingPathComponent("WidgetAssets", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(favorites) else { return }
        defaults?.set(data, forKey: favoritesKey)
        WidgetCenter.shared.reloadAllTimelines()
    }
}
