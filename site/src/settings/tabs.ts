export interface Tab {
  readonly id: string;
  readonly label: string;
}

export interface Tabs {
  readonly list: HTMLElement;
  readonly panels: Readonly<Record<string, HTMLElement>>;
  select(id: string): void;
}

/** A tablist with its panels: roving tabindex, arrow keys, Home and End. Selecting a tab shows its panel. */
export function createTabs(tabs: readonly Tab[], onSelect: (id: string) => void): Tabs {
  const list = document.createElement('div');
  list.className = 'sw-tabs';
  list.setAttribute('role', 'tablist');
  list.setAttribute('aria-label', 'Settings sections');

  const buttons = tabs.map((t) => {
    const b = document.createElement('button');
    b.type = 'button';
    b.id = `sw-tab-${t.id}`;
    b.className = 'sw-tab';
    b.setAttribute('role', 'tab');
    b.setAttribute('aria-controls', `sw-panel-${t.id}`);
    b.textContent = t.label;
    return b;
  });
  list.append(...buttons);

  const panels: Record<string, HTMLElement> = {};
  for (const t of tabs) {
    const p = document.createElement('div');
    p.id = `sw-panel-${t.id}`;
    p.className = 'sw-panel';
    p.setAttribute('role', 'tabpanel');
    p.setAttribute('aria-labelledby', `sw-tab-${t.id}`);
    panels[t.id] = p;
  }

  const show = (id: string) =>
    tabs.forEach((t, i) => {
      const on = t.id === id;
      buttons[i]!.setAttribute('aria-selected', String(on));
      buttons[i]!.tabIndex = on ? 0 : -1;
      panels[t.id]!.hidden = !on;
    });
  const select = (id: string) => {
    show(id);
    onSelect(id);
  };

  buttons.forEach((b, i) => {
    b.addEventListener('click', () => select(tabs[i]!.id));
    b.addEventListener('keydown', (e) => {
      const to = e.key === 'ArrowRight' ? i + 1 : e.key === 'ArrowLeft' ? i - 1 : e.key === 'Home' ? 0 : e.key === 'End' ? tabs.length - 1 : null;
      if (to === null) return;
      e.preventDefault();
      const j = (to + tabs.length) % tabs.length;
      buttons[j]!.focus();
      select(tabs[j]!.id);
    });
  });

  show(tabs[0]!.id);
  return { list, panels, select };
}
