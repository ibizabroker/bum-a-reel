# Sources

The header holds one button per source, Instagram Reels first and TikTok second. Choosing one pauses the shown feed and plays the other, loading it the first time. TikTok loads its desktop site under a desktop Safari user agent, Instagram its mobile site. The app remembers the choice across relaunches.

## Sub-features

- `source-header` switches with the header buttons.
- `source-shortcut` switches with ⌘1 and ⌘2 while the panel has focus.
- `source-keep-alive` keeps the other feed's position when switching back.
- `source-remembered` reopens the last source after a relaunch.

## How to get to it (user POV)

- Click the film-stack icon (Instagram Reels) or the play-stack icon (TikTok) in the header.
- Press ⌘1 or ⌘2 with the panel focused.
- Quit and reopen the app.

## Driving it with verify

Preconditions:

- The baseline from the [index](./README.md).

- **Shortcut.** Run `$V drive focus`, then `$V drive key cmd+1`. `$V drive url` shows an `instagram.com/reels/` URL, and `defaults read com.ibizabroker.bumareel selectedSource` prints `instagram`. Then run `$V drive key cmd+2`. The URL is on `tiktok.com` and the setting prints `tiktok`.
- **Header.** Run `$V drive press "Instagram Reels"` and `$V drive press "TikTok"`, and check the same two values after each.
- **Keep alive.** On Instagram, note `U=$($V drive url)`, switch to TikTok and back, and confirm `$V drive url` prints `$U` again.
- **Remembered.** Select a source, run `$V quit --keep-state`, then `$V launch`. `drive url` is on the same source. Finish with a plain `$V quit`.
- **Proof.** Take `$V drive shot "$OUT/source-<id>.png"` after each switch. The selected icon is bright and the other is dimmed.

## Gotchas

- Bare digits never switch sources, because login pages need them typed.
- A plain `$V quit` between the two halves of the relaunch test restores the old source and hides the result.
