import SwiftUI

@main
struct wristReactApp: App {
    @StateObject private var library = LibraryStore()
    @StateObject private var audio = AudioPlayback()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(library)
                .environmentObject(audio)
                .tint(Color(red: 0.38, green: 0.57, blue: 1.0))
        }
    }
}
