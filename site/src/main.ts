import './styles/tokens.css';
import { trackPointSize } from './screen';
import { createStore } from './state';
import { mount as mountDesktop } from './desktop';
import { mount as mountPanel } from './panel';
import { mount as mountSettings } from './settings';
import type { Mount } from './area';

trackPointSize();
const store = createStore();

const slots: Record<string, Mount> = {
  desktop: mountDesktop,
  panel: mountPanel,
  settings: mountSettings,
};

for (const [name, mount] of Object.entries(slots)) {
  const root = document.querySelector<HTMLElement>(`[data-slot="${name}"]`);
  if (!root) throw new Error(`missing slot: ${name}`);
  mount(root, store);
}

if (import.meta.env.DEV) (window as unknown as { __store: typeof store }).__store = store;
