# Bum a Reel verification map

This directory is the maintained source for proving Bum a Reel's user-facing behavior. Read [`../SKILL.md`](../SKILL.md) first for the safety rules and the `verify` commands. Then use the feature file that covers the change as the recipe.

## Baseline preconditions

- `V=.claude/skills/verify/scripts/verify` from the checkout under test.
- `$V build` succeeded, `$V launch` returned a feed URL, and `$V doctor` passes without `STALE`.
- `OUT=$($V out)` holds every artifact of the run.
- The user is logged in to Instagram and logged out of TikTok. Never change either.

## Driving conventions

- Run `$V drive focus` before keys if anything else was clicked since the panel opened.
- Read `$V drive url` before and after every feed action, and wait with `url --changed-from`.
- Prefer `drive press "<label>"` for native buttons and `drive key` for shortcuts. Use coordinates only through `drive click`, after a screenshot shows the point is safe.
- Restore what you change. `$V quit` restores panel size, selected source and mute.

## Proof and skip reporting

- Pair each action with the resulting state: the URL change, a screenshot you read, and the stored setting where one applies.
- Report a path you could not drive with the command you tried and the precondition that was missing. Do not count it as proven through another path.

## Feature entry contract

Each feature file starts with an H1 title and one paragraph describing the behavior. Its four H2 sections come in this order: `Sub-features`, `How to get to it (user POV)`, `Driving it with verify`, and `Gotchas`.

## Features

- [Panel](./panel.md) covers opening and closing the notch panel, its sizes, and the pill on screens without a notch.
- [Sources](./sources.md) covers switching between Instagram Reels, TikTok and YouTube Shorts and remembering the choice.
- [Feed](./feed.md) covers feed keys, trackpad flicks, loading more reels, and the hidden site chrome.
- [Login](./login.md) covers the Log in button or menu, the enlarged panel, and the expand and shrink button.
- [TikTok sizes](./tiktok-sizes.md) covers every TikTok screen at each panel size, fresh and after each resize order, logged in and logged out.
- [YouTube sizes](./youtube-sizes.md) covers every logged-out YouTube Shorts screen at each panel size, fresh and after each resize order, with the video filling the player.
- [Settings and updates](./settings-and-updates.md) covers the Settings window and Sparkle's update check.
