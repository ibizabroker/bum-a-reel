# Panel

The panel drops out of the notch on the display under the mouse, shows the selected feed, and closes back into the notch. On a display without a notch it grows out of a small pill at the top center.

## Sub-features

- `panel-open` opens from the hotkey, the menu bar icon, and at launch with `-BumAReelOpenOnLaunch YES`.
- `panel-close` closes from the hotkey, the menu bar icon, Esc, and any click outside the panel.
- `panel-size` shows the Small, Medium or Large preset stored as `panelSize`.
- `panel-resize` keeps the reel aligned to the panel when the size changes.
- `panel-idle-unload` unloads the web views after the panel stays closed long enough.

## How to get to it (user POV)

- Press ⌃⌥R.
- Click the menu bar icon.
- Press Esc, or click anywhere outside the panel, to close it.
- Choose Small, Medium or Large in Settings, then reopen the panel.

## Driving it with verify

Preconditions:

- The baseline from the [index](./README.md).

- **Hotkey.** Run `$V drive toggle`, then `$V drive wait closed`. Run `$V drive toggle` again, then `$V drive wait open`.
- **Menu bar icon.** Run `$V drive status-click`, then `$V drive wait closed`. Repeat and wait for `open`.
- **Esc.** Run `$V drive focus`, `$V drive key esc`, then `$V drive wait closed`.
- **Click outside.** Take `$V drive shot "$OUT/before-outside.png" --display`, pick an empty desktop point below the panel, and run `$V drive click X Y`, then `$V drive wait closed`.
- **Size.** `$V drive status` prints the panel window size. The window is the shape plus 56 points of side-button room each side, and exactly as tall as the video, on any display. The presets are 420x512 (Small), 492x640 (Medium) and 564x768 (Large). Change the size through Settings, reopen, and read `drive status` and a `drive shot`.
- **Resize alignment.** After a size change, take `drive shot` and confirm the video starts at the top edge of the screen and runs behind the notch, with no black band above it and no cut-off side. YouTube's More actions button stays right of the notch.
- **Idle unload.** Relaunch with `$V launch -BumAReelIdleUnloadSeconds 10`, close the panel, wait past 10 seconds, reopen, and confirm the feed reloads (a fresh `drive url`).

## Gotchas

- The hotkey opens on the display under the mouse pointer. `launch` opens on the notched display.
- The pill appears only on a display without a notch. Move the mouse to that display before `drive toggle` to prove it.
- `drive menu` and `drive status-click` count as clicks outside, so an open panel closes first.
