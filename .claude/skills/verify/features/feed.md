# Feed

The feed shows one reel or video at a time. Keys and trackpad flicks step through it, Instagram and a logged in TikTok keep loading more, and the site's own navigation chrome is hidden while its like, comment and share buttons stay.

## Sub-features

- `feed-keys` steps with J or Down (next) and K or Up (previous), toggles play with Space, and toggles mute with M. J, K, Space and M are the defaults, and Settings, Controls can change them. Down and Up never change.
- `feed-flick` moves exactly one item per trackpad flick, on Instagram and on TikTok.
- `feed-load-more` keeps Instagram, and TikTok while logged in, going past the first ten or so videos.
- `feed-tiktok-desktop` loads TikTok's desktop site under a desktop Safari user agent, which has no two video cap. Logged out, TikTok still shows its own login wall, and the app leaves it alone.
- `feed-chrome` hides the sites' tab bars, nav arrows and launch pop-ups, plus TikTok's side rail, feed arrows and the auto scroll and speed controls, and keeps like, comment, share and the progress bar.
- `feed-tiktok-comments` opens TikTok's comments over the feed for the video shown, and closing them returns to the same video.
- `feed-restart` restarts a TikTok video that stops on its last frame.
- `feed-youtube` loads YouTube's mobile Shorts, which loops each Short and never ends logged out. Its carousel steps through hidden Previous and Next buttons, and the player re-applies the chosen mute on every new Short.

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
- **TikTok, logged in.** `drive url` stays on `/foryou`, so count videos through a second view: the id in the article's `xgwrapper-<id>` element. Press `j` ten times and the feed passes video 2 and keeps going. `k` goes back one video at a time. One `$V drive flick next` moves one video, and `flick prev` returns. TikTok's own arrows are hidden, and the keys and flicks still move the feed because they click those buttons.
- **TikTok comments.** Press the control `drive ax` lists as `Read or add comments <n> comments`. The URL turns to `/@<author>/video/<id>` with the shown video's id, and the sidebar title shows the same count `<n>`. Close with a click on its X, since Esc closes the panel. The URL returns to `/foryou` on the same video. Repeat at Small, Medium and Large. Never press like, follow or the comment box.
- **YouTube Shorts.** Select it with `$V drive key cmd+3`. `drive url` turns to `m.youtube.com/shorts/<id>`. `j`, `j`, `down`, `k`, `up` and one flick next each change the id, and `k` returns to the id before. Press `m`, then `j` three times, and `defaults read com.ibizabroker.bumareel muted` stays as set. The top bar keeps its More actions button and shows no logo or search. Open More actions and read a shot: "Open in app" is absent.
- **Load more.** Press `j` twelve times, reading the URL after each. Every press moves to a new URL.
- **Chrome.** Take `$V drive shot`. The like, comment and share buttons are visible, and no tab bar, nav arrows or "open the app" banner shows.
- **Proof.** Keep the before and after URLs with each screenshot in `$OUT`.

## Gotchas

- `drive url` reads the shown web view. Right after a switch it can still print the bare `/reels/` or `/foryou` start URL. Wait a few seconds for the first reel id.
- Never prove a flick with a plain wheel event. It skips the page's gesture handling and passes when real trackpads fail.
- TikTok runs on the desktop site because the mobile site caps even a logged in feed at two videos. Do not switch its user agent back.
- A TikTok video stops on its last frame instead of looping, so the restart handler is needed. Check it with a video under 15 seconds, sampling `currentTime` across the end.
- YouTube mutes every new Short after it starts. If M does not hold across steps, the source script's volumechange handler is not running.
- Never press YouTube's Like, Subscribe or Share.
- Feed keys do nothing on a login page or while a text field has focus.
