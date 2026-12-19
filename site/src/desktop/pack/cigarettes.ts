import { EMBER, FRONT, INK, PAPER, PAPER_DIM, PITCH, TAN, TAN_DARK, TAN_LIGHT, area, n, path, project, rad, range, type Point } from './geometry';

export const R = 4.45;
export const CIG_TOP = 83;
export const FILTER = 23;

export interface Cigarette {
  x: number;
  z: number;
  top: number;
}

export const cigarettes: Cigarette[] = [
  ...range(6).map((i) => ({ x: 5.6 + i * 8.96, z: 6.2, top: CIG_TOP + 0.6 })),
  ...[0, 0.8, 46, 16, 0, 0.6].map((up, i) => ({ x: 5.6 + i * 8.96, z: 16, top: CIG_TOP + up })),
];

// A point on the paper: `turn` is degrees round from the side that faces us.
export function onPaper({ x, z }: Cigarette, turn: number, y: number): Point {
  const [cx, cy] = project(x, y, z);
  return [cx + R * Math.sin(rad(turn)), cy + R * Math.sin(PITCH) * Math.cos(rad(turn))];
}

export function wrap(c: Cigarette, from: number, to: number, bottom: number, top: number): Point[] {
  const turns = range(13).map((i) => from + ((to - from) * i) / 12);
  return [...turns.map((t) => onPaper(c, t, top)), ...turns.reverse().map((t) => onPaper(c, t, bottom))];
}

export function sprockets(c: Cigarette): string {
  const bottom = FRONT - 12;
  const top = c.top - FILTER - 1.6;
  const rows = Math.floor((top - bottom) / 2.7);
  return range(Math.max(rows, 0))
    .flatMap((i) => [-46, 46].map((turn) => area(wrap(c, turn - 10, turn + 10, top - i * 2.7 - 1.45, top - i * 2.7))))
    .join('');
}

export function frameLines(c: Cigarette): string {
  return range(5)
    .map((i) => c.top - FILTER - 8.4 - i * 9.3)
    .filter((y) => y > FRONT - 10)
    .map((y) => area(wrap(c, -24, 24, y, y + 0.75)))
    .join('');
}

export function drawCigarette(c: Cigarette): string {
  const seam = c.top - FILTER;
  const low = FRONT - 24;
  const [cx, cy] = project(c.x, c.top, c.z);
  const end = (r: number, fill: string): string =>
    `<ellipse cx="${n(cx)}" cy="${n(cy)}" rx="${r}" ry="${n(r * Math.sin(PITCH))}" fill="${fill}"/>`;
  return [
    path(area(wrap(c, -90, 90, low, seam)), PAPER),
    path(area(wrap(c, -90, -38, low, seam)), PAPER_DIM),
    path(sprockets(c) + frameLines(c), INK),
    path(area(wrap(c, -90, 90, seam, c.top)), TAN),
    path(area(wrap(c, -90, -38, seam, c.top)), TAN_DARK),
    path(area(wrap(c, 34, 56, seam + 1.4, c.top - 0.4)), TAN_LIGHT),
    path(area(wrap(c, -90, 90, seam, seam + 0.9)), EMBER),
    path(area(wrap(c, -90, 90, low, FRONT + 17)), 'url(#pack-sink)'),
    end(R, TAN_LIGHT),
    end(R - 0.7, PAPER),
  ].join('');
}
