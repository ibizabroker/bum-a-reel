import type { Size, Source } from '../state';

export interface FormOptions {
  sizes: Record<Size, string>;
  sources: readonly Source[];
  version: string | null;
  updatesUrl: string;
  onSize: (size: Size) => void;
}

export interface Form {
  setSize(size: Size): void;
}

const SOURCE_NAMES: Record<Source, string> = { instagram: 'Instagram', tiktok: 'TikTok', youtube: 'YouTube' };
const ICON = (name: string) => `${import.meta.env.BASE_URL}icons/sources/${name}.svg`;

export function buildForm(body: HTMLElement, o: FormOptions): Form {
  const sizes = Object.keys(o.sizes) as Size[];
  const version = o.version ? `Version ${o.version}` : 'Latest release';

  body.innerHTML = `
    <section class="sw-group">
      <div class="sw-row sw-stack">
        <span class="sw-label" id="sw-size-label">Panel size</span>
        <div class="sw-seg" role="radiogroup" aria-labelledby="sw-size-label">
          ${sizes
            .map((s) => `<button type="button" role="radio" class="sw-seg-item" data-size="${s}">${o.sizes[s]}</button>`)
            .join('')}
        </div>
      </div>
      <p class="sw-caption">Resizes the panel right away.</p>
      <div class="sw-row">
        <span class="sw-label">Toggle panel</span>
        <span class="sw-keys" aria-label="Control Option R"><kbd>&#8963;</kbd><kbd>&#8997;</kbd><kbd>R</kbd></span>
      </div>
    </section>
    <section class="sw-group">
      <div class="sw-row">
        <span class="sw-label">${version}</span>
        <a class="sw-button" href="${o.updatesUrl}" target="_blank" rel="noopener">Check for Updates&hellip;</a>
      </div>
    </section>
    <h2 class="sw-heading">Sources</h2>
    <section class="sw-group">
      ${o.sources
        .map(
          (s) => `<div class="sw-row">
            <span class="sw-label sw-source"><img src="${ICON(s)}" alt="" width="14" height="14" />${SOURCE_NAMES[s]}</span>
            <span class="sw-secondary">Signed out</span>
          </div>`,
        )
        .join('')}
    </section>`;

  const items = [...body.querySelectorAll<HTMLButtonElement>('.sw-seg-item')];
  const setSize = (size: Size) =>
    items.forEach((b) => {
      const on = b.dataset.size === size;
      b.setAttribute('aria-checked', String(on));
      b.tabIndex = on ? 0 : -1;
    });

  items.forEach((b, i) => {
    b.addEventListener('click', () => o.onSize(b.dataset.size as Size));
    b.addEventListener('keydown', (e) => {
      const d = e.key === 'ArrowRight' || e.key === 'ArrowDown' ? 1 : e.key === 'ArrowLeft' || e.key === 'ArrowUp' ? -1 : 0;
      if (!d) return;
      e.preventDefault();
      const next = items[(i + d + items.length) % items.length]!;
      next.focus();
      o.onSize(next.dataset.size as Size);
    });
  });
  return { setSize };
}
