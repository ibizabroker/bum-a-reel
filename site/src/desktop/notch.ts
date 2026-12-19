import type { Store } from '../state';
import { collapsedBox, notchPath } from '../panel/shape';
import { el } from './dom';

// The same outline the panel collapses into, so the open and close animations start and end on it exactly.
export function createNotch(store: Store): HTMLElement {
  const notch = el('div', 'notch', { 'data-notch': '', 'aria-hidden': 'true' });
  const shape = () => {
    const css = getComputedStyle(document.documentElement);
    const px = (name: string) => parseFloat(css.getPropertyValue(name));
    const box = collapsedBox(px('--notch-w'), px('--notch-h'), px('--pt'));
    notch.style.width = `${box.w}px`;
    notch.style.clipPath = `path('${notchPath(box)}')`;
  };
  shape();
  // The notch follows the point size, and a phone's is narrower (see tokens.css).
  window.addEventListener('resize', shape);
  notch.addEventListener('click', () => store.dispatch({ type: 'toggle' }));
  return notch;
}
