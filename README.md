# wristReact

A watch-only Apple Watch soundboard powered by GitHub repositories.

## Features

- Native SwiftUI Apple Watch app with a 2-column × 3-row sound grid.
- Swipe between sound pages.
- Download sounds and PNG icons directly to the watch.
- Offline playback for your own GitHub library.
- Public repositories work without a GitHub token; private repositories accept a fine-grained token.
- Browser-based editor for managing pages, sounds, audio uploads and icons.
- SVG icons are converted to PNG by the editor so the watch can render them without a web view.

## Repository layout

```text
WatchApp/                 Native watchOS app source
web-editor/               Browser-based GitHub library editor
sample-library/           Example sound library manifest
.github/workflows/        watchOS build and editor deployment workflows
project.yml               XcodeGen project definition
```

## Sound library format

A library repository must contain a sounds.json file at its root. See sample-library/sounds.json for the format.

Paths in the manifest are relative to the repository root. Keep audio files reasonably small for watch storage and network downloads. Icons should be PNG. The web editor accepts PNG and SVG; SVG uploads are rasterised to PNG before being committed.

Each page contains up to six sounds. The watch lays them out in two columns and three rows.

## Using the watch app

1. Install wristReact on the Apple Watch.
2. Open Settings inside wristReact.
3. Enter a public repository as owner/repository.
4. Optionally enter a GitHub fine-grained personal access token for a private repository. Grant only Contents: read for that repository.
5. Tap Sync. Once downloaded, your personal sounds work offline.

The app does not require an iPhone companion app. It uses watchOS networking directly.

## Using the web editor

The editor is deployed by GitHub Actions. One-time setup:

1. Open this repository's Settings → Pages.
2. Set the build and deployment source to **GitHub Actions**.
3. Push a change to web-editor/ (or manually run the Deploy wristReact editor workflow).
4. Open https://megacode111real.github.io/wristReact/.

To edit a library:

1. Enter your library repository and branch.
2. Create a fine-grained GitHub personal access token with Contents: read and write access to that repository.
3. Paste the token into the editor. It is kept in memory only and is not saved to browser storage.
4. Load the existing library, add pages and sounds, choose audio and PNG/SVG icons, then save.

The editor commits media first and updates sounds.json last, so the manifest does not point to files that have not uploaded yet. The GitHub Contents API is used; keep uploads under 20 MB each.

## External sound catalogues

This build focuses on sounds that you own or have permission to use in your own GitHub library. It does not include open-ended third-party sound catalogue search or downloads.

## Build

The project is generated with XcodeGen. On a Mac with Xcode installed:

```bash
brew install xcodegen
xcodegen generate
xcodebuild -project wristReact.xcodeproj -scheme wristReact -destination 'generic/platform=watchOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

To install on a real Apple Watch, open the generated project in Xcode, select your Apple Developer team for signing, select the watch as the run destination, and run. Distribution through TestFlight or the App Store requires an Apple Developer account and App Store Connect setup.

## Family Setup

wristReact is designed as an independent watch-only app and does not depend on Watch Connectivity or an iPhone app for login, library downloads or playback. Family Setup availability still depends on Apple's device, account, region, age and managed-watch restrictions. Test installation on the specific managed watch before relying on it.

## Privacy and security

- GitHub tokens entered on the watch are stored in the watch app's Keychain.
- The web editor keeps its token in memory only.
- Never put a GitHub token in sounds.json, a public repository, or source code.
- Public libraries need no token.
- Downloaded sounds and icons are stored in the app's private container on the watch.
