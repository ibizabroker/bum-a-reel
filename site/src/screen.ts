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

/**
 * The reel box for a panel size. A compact screen scales every size by the factor that makes Large fit,
 * so Small, Medium and Large stay distinct and keep the app's aspect ratio. A portrait phone has no room
 * for the side columns, so the buttons move to a row under the panel.
 */
export function fitPanel(size: Size, viewport: Viewport, compact: boolean): PanelFit {
  const { width, height } = SIZES[size];
  if (!compact) return { width, height, sides: 'beside' };
  const sides: Sides = viewport.height > viewport.width ? 'below' : 'beside';
  const room =
    sides === 'below'
      ? { width: viewport.width - SHOULDERS - 2 * MARGIN, height: viewport.height - SIDE_ROW - MARGIN }
      : { width: viewport.width - SHOULDERS - 2 * SIDE_COLUMN, height: viewport.height - MARGIN };
  const scale = Math.min(1, room.width / SIZES.large.width, room.height / SIZES.large.height);
  return { width: Math.round(width * scale), height: Math.round(height * scale), sides };
}
