export const asset = (path: string): string => import.meta.env.BASE_URL + path;

type Attrs = Record<string, string>;

export function el<K extends keyof HTMLElementTagNameMap>(
  tag: K,
  className = '',
  attrs: Attrs = {},
  ...children: (Node | string)[]
): HTMLElementTagNameMap[K] {
  const node = document.createElement(tag);
  if (className) node.className = className;
  for (const [k, v] of Object.entries(attrs)) node.setAttribute(k, v);
  node.append(...children);
  return node;
}

// A tintable glyph: the PNG or SVG is a CSS mask, so `color` paints it.
export function glyph(path: string, className = ''): HTMLSpanElement {
  const span = el('span', `glyph ${className}`.trim(), { 'aria-hidden': 'true' });
  span.style.setProperty('--glyph', `url("${asset(path)}")`);
  return span;
}

export function appIcon(className = ''): HTMLImageElement {
  return el('img', className, {
    src: asset('icons/app/icon_256x256.png'),
    alt: '',
    width: '256',
    height: '256',
    draggable: 'false',
  });
}
