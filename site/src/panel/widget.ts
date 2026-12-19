import { el, glyph, isolatePointer } from './dom';
import { shortcut, spoken, type Keys } from '../keys';
import type { Store } from '../state';
import type { Command } from './keymap';

interface Cap {
  readonly command: Command;
  readonly label: string;
}

const CAPS: readonly Cap[] = [
  { command: 'next', label: 'next' },
  { command: 'prev', label: 'previous' },
  { command: 'pause', label: 'pause' },
  { command: 'mute', label: 'mute' },
  { command: 'close', label: 'close' },
  { command: 'toggle', label: 'toggle' },
];

/** Esc is fixed. Every other keycap shows whatever the store currently binds. */
function comboFor(command: Command, keys: Keys): string {
  return command === 'close' ? 'Esc' : keys[command];
}

function face(combo: string): string {
  return combo === 'Space' ? 'space' : combo === 'Esc' ? 'esc' : combo;
}

export interface Widget {
  readonly el: HTMLElement;
  say(message: string): void;
  press(command: Command): void;
  release(command: Command): void;
}

export function createWidget(store: Store, perform: (command: Command) => boolean): Widget {
  const root = el('section', 'keys-hud', { 'aria-label': 'Try the keys' });
  const title = el('header', 'keys-hud__title');
  title.append(glyph('ui/keyboard.svg', 13));
  const heading = el('span');
  heading.textContent = 'Try the keys';
  title.append(heading);

  const row = el('div', 'keys-hud__row');
  const caps = new Map<Command, HTMLButtonElement>();
  for (const cap of CAPS) {
    const cell = el('div', 'keys-hud__cell');
    const button = el('button', 'keycap', { type: 'button' });
    const caption = el('span', 'keys-hud__caption', { 'aria-hidden': 'true' });
    caption.textContent = cap.label;
    button.addEventListener('mousedown', (e) => e.preventDefault());
    button.addEventListener('click', () => {
      flash(cap.command);
      perform(cap.command);
    });
    cell.append(button, caption);
    row.append(cell);
    caps.set(cap.command, button);
  }

  const labelled = (keys: Keys) =>
    CAPS.forEach((cap) => {
      const button = caps.get(cap.command)!;
      const combo = comboFor(cap.command, keys);
      button.textContent = face(combo);
      button.classList.toggle('keycap--wide', face(combo).length > 3);
      button.setAttribute('aria-label', `${spoken(combo)}, ${cap.label}`);
      button.setAttribute('aria-keyshortcuts', cap.command === 'close' ? 'Escape' : shortcut(combo));
    });
  labelled(store.getState().keys);
  store.subscribe((state, prev) => {
    if (state.keys !== prev.keys) labelled(state.keys);
  });

  const readout = el('p', 'keys-hud__readout', { role: 'status', 'aria-live': 'polite' });
  readout.textContent = 'Press a key, or click one.';
  root.append(title, row, readout);
  isolatePointer(root);

  const flashTimers = new Map<Command, number>();
  const flash = (command: Command) => {
    const button = caps.get(command);
    if (!button) return;
    button.classList.add('is-pressed');
    clearTimeout(flashTimers.get(command));
    flashTimers.set(command, window.setTimeout(() => button.classList.remove('is-pressed'), 140));
  };

  return {
    el: root,
    say: (message) => {
      readout.textContent = message;
    },
    press: (command) => caps.get(command)?.classList.add('is-pressed'),
    release: (command) => caps.get(command)?.classList.remove('is-pressed'),
  };
}
