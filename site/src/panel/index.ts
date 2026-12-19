import './panel.css';
import type { Mount } from '../area';
import { bindKeyboard } from './keyboard';
import { actionFor, type Command } from './keymap';
import { createNotchPanel } from './panel';
import { closedHint, describeChange, describeStep } from './readout';
import { createWidget } from './widget';

export const mount: Mount = (root, store) => {
  const perform = (command: Command): boolean => {
    const action = actionFor(command, store.getState());
    if (!action) {
      widget.say(closedHint(store.getState().keys.toggle));
      return false;
    }
    store.dispatch(action);
    const step = describeStep(command);
    if (step) widget.say(step);
    return true;
  };

  const widget = createWidget(store, perform);
  const panel = createNotchPanel(store, perform);
  store.subscribe((state, prev) => {
    const message = describeChange(state, prev);
    if (message) widget.say(message);
  });
  bindKeyboard(store, widget, perform);
  root.append(panel.el, widget.el);
};
