const MARGIN = 8;

export interface Point {
  x: number;
  y: number;
}

/** Keeps the window inside the viewport, below the menu bar. */
export function clamp(el: HTMLElement, x: number, y: number): Point {
  const top = parseFloat(getComputedStyle(document.documentElement).getPropertyValue('--menubar-h')) || 24;
  return {
    x: Math.min(Math.max(x, MARGIN), Math.max(MARGIN, window.innerWidth - el.offsetWidth - MARGIN)),
    y: Math.min(Math.max(y, top), Math.max(top, window.innerHeight - el.offsetHeight - MARGIN)),
  };
}

export function makeDraggable(handle: HTMLElement, el: HTMLElement, get: () => Point, set: (x: number, y: number) => void): void {
  handle.addEventListener('pointerdown', (e) => {
    if (e.button !== 0 || (e.target as HTMLElement).closest('button, a')) return;
    const start = get();
    const ox = e.clientX;
    const oy = e.clientY;
    handle.setPointerCapture(e.pointerId);
    el.classList.add('sw-dragging');
    const move = (m: PointerEvent) => set(start.x + m.clientX - ox, start.y + m.clientY - oy);
    const up = () => {
      el.classList.remove('sw-dragging');
      handle.removeEventListener('pointermove', move);
      handle.removeEventListener('pointerup', up);
      handle.removeEventListener('pointercancel', up);
    };
    handle.addEventListener('pointermove', move);
    handle.addEventListener('pointerup', up);
    handle.addEventListener('pointercancel', up);
  });
}
