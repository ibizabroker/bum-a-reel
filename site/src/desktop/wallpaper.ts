import { el } from './dom';
import { defs, pack, shadow } from './pack';

const NS = 'http://www.w3.org/2000/svg';

// "Go on, take one": an open pack of film-strip cigarettes, one slid up and offered.
export function createWallpaper(): HTMLElement {
  const svg = document.createElementNS(NS, 'svg');
  svg.setAttribute('viewBox', '0 0 1600 900');
  svg.setAttribute('aria-hidden', 'true');
  svg.innerHTML = `
    <defs>${defs}</defs>
    <g transform="matrix(7.1 -1.6 9 6.7 1140 1000)" opacity=".55">${shadow()}</g>
    <g transform="translate(1140 990) rotate(-13) scale(7.3)">${pack()}</g>`;
  return el('div', 'wallpaper', { 'aria-hidden': 'true' }, svg);
}
