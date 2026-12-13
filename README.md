# Bum a Reel

A macOS menu bar app that opens Instagram Reels in a black panel growing out of the MacBook notch. YouTube Shorts and TikTok are planned.

Requires macOS 15 or later. Not affiliated with Instagram, YouTube or TikTok.

## Install

With Homebrew:

```sh
brew tap ibizabroker/bum-a-reel https://github.com/ibizabroker/bum-a-reel
brew install --cask ibizabroker/bum-a-reel/bum-a-reel
```

Or download the latest `BumAReel-<version>.dmg` from the Releases page, open it and drag Bum a Reel to Applications.

The app is ad-hoc signed, not notarized, so macOS blocks the first launch. Either open System Settings, Privacy & Security, and click **Open Anyway**, or run:

```sh
xattr -dr com.apple.quarantine "/Applications/Bum a Reel.app"
```

Sparkle installs later updates without this step.

## Build from source

```sh
brew install xcodegen
xcodegen generate
open BumAReel.xcodeproj
```

Or build a release with `scripts/build-release.sh`. It writes `build/BumAReel-<version>.dmg`, `build/BumAReel-<version>.zip` and `build/appcast.xml`.

## Release

1. Raise `MARKETING_VERSION` in `project.yml` and merge it to `main`.
2. Push the tag `v<version>`. The release workflow tests, builds, publishes the DMG, the zip and `appcast.xml`, and opens a PR that bumps the cask.

The workflow signs the appcast with the `SPARKLE_ED_PRIVATE_KEY` repository secret. To build a release locally, run `scripts/build-release.sh`, which signs with the key in your login keychain.
