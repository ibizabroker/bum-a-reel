import type { Store } from '../state';
import { el, appIcon, glyph } from './dom';

const SHOW_DELAY_MS = 1200;
const VISIBLE_MS = 9000;

export function createNotification(store: Store): HTMLElement {
  const close = el('button', 'banner-close', { type: 'button', 'aria-label': 'Dismiss notification' }, glyph('icons/ui/x.svg'));
  const body = el(
    'div',
    'banner-body',
    { role: 'button', tabindex: '0' },
    appIcon('banner-icon'),
    el(
      'div',
      'banner-text',
      {},
      el('div', 'banner-title', {}, 'Bum a Reel is running'),
      el(
        'div',
        'banner-line',
        {},
        el('span', 'on-pointer', {}, ''),
        el('span', 'on-touch', {}, 'Tap the notch to open it.'),
      ),
    ),
    el('div', 'banner-time', {}, 'now'),
  );
  const hint = body.querySelector<HTMLElement>('.on-pointer')!;
  const say = (toggle: string) => {
    hint.textContent = `Click the notch or press ${toggle}.`;
  };
  say(store.getState().keys.toggle);
  store.subscribe((state, prev) => {
    if (state.keys.toggle !== prev.keys.toggle) say(state.keys.toggle);
  });
  const banner = el('aside', 'banner', { 'aria-label': 'Notification' }, close, body);

  let hideTimer = 0;
  const dismiss = () => {
    clearTimeout(hideTimer);
    banner.classList.remove('is-shown');
  };
  const arm = () => {
    clearTimeout(hideTimer);
    hideTimer = window.setTimeout(dismiss, VISIBLE_MS);
  };
  const activate = () => {
    store.dispatch({ type: 'open' });
    dismiss();
  };

  close.addEventListener('click', dismiss);
  body.addEventListener('click', activate);
  body.addEventListener('keydown', (e) => {
    if (e.key === 'Enter' || e.key === ' ') {
      e.preventDefault();
      activate();
    }
  });
  banner.addEventListener('mouseenter', () => clearTimeout(hideTimer));
  banner.addEventListener('mouseleave', () => {
    if (banner.classList.contains('is-shown')) arm();
  });
  banner.addEventListener('focusin', () => clearTimeout(hideTimer));

  setTimeout(() => {
    banner.classList.add('is-shown');
    arm();
  }, SHOW_DELAY_MS);
  return banner;
}
