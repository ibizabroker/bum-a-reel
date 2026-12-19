import type { Store } from '../state';
import { SHOULDER, collapsedBox, notchPath } from '../panel/shape';
import { el } from './dom';

// The same outline the panel collapses into, so the open and close animations start and end on it exactly.
export function createNotch(store: Store): HTMLElement {
  const notch = el('div', 'notch', { 'data-notch': '', 'aria-hidden': 'true' });
  const css = getComputedStyle(document.documentElement);
  const box = collapsedBox(parseFloat(css.getPropertyValue('--notch-w')), parseFloat(css.getPropertyValue('--notch-h')));
  notch.style.width = `${box.w}px`;
  notch.style.clipPath = `path('${notchPath(box, SHOULDER)}')`;
  notch.addEventListener('click', () => store.dispatch({ type: 'toggle' }));
  return notch;
}
