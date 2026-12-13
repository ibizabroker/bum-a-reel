# Feed

The feed shows one reel or video at a time. Keys and trackpad flicks step through it, Instagram keeps loading more, and the site's own navigation chrome is hidden while its like, comment and share buttons stay.

## Sub-features

- `feed-keys` steps with J or Down (next) and K or Up (previous), toggles play with Space, and toggles mute with M.
- `feed-flick` moves exactly one item per trackpad flick, on Instagram and on TikTok.
- `feed-load-more` keeps Instagram going past the first ten or so reels.
- `feed-tiktok-cap` leaves TikTok's logged-out limit of two videos as TikTok shows it.
- `feed-chrome` hides the sites' tab bars, nav arrows and launch pop-ups, and keeps like, comment and share.
- `feed-restart` restarts a TikTok video that stops on its last frame.

## How to get to it (user POV)

- Open the panel and press J, K, Up, Down, Space or M.
- Flick two fingers up or down on the trackpad over the video.
- Keep scrolling Instagram.

## Driving it with verify

Preconditions:

- The baseline from the [index](./README.md), with Instagram selected (`$V drive key cmd+1`).

- **Next and previous.** Run `U0=$($V drive url)`, then `$V drive focus` and `$V drive key j`. `U1=$($V drive url --changed-from "$U0")` prints a different `/reels/<id>/`. Run `$V drive key k`. `$V drive url --changed-from "$U1"` prints `$U0` again. Repeat with `down` and `up`.
- **Play and mute.** Take two `drive shot`s a second apart, press `space`, and take two more. The paused pair matches (`cmp`) and the playing pair does not. Press `m`, and `defaults read com.ibizabroker.bumareel muted` flips.
- **Flick.** Run `$V drive flick next` and read `url --changed-from`. Compare with the reel J reaches from the same start. One flick must move exactly one reel. Then run `$V drive flick prev`.
- **TikTok flick.** On TikTok, one `$V drive flick next` moves one video. Stop there, because the logged-out cap allows two.
- **Load more.** Press `j` twelve times, reading the URL after each. Every press moves to a new URL.
- **Chrome.** Take `$V drive shot`. The like, comment and share buttons are visible, and no tab bar, nav arrows or "open the app" banner shows.
- **Proof.** Keep the before and after URLs with each screenshot in `$OUT`.

## Gotchas

- `drive url` reads the shown web view. Right after a switch it can still print the bare `/reels/` or `/foryou` start URL. Wait a few seconds for the first reel id.
- Never prove a flick with a plain wheel event. It skips the page's gesture handling and passes when real trackpads fail.
- Do not try to get past TikTok's logged-out cap. The app leaves it to TikTok on purpose.
- Feed keys do nothing on a login page or while a text field has focus.
