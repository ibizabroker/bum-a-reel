import './settings.css';
import './motion.css';
import type { Mount } from '../area';
import { createWindow } from './window';
import { trackReducedMotion } from './motion';

export const mount: Mount = (root, store) => {
  trackReducedMotion();
  createWindow(root, store);
};
