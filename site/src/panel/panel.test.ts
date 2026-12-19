import { describe, expect, it } from 'vitest';
import { createStore, initialState } from '../state';
import { classifyTouch, createFlick } from './flick';
import { DEFAULT_KEYS, shortcut, spoken } from '../keys';
import { actionFor, identify, type KeyEventLike } from './keymap';
import { describeChange } from './readout';
import { collapsedBox, expandedBox, notchPath, springProgress, OPEN_SPRING, CLOSE_SPRING } from './shape';

const key = (k: string, mods: Partial<KeyEventLike> = {}): KeyEventLike => ({
  key: k,
  code: '',
  ctrlKey: false,
  altKey: false,
  metaKey: false,
  ...mods,
});

describe('identify', () => {
  it('maps the real keys', () => {
    expect(identify(key('j'), DEFAULT_KEYS)).toBe('next');
    expect(identify(key('ArrowDown'), DEFAULT_KEYS)).toBe('next');
    expect(identify(key('K'), DEFAULT_KEYS)).toBe('prev');
    expect(identify(key('ArrowUp'), DEFAULT_KEYS)).toBe('prev');
    expect(identify(key(' '), DEFAULT_KEYS)).toBe('pause');
    expect(identify(key('m'), DEFAULT_KEYS)).toBe('mute');
    expect(identify(key('Escape'), DEFAULT_KEYS)).toBe('close');
  });

  it('maps command digits to sources and control-option-R to toggle', () => {
    expect(identify(key('1', { metaKey: true }), DEFAULT_KEYS)).toBe('instagram');
    expect(identify(key('2', { metaKey: true }), DEFAULT_KEYS)).toBe('tiktok');
    expect(identify(key('3', { metaKey: true }), DEFAULT_KEYS)).toBe('youtube');
    expect(identify(key('®', { ctrlKey: true, altKey: true, code: 'KeyR' }), DEFAULT_KEYS)).toBe('toggle');
  });

  it('leaves browser shortcuts and other chords alone', () => {
    expect(identify(key('j', { metaKey: true }), DEFAULT_KEYS)).toBeNull();
    expect(identify(key('m', { ctrlKey: true }), DEFAULT_KEYS)).toBeNull();
    expect(identify(key('1'), DEFAULT_KEYS)).toBeNull();
    expect(identify(key('r', { ctrlKey: true, altKey: true, code: 'KeyT' }), DEFAULT_KEYS)).toBeNull();
  });
});

describe('rebinding', () => {
  const bind = (id: 'next' | 'toggle', combo: string) => {
    const store = createStore();
    store.dispatch({ type: 'bind', id, combo });
    return store.getState().keys;
  };

  it('moves a command to its new key and frees the old one', () => {
    const keys = bind('next', 'N');
    expect(identify(key('n'), keys)).toBe('next');
    expect(identify(key('j'), keys)).toBeNull();
  });

  it('keeps arrows and escape fixed', () => {
    const keys = bind('next', 'N');
    expect(identify(key('ArrowDown'), keys)).toBe('next');
    expect(identify(key('ArrowUp'), keys)).toBe('prev');
    expect(identify(key('Escape'), keys)).toBe('close');
  });

  it('refuses a key another command holds, and a toggle without a modifier', () => {
    expect(bind('next', 'K').next).toBe('J');
    expect(bind('toggle', 'T').toggle).toBe('⌃⌥R');
    expect(bind('toggle', '⌘T').toggle).toBe('⌘T');
  });

  it('matches a rebound chord by physical key', () => {
    const keys = bind('toggle', '⌃⌥T');
    expect(identify(key('†', { ctrlKey: true, altKey: true, code: 'KeyT' }), keys)).toBe('toggle');
    expect(identify(key('®', { ctrlKey: true, altKey: true, code: 'KeyR' }), keys)).toBeNull();
  });

  it('returns to the defaults on reset', () => {
    const store = createStore();
    store.dispatch({ type: 'bind', id: 'mute', combo: 'X' });
    store.dispatch({ type: 'resetKeys' });
    expect(store.getState().keys).toEqual(DEFAULT_KEYS);
  });
});

describe('key names', () => {
  it('speaks and abbreviates a chord', () => {
    expect(spoken('⌃⌥R')).toBe('Control Option R');
    expect(shortcut('⌃⌥R')).toBe('Control+Alt+r');
    expect(shortcut('Space')).toBe('Space');
  });
});

describe('actionFor', () => {
  it('only toggles while the panel is closed', () => {
    expect(actionFor('next', initialState)).toBeUndefined();
    expect(actionFor('close', initialState)).toBeUndefined();
    expect(actionFor('toggle', initialState)).toEqual({ type: 'toggle' });
  });

  it('drives the store while open', () => {
    const store = createStore({ ...initialState, open: true });
    store.dispatch(actionFor('pause', store.getState())!);
    store.dispatch(actionFor('tiktok', store.getState())!);
    store.dispatch(actionFor('close', store.getState())!);
    expect(store.getState()).toMatchObject({ paused: true, source: 'tiktok', open: false });
  });
});

describe('describeChange', () => {
  it('names what changed', () => {
    const open = { ...initialState, open: true };
    expect(describeChange(open, initialState)).toBe('Panel opened');
    expect(describeChange({ ...open, muted: false }, open)).toBe('Sound on');
    expect(describeChange({ ...open, source: 'youtube' }, open)).toBe('Showing YouTube Shorts');
    expect(describeChange({ ...open }, open)).toBeUndefined();
  });
});

describe('flick', () => {
  it('steps once per gesture and again after the stream goes quiet', () => {
    const flick = createFlick(40, 200);
    expect(flick.feed(30, 0)).toBe(0);
    expect(flick.feed(30, 16)).toBe(1);
    expect(flick.feed(80, 32)).toBe(0);
    expect(flick.feed(50, 150)).toBe(0);
    expect(flick.feed(-60, 600)).toBe(-1);
  });
});

describe('shape', () => {
  it('draws a closed outline with a concave shoulder', () => {
    const d = notchPath(expandedBox(360, 640, 185));
    expect(d.startsWith('M0 0 Q10 0 10 10')).toBe(true);
    expect(d.endsWith('Z')).toBe(true);
  });

  it('sizes the shape like NotchGeometry', () => {
    expect(expandedBox(360, 640, 185)).toMatchObject({ w: 380, h: 640 });
    expect(expandedBox(100, 640, 185).w).toBe(205);
    expect(collapsedBox(185, 32)).toMatchObject({ w: 205, h: 32 });
  });

  it('springs from 0 to 1, overshooting only when bouncy', () => {
    expect(springProgress(0, OPEN_SPRING)).toBe(0);
    expect(springProgress(2, OPEN_SPRING)).toBeCloseTo(1, 3);
    const peak = Math.max(...Array.from({ length: 60 }, (_, i) => springProgress(i / 100, OPEN_SPRING)));
    expect(peak).toBeGreaterThan(1);
    const critical = Math.max(...Array.from({ length: 60 }, (_, i) => springProgress(i / 100, CLOSE_SPRING)));
    expect(critical).toBeLessThanOrEqual(1);
  });
});

describe('classifyTouch', () => {
  it('reads a swipe up as next and down as previous', () => {
    expect(classifyTouch(4, -120)).toBe('next');
    expect(classifyTouch(-6, 90)).toBe('prev');
  });

  it('reads a still finger as a tap that pauses', () => {
    expect(classifyTouch(3, 4)).toBe('pause');
  });

  it('ignores short drags and sideways swipes', () => {
    expect(classifyTouch(0, 25)).toBeNull();
    expect(classifyTouch(140, -60)).toBeNull();
  });
});

describe('panel size', () => {
  it('waits for the next open to apply a new size', () => {
    const store = createStore();
    store.dispatch({ type: 'open' });
    store.dispatch({ type: 'setSize', size: 'large' });
    expect(store.getState().panelSize).toBe('medium');
    store.dispatch({ type: 'close' });
    store.dispatch({ type: 'toggle' });
    expect(store.getState().panelSize).toBe('large');
  });
});
