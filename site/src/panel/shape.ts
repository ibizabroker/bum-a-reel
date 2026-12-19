export const SHOULDER = 10;
export const EXPANDED_BOTTOM_RADIUS = 28;

export interface Box {
  readonly w: number;
  readonly h: number;
  readonly r: number;
  readonly shoulder: number;
}

export function expandedBox(videoW: number, videoH: number, notchW: number, point = 1): Box {
  const shoulder = SHOULDER * point;
  return { w: Math.max(videoW, notchW) + 2 * shoulder, h: videoH, r: EXPANDED_BOTTOM_RADIUS * point, shoulder };
}

export function collapsedBox(notchW: number, notchH: number, point = 1): Box {
  const shoulder = SHOULDER * point;
  return { w: notchW + 2 * shoulder, h: notchH, r: notchH / 3, shoulder };
}

export function lerpBox(a: Box, b: Box, t: number): Box {
  return {
    w: a.w + (b.w - a.w) * t,
    h: a.h + (b.h - a.h) * t,
    r: a.r + (b.r - a.r) * t,
    shoulder: a.shoulder + (b.shoulder - a.shoulder) * t,
  };
}

const f = (n: number) => +n.toFixed(2);

/** The same outline as NotchShape.swift: concave shoulders on top, rounded bottom corners. */
export function notchPath({ w, h, r, shoulder }: Box): string {
  const s = Math.max(0, Math.min(shoulder, w / 2, h));
  const b = Math.max(0, Math.min(r, (w - 2 * s) / 2, h - s));
  const l = s;
  const rt = w - s;
  return [
    'M0 0',
    `Q${f(l)} 0 ${f(l)} ${f(s)}`,
    `L${f(l)} ${f(h - b)}`,
    `Q${f(l)} ${f(h)} ${f(l + b)} ${f(h)}`,
    `L${f(rt - b)} ${f(h)}`,
    `Q${f(rt)} ${f(h)} ${f(rt)} ${f(h - b)}`,
    `L${f(rt)} ${f(s)}`,
    `Q${f(rt)} 0 ${f(w)} 0`,
    'Z',
  ].join(' ');
}

export interface SpringSpec {
  readonly duration: number;
  readonly bounce: number;
}

/** SwiftUI's Animation.spring(duration:bounce:) as in PanelController.spring. */
export const OPEN_SPRING: SpringSpec = { duration: 0.45, bounce: 0.2 };
export const CLOSE_SPRING: SpringSpec = { duration: 0.3, bounce: 0 };

/** Progress from 0 to 1 (overshooting when bouncy) after `t` seconds. */
export function springProgress(t: number, { duration, bounce }: SpringSpec): number {
  if (t <= 0) return 0;
  const zeta = 1 - bounce;
  const omega = (2 * Math.PI) / duration;
  if (zeta >= 1) return 1 - Math.exp(-omega * t) * (1 + omega * t);
  const wd = omega * Math.sqrt(1 - zeta * zeta);
  return 1 - Math.exp(-zeta * omega * t) * (Math.cos(wd * t) + ((zeta * omega) / wd) * Math.sin(wd * t));
}

export const springSettleTime = ({ duration }: SpringSpec): number => duration * 1.8;
