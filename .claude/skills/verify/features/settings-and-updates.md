# Settings and updates

The Settings window has two tabs. General holds the panel size, launch at login, automatic update checks, and a per-source data row. Controls lists every shortcut and records new ones. The menu bar icon's right-click menu opens Settings, checks for updates through Sparkle, and quits.

## Sub-features

- `settings-open` opens from the gear on the panel's right side and from the right-click menu.
- `settings-size` changes the stored panel size, applied the next time the panel opens.
- `controls-rebind` records a new key for an action, refuses clashes, arrow keys, reserved ⌘ keys and a global shortcut without ⌃, ⌥ or ⌘, and restores the defaults.
- `updates-check` runs Sparkle's check and reports the result.

## How to get to it (user POV)

- Click the gear to the right of the panel.
- Right-click the menu bar icon and choose Settings… or Check for Updates….

## Driving it with verify

Preconditions:

- The baseline from the [index](./README.md).

- **Gear.** Run `$V drive press "Settings"`. The panel closes, and `$V drive windows` lists `"Bum a Reel Settings"`. Take `$V drive shot "$OUT/settings.png" --window <id>`.
- **Menu.** Close the window, then run `$V drive menu "Settings…"` and check `drive windows` again.
- **Size.** Run `$V drive press "Small"` (or `Medium`, `Large`). `defaults read com.ibizabroker.bumareel panelSize` prints the new value, and the next open shows that size (see [Panel](./panel.md)). `$V quit` restores the old value.
- **Controls.** Click the Settings title bar first. The app is not frontmost until then, and posted keys go to whichever app is. Run `$V drive press "Controls"`, then `$V drive press "Next reel"`. The field reads "Press keys…". `$V drive key k` shows "K is already used by Previous reel", `key left` shows the arrow message, `key cmd+q` shows the reserved message and the app keeps running, and `key esc` cancels. `$V drive key l` saves, and `defaults read com.ibizabroker.bumareel shortcutBindings` prints the JSON. Reopen the panel with the menu bar icon, run `drive focus`, and prove `j` leaves the URL alone while `l` changes it, on each source. `$V drive press "Restore Defaults"` removes `shortcutBindings`, and `j` works again. The global row is proven by `drive toggle` opening the panel.
- **Updates.** Run `$V drive menu "Check for Updates…"`. A Sparkle window appears in `drive windows`. Capture it with `drive shot --window <id>`, read the result, and close an "up to date" alert with `$V drive press OK`.

## Gotchas

- When the frontmost app is in a full-screen Space, the Settings window opens off screen and its controls are missing from `drive ax`. Report the size path as blocked. Do not write `panelSize` with `defaults` to stand in for it.
- Never press "Log out & clear data", never toggle "Launch at login", and never install an offered update. `drive press` refuses the first two and any label with "install".
- Rebinding the global shortcut changes it for every copy of the app. `launch` snapshots `shortcutBindings` and `KeyboardShortcuts_togglePanel` and `quit` restores them. A cleared global shortcut reads "Not set" and `drive toggle` does nothing until Restore Defaults.
- The Settings window keeps its "Controls" tab choice only until it is reopened.
