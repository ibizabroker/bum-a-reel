import { el } from './dom';

// Pure geometry marker. Sizes come from --notch-w/--notch-h in tokens.css; the Panel area
// reads them there or finds this node through [data-notch].
export function createNotch(): HTMLElement {
  return el('div', 'notch', { 'data-notch': '', 'aria-hidden': 'true' });
}
