# Icons and licences

Do not use SF Symbols, Apple app icons or the Apple logo here. Their licences forbid web use.

| Folder or file | What | Source | Licence |
| --- | --- | --- | --- |
| `app/` | Bum a Reel app icon, 16 to 512 px plus `icon_1024.png` | `BumAReel/Assets.xcassets/AppIcon.appiconset` | MIT, this repo |
| `menubar/` | The real menu bar glyph, 18 px and 36 px. A template image: black with alpha, so tint it with CSS `mask` or `filter`. | `BumAReel/Assets.xcassets/MenuBarIcon.imageset`, used in `StatusItemController.swift` | MIT, this repo |
| `sources/` | Instagram, TikTok and YouTube glyphs | `Source*.imageset` in the same asset catalog, from Simple Icons | CC0 1.0. The marks stay trademarks of their owners. |
| `github-mark.svg` | GitHub mark, uses `currentColor` | Octicons `mark-github` 16 px | MIT. GitHub's logo rules allow it for linking to GitHub. |
| `ui/` | gear (`settings`), download, wifi, battery, search, volume, play, pause, chevrons, keyboard, x, minus | Lucide 1.94.0 (`lucide-static`) | ISC, see `ui/LICENSE`. Some icons derive from Feather (MIT). |

## Apple menu slot

The Apple menu has no icon here. The Desktop agent leaves the slot out, or fills it with a neutral mark such as a Lucide shape. Never draw the Apple logo.
