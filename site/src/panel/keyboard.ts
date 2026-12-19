import type { Store } from '../state';
import { actionFor, identify, isTypingTarget, type Command } from './keymap';
import type { Widget } from './widget';

export function bindKeyboard(store: Store, widget: Widget, perform: (command: Command) => boolean): void {
  const held = new Map<string, Command>();

  // The phone layout has no panel, so its keys would only change hidden state.
  const phone = window.matchMedia('(max-width: 759.98px)');

  window.addEventListener('keydown', (e) => {
    if (e.defaultPrevented || e.isComposing || isTypingTarget(e.target) || phone.matches) return;
    const state = store.getState();
    const command = identify(e);
    if (!command) return;
    // Settings owns the other keys while it is open. The global shortcut and Esc still reach the panel.
    if (state.settingsOpen && command !== 'toggle' && command !== 'close') return;
    const handled = actionFor(command, state) !== undefined;
    if (e.repeat) {
      if (handled) e.preventDefault();
      return;
    }
    held.set(e.code, command);
    widget.press(command);
    perform(command);
    if (handled) e.preventDefault();
  });

  window.addEventListener('keyup', (e) => {
    const command = held.get(e.code);
    if (!command) return;
    held.delete(e.code);
    widget.release(command);
    if (command === 'pause') e.preventDefault();
  });

  window.addEventListener('blur', () => {
    held.forEach((command) => widget.release(command));
    held.clear();
  });
}
