import SwiftUI

@main
struct wristReactApp: App {
    @StateObject private var library = LibraryStore()
    @StateObject private var audio = AudioPlayback()
    @StateObject private var favoriteSounds = FavoriteSoundStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(library)
                .environmentObject(audio)
                .environmentObject(favoriteSounds)
                .tint(Color(red: 0.38, green: 0.57, blue: 1.0))
        }
    }
}
