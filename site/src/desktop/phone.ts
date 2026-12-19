import { release } from '../release';
import { el, appIcon, glyph } from './dom';

export function createPhonePage(): HTMLElement {
  const download = el('a', 'phone-btn phone-btn-primary', { href: release.downloadUrl }, glyph('icons/ui/download.svg'), 'Download for Mac');
  const github = el('a', 'phone-btn', { href: release.repoUrl }, glyph('icons/github-mark.svg'), 'View on GitHub');
  return el(
    'main',
    'phone',
    {},
    appIcon('phone-icon'),
    el('h1', 'phone-title', {}, 'Bum a Reel'),
    el('p', 'phone-pitch', {}, 'Reels, TikToks and Shorts, tucked into your MacBook notch.'),
    el('div', 'phone-actions', {}, download, github),
    el('p', 'phone-note', {}, 'A macOS menu bar app. Open this site on a Mac for the full desktop.'),
    el('pre', 'phone-brew', {}, `${release.brewTap}\n${release.brewInstall}`),
    el('p', 'legal', {}, 'Not affiliated with Instagram, TikTok or YouTube.'),
  );
}
