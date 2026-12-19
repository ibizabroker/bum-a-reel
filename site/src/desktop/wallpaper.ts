import { el } from './dom';

const NS = 'http://www.w3.org/2000/svg';

function ribbon(d: string, fill: string, blur: number, opacity: number): SVGElement {
  const path = document.createElementNS(NS, 'path');
  path.setAttribute('d', d);
  path.setAttribute('fill', fill);
  path.setAttribute('opacity', String(opacity));
  path.setAttribute('style', `filter: blur(${blur}px)`);
  return path;
}

// "Afterglow": a night sky bleeding into a magenta and amber horizon, with soft ribbons of light.
export function createWallpaper(): HTMLElement {
  const svg = document.createElementNS(NS, 'svg');
  svg.setAttribute('viewBox', '0 0 1600 1000');
  svg.setAttribute('preserveAspectRatio', 'xMidYMid slice');
  svg.setAttribute('aria-hidden', 'true');
  svg.append(
    ribbon('M-100 620 C 200 420, 520 760, 860 560 S 1400 380, 1760 560 L1760 1100 L-100 1100Z', 'url(#a)', 28, 0.85),
    ribbon('M-100 720 C 260 560, 600 900, 960 700 S 1480 560, 1760 700 L1760 1100 L-100 1100Z', 'url(#b)', 22, 0.9),
    ribbon('M-100 830 C 300 720, 700 980, 1060 820 S 1500 760, 1760 840 L1760 1100 L-100 1100Z', 'url(#c)', 14, 0.95),
  );
  const defs = document.createElementNS(NS, 'defs');
  defs.innerHTML = `
    <linearGradient id="a" x1="0" x2="1"><stop offset="0" stop-color="#7a3cff"/><stop offset="1" stop-color="#ff4f9a"/></linearGradient>
    <linearGradient id="b" x1="0" x2="1"><stop offset="0" stop-color="#ff5a7a"/><stop offset="1" stop-color="#ffb347"/></linearGradient>
    <linearGradient id="c" x1="0" x2="1"><stop offset="0" stop-color="#1c0f3d"/><stop offset="1" stop-color="#3a1458"/></linearGradient>`;
  svg.prepend(defs);
  return el('div', 'wallpaper', { 'aria-hidden': 'true' }, svg);
}
