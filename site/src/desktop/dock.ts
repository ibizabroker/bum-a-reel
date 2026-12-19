import type { Store } from '../state';
import { release } from '../release';
import { el, appIcon, glyph } from './dom';

const BASE = 52;
const MAX_SCALE = 1.62;
const REACH = 150;

function item(label: string, icon: HTMLElement, tag: 'button' | 'a', attrs: Record<string, string>): HTMLElement {
  const node = el(tag, 'dock-item', { 'aria-label': label, ...attrs }, el('span', 'dock-tip', { 'aria-hidden': 'true' }, label), icon);
  if (tag === 'button') node.setAttribute('type', 'button');
  return node;
}

function bounce(node: HTMLElement): void {
  node.classList.remove('is-bouncing');
  void node.offsetWidth;
  node.classList.add('is-bouncing');
}

export function createDock(store: Store): HTMLElement {
  const appBtn = item('Bum a Reel', appIcon('dock-icon'), 'button', { 'data-running': '' });
  appBtn.append(el('span', 'dock-dot', { 'aria-hidden': 'true' }));
  appBtn.addEventListener('click', () => {
    bounce(appBtn);
    store.dispatch({ type: 'toggle' });
  });

  const gear = el('span', 'dock-icon dock-tile tile-gear', { 'aria-hidden': 'true' }, glyph('icons/ui/settings.svg', 'dock-mark'));
  const settingsBtn = item('Settings', gear, 'button', {});
  settingsBtn.addEventListener('click', () => {
    bounce(settingsBtn);
    store.dispatch({ type: 'openSettings' });
  });

  const dl = el('span', 'dock-icon dock-tile tile-download', { 'aria-hidden': 'true' }, glyph('icons/ui/download.svg', 'dock-mark'));
  const downloadLink = item(release.version ? `Download v${release.version}` : 'Download', dl, 'a', {
    href: release.downloadUrl,
    target: '_blank',
    rel: 'noopener',
  });

  const gh = el('span', 'dock-icon dock-tile tile-github', { 'aria-hidden': 'true' }, glyph('icons/github-mark.svg', 'dock-mark'));
  const githubLink = item('GitHub', gh, 'a', { href: release.repoUrl, target: '_blank', rel: 'noopener' });

  const items = [appBtn, settingsBtn, downloadLink, githubLink];
  const dock = el('nav', 'dock', { 'aria-label': 'Dock' });
  dock.append(appBtn, settingsBtn, el('span', 'dock-sep', { role: 'separator', 'aria-orientation': 'vertical' }), downloadLink, githubLink);

  const magnify = (x: number) => {
    for (const node of items) {
      const rect = node.getBoundingClientRect();
      const center = rect.left + rect.width / 2;
      const d = Math.abs(x - center) / REACH;
      const scale = 1 + (MAX_SCALE - 1) * Math.exp(-d * d * 1.6);
      node.style.setProperty('--size', `${(BASE * scale).toFixed(1)}px`);
    }
  };
  const reset = () => {
    dock.classList.add('is-settling');
    for (const node of items) node.style.setProperty('--size', `${BASE}px`);
  };
  const canHover = window.matchMedia('(hover: hover) and (pointer: fine)');
  const reduced = window.matchMedia('(prefers-reduced-motion: reduce)');
  dock.addEventListener('mousemove', (e) => {
    if (!canHover.matches || reduced.matches) return;
    dock.classList.remove('is-settling');
    magnify(e.clientX);
  });
  dock.addEventListener('mouseleave', reset);

  const sync = (open: boolean) => appBtn.classList.toggle('is-open', open);
  sync(store.getState().open);
  store.subscribe((s, p) => {
    if (s.open !== p.open) sync(s.open);
  });
  return dock;
}
