import { comboOf, GROUPS, isModifierKey, LABELS, refusal, spoken, type Rebindable } from '../keys';
import type { Store } from '../state';

export interface Controls {
  /** Stops any recording in progress, as when the tab changes or Settings closes. */
  cancel(): void;
}

const isFixed = (id: Rebindable | 'close'): id is 'close' => id === 'close';

export function buildControls(panel: HTMLElement, store: Store): Controls {
  const rows = new Map<string, { field: HTMLButtonElement; text: HTMLElement; note: HTMLElement }>();
  let recording: Rebindable | null = null;
  let error: { id: Rebindable; text: string } | null = null;
  let swallowSpaceUp = false;

  panel.innerHTML = `
    ${GROUPS.map(
      (g, gi) => `<section class="sw-section" aria-labelledby="sw-controls-${gi}">
        <h2 class="sw-heading" id="sw-controls-${gi}">${g.title}</h2>
        <div class="sw-group">
          ${g.ids
            .map((id) =>
              isFixed(id)
                ? `<div class="sw-row"><span class="sw-label">${LABELS[id]}</span><span class="sw-keytext sw-fixed">Esc</span></div>`
                : `<div class="sw-row">
                    <span class="sw-label"><span>${LABELS[id]}</span><span class="sw-note" id="sw-note-${id}" role="status"></span></span>
                    <button type="button" class="sw-key" data-id="${id}" aria-describedby="sw-note-${id}"></button>
                    <span class="sw-keytext" data-text="${id}"></span>
                  </div>`,
            )
            .join('')}
        </div>
      </section>`,
    ).join('')}
    <div class="sw-controls-foot">
      <span class="sw-foot-note"><span class="on-pointer">The ↑ ↓ keys and a two-finger flick always change reels.</span><span class="on-touch">Shortcuts need a keyboard. Swipe to change reels.</span></span>
      <button type="button" class="sw-button sw-restore">Restore Defaults</button>
    </div>`;

  for (const field of panel.querySelectorAll<HTMLButtonElement>('.sw-key')) {
    const id = field.dataset.id as Rebindable;
    rows.set(id, {
      field,
      text: panel.querySelector<HTMLElement>(`[data-text="${id}"]`)!,
      note: panel.querySelector<HTMLElement>(`#sw-note-${id}`)!,
    });
  }

  const render = () => {
    const keys = store.getState().keys;
    for (const [id, row] of rows) {
      const on = recording === id;
      const bad = error?.id === id;
      const combo = keys[id as Rebindable];
      row.field.textContent = on ? 'Press keys…' : combo;
      row.field.classList.toggle('is-recording', on);
      row.field.setAttribute('aria-label', `${LABELS[id as Rebindable]}, ${on ? 'recording, press the new keys' : `${spoken(combo)}, click to change`}`);
      row.text.textContent = combo;
      row.note.textContent = bad ? error!.text : on ? 'Esc to cancel' : '';
      row.note.classList.toggle('is-error', bad);
    }
  };

  const stop = () => {
    if (!recording && !error) return;
    recording = null;
    error = null;
    render();
  };

  const press = (id: Rebindable, e: KeyboardEvent) => {
    if (recording !== id || e.key === 'Tab') return;
    e.preventDefault();
    e.stopPropagation();
    if (e.repeat || isModifierKey(e)) return;
    if (e.key === ' ') swallowSpaceUp = true;
    if (e.key === 'Escape') return stop();
    const fail = (text: string) => {
      error = { id, text };
      render();
    };
    if (e.key.startsWith('Arrow')) return fail('Arrow keys always change reels');
    const combo = comboOf(e);
    const why = refusal(store.getState().keys, id, combo);
    if (why) return fail(why);
    recording = null;
    error = null;
    store.dispatch({ type: 'bind', id, combo });
    render();
  };

  for (const [id, { field }] of rows) {
    field.addEventListener('click', () => {
      field.focus();
      recording = id as Rebindable;
      error = null;
      render();
    });
    field.addEventListener('keydown', (e) => press(id as Rebindable, e));
    field.addEventListener('keyup', (e) => {
      if (e.key === ' ' && swallowSpaceUp) {
        swallowSpaceUp = false;
        e.preventDefault();
      }
    });
    field.addEventListener('blur', () => {
      if (recording === id) stop();
    });
  }

  panel.querySelector('.sw-restore')!.addEventListener('click', () => {
    recording = null;
    error = null;
    store.dispatch({ type: 'resetKeys' });
    render();
  });

  store.subscribe((s, prev) => {
    if (s.keys !== prev.keys) render();
  });
  render();
  return { cancel: stop };
}
