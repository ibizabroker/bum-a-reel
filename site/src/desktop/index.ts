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

// Controls that open or toggle the panel themselves. Any other click is outside the panel and closes it, as
// the app's global mouse monitor does.
const OPENERS = '[data-status-item], [data-notch], .banner, .dock-item[data-running]';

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
    const target = e.target as Element;
    if (!target.closest('.dicon')) icons.dispatchEvent(new Event('deselect'));
    if (!target.closest(OPENERS)) store.dispatch({ type: 'close' });
  });
  root.replaceChildren(desk, createPhonePage());
};
