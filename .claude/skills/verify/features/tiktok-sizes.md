# TikTok sizes

Every TikTok screen fits the panel at Small (288x512), Medium (360x640) and Large (432x768). It fits when opened at a size and after the panel changes size while the screen is open, in each order: S>M, M>S, S>L, L>S, M>L and L>M. Fitting means the page is no wider than the panel, no control sits past an edge, no text is cut off or wrapped a word per line, and nothing covers the close, Skip or Next buttons.

## Sub-features

- `sizes-feed` covers the video, caption, Follow pill, action column (its edge sits 12 pt from the panel's right edge) and player bar, with the keys and flicks still moving the feed.
- `sizes-overlays` covers what opens over the feed: comments with replies, the share sheet, the player's ... menu and the menu a right click on a video opens.
- `sizes-login-modal` covers the logged-out login modal and each of its steps, the birthday step with its month list open, and the interest picker.
- `sizes-login-pages` covers the full-page logins the header's Log in menu opens, `/login/qrcode` and `/login/phone-or-email`, with their headers and footers.

## How to get to it (user POV)

- Choose Small, Medium or Large in Settings, close the panel and open it again. The page stays loaded, so this is a resize.
- Press the header's expand button (Expand for login) to grow to Large, and Shrink to return. The page resizes with the screen open.
- Quit and relaunch to open a screen fresh at the stored size.

## Driving it with verify

Preconditions:

- The baseline from the [index](./README.md), with TikTok selected.
- The logged-in cells need TikTok logged in, and the logged-out cells need the scratch web view. Never log out to reach a logged-out cell.

- **Logged out.** Run `$V sizes`, or `$V sizes comments share` for some cells. A scratch web view with a non-persistent store, the app's user agent and this checkout's CSS and scripts loads each screen fresh at S, M and L, then once more through S>M>L>S>L>M>S. Each line reads `<cell> <order>: pass|FAIL <view> docW=<page width> past=<count> <elements>`, and a shot is saved next to `$OUT/sizes/matrix.txt`. The feed overlays sit under TikTok's login wall, which the scratch view hides for those cells only. Read the shots of the cells that print FAIL, and of the text-heavy ones.
- **Logged in.** For each screen in the table, open it, then run `$V drive edges` and take `$V drive shot`. `edges` fails when the page is wider than the panel or a control sits past a side. Then resize with the screen open: `$V drive press "Expand for login"`, `$V drive press "Shrink"`, and for S<->M, `$V drive menu "Settings…"`, `$V drive press "Small"` or `"Medium"`, and `$V drive toggle` twice. Run `edges` and take a shot after each.
- **Keys after a resize.** After each resize run `$V drive focus` and press `j`, `j`, `down`, `k`, `up`, then flick next and prev. `drive url` stays on `/foryou`, so read the shown video from `drive ax`: the `one-column-item-<n>` element at the top of the page is the current one.

| Screen | How to open it (logged in) |
|---|---|
| Feed | Open the panel. Step to a long caption and a landscape video. |
| Comments | Press `Read or add comments <n> comments`, then `View <n> replies`. Close with its X. |
| Share sheet | Press `Share video <n> shares`. Close with its X. Never pick a target. |
| ... menu | Press the player bar's last button. |
| Right-click menu | Two-finger click the video. Close with a click outside it. |
| Header | Look at the source icons, expand or shrink, and gear in every shot. |

## Gotchas

- If a `drive click` right after `drive toggle` opens the right-click menu, this checkout's `drive` still leaves ⌃ and ⌥ held after posting ⌃⌥R. Run `$V drive key j` first, which releases them.
- Another app that activates itself, a second scratch web view included, takes key focus from the panel. Its next click only focuses the panel. Run `$V drive focus` before each click and key.
- Never press Like, Follow, Favorites, Repost, Send or Post, and never type into the comment box. A two-finger click is safe, and so is its menu's Captions item. Its Download item saves a file.
- TikTok fades a long caption out on one line at every size. That is TikTok's design, so `edges` leaves caption text out.
- TikTok shows the interest picker to some fresh logged-out sessions and not others, so no `sizes` cell can open it on demand. When a `modal` shot shows it, read that shot.
