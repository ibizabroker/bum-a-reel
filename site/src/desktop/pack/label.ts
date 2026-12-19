import { EMBER, INK, PAPER, TAN, n, rad, range } from './geometry';

// Lower-case letters built from one round bowl, as [path, advance]. y points up, x-height is 6.6.
const LETTERS: Record<string, [string, number]> = {
  b: ['M0 10.6V3.3A3.3 3.3 0 1 1 0 3.31', 10.4],
  u: ['M0 6.6V3.3A3.3 3.3 0 0 1 6.6 3.3V6.6', 10.4],
  m: ['M0 0V4.1A2.5 2.5 0 0 0 5 4.1V0M5 4.1A2.5 2.5 0 0 0 10 4.1V0', 13.8],
  a: ['M6.6 6.6V0M6.6 3.3A3.3 3.3 0 1 1 6.6 3.29', 10.4],
  r: ['M0 0V3.3A3.3 3.3 0 0 0 3.6 6.6', 6.6],
  e: ['M0.2 3.3H6.6A3.3 3.3 0 1 1 5.6 0.95', 10],
  l: ['M0 10.6V0', 3.6],
  ' ': ['', 4.4],
};

function lettering(text: string): string {
  let x = 0;
  return [...text]
    .map((letter) => {
      const [d, advance] = LETTERS[letter]!;
      const out = `<path transform="translate(${n(x)} 0)" d="${d}"/>`;
      x += advance;
      return out;
    })
    .join('');
}

export function label(): string {
  const ring = (r: number, width: number, colour: string): string =>
    `<circle r="${r}" fill="none" stroke="${colour}" stroke-width="${width}"/>`;
  const holes = range(5)
    .map((i) => rad(i * 72 + 18))
    .map((a) => `<circle cx="${n(10.4 * Math.cos(a))}" cy="${n(10.4 * Math.sin(a))}" r="4.2" fill="${PAPER}"/>`)
    .join('');
  return `<rect x="-40" y="-60" width="140" height="140" fill="${PAPER}"/>
    <g clip-path="url(#pack-label)"><g transform="translate(28 24)">
      ${ring(49, 4, EMBER)}${ring(42, 4, TAN)}${ring(31, 4, INK)}${ring(23.2, 3.6, EMBER)}
      <circle r="18.4" fill="${INK}"/>${holes}<circle r="2.8" fill="${EMBER}"/>
    </g></g>
    <g transform="translate(4.6 52.6) scale(.545)" fill="none" stroke="${INK}" stroke-width="2.5">${lettering('bum a reel')}</g>`;
}
