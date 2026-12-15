# YouTube sizes

Every YouTube Shorts screen fits the panel at Small (288x512), Medium (360x640) and Large (432x768). It fits when opened at a size and after the panel changes size while the screen is open, in each order: S>M, M>S, S>L, L>S, M>L and L>M. Fitting means the page is no wider than the panel, no control sits past an edge, and on the feed the video fills the player. YouTube's player keeps its old video box after a resize until the next Short, so the source script re-sizes the player on every resize.

## Sub-features

- `ysizes-feed` covers a fresh feed and the feed after two steps, with the video filling the player and the action column inside the panel.
- `ysizes-overlays` covers the comments sheet and the More actions sheet over the feed.
- `ysizes-login` covers Google's sign-in page, which the Log in control opens.
- `ysizes-consent` covers the consent page `consent.youtube.com/m`, opened directly because a US network never shows it. The bare URL renders an error page, not the consent text.

## How to get to it (user POV)

- Choose Small, Medium or Large in Settings, close the panel and open it again. The page stays loaded, so this is a resize.
- Press the header's expand button (Expand for login) to grow to Large, and Shrink to return.
- Quit and relaunch to open a screen fresh at the stored size.

## Driving it with verify

Preconditions:

- The baseline from the [index](./README.md), with YouTube Shorts selected (`$V drive key cmd+3`) for the in-app steps.
- The scratch cells need no login and no app. Never log in to reach a cell.

- **Scratch cells.** Run `$V sizes youtube`, or `$V sizes youtube comments menu` for some. A scratch web view with a non-persistent store, the iPhone user agent and this checkout's `BumAReel/Reels/YouTube/` CSS and script loads each screen fresh at S, M and L, then once through S>M>L>S>L>M>S. The cells are `feed`, `step` (after two steps), `comments`, `menu`, `signin` and `consent`. Each line reads `<cell> <order>: pass|FAIL <view> docW=<page width> past=<count> <elements> video=<l,t,w,h> player=<l,t,w,h>`, and a shot is saved next to `$OUT/sizes-youtube/matrix.txt`. The video and player boxes print on `m.youtube.com/shorts` only, and FAIL when they differ by more than 1.5 px. Read the shots of the FAIL cells.
- **Prototype files.** `$V sizes youtube --css docs/youtube/youtube.css --js docs/youtube/youtube.js` replaces the checkout's CSS and script.
- **In the app.** Select YouTube Shorts, run `$V drive edges` and `$V drive inset 8 14` and take `$V drive shot`. Resize with `$V drive press "Expand for login"` and `$V drive press "Shrink"`, and for S<->M with `$V drive menu "Settings…"` and `$V drive press "Small"` or `"Medium"`. Run `edges` and take a shot after each, then press `j`, `k` and flick next to confirm the keys still step.

## Gotchas

- The harness loads `BumAReel/Reels/feed.js` and the source files, so it measures the app's scripts and not the page alone.
- The consent cell opens the bare `https://consent.youtube.com/m`. From a US network that renders Google's "400. That's an error." page, because the real consent page needs parameters, and every parameter set tried (`continue`, `gl=DE`, `m`, `cm`, `uxe`) redirected to the feed. The cell still proves the host fits the panel. Set `YOUTUBE_CONSENT_URL` to a full consent URL copied from a browser in the EU to measure the real page.
- The comments and More actions cells press buttons by their English `aria-label`, so they need an English YouTube. A cell whose control is missing prints `JS error: not found`.
- YouTube serves a different Short each load. A cell can differ between runs only in content.
- Never press Like, Subscribe, Share or the comment box.
