<p align="center">
  <img src="BumAReel/Assets.xcassets/AppIcon.appiconset/icon_256x256@2x.png" width="144" alt="Bum a Reel app icon">
</p>

<h1 align="center">Bum a Reel</h1>

<p align="center">
  Instagram Reels, TikTok and YouTube Shorts in a panel that drops out of the MacBook notch.<br>
  Press ⌃⌥R to open it.
</p>

<p align="center">
  <a href="https://ibizabroker.github.io/bum-a-reel/">Website</a> ·
  <a href="#install">Install</a> ·
  <a href="#features">Features</a> ·
  <a href="#privacy">Privacy</a> ·
  <a href="#build-from-source">Build from source</a>
</p>

<p align="center">
  <a href="https://github.com/ibizabroker/bum-a-reel/releases"><img src="https://img.shields.io/github/v/release/ibizabroker/bum-a-reel?label=release" alt="Latest release"></a>
  <a href="https://github.com/ibizabroker/bum-a-reel/actions/workflows/ci.yml"><img src="https://github.com/ibizabroker/bum-a-reel/actions/workflows/ci.yml/badge.svg?branch=main&event=push" alt="CI status"></a>
  <a href="#install"><img src="https://img.shields.io/badge/macOS-15%2B%20Apple%20Silicon-black" alt="macOS 15 and newer, Apple Silicon"></a>
  <a href="LICENSE"><img src="https://img.shields.io/github/license/ibizabroker/bum-a-reel" alt="License: MIT"></a>
</p>

Bum a Reel is a macOS menu bar app that plays Instagram Reels, TikTok and YouTube Shorts in a black panel growing out of the MacBook notch. Try a demo on the [website](https://ibizabroker.github.io/bum-a-reel/).

Requires macOS 15 or later on Apple Silicon.

## Install

With Homebrew:

```sh
brew tap ibizabroker/tap
brew trust ibizabroker/tap
brew install --cask bum-a-reel
```

Or download the latest `BumAReel-<version>.dmg` from the [Releases page](https://github.com/ibizabroker/bum-a-reel/releases), open it and drag Bum a Reel to Applications.

The app is ad-hoc signed, not notarized, so macOS blocks the first launch. Either open System Settings, Privacy & Security, and click **Open Anyway**, or run:

```sh
xattr -dr com.apple.quarantine "/Applications/Bum a Reel.app"
```

<p align="center">
  <img src=".github/assets/open-anyway.png" width="496" alt="Privacy & Security settings with the Bum a Reel was blocked message and its Open Anyway button highlighted">
</p>

Sparkle installs later updates without this step.

## Features

- Watch Instagram Reels, TikTok or YouTube Shorts. Switch between them with the buttons beside the panel, or press ⌘1, ⌘2 or ⌘3.
- Press ⌃⌥R to open or close the panel on the screen under the pointer.
- Press J or ↓ for the next reel and K or ↑ for the previous one.
- Press Space to pause or play, and M to mute. The app remembers the mute choice.
- Press Escape or click outside the panel to close it.
- Change any of these keys, except Escape and the arrows, under **Controls** in Settings.
- Choose a Small, Medium or Large panel in Settings.
- The app starts when you log in to your Mac. To stop that, turn off **Launch at login** in Settings.
- After the panel stays closed for 15 minutes, the app unloads the feed to free its memory.
- Sparkle checks for updates and installs them.

## Privacy

- Bum a Reel is not affiliated with Instagram, TikTok or YouTube.
- The app has no analytics, telemetry or crash reporting.
- The app runs in the macOS App Sandbox.
- You log in on each service's own login page inside the panel. YouTube uses Google's login page. Each source keeps its session in its own WebKit data store on your Mac, which no other source can read. To remove a session, open Settings and click **Log out & clear data** next to that source.
- Each source stays on its own sites: instagram.com, tiktok.com, or youtube.com and google.com. Links to other sites open in your default browser.
- Sparkle reads the update feed from this repository's GitHub releases.

## Build from source

```sh
brew install xcodegen
xcodegen generate
open BumAReel.xcodeproj
```

Or build a release with `scripts/build-release.sh`. It writes `build/BumAReel-<version>.dmg`, `build/BumAReel-<version>.zip` and `build/appcast.xml`.

## Release

1. Raise `MARKETING_VERSION` in `project.yml` and merge it to `main`.
2. Push the tag `v<version>`. The release workflow tests, builds, publishes the DMG, the zip and `appcast.xml`, and updates the cask in [ibizabroker/homebrew-tap](https://github.com/ibizabroker/homebrew-tap).

The workflow signs the appcast with the `SPARKLE_ED_PRIVATE_KEY` repository secret and pushes to the tap with the `TAP_DEPLOY_KEY` deploy key. To build a release locally, run `scripts/build-release.sh`, which signs with the key in your login keychain.

## License

[MIT](LICENSE)
