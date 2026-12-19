import type { Size, Source } from '../state';

export interface FormOptions {
  sizes: Record<Size, string>;
  sources: readonly Source[];
  onSize: (size: Size) => void;
}

export interface Form {
  setSize(size: Size): void;
}

const SOURCE_NAMES: Record<Source, string> = { instagram: 'Instagram', tiktok: 'TikTok', youtube: 'YouTube' };
const ICON = (name: string) => `${import.meta.env.BASE_URL}icons/sources/${name}.svg`;
const CLEAR = `<svg viewBox="0 0 16 16" width="14" height="14" aria-hidden="true"><circle cx="8" cy="8" r="7" fill="currentColor"/><path d="M5.5 5.5l5 5m0-5l-5 5" stroke="#3a3a3c" stroke-width="1.4" stroke-linecap="round"/></svg>`;

function toggle(id: string, label: string, on: boolean): string {
  return `<div class="sw-row">
    <span class="sw-label" id="${id}">${label}</span>
    <button type="button" role="switch" class="sw-switch" aria-checked="${on}" aria-labelledby="${id}"><span class="sw-knob"></span></button>
  </div>`;
}

export function buildForm(body: HTMLElement, o: FormOptions): Form {
  const sizes = Object.keys(o.sizes) as Size[];

  body.innerHTML = `
    <section class="sw-group">
      <div class="sw-row">
        <span class="sw-label" id="sw-size-label">Panel size</span>
        <div class="sw-seg" role="radiogroup" aria-labelledby="sw-size-label">
          ${sizes
            .map((s) => `<button type="button" role="radio" class="sw-seg-item" data-size="${s}">${o.sizes[s]}</button>`)
            .join('')}
        </div>
      </div>
      <p class="sw-row sw-caption">Applied the next time the panel opens.</p>
      <div class="sw-row">
        <span class="sw-label">Toggle panel</span>
        <span class="sw-recorder" role="img" aria-label="Shortcut: Control Option R"><span aria-hidden="true">&#8963;&#8997;R</span>${CLEAR}</span>
      </div>
      ${toggle('sw-login', 'Launch at login', true)}
      ${toggle('sw-updates', 'Check for updates automatically', true)}
    </section>
    <h2 class="sw-heading">Sources</h2>
    <section class="sw-group">
      ${o.sources
        .map(
          (s) => `<div class="sw-row">
            <span class="sw-label sw-source"><img src="${ICON(s)}" alt="" width="16" height="16" />${SOURCE_NAMES[s]}</span>
            <button type="button" class="sw-button" aria-label="Log out and clear data for ${SOURCE_NAMES[s]}">Log out &amp; clear data</button>
          </div>`,
        )
        .join('')}
    </section>`;

  body.querySelectorAll<HTMLButtonElement>('.sw-switch').forEach((b) =>
    b.addEventListener('click', () => b.setAttribute('aria-checked', String(b.getAttribute('aria-checked') !== 'true'))),
  );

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
