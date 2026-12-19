import { el, glyph, isolatePointer } from './dom';
import type { Command } from './keymap';

interface Cap {
  readonly command: Command;
  readonly face: string;
  readonly name: string;
  readonly label: string;
  readonly shortcut: string;
  readonly wide?: boolean;
}

const CAPS: readonly Cap[] = [
  { command: 'next', face: 'J', name: 'J', label: 'next', shortcut: 'j' },
  { command: 'prev', face: 'K', name: 'K', label: 'previous', shortcut: 'k' },
  { command: 'pause', face: 'space', name: 'Space', label: 'pause', shortcut: ' ', wide: true },
  { command: 'mute', face: 'M', name: 'M', label: 'mute', shortcut: 'm' },
  { command: 'close', face: 'esc', name: 'Escape', label: 'close', shortcut: 'Escape' },
  { command: 'toggle', face: '⌃⌥R', name: 'Control Option R', label: 'toggle', shortcut: 'Control+Alt+R' },
];

export interface Widget {
  readonly el: HTMLElement;
  say(message: string): void;
  press(command: Command): void;
  release(command: Command): void;
}

export function createWidget(perform: (command: Command) => boolean): Widget {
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
    const button = el('button', `keycap${cap.wide ? ' keycap--wide' : ''}`, {
      type: 'button',
      'aria-label': `${cap.name}, ${cap.label}`,
      'aria-keyshortcuts': cap.shortcut,
    });
    button.textContent = cap.face;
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
