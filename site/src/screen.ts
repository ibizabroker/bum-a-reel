import { SIZES, type Size } from './state';

/** A phone, or any screen too narrow or too short for the full desktop. CSS uses the same query. */
export const COMPACT_QUERY = '(max-width: 759.98px), (max-height: 499.98px)';

export interface Viewport {
  readonly width: number;
  readonly height: number;
}

export type Sides = 'beside' | 'below';

export interface PanelFit {
  readonly width: number;
  readonly height: number;
  readonly sides: Sides;
}

const SHOULDERS = 20;
const SIDE_COLUMN = 56;
export const SIDE_ROW = 56;
const MARGIN = 8;

/** The screen the app was measured on, in points: a 15-inch MacBook Air at its default resolution. */
const MAC_SCREEN: Viewport = { width: 1710, height: 1107 };
/** Keeps the 40 pt side buttons at 24 px or more, so they stay easy to click. */
const MIN_POINT = 0.6;

/**
 * One Mac point in CSS px. A browser window is smaller than the screen it imitates, so app sizes used as px
 * would fill too much of it. A compact screen has its own fit and keeps full-size touch targets.
 */
export function pointSize(viewport: Viewport, compact: boolean): number {
  if (compact) return 1;
  const scale = Math.min(viewport.width / MAC_SCREEN.width, viewport.height / MAC_SCREEN.height);
  return Math.min(1, Math.max(MIN_POINT, scale));
}

/** Keeps `--pt` at the point size. Call it before mounting, so it runs before every other resize listener. */
export function trackPointSize(): void {
  const compact = window.matchMedia(COMPACT_QUERY);
  const apply = () => {
    const point = pointSize({ width: window.innerWidth, height: window.innerHeight }, compact.matches);
    document.documentElement.style.setProperty('--pt', `${point}px`);
  };
  apply();
  window.addEventListener('resize', apply);
}

/**
 * The reel box for a panel size. A desktop scales the app's size by the point. A compact screen scales every
 * size by the factor that makes Large fit, so Small, Medium and Large stay distinct and keep the app's aspect
 * ratio. A portrait phone has no room for the side columns, so the buttons move to a row under the panel.
 */
export function fitPanel(size: Size, viewport: Viewport, compact: boolean): PanelFit {
  const { width, height } = SIZES[size];
  if (!compact) {
    const point = pointSize(viewport, compact);
    return { width: Math.round(width * point), height: Math.round(height * point), sides: 'beside' };
  }
  const sides: Sides = viewport.height > viewport.width ? 'below' : 'beside';
  const room =
    sides === 'below'
      ? { width: viewport.width - SHOULDERS - 2 * MARGIN, height: viewport.height - SIDE_ROW - MARGIN }
      : { width: viewport.width - SHOULDERS - 2 * SIDE_COLUMN, height: viewport.height - MARGIN };
  const scale = Math.min(1, room.width / SIZES.large.width, room.height / SIZES.large.height);
  return { width: Math.round(width * scale), height: Math.round(height * scale), sides };
}
