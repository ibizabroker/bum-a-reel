import { BASE, D, FRONT, HINGE, LID, W, area, path, project, rad, range, type Point } from './geometry';

export function lidFaces(angle: number): Record<'top' | 'front' | 'left' | 'right', Point[]> {
  const at = (x: number, up: number, z: number): Point =>
    project(x, HINGE + up * Math.cos(angle) + z * Math.sin(angle), z * Math.cos(angle) - up * Math.sin(angle));
  const drop = FRONT - HINGE;
  const side = (x: number): Point[] => [at(x, 0, 0), at(x, LID, 0), at(x, LID, D), at(x, drop, D)];
  return {
    top: [at(0, LID, 0), at(W, LID, 0), at(W, LID, D), at(0, LID, D)],
    front: [at(0, drop, D), at(W, drop, D), at(W, LID, D), at(0, LID, D)],
    left: side(0),
    right: side(W),
  };
}

export const lid = lidFaces(rad(82));
export const frontFace: Point[] = [project(0, BASE, D), project(W, BASE, D), project(W, FRONT, D), project(0, FRONT, D)];
export const sideFace: Point[] = [project(0, BASE, 0), project(0, BASE, D), project(0, FRONT, D), project(0, HINGE, 0)];

// The liner behind the back row: one crumpled sheet, each crease a flat facet.
export function foil(): string {
  const xs = [0, 5, 11, 16, 23, 28, 34, 41, 46, 52, W];
  const tops = [86, 90, 87.5, 92, 89, 91.5, 88, 92.5, 89.5, 91, 87];
  const tones = ['#f7f3ec', '#c9bfb2', '#e6ded2', '#b5a99c', '#fffdf8'];
  return range(xs.length - 1)
    .flatMap((i) => {
      const [x0, x1, t0, t1] = [xs[i]!, xs[i + 1]!, tops[i]!, tops[i + 1]!];
      const low = HINGE - 6;
      return [
        path(area([project(x0, low, 1.5), project(x0, t0, 1.5), project(x1, t1, 1.5)]), tones[i % 5]!),
        path(area([project(x0, low, 1.5), project(x1, t1, 1.5), project(x1, low, 1.5)]), tones[(i + 3) % 5]!),
      ];
    })
    .join('');
}
