export interface Flick {
  feed(deltaY: number, now: number): -1 | 0 | 1;
}

/**
 * Turns a stream of wheel deltas into at most one step per gesture. A trackpad flick keeps firing
 * inertial events for about a second, so the gesture lasts until the stream goes quiet for `idleMs`.
 */
export function createFlick(threshold = 40, idleMs = 200): Flick {
  let sum = 0;
  let last = -Infinity;
  let spent = false;
  return {
    feed(deltaY, now) {
      if (now - last > idleMs) {
        sum = 0;
        spent = false;
      }
      last = now;
      if (spent) return 0;
      sum += deltaY;
      if (Math.abs(sum) < threshold) return 0;
      spent = true;
      return sum > 0 ? 1 : -1;
    },
  };
}

export type TouchGesture = 'next' | 'prev' | 'pause';

/**
 * A finger lifted off the panel. Moving up past `threshold` is a flick to the next reel, as in every reel
 * feed, moving down goes back, and barely moving is a tap. Anything else (a sideways drag) does nothing.
 */
export function classifyTouch(dx: number, dy: number, threshold = 40, slop = 10): TouchGesture | null {
  if (Math.hypot(dx, dy) < slop) return 'pause';
  if (Math.abs(dy) < threshold || Math.abs(dy) < Math.abs(dx)) return null;
  return dy < 0 ? 'next' : 'prev';
}
