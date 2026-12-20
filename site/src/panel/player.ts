import { currentReel, REELS, type Reel, type State, type Store } from '../state';
import { el } from './dom';

const base = import.meta.env.BASE_URL;
const url = (path: string) => `${base}${path}`;

/**
 * One <video> that plays the current reel. It stays empty until the panel first opens, so a visitor who
 * never opens it downloads nothing, and it keeps the next reel warm so a step starts at once.
 */
export function createPlayer(store: Store): HTMLVideoElement {
  const video = el('video', 'bar-panel__reel', { playsinline: '', loop: '', preload: 'auto', 'aria-hidden': 'true' });
  video.muted = true;
  const warm = el('video', undefined, { preload: 'auto' });
  warm.muted = true;
  let shown: Reel | undefined;

  const show = (reel: Reel | undefined) => {
    shown = reel;
    if (reel?.src) {
      video.poster = url(reel.poster ?? '');
      video.src = url(reel.src);
      video.setAttribute('aria-label', reel.caption ?? '');
      video.removeAttribute('aria-hidden');
    } else {
      video.removeAttribute('src');
      video.removeAttribute('poster');
      video.setAttribute('aria-hidden', 'true');
    }
  };

  const prepareNext = (state: State) => {
    const feed = REELS[state.source];
    const next = feed[(state.reelIndex + 1) % feed.length];
    if (next?.src && feed.length > 1) warm.src = url(next.src);
  };

  const sync = (state: State) => {
    if (!state.open && !shown) return;
    const reel = currentReel(state);
    if (reel?.id !== shown?.id && state.open) {
      show(reel);
      prepareNext(state);
    }
    video.muted = state.muted;
    if (state.open && !state.paused && shown) {
      void video.play().catch(() => {});
    } else {
      video.pause();
    }
  };

  store.subscribe(sync);
  return video;
}
