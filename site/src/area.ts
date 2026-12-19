import type { Store } from './state';

export type Mount = (root: HTMLElement, store: Store) => void;
