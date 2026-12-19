import { SOURCES, type Size, type Store } from '../state';
import { buildControls } from './controls';
import { buildForm, type Form } from './form';
import { createTabs } from './tabs';
import { clamp, makeDraggable } from './drag';
import { trapFocus } from './focus';

const SIZE_LABELS: Record<Size, string> = { small: 'Small', medium: 'Medium', large: 'Large' };

export function createWindow(root: HTMLElement, store: Store): void {
  const el = document.createElement('div');
  el.className = 'sw';
  el.hidden = true;
  el.tabIndex = -1;
  el.setAttribute('role', 'dialog');
  el.setAttribute('aria-modal', 'true');
  el.setAttribute('aria-labelledby', 'sw-title');
  el.innerHTML = `
    <header class="sw-titlebar">
      <div class="sw-lights">
        <button class="sw-light sw-close" type="button" aria-label="Close"></button>
        <span class="sw-light sw-off" aria-hidden="true"></span>
        <span class="sw-light sw-off" aria-hidden="true"></span>
      </div>
      <h1 class="sw-title" id="sw-title">Bum a Reel Settings</h1>
    </header>
    <div class="sw-body"></div>`;
  root.append(el);

  const titlebar = el.querySelector<HTMLElement>('.sw-titlebar')!;
  const body = el.querySelector<HTMLElement>('.sw-body')!;
  const tabs = createTabs(
    [
      { id: 'general', label: 'General' },
      { id: 'controls', label: 'Controls' },
    ],
    () => {
      controls.cancel();
      place(x, y);
    },
  );
  body.append(tabs.list, ...Object.values(tabs.panels));
  const controls = buildControls(tabs.panels['controls']!, store);
  const form: Form = buildForm(tabs.panels['general']!, {
    sizes: SIZE_LABELS,
    sources: SOURCES,
    onSize: (size) => store.dispatch({ type: 'setSize', size }),
  });

  let x = 0;
  let y = 0;
  const place = (nx: number, ny: number) => {
    const p = clamp(el, nx, ny);
    x = p.x;
    y = p.y;
    el.style.transform = `translate(${x}px, ${y}px)`;
  };

  makeDraggable(titlebar, el, () => ({ x, y }), place);
  window.addEventListener('resize', () => place(x, y));

  let untrap: (() => void) | undefined;
  const show = () => {
    el.hidden = false;
    form.setSize(store.getState().size);
    place((window.innerWidth - el.offsetWidth) / 2, Math.max(60, (window.innerHeight - el.offsetHeight) / 3));
    untrap = trapFocus(el);
  };
  const hide = () => {
    el.hidden = true;
    controls.cancel();
    untrap?.();
    untrap = undefined;
  };

  el.querySelector('.sw-close')!.addEventListener('click', () => store.dispatch({ type: 'closeSettings' }));
  document.addEventListener('keydown', (e) => {
    const s = store.getState();
    if (e.key !== 'Escape' || !s.settingsOpen || s.open) return;
    e.preventDefault();
    store.dispatch({ type: 'closeSettings' });
  });

  store.subscribe((s, prev) => {
    if (s.size !== prev.size) form.setSize(s.size);
    if (s.settingsOpen === prev.settingsOpen) return;
    if (s.settingsOpen) show();
    else hide();
  });
  if (store.getState().settingsOpen) show();
}
