# wristReact

A watch-only Apple Watch soundboard powered by GitHub repositories.

## Features

- Built-in wristReact Classics soundboard available immediately on first launch, with no account, repository or internet connection required.
- Three built-in pages: Reactions, Chaos and Misc, including Bruh, Oh My God, What the Hell, Hee Hee, Alarm, Brain Fart, Oof, Gasp, Laugh, Dramatic, Victory, Fail and more.
- Built-in spoken clips are generated on-device with Apple's speech synthesis, with tuned pitch and speed; no third-party sound files are bundled.
- Native SwiftUI Apple Watch app with a 2-column × 3-row sound grid.
- Swipe between sound pages.
- Download sounds and PNG icons directly to the watch.
- Offline playback for your own GitHub library.
- Six dedicated favourite-sound widgets, each showing its saved sound name and custom icon.
- Tapping a favourite widget opens wristReact, plays that sound at the configured widget volume, and selects the page containing it.
- Favourite widgets support circular and rectangular watchOS complication families.
- Public repositories work without a GitHub token; private repositories accept a fine-grained token.
- Browser-based editor for managing pages, sounds, audio uploads and icons.
- SVG icons are converted to PNG by the editor so the watch can render them without a web view.

## Repository layout

```text
WatchApp/                 Native watchOS app source
WidgetExtension/          watchOS WidgetKit extension
Shared/                   Data shared by the app and widgets
web-editor/               Browser-based GitHub library editor
sample-library/           Example sound library manifest
.github/workflows/        watchOS build and editor deployment workflows
project.yml               XcodeGen project definition
```

## Sound library format

After the first save, a library repository contains a sounds.json file at its root. The web editor creates this manifest automatically when you connect an empty repository, so you do not need to add placeholder files or folders first. See sample-library/sounds.json for the format.

Paths in the manifest are relative to the repository root. Keep audio files reasonably small for watch storage and network downloads. Icons should be PNG. The web editor accepts PNG and SVG; SVG uploads are rasterised to PNG before being committed.

Each page contains up to six sounds. The watch lays them out in two columns and three rows.

## Using the watch app

1. Install wristReact on the Apple Watch.
2. The built-in Classics soundboard is ready immediately. You can play it without configuring anything.
3. To use your own library, open Settings inside wristReact.
4. Enter a public repository as owner/repository.
5. Optionally enter a GitHub fine-grained personal access token for a private repository. Grant only Contents: read for that repository.
6. Tap Sync. Once downloaded, your personal sounds work offline.

The app does not require an iPhone companion app. It uses watchOS networking directly.

## Siri voice control

wristReact exposes an App Shortcut for playing sounds by name. After installing or updating the watch app, try:

- “Siri, sound Bruh in wristReact”
- “Siri, play Alarm in wristReact”
- “Siri, in wristReact, sound Brain Fart”

Siri can resolve names from the built-in soundboard or the currently synced GitHub library. Custom sounds must already be downloaded to the watch. The action opens wristReact and starts playback directly on the watch.

wristReact uses the playback audio-session category while a sound is playing, then deactivates its audio session when playback finishes so other audio can resume. watchOS does not provide third-party apps with a public API to switch Silent Mode or Theater Mode off and restore their previous settings. Those system modes are therefore left unchanged; actual audibility remains subject to watchOS settings and output routing.

## Favourite sound widgets

1. Open a soundboard page.
2. Press and hold a sound tile.
3. Choose **Set as Favourite**, then choose slot 1–6.
4. Open watchOS widget/complication customisation and add the matching **Favourite Sound 1–6** widget.
5. In wristReact Settings → Favourite widgets, adjust **Widget playback volume** (the setting key is widget_play_vol).

Each slot is its own widget, so you can add any combination of your six favourites to supported watch faces. The widget itself displays the sound's actual custom icon and name. Tapping it opens the watch app, plays the locally stored audio at the configured widget volume, and navigates to that sound's page. Built-in favourites use a standard waveform widget icon and are spoken by the watch when tapped.

The watch app and widget extension share their favourite metadata and icon files through the group.com.megacode111real.wristreact App Group. The App Group entitlement must be enabled for both targets in the Apple Developer account and in the provisioning profile when signing for a physical watch. WidgetKit controls when timelines refresh; wristReact requests an immediate refresh after a favourite is changed.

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
4. Connect an existing GitHub repository. If it has no sounds.json, the editor creates a blank starter library automatically, including support for repositories with no commits yet.
5. Add pages with your own names, upload audio and optional PNG/SVG icons, name each sound, and choose its page. You can rename pages, move sounds between pages, reorder them, and remove items before saving.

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
