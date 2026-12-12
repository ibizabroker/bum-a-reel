# Bum a Reel

A macOS menu bar app that opens Instagram Reels in a black panel growing out of the MacBook notch. YouTube Shorts and TikTok are planned.

Requires macOS 26 or later. Not affiliated with Instagram, YouTube or TikTok.

## Install

1. Download the latest `BumAReel-<version>.dmg` from the Releases page.
2. Open it and drag Bum a Reel to Applications.
3. The app is ad-hoc signed, not notarized, so macOS blocks the first launch. Either open System Settings, Privacy & Security, and click **Open Anyway**, or run:

```sh
xattr -dr com.apple.quarantine "/Applications/Bum a Reel.app"
```

## Build from source

```sh
brew install xcodegen
xcodegen generate
open BumAReel.xcodeproj
```

Or build a release with `scripts/build-release.sh`. It writes `build/BumAReel-<version>.dmg`, `build/BumAReel-<version>.zip` and `build/appcast.xml`.

## Release

1. Raise `MARKETING_VERSION` in `project.yml`. Sparkle compares this version.
2. Run `scripts/build-release.sh`. It signs the zip with the Sparkle EdDSA key in your login keychain, so macOS may ask once for keychain access.
3. Create a GitHub release tagged `v<version>` and attach the DMG, the zip and `appcast.xml`. The app reads the feed from the latest release.
