import ImageIO
import SwiftUI
import WatchKit

struct SoundboardView: View {
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var audio: AudioPlayback

    var body: some View {
        Group {
            if library.pages.isEmpty {
                emptyLibrary
            } else {
                TabView {
                    ForEach(library.pages) { page in
                        pageView(page)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .automatic))
            }
        }
        .navigationTitle(library.libraryName)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                NavigationLink {
                    MyInstantsView()
                } label: {
                    Image(systemName: "waveform.badge.magnifyingglass")
                }
                .accessibilityLabel("MyInstants")
            }
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink {
                    SettingsView()
                } label: {
                    Image(systemName: "gearshape")
                }
                .accessibilityLabel("Settings")
            }
        }
        .alert("Playback problem", isPresented: Binding(
            get: { audio.playbackError != nil },
            set: { if !$0 { audio.clearError() } }
        )) {
            Button("OK", role: .cancel) { audio.clearError() }
        } message: {
            Text(audio.playbackError ?? "")
        }
    }

    private var emptyLibrary: some View {
        VStack(spacing: 9) {
            Image(systemName: "waveform")
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(.blue)
            Text("Your soundboard")
                .font(.headline)
            Text(library.status)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            if library.isSyncing {
                ProgressView()
            } else {
                Button("Connect a library") {
                    WKInterfaceDevice.current().play(.click)
                }
                .buttonStyle(.borderedProminent)
                NavigationLink("Settings") {
                    SettingsView()
                }
            }
            if let error = library.errorMessage {
                Text(error)
                    .font(.caption2)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.horizontal, 8)
    }

    private func pageView(_ page: SoundPage) -> some View {
        VStack(spacing: 5) {
            Text(page.name)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 7), GridItem(.flexible(), spacing: 7)], spacing: 7) {
                ForEach(page.sounds) { sound in
                    SoundTile(sound: sound)
                }
                ForEach(0..<max(0, 6 - page.sounds.count), id: \.self) { _ in
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.white.opacity(0.035))
                        .frame(height: 55)
                        .overlay {
                            Image(systemName: "plus")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                }
            }
            .padding(.horizontal, 2)
            .frame(maxHeight: .infinity)
        }
        .padding(.horizontal, 5)
        .padding(.top, 3)
    }
}

private struct SoundTile: View {
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var audio: AudioPlayback
    let sound: SoundItem

    var body: some View {
        Button {
            do {
                let url = try library.localURL(for: sound.audio)
                guard FileManager.default.fileExists(atPath: url.path) else {
                    throw WristReactError.missingLocalFile
                }
                audio.playLocal(url: url, id: sound.id)
            } catch {
                // The alert is shown by the parent for playback errors.
                WKInterfaceDevice.current().play(.failure)
            }
        } label: {
            VStack(spacing: 3) {
                icon
                    .frame(width: 31, height: 31)
                Text(sound.name)
                    .font(.system(size: 9, weight: .medium))
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.75)
                    .foregroundStyle(.primary)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 55)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(audio.playingID == sound.id ? Color.blue.opacity(0.28) : Color.white.opacity(0.075))
            )
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .stroke(audio.playingID == sound.id ? Color.blue.opacity(0.8) : Color.white.opacity(0.06), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Play \(sound.name)")
        .accessibilityHint("Plays this sound from the watch")
    }

    @ViewBuilder
    private var icon: some View {
        if let url = try? library.localURL(for: sound.icon),
           let source = CGImageSourceCreateWithURL(url as CFURL, nil),
           let cgImage = CGImageSourceCreateImageAtIndex(source, 0, nil) {
            Image(decorative: cgImage, scale: 1)
                .resizable()
                .scaledToFit()
        } else {
            Image(systemName: "waveform")
                .font(.system(size: 23, weight: .medium))
                .foregroundStyle(.blue)
        }
    }
}
