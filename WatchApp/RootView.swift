import SwiftUI

struct RootView: View {
    @EnvironmentObject private var library: LibraryStore

    var body: some View {
        NavigationStack {
            SoundboardView()
        }
        .task {
            if library.shouldAutoSync {
                await library.sync()
            }
        }
    }
}
