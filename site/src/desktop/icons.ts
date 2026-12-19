import { release } from '../release';
import { el, appIcon, glyph } from './dom';

interface DesktopItem {
  label: string;
  href: string;
  tile: HTMLElement;
}

function downloadTile(): HTMLElement {
  const tile = el('span', 'tile tile-dmg', { 'aria-hidden': 'true' });
  tile.append(appIcon('tile-app'), el('span', 'tile-badge', {}, glyph('icons/ui/download.svg')));
  return tile;
}

function githubTile(): HTMLElement {
  return el('span', 'tile tile-github', { 'aria-hidden': 'true' }, glyph('icons/github-mark.svg', 'tile-mark'));
}

export function createDesktopIcons(): HTMLElement {
  const items: DesktopItem[] = [
    { label: 'Download Bum a Reel', href: release.downloadUrl, tile: downloadTile() },
    { label: 'Source code', href: release.repoUrl, tile: githubTile() },
  ];
  const wrap = el('nav', 'desktop-icons', { 'aria-label': 'Desktop' });
  let pointerType = '';
  const anchors = items.map((item) => {
    const a = el('a', 'dicon', { href: item.href, target: '_blank', rel: 'noopener' }, item.tile, el('span', 'dicon-label', {}, item.label));
    a.addEventListener('pointerdown', (e) => (pointerType = e.pointerType));
    // A real desktop selects on a single click and opens on a double click. Keyboard Enter (detail 0) and a
    // tap, which has no double, follow the link.
    a.addEventListener('click', (e) => {
      if (e.detail === 0 || pointerType === 'touch') return;
      e.preventDefault();
      select(a);
      if (e.detail >= 2) window.open(item.href, '_blank', 'noopener');
    });
    return a;
  });
  const select = (chosen: HTMLElement | null) => {
    for (const a of anchors) a.classList.toggle('is-selected', a === chosen);
  };
  wrap.append(...anchors);
  wrap.addEventListener('deselect', () => select(null));
  return wrap;
}
