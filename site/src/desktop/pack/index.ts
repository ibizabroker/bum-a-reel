import { foil, frontFace, lid, lidFaces, sideFace } from './box';
import { cigarettes, drawCigarette, sprockets, wrap } from './cigarettes';
import { BASE, D, FRONT, HINGE, PAPER, PAPER_DARK, PAPER_DIM, SHADE, W, area, faceMatrix, line, n, path, project, rad, type Point } from './geometry';
import { label } from './label';

const offered = cigarettes.reduce((a, b) => (b.top > a.top ? b : a));
const lidShadow = path(area(wrap(offered, -90, 90, FRONT, offered.top)), '#85766b', 'transform="translate(-12 2)"');

export function pack(): string {
  const front = faceMatrix(project(0, 0, D), project(1, 0, D), project(0, 1, D));
  const side = faceMatrix(project(0, 0, D), project(0, 0, D + 1), project(0, 1, D));
  const frame = (inset: number, top: number, dip: number): string => {
    const at = (x: number, y: number): string => project(x, y, D - 0.8).map(n).join(' ');
    return `M${at(inset, FRONT - 4)}L${at(inset, top)}L${at(11, top)}C${at(18, top)} ${at(17, top - dip)} ${at(25, top - dip)}L${at(W - 25, top - dip)}C${at(W - 17, top - dip)} ${at(W - 18, top)} ${at(W - 11, top)}L${at(W - inset, top)}L${at(W - inset, FRONT - 4)}Z`;
  };
  const sideFrame = area([project(0.8, HINGE - 2, 1), project(0.8, FRONT + 9, 1), project(0.8, FRONT + 8, D - 0.8), project(0.8, FRONT - 3, D - 0.8)]);
  return [
    path(area(lid.front), PAPER_DIM, 'stroke="#fff" stroke-width=".3" stroke-linejoin="round"'),
    path(area(lid.right), PAPER),
    path(area(lid.top), PAPER_DARK),
    `<g clip-path="url(#pack-lid)">${lidShadow}</g>`,
    path(area(lid.left), PAPER_DARK),
    path(area([lid.left[0]!, lid.left[3]!, project(0, FRONT, D), project(W, HINGE, 0)]), '#6f6259'),
    foil(),
    cigarettes.map(drawCigarette).join(''),
    path(sideFrame, '#8d8077'),
    path(frame(0.8, FRONT + 8, 6), PAPER_DIM, 'stroke="#fff" stroke-width=".3"'),
    `<g clip-path="url(#pack-side)"><g transform="${side}">${label()}</g>${path(area(sideFace), '#6b3a1a', 'opacity=".46"')}</g>`,
    `<g clip-path="url(#pack-front)"><g transform="${front}">${label()}</g></g>`,
    path(line([project(0, BASE, D), project(0, FRONT, D), project(W, FRONT, D)]), 'none', 'stroke="#fff" stroke-width=".35"'),
  ].join('');
}

// Light passes through the sprocket holes, so the shadow reads as film too. Its lid hangs lower to leave them clear.
export function shadow(): string {
  const drop = (face: Point[]): Point[] => face.map(([x, y]) => [x, y + 12]);
  const opened = lidFaces(rad(112));
  const gap = [project(0, 40, 0), ...drop([opened.left[3]!, opened.right[3]!]), frontFace[2]!];
  const box = [frontFace, sideFace, gap, ...Object.values(opened).map(drop)].map((face) =>
    path(area(face), SHADE, `stroke="${SHADE}" stroke-width="1.2" stroke-linejoin="round"`),
  );
  const sticks = cigarettes.map((c) =>
    path(area(wrap(c, -90, 90, FRONT - 10, c.top)) + sprockets(c), SHADE, 'fill-rule="evenodd"'),
  );
  return [...box, ...sticks].join('');
}

export const defs = `
  <clipPath id="pack-front"><path d="${area(frontFace)}"/></clipPath>
  <linearGradient id="pack-sink" x2="0" y2="1">
    <stop stop-color="#4a1c08" stop-opacity="0"/><stop offset=".55" stop-color="#4a1c08" stop-opacity=".5"/>
  </linearGradient>
  <clipPath id="pack-lid"><path d="${area(lid.top)}"/></clipPath>
  <clipPath id="pack-label"><path d="M-40 -60H100V49.4H-40Z"/></clipPath>
  <clipPath id="pack-side"><path d="${area(sideFace)}"/></clipPath>
`;
