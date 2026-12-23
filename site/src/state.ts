import { DEFAULT_KEYS, refusal, type Keys, type Rebindable } from './keys';

export const SOURCES = ['instagram', 'tiktok', 'youtube'] as const;
export type Source = (typeof SOURCES)[number];

export const SIZES = {
  small: { width: 288, height: 512 },
  medium: { width: 360, height: 640 },
  large: { width: 432, height: 768 },
} as const;
export type Size = keyof typeof SIZES;
const SIZE_ORDER: readonly Size[] = ['small', 'medium', 'large'];

export interface Reel {
  readonly id: string;
  readonly src?: string;
  readonly poster?: string;
  readonly caption?: string;
}

const reel = (id: string, caption: string): Reel => ({
  id,
  src: `reels/${id}.mp4`,
  poster: `reels/${id}.jpg`,
  caption,
});

/** The launch film, then the office series in episode order. Every feed opens with these. */
const FILMS = [
  reel('launch', 'The Bum a Reel launch film'),
  reel('phone-jail', 'Episode 1: Phone Jail'),
  reel('behind-you', 'Episode 2: Behind You'),
  reel('screen-share', 'Episode 3: Screen Share'),
  reel('fifteen-minutes', 'Episode 4: Fifteen Minutes'),
];

export const REELS: Readonly<Record<Source, readonly Reel[]>> = {
  instagram: [...FILMS, reel('bean', 'Bean'), reel('cone', 'Cone'), reel('humans', 'Humans')],
  tiktok: [...FILMS, reel('kaiju', 'Daily standup'), reel('toast', 'Go little guy')],
  youtube: [...FILMS, reel('stapler', 'He is late'), reel('turkey', 'He has a mortgage')],
};

export interface State {
  readonly open: boolean;
  readonly source: Source;
  readonly paused: boolean;
  readonly muted: boolean;
  readonly size: Size;
  /** The size the panel last opened at. A change to `size` waits for the next open, as in the app. */
  readonly panelSize: Size;
  readonly settingsOpen: boolean;
  readonly reelIndex: number;
  /** Every shortcut that can change. Lives for the visit only, so a reload returns to the defaults. */
  readonly keys: Keys;
}

export type Action =
  | { type: 'toggle' }
  | { type: 'open' }
  | { type: 'close' }
  | { type: 'next' }
  | { type: 'prev' }
  | { type: 'togglePause' }
  | { type: 'toggleMute' }
  | { type: 'setSource'; source: Source }
  | { type: 'setSize'; size: Size }
  | { type: 'openSettings' }
  | { type: 'closeSettings' }
  | { type: 'bind'; id: Rebindable; combo: string }
  | { type: 'resetKeys' };

export const initialState: State = {
  open: false,
  source: 'instagram',
  paused: false,
  muted: true,
  size: 'medium',
  panelSize: 'medium',
  settingsOpen: false,
  reelIndex: 0,
  keys: DEFAULT_KEYS,
};

function step(state: State, delta: number): State {
  const count = REELS[state.source].length;
  const reelIndex = count === 0 ? 0 : (state.reelIndex + delta + count) % count;
  return { ...state, reelIndex };
}

function opened(state: State): State {
  return { ...state, open: true, panelSize: state.size };
}

export function reduce(state: State, action: Action): State {
  switch (action.type) {
    case 'toggle':
      return state.open ? { ...state, open: false } : opened(state);
    case 'open':
      return state.open ? state : opened(state);
    case 'close':
      return { ...state, open: false };
    case 'next':
      return step(state, 1);
    case 'prev':
      return step(state, -1);
    case 'togglePause':
      return { ...state, paused: !state.paused };
    case 'toggleMute':
      return { ...state, muted: !state.muted };
    case 'setSource':
      return { ...state, source: action.source, reelIndex: 0 };
    case 'setSize':
      return { ...state, size: action.size };
    case 'openSettings':
      return { ...state, settingsOpen: true };
    case 'closeSettings':
      return { ...state, settingsOpen: false };
    case 'bind':
      return refusal(state.keys, action.id, action.combo) ? state : { ...state, keys: { ...state.keys, [action.id]: action.combo } };
    case 'resetKeys':
      return state.keys === DEFAULT_KEYS ? state : { ...state, keys: DEFAULT_KEYS };
  }
}

export type Listener = (state: State, prev: State) => void;

export interface Store {
  getState(): State;
  dispatch(action: Action): void;
  subscribe(listener: Listener): () => void;
}

export function createStore(initial: State = initialState): Store {
  let state = initial;
  const listeners = new Set<Listener>();
  return {
    getState: () => state,
    dispatch(action) {
      const prev = state;
      state = reduce(prev, action);
      if (state !== prev) listeners.forEach((l) => l(state, prev));
    },
    subscribe(listener) {
      listeners.add(listener);
      return () => listeners.delete(listener);
    },
  };
}

export function currentReel(state: State): Reel | undefined {
  return REELS[state.source][state.reelIndex];
}

export function nextSize(size: Size): Size {
  return SIZE_ORDER[(SIZE_ORDER.indexOf(size) + 1) % SIZE_ORDER.length] ?? size;
}
