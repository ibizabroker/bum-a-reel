import type { Store } from '../state';
import { el, glyph, asset } from './dom';
import { startClock } from './clock';

const APP_MENUS = ['File', 'Edit', 'View', 'Window', 'Help'];

export function createMenuBar(store: Store): HTMLElement {
  const left = el('div', 'menubar-side');
  left.append(el('span', 'menu-item menu-app', { 'aria-hidden': 'true' }, 'Bum a Reel'));
  for (const name of APP_MENUS) left.append(el('span', 'menu-item', { 'aria-hidden': 'true' }, name));

  const status = el('button', 'menu-item status-item', {
    type: 'button',
    'aria-label': 'Bum a Reel',
    'aria-pressed': 'false',
    'data-status-item': '',
  });
  const mark = el('span', 'status-mark', { 'aria-hidden': 'true' });
  mark.style.setProperty('--glyph', `url("${asset('icons/menubar/MenuBarIcon@2x.png')}")`);
  status.append(mark);
  status.addEventListener('click', () => store.dispatch({ type: 'toggle' }));

  const clock = el('span', 'menu-item menu-clock', { 'aria-label': 'Current time' });
  startClock(clock);

  const right = el('div', 'menubar-side menubar-right');
  right.append(
    status,
    el('span', 'menu-item', { 'aria-hidden': 'true' }, glyph('icons/ui/battery-full.svg', 'menu-glyph')),
    el('span', 'menu-item', { 'aria-hidden': 'true' }, glyph('icons/ui/wifi.svg', 'menu-glyph')),
    el('span', 'menu-item', { 'aria-hidden': 'true' }, glyph('icons/ui/search.svg', 'menu-glyph')),
    clock,
  );

  const bar = el('header', 'menubar', { role: 'banner' }, left, el('div', 'notch-gap'), right);

  const sync = (open: boolean) => {
    status.setAttribute('aria-pressed', String(open));
    status.classList.toggle('is-active', open);
  };
  sync(store.getState().open);
  store.subscribe((s, p) => {
    if (s.open !== p.open) sync(s.open);
  });
  return bar;
}
