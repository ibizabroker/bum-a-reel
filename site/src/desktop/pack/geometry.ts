// The pack is modelled in millimetres (x right, y up, z towards the viewer) and projected flat,
// so its faces, the cigarettes and the shadow all agree.

export type Point = [number, number];

export const INK = '#111113';
export const PAPER = '#f4f1ea';
export const PAPER_DIM = '#d8cfc2';
export const PAPER_DARK = '#a5978a';
export const EMBER = '#ff5a1f';
export const SHADE = '#8f2406';
export const TAN = '#d9a46b';
export const TAN_DARK = '#a96f3c';
export const TAN_LIGHT = '#efc594';

// The base is far below the screen's edge.
export const BASE = -50;
export const W = 56;
export const D = 23;
export const FRONT = 62;
export const HINGE = 69;
export const LID = 20;
export const YAW = rad(27);
export const PITCH = rad(19);

export function rad(deg: number): number {
  return (deg * Math.PI) / 180;
}

export function project(x: number, y: number, z: number): Point {
  const depth = z * Math.cos(YAW) - x * Math.sin(YAW);
  return [x * Math.cos(YAW) + z * Math.sin(YAW), depth * Math.sin(PITCH) - y * Math.cos(PITCH)];
}

export const n = (v: number): string => v.toFixed(2);
export const line = (points: Point[]): string => `M${points.map(([x, y]) => `${n(x)} ${n(y)}`).join('L')}`;
export const area = (points: Point[]): string => `${line(points)}Z`;
export const path = (d: string, fill: string, extra = ''): string => `<path d="${d}" fill="${fill}" ${extra}/>`;
export const range = (count: number): number[] => Array.from({ length: count }, (_, i) => i);

// A face's own flat coordinates (y up) mapped to the picture.
export function faceMatrix(o: Point, x: Point, y: Point): string {
  return `matrix(${[x[0] - o[0], x[1] - o[1], y[0] - o[0], y[1] - o[1], o[0], o[1]].map((v) => v.toFixed(4)).join(' ')})`;
}
