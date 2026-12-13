# Login

When the selected source is logged out, the header shows a Log in button. It loads that source's login page and enlarges the panel to the Large preset so the page fits. A separate button expands or shrinks the panel by hand.

## Sub-features

- `login-button` shows only while the selected source is logged out.
- `login-page` loads Instagram's login form or TikTok's phone and email form.
- `login-enlarge` grows the panel to Large for the login and shrinks it back when the login finishes.
- `login-expand` toggles Large by hand with the expand and shrink button, which hides when the stored size is already Large.

## How to get to it (user POV)

- Select TikTok (logged out) and click Log in.
- Click the diagonal-arrows button in the header.

## Driving it with verify

Preconditions:

- The baseline from the [index](./README.md), with TikTok selected and a stored size other than Large.

- **Button shows.** `$V drive ax 8` lists `AXButton "Log in"` while TikTok is shown. On Instagram (logged in) it does not.
- **Login page.** Run `$V drive press "Log in"`. `$V drive url` turns to `tiktok.com/login/phone-or-email`, and `$V drive status` shows the Large panel size. Take `$V drive shot "$OUT/login-phone.png"` and read it to confirm the phone number form shows.
- **Expand by hand.** Run `$V drive press "Expand for login"`. The panel grows to Large. Run `$V drive press "Shrink"`. It returns to the stored size.
- **Back to the feed.** Close and reopen the panel, or relaunch, to leave the login page.

## Gotchas

- Never type into the login form, or log out of Instagram to reach its login page. Prove Instagram's login page only if the user is already logged out there.
- The expand button's Accessibility title reads "Enter Full Screen". Press it by its help text, `Expand for login` or `Shrink`.
