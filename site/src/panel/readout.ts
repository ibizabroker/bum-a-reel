import type { Command } from './keymap';
import type { State } from '../state';

export const SOURCE_NAMES = {
  instagram: 'Instagram Reels',
  tiktok: 'TikTok',
  youtube: 'YouTube Shorts',
} as const;

export const closedHint = (toggle: string) => `The panel is closed. Press ${toggle} to open it.`;

/** What the readout says after a state change, or undefined when nothing the user sees changed. */
export function describeChange(state: State, prev: State): string | undefined {
  if (state.open !== prev.open) return state.open ? 'Panel opened' : 'Panel closed';
  if (state.source !== prev.source) return `Showing ${SOURCE_NAMES[state.source]}`;
  if (state.paused !== prev.paused) return state.paused ? 'Paused' : 'Playing';
  if (state.muted !== prev.muted) return state.muted ? 'Muted' : 'Sound on';
  return undefined;
}

/** A step changes only the reel index, which `describeChange` does not track, so the command answers for it. */
export function describeStep(command: Command): string | undefined {
  if (command === 'next') return 'Next reel';
  if (command === 'prev') return 'Previous reel';
  return undefined;
}
