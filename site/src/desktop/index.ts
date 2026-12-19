import type { Mount } from '../area';
import { el } from './dom';
import { createWallpaper } from './wallpaper';
import { createMenuBar } from './menubar';
import { createNotch } from './notch';
import { createNotification } from './notification';
import { createDesktopIcons } from './icons';
import { createDock } from './dock';
import { createPhonePage } from './phone';
import './desktop.css';

const KEEP = '.menubar, .banner, .dock, .dicon, .notch';

export const mount: Mount = (root, store) => {
  const icons = createDesktopIcons();
  const desk = el(
    'div',
    'desk',
    {},
    createWallpaper(),
    icons,
    createNotification(store),
    createMenuBar(store),
    createNotch(store),
    createDock(store),
    el('p', 'legal legal-desk', {}, 'Not affiliated with Instagram, TikTok or YouTube.'),
  );
  desk.addEventListener('click', (e) => {
    if ((e.target as Element).closest(KEEP)) return;
    icons.dispatchEvent(new Event('deselect'));
    store.dispatch({ type: 'close' });
  });
  root.replaceChildren(desk, createPhonePage());
};
