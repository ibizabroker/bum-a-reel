# Bum a Reel site

A live macOS desktop in the browser, with Bum a Reel running in the menu bar. Its panel plays the launch film and a few short reels in each feed.

```
npm ci
npm run dev        # http://localhost:5173/bum-a-reel/
npm run build      # typecheck, then vite build into dist/
npm run preview
npm run typecheck
npm run e2e          # builds with the latest release URL, serves it and drives the whole desktop in Chromium
npm run release:env  # prints VITE_RELEASE_* from the latest GitHub release (needs gh and jq)
```

## Ownership

Each agent edits only its own paths. `src/state.ts`, `src/area.ts`, `src/main.ts`, `index.html` and `tokens.css` are shared: change them only to add something, and say so in the PR.

| Area | Paths | Owns |
| --- | --- | --- |
| Desktop | `src/desktop/*` | menu bar, notch, notification, desktop icons, Dock, wallpaper, phone layout |
| Panel | `src/panel/*` | notch drop, side source buttons, sizes, keyboard and on-screen keys widget, click-outside |
| Settings and polish | `src/settings/*`, meta tags in `index.html`, `public/` favicons | Settings window, OG tags, favicon, accessibility, reduced motion |

Every area exports `mount(root, store)` from `index.ts`. `main.ts` mounts it into `[data-slot="<area>"]`. Add files under your folder freely.

## Store

`src/state.ts` holds one immutable state and a reducer.

```ts
const store = createStore();
store.subscribe((state, prev) => { /* called only when state changed */ });
store.dispatch({ type: 'setSource', source: 'tiktok' });
store.getState();
```

State: `open`, `source` (`instagram | tiktok | youtube`), `paused`, `muted`, `size` (`small | medium | large`), `settingsOpen`, `reelIndex`.
Actions: `toggle`, `open`, `close`, `next`, `prev`, `togglePause`, `toggleMute`, `setSource`, `setSize`, `openSettings`, `closeSettings`.
`SIZES` holds the video dimensions: 288x512, 360x640, 432x768. `REELS` is the per-source reel list, and every feed opens on the launch film, then the four office episodes in order. `currentReel(state)` returns the reel on screen. The panel's `player.ts` plays it in one `<video>` that stays empty until the panel first opens. Reel files live in `public/reels/` (`<id>.mp4` and `<id>.jpg`, 540x960 H.264 with an AAC track, except the launch film and the four episodes, 720x1280; every reel has sound, at about the same loudness) and the panel starts paused under `prefers-reduced-motion`.

## Tokens and icons

`src/styles/tokens.css` has the macOS measurements, materials and their sources. `--notch-w` and `--notch-h` are the one source for the notch, and the menu bar is as tall as the notch. The desktop notch and the panel's closed shape draw the same `notchPath` from `src/panel/shape.ts`. Icons and licences are in `public/icons/README.md`. Reference assets with `import.meta.env.BASE_URL + 'icons/...'`, never an absolute `/icons`.

## Download link

`src/release.ts` exports `release` with `version`, `downloadUrl`, `releasesUrl` and `repoUrl`. The Pages workflow runs `scripts/release-env.sh` before the build, which sets `VITE_RELEASE_VERSION` and `VITE_RELEASE_DMG_URL` from the latest release. Without them `downloadUrl` is `https://github.com/ibizabroker/bum-a-reel/releases/latest`. A new release redeploys the site through the `workflow_run` trigger in `.github/workflows/pages.yml`.

## Shared polish

- **Reduced motion.** `src/settings/motion.css` collapses every transition and animation under `prefers-reduced-motion: reduce`. Add `.keep-motion` to opt an element out. `prefersReducedMotion()` from `src/settings/motion.ts` answers the same question in JS, and `<html>` carries a `reduce-motion` class while it applies.
- **Colour scheme.** The site is dark only (`<meta name="color-scheme" content="dark">`). Light tokens in `tokens.css` are unused.
- **Settings window.** Opened by `openSettings`, closed by `closeSettings`, the red light or Esc. While the panel is open, Esc closes the panel first. It sits at `z-index: 40`, under the panel.
- **Head.** `index.html` holds the meta, Open Graph and JSON-LD. `downloadUrl` in the JSON-LD and the `noscript` link come from `VITE_RELEASE_DMG_URL` at build time through `vite.config.ts`. Regenerate `public/og.png` with `scripts/og/generate.mjs`.
