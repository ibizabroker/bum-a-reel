const base = import.meta.env.BASE_URL;

export function el<K extends keyof HTMLElementTagNameMap>(
  tag: K,
  className?: string,
  attrs: Record<string, string> = {},
): HTMLElementTagNameMap[K] {
  const node = document.createElement(tag);
  if (className) node.className = className;
  for (const [k, v] of Object.entries(attrs)) node.setAttribute(k, v);
  return node;
}

/** A glyph painted with the current text colour through a CSS mask, so one SVG serves every state. `size` is in points. */
export function glyph(path: string, size: number): HTMLSpanElement {
  const node = el('span', 'glyph', { 'aria-hidden': 'true' });
  node.style.setProperty('--glyph', `url(${base}icons/${path})`);
  node.style.width = node.style.height = `calc(${size} * var(--pt))`;
  return node;
}

export function cssPx(name: string, fallback: number): number {
  const v = parseFloat(getComputedStyle(document.documentElement).getPropertyValue(name));
  return Number.isFinite(v) ? v : fallback;
}

/** Keeps a pointer gesture inside this subtree so the desktop's click-outside handler never sees it. */
export function isolatePointer(node: HTMLElement): void {
  for (const type of ['pointerdown', 'mousedown', 'mouseup', 'click', 'dblclick', 'contextmenu']) {
    node.addEventListener(type, (e) => e.stopPropagation());
  }
}

export function reducedMotion(): boolean {
  return window.matchMedia('(prefers-reduced-motion: reduce)').matches;
}
