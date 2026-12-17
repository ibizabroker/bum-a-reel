# Settings and updates

The Settings window holds the panel size, the hotkey recorder, launch at login, automatic update checks, and a per-source data row. The menu bar icon's right-click menu opens Settings, checks for updates through Sparkle, and quits.

## Sub-features

- `settings-open` opens from the gear on the panel's right side and from the right-click menu.
- `settings-size` changes the stored panel size, applied the next time the panel opens.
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
- **Updates.** Run `$V drive menu "Check for Updates…"`. A Sparkle window appears in `drive windows`. Capture it with `drive shot --window <id>`, read the result, and close an "up to date" alert with `$V drive press OK`.

## Gotchas

- When the frontmost app is in a full-screen Space, the Settings window opens off screen and its controls are missing from `drive ax`. Report the size path as blocked. Do not write `panelSize` with `defaults` to stand in for it.
- Never press "Log out & clear data", never toggle "Launch at login", and never install an offered update. `drive press` refuses the first two and any label with "install".
- The hotkey recorder stores a new hotkey for every copy of the app. Leave it alone.
