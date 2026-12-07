import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var library: LibraryStore
    @State private var repository = ""
    @State private var branch = "main"
    @State private var token = ""

    var body: some View {
        Form {
            Section("GitHub library") {
                TextField("owner/repository", text: $repository)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                TextField("Branch", text: $branch)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                SecureField("GitHub token (private repos)", text: $token)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                Text("Public repositories need no token. For a private repository, use a fine-grained token with Contents: Read access to this repository only.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Section {
                Button {
                    library.configure(repository: repository, branch: branch, token: token)
                    Task { await library.sync() }
                } label: {
                    HStack {
                        if library.isSyncing {
                            ProgressView()
                        }
                        Text(library.isSyncing ? "Syncing…" : "Save and sync")
                    }
                    .frame(maxWidth: .infinity)
                }
                .disabled(library.isSyncing || repository.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                Button("Sync now") {
                    Task { await library.sync() }
                }
                .disabled(library.isSyncing || repository.isEmpty)
            }

            Section("Status") {
                Text(library.status)
                    .font(.caption)
                if let error = library.errorMessage {
                    Text(error)
                        .font(.caption2)
                        .foregroundStyle(.red)
                }
                if let lastSynced = library.lastSynced {
                    Text("Last sync: \(lastSynced.formatted(date: .abbreviated, time: .shortened))")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            Section("About") {
                Text("wristReact is a watch-only app. It downloads your library directly from GitHub and keeps your personal sounds on this watch for offline playback.")
                    .font(.caption2)
                Text("The GitHub token is stored in the watch's Keychain.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Settings")
        .onAppear {
            repository = library.repositoryInput
            branch = library.branch
            token = library.token
        }
    }
}
