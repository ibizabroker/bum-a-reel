# Login

When the selected source is logged out, the header shows a Log in control. A source with one way to log in (Instagram) gets a plain button. A source with several (TikTok) gets a menu: "Phone, email or username" and "QR code (TikTok app)". Each loads that login page and enlarges the panel to the Large preset so the page fits. The menu stays on login pages, so the user can switch methods. A separate button expands or shrinks the panel by hand.

## Sub-features

- `login-button` shows only while the selected source is logged out. It is a menu when the source has several logins.
- `login-page` loads Instagram's login form, or the TikTok page picked from the menu.
- `login-qr-steps` rewrites TikTok's QR steps to name the TikTok app's scanner, because a phone camera opens a broken page. TikTok's desktop QR page says to scan with the device's camera, and the rewrite replaces those two steps.
- `login-enlarge` grows the panel to Large for the login and shrinks it back when the login finishes.
- `login-youtube` sends YouTube Shorts to Google's sign-in page, `accounts.google.com`, with a return to `m.youtube.com/shorts`.
- `login-expand` toggles Large by hand with the expand and shrink button, which hides when the stored size is already Large.

## How to get to it (user POV)

- Select TikTok (logged out), click Log in, and pick a method.
- Click the diagonal-arrows button in the header.

## Driving it with verify

Preconditions:

- The baseline from the [index](./README.md), with TikTok selected and a stored size other than Large.

- **Menu shows.** `$V drive ax 8` lists `AXMenuButton "Log in"` while TikTok is shown. On Instagram (logged in) it does not. Instagram's single login is an `AXButton`, proven by unit tests while the user stays logged in.
- **Login pages.** Run `$V drive press "Log in"`, then `$V drive press "QR code (TikTok app)"`. `$V drive url` turns to `tiktok.com/login/qrcode`, and `$V drive status` shows the Large panel size. Take `$V drive shot "$OUT/login-qr.png"` and read it to confirm the QR code and the rewritten steps naming the TikTok app. Then press `Log in` and `Phone, email or username`. The URL turns to `tiktok.com/login/phone-or-email`. Read a shot to confirm the phone number form.
- **YouTube Shorts.** Select it with `$V drive key cmd+3`. `$V drive press "Log in"` (a plain button or a menu, whichever the source has) loads `accounts.google.com`, and `$V drive status` shows the Large panel. Take a shot and read it for "Sign in to continue to YouTube". Stop there and never type into it. Whether Google then accepts the embedded browser is untested and needs the user's own login.
- **Expand by hand.** Run `$V drive press "Expand for login"`. The panel grows to Large. Run `$V drive press "Shrink"`. It returns to the stored size.
- **Back to the feed.** Close and reopen the panel, or relaunch, to leave the login page.

## Gotchas

- TikTok's login pages are the desktop pages. They fit the Large preset, and both were checked at 416x680 under the desktop user agent. They are narrower than the page needs at Small, so the app enlarges the panel first.
- Google's second step can refuse an embedded browser. A run never gets that far.
- Never type into the login form, or log out of Instagram to reach its login page. Prove Instagram's login page only if the user is already logged out there.
- The expand button's Accessibility title reads "Enter Full Screen". Press it by its help text, `Expand for login` or `Shrink`.
