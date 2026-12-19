import type { Source } from './state';

export type Rebindable = 'toggle' | 'next' | 'prev' | 'pause' | 'mute' | Source;
export type Keys = Readonly<Record<Rebindable, string>>;

/** A binding is its display string, such as `J`, `Space` or `⌃⌥R`. Modifiers come in the order ⌃ ⌥ ⇧ ⌘. */
export const DEFAULT_KEYS: Keys = {
  toggle: '⌃⌥R',
  next: 'J',
  prev: 'K',
  pause: 'Space',
  mute: 'M',
  instagram: '⌘1',
  tiktok: '⌘2',
  youtube: '⌘3',
};

export const LABELS: Readonly<Record<Rebindable | 'close', string>> = {
  toggle: 'Show or hide the panel',
  next: 'Next reel',
  prev: 'Previous reel',
  pause: 'Play or pause',
  mute: 'Mute or unmute',
  close: 'Close the panel',
  instagram: 'Instagram',
  tiktok: 'TikTok',
  youtube: 'YouTube',
};

export const GROUPS: readonly { readonly title: string; readonly ids: readonly (Rebindable | 'close')[] }[] = [
  { title: 'From any app', ids: ['toggle'] },
  { title: 'While the panel is open', ids: ['next', 'prev', 'pause', 'mute', 'close'] },
  { title: 'Switch source', ids: ['instagram', 'tiktok', 'youtube'] },
];

export interface KeyEventLike {
  readonly key: string;
  readonly code: string;
  readonly ctrlKey: boolean;
  readonly altKey: boolean;
  readonly metaKey: boolean;
  readonly shiftKey?: boolean;
}

const MODIFIER_KEYS = ['Shift', 'Control', 'Alt', 'Meta', 'CapsLock'];

export function isModifierKey(e: Pick<KeyEventLike, 'key'>): boolean {
  return MODIFIER_KEYS.includes(e.key);
}

/** The binding a key event spells. Letters and digits follow the physical key, so ⌥ and layouts do not change them. */
export function comboOf(e: KeyEventLike): string {
  const base = e.code.startsWith('Key')
    ? e.code.slice(3)
    : e.code.startsWith('Digit')
      ? e.code.slice(5)
      : e.key === ' '
        ? 'Space'
        : e.key.length === 1
          ? e.key.toUpperCase()
          : e.key;
  return (e.ctrlKey ? '⌃' : '') + (e.altKey ? '⌥' : '') + (e.shiftKey ? '⇧' : '') + (e.metaKey ? '⌘' : '') + base;
}

/** Why `combo` cannot go on `id`, or null when it can. */
export function refusal(keys: Keys, id: Rebindable, combo: string): string | null {
  if (id === 'toggle' && !/[⌃⌥⌘]/.test(combo)) return 'Add ⌃, ⌥ or ⌘, since this works in every app';
  const taken = (Object.keys(keys) as Rebindable[]).find((k) => k !== id && keys[k] === combo);
  return taken ? `${combo} is already used by ${LABELS[taken]}` : null;
}

export function commandFor(keys: Keys, combo: string): Rebindable | undefined {
  return (Object.keys(keys) as Rebindable[]).find((k) => keys[k] === combo);
}

const SPOKEN: Readonly<Record<string, string>> = { '⌃': 'Control', '⌥': 'Option', '⇧': 'Shift', '⌘': 'Command' };
const SHORTCUT: Readonly<Record<string, string>> = { '⌃': 'Control', '⌥': 'Alt', '⇧': 'Shift', '⌘': 'Meta' };

function split(combo: string): { mods: string[]; base: string } {
  const mods = [...combo].filter((c) => c in SPOKEN);
  return { mods, base: combo.slice(mods.length) };
}

/** `⌃⌥R` as "Control Option R", for screen readers. */
export function spoken(combo: string): string {
  const { mods, base } = split(combo);
  return [...mods.map((m) => SPOKEN[m]), base].join(' ');
}

/** `⌃⌥R` as "Control+Alt+R", for aria-keyshortcuts. */
export function shortcut(combo: string): string {
  const { mods, base } = split(combo);
  return [...mods.map((m) => SHORTCUT[m]), base.length === 1 ? base.toLowerCase() : base].join('+');
}
