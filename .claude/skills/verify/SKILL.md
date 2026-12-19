---
name: verify
description: This skill should be used to prove a Bum a Reel change works in the real macOS app the way a user would, by building it, opening the notch panel, and driving Instagram Reels, TikTok and YouTube Shorts with real keys, trackpad flicks, clicks and Accessibility, with screenshots and feed URLs as evidence. Use it for "verify", "check it in the app", "run the app", "does the panel/feed/flick/login/settings work", and before calling any change to BumAReel/ done.
---

# Verify Bum a Reel

Bum a Reel is a menu bar app. Its surface is a notch panel holding one WKWebView per source (Instagram Reels, TikTok, YouTube Shorts), plus a menu bar icon, a Settings window and a global hotkey. Everything here goes through one script:

```bash
V=.claude/skills/verify/scripts/verify   # from the repo root of the checkout under test
```

Run `$V` with no arguments for usage. `$V sizes` measures logged-out TikTok screens at every panel size in a scratch web view; see [TikTok sizes](features/tiktok-sizes.md). `$V sizes youtube` does the same for YouTube Shorts; see [YouTube sizes](features/youtube-sizes.md). `$V drive …` compiles `scripts/drive.swift` into `build/verify/drive` on first use.

## Safety rules

The user's real accounts live in this app. Breaking one of these rules costs them more than a failed verification.

- Never log out, clear website data, or delete the persistent `WKWebsiteDataStore(forIdentifier:)` stores. The user is logged in to Instagram. `drive press` refuses "Log out" and "clear data".
- Never type credentials or log in to any account. Showing the login page is as far as a run goes.
- Never click or type into system dialogs (keychain, permissions, Sparkle's install prompt).
- Never leave a dev build registered as a login item. Builds under `/Build/Products/` skip the first-launch default. Do not turn on "Launch at login" in Settings; `drive press` refuses it.
- Never run `sfltool dumpbtm`. It hangs.
- Run one copy at a time. All copies share the bundle id `com.ibizabroker.bumareel`, its settings, and the hotkey ⌃⌥R. `launch` quits other dev builds and refuses while the user's installed copy runs. One verifier per machine at a time.
- Quit the app when done unless told to leave it running. `quit` also restores the snapshot of `panelSize`, `selectedSource`, `muted`, `shortcutBindings` and the global shortcut that `launch` took.

## Launch

```bash
$V build                         # xcodegen + Release build into build/TestDD (about 20 s warm)
$V launch                        # quits dev copies, snapshots settings, opens the panel, waits for a feed
$V launch -BumAReelIdleUnloadSeconds 20   # extra launch arguments pass through
```

`launch` passes `-BumAReelOpenOnLaunch YES`, which opens the panel on the notched display at launch. It returns once the panel is on screen and a web view reports a URL, then prints `drive status`. Unit tests: `$V test` (the same command CI runs).

## Doctor

Run `$V doctor` first, and again whenever anything looks off. It fails unless exactly one copy runs and it is this checkout's build. It prints `STALE` when sources changed after the build, and `PINNED` when the app was launched with `-panelSize`, `-selectedSource` or `-muted`. Such an argument overrides the stored setting until the app quits, so Settings seems to do nothing. `launch` refuses them. It also prints Accessibility and event-posting permission, the displays with their `screencapture -D` numbers, the panel window, and the shown feed URL. When Accessibility reads `NOT TRUSTED`, stop and tell the user. Granting it is their call.

## Drive

| Command | User action it stands for |
|---|---|
| `drive toggle` | Press ⌃⌥R. Opens on the display under the mouse. |
| `drive status-click` | Click the menu bar icon (toggles the panel). |
| `drive menu "Settings…"` / `"Check for Updates…"` | Right-click the menu bar icon and choose an item. |
| `drive focus` | Click the shown source's side button, which changes nothing. Run it before keys. |
| `drive key j` / `up` / `space` / `esc` / `cmd+1` / `ctrl+opt+u` and so on | Press a letter, digit, comma, space, esc, an arrow, tab or return, with `cmd+`, `ctrl+`, `opt+` or `shift+` in front. |
| `drive flick next` / `prev` `[count]` | Flick two fingers on the trackpad over the video. |
| `drive press "<label>"` | Click a native control through Accessibility: `Instagram Reels`, `TikTok`, `YouTube Shorts`, `Log in`, `Settings`. |
| `drive click X Y` | Click a point in global top-left coordinates. |
| `drive url` | Print the shown feed's URL (the web area's `AXURL`). |
| `drive url --changed-from "$U" [--timeout 8]` | Wait until the URL differs from `$U`, then print it. Fails on timeout. |
| `drive wait open` / `closed` / `feed` `[seconds]` | Wait for the panel state or for a feed URL. |
| `drive inset [min max]` | Check the action column's edge sits `min` to `max` pt (default 8 to 14) from the panel's right edge. Fails otherwise. |
| `drive shot FILE.png [--display \| --window ID]` | Capture the panel window, the whole display it is on, or any window `drive windows` lists. |
| `drive ax [depth]` / `drive windows` | List labelled Accessibility elements, or every app window with its on-screen state. |
| `drive edges` | Check the shown page fits the panel: no wider than it, no control past a side. Fails otherwise. |

How input really reaches the app:

- Posted keys go to the key window. The panel is a non-activating panel, so it can take keys while another app stays frontmost. Run `drive focus` before `drive key` whenever something else may have been clicked since the panel opened.
- Feed keys work only on a feed page with focus outside text fields. They are the bindings in Settings, Controls: J, K, Space and M by default, and ↑ ↓ always. ⌘1, ⌘2 and ⌘3 switch sources by default. Bare digits never do.
- Posted keys reach the frontmost app. The panel takes them without activating the app, but the Settings window does not, so click its title bar first.
- A flick is a phased, continuous scroll with a momentum tail. A plain wheel event does not reproduce a trackpad, so never prove flick behavior with one.
- Any click outside the panel closes it, including `drive menu` and `drive status-click`.
- When a posted click on a side button seems to do nothing, use `drive press`.

## Evidence

Write proof into `$($V out)` (`$TMPDIR/bum-a-reel-verify`, or `$VERIFY_OUT`). It sits outside the checkout, so `quit` and worktree removal leave it in place. A proof includes the following:

- The URL before and after each feed action. A changed `AXURL` proves the feed moved. A screenshot alone does not.
- A `drive shot` of the resulting state. Read the PNG to confirm it shows what you claim.
- Side effects through a second view. For a source switch, read `defaults read com.ibizabroker.bumareel selectedSource`. For "remembered across relaunch", run `$V quit --keep-state`, then `$V launch`, then `drive url`.
- Real user paths only. Never call JavaScript in the page, write defaults to fake a state the UI should reach, or use a plain wheel event as a flick.

## Cleanup

```bash
$V quit          # quits dev copies by pid and restores the settings snapshot
ls "$($V out)"   # the evidence is still there
```

Use `$V quit --keep-state` only between the two halves of a relaunch test. Finish with a plain `quit`. A crashed run leaves the snapshot in `~/Library/Caches/bum-a-reel-verify/state`. The next `launch` keeps it and the next `quit` restores it.

## Feature map

[`features/README.md`](features/README.md) lists every user-facing feature and how to prove it. Drive each entry point the map lists for the feature you changed, not only the convenient one.

## Gotchas

- The main display is often an external monitor without a notch. The built-in notched display is usually `screencapture -D 2`. `doctor` prints the mapping. A screen without a notch shows a pill instead.
- When the frontmost app is in a full-screen Space, the Settings window opens off screen on the desktop Space. `drive windows` still lists it as `"Bum a Reel Settings" off screen`.
- On macOS 26 and later, MenuBarAgent owns the menu bar icon, not the app. `drive status-click` and `drive menu` find it through MenuBarAgent's Accessibility tree.
