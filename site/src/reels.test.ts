import { describe, expect, it } from 'vitest';
import { REELS, SOURCES, createStore, currentReel } from './state';

const files = new Set(Object.keys(import.meta.glob('../public/reels/*', { query: '?url' })));

describe('REELS', () => {
  it('ships every file a reel names', () => {
    for (const reel of SOURCES.flatMap((source) => REELS[source])) {
      expect(files.has(`../public/${reel.src}`), reel.src).toBe(true);
      expect(files.has(`../public/${reel.poster}`), reel.poster).toBe(true);
    }
  });

  it('opens every feed on the launch film', () => {
    for (const source of SOURCES) {
      const store = createStore();
      store.dispatch({ type: 'setSource', source });
      expect(currentReel(store.getState())?.id).toBe('launch');
    }
  });

  it('steps through a feed and wraps in both directions', () => {
    const store = createStore();
    const ids = () => currentReel(store.getState())?.id;
    store.dispatch({ type: 'prev' });
    expect(ids()).toBe('humans');
    store.dispatch({ type: 'next' });
    expect(ids()).toBe('launch');
    store.dispatch({ type: 'next' });
    expect(ids()).toBe('bean');
  });
});
