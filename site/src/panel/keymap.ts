import { commandFor, comboOf, type KeyEventLike, type Keys, type Rebindable } from '../keys';
import type { Action, State } from '../state';

export type Command = Rebindable | 'close';

export type { KeyEventLike };

/** ↑ ↓ and Esc are not rebindable. Every other key comes from the bindings in the store. */
export function identify(e: KeyEventLike, keys: Keys): Command | null {
  if (!e.ctrlKey && !e.altKey && !e.metaKey) {
    if (e.key === 'ArrowDown') return 'next';
    if (e.key === 'ArrowUp') return 'prev';
    if (e.key === 'Escape') return 'close';
  }
  return commandFor(keys, comboOf(e)) ?? null;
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
