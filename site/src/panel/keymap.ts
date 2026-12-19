import type { Action, Source, State } from '../state';

export type Command = 'next' | 'prev' | 'pause' | 'mute' | 'close' | 'toggle' | Source;

export interface KeyEventLike {
  readonly key: string;
  readonly code: string;
  readonly ctrlKey: boolean;
  readonly altKey: boolean;
  readonly metaKey: boolean;
}

const SOURCE_KEYS: Readonly<Record<string, Source>> = {
  '1': 'instagram',
  '2': 'tiktok',
  '3': 'youtube',
};

const PLAIN_KEYS: Readonly<Record<string, Command>> = {
  j: 'next',
  arrowdown: 'next',
  k: 'prev',
  arrowup: 'prev',
  ' ': 'pause',
  m: 'mute',
  escape: 'close',
};

export function identify(e: KeyEventLike): Command | null {
  if (e.ctrlKey && e.altKey && !e.metaKey) return e.code === 'KeyR' ? 'toggle' : null;
  if (e.metaKey && !e.ctrlKey && !e.altKey) return SOURCE_KEYS[e.key] ?? null;
  if (e.ctrlKey || e.altKey || e.metaKey) return null;
  return PLAIN_KEYS[e.key.toLowerCase()] ?? null;
}

export function actionFor(command: Command, state: State): Action | undefined {
  if (command === 'toggle') return { type: 'toggle' };
  if (!state.open) return undefined;
  switch (command) {
    case 'next':
      return { type: 'next' };
    case 'prev':
      return { type: 'prev' };
    case 'pause':
      return { type: 'togglePause' };
    case 'mute':
      return { type: 'toggleMute' };
    case 'close':
      return { type: 'close' };
    default:
      return { type: 'setSource', source: command };
  }
}

export function isTypingTarget(target: EventTarget | null): boolean {
  if (!(target instanceof HTMLElement)) return false;
  return target.isContentEditable || /^(INPUT|TEXTAREA|SELECT)$/.test(target.tagName);
}
