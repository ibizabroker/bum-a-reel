import { SOURCES, type Source, type State, type Store } from '../state';
import { COMPACT_QUERY, SIDE_ROW, fitPanel, type PanelFit } from '../screen';
import { cssPx, el, glyph, isolatePointer, reducedMotion } from './dom';
import { classifyTouch, createFlick } from './flick';
import type { Command } from './keymap';
import { createPlayer } from './player';
import { SOURCE_NAMES } from './readout';
import {
  CLOSE_SPRING,
  OPEN_SPRING,
  collapsedBox,
  expandedBox,
  lerpBox,
  notchPath,
  springProgress,
  springSettleTime,
  type Box,
} from './shape';

const SIDE_BUTTON_GAP = 8;
const SIDE_INSET = 56;

interface Pose {
  readonly box: Box;
  readonly opacity: number;
}

export interface NotchPanel {
  readonly el: HTMLElement;
}

export function createNotchPanel(store: Store, perform: (command: Command) => boolean): NotchPanel {
  const frame = el('div', 'bar-panel', { 'data-panel-root': '' });
  const shape = el('div', 'bar-panel__shape');
  const video = el('div', 'bar-panel__video', { role: 'region', 'aria-label': 'Reel viewer' });
  const pausedMark = el('div', 'bar-panel__paused');
  pausedMark.append(glyph('ui/pause.svg', 26));
  const mutedBadge = el('div', 'bar-panel__muted', { 'aria-hidden': 'true' });
  mutedBadge.append(glyph('ui/volume-x.svg', 14));
  const stepMarks = { next: el('div', 'bar-panel__step'), prev: el('div', 'bar-panel__step') };
  stepMarks.next.append(glyph('ui/chevron-up.svg', 26));
  stepMarks.prev.append(glyph('ui/chevron-down.svg', 26));
  video.append(createPlayer(store), pausedMark, mutedBadge, stepMarks.next, stepMarks.prev);
  shape.append(video);

  const sides = el('div', 'bar-panel__sides');
  const left = el('div', 'bar-panel__col');
  const right = el('div', 'bar-panel__col');
  sides.append(left, right);
  frame.append(shape, sides);
  isolatePointer(frame);

  const sourceButtons = new Map<Source, HTMLButtonElement>();
  SOURCES.forEach((source, i) => {
    const button = sideButton(`sources/${source}.svg`, 20, SOURCE_NAMES[source], `${SOURCE_NAMES[source]} (⌘${i + 1})`);
    button.addEventListener('click', () => store.dispatch({ type: 'setSource', source }));
    sourceButtons.set(source, button);
    left.append(button);
  });
  const settings = sideButton('ui/settings.svg', 20, 'Settings', 'Settings');
  settings.addEventListener('click', () => {
    store.dispatch({ type: 'close' });
    store.dispatch({ type: 'openSettings' });
  });
  right.append(settings);

  const flick = createFlick();
  shape.addEventListener(
    'wheel',
    (e) => {
      if (!store.getState().open) return;
      e.preventDefault();
      const step = flick.feed(e.deltaY, e.timeStamp);
      if (step !== 0) perform(step > 0 ? 'next' : 'prev');
    },
    { passive: false },
  );

  const compact = window.matchMedia(COMPACT_QUERY);
  const fit = (state: State): PanelFit =>
    fitPanel(state.panelSize, { width: window.innerWidth, height: window.innerHeight }, compact.matches);

  // Touch stands in for the trackpad and the keys. A step flashes its arrow.
  let touchStart: { x: number; y: number } | null = null;
  shape.addEventListener('pointerdown', (e) => {
    if (e.pointerType === 'touch' && e.isPrimary) touchStart = { x: e.clientX, y: e.clientY };
  });
  shape.addEventListener('pointercancel', () => (touchStart = null));
  shape.addEventListener('pointerup', (e) => {
    if (!touchStart || !store.getState().open) return;
    const gesture = classifyTouch(e.clientX - touchStart.x, e.clientY - touchStart.y);
    touchStart = null;
    if (!gesture) return;
    perform(gesture);
    if (gesture !== 'pause') flash(stepMarks[gesture]);
  });

  const poseFor = (state: State): Pose => {
    const notchW = cssPx('--notch-w', 185);
    const notchH = cssPx('--notch-h', 32);
    const point = cssPx('--pt', 1);
    if (!state.open) return { box: collapsedBox(notchW, notchH, point), opacity: 0 };
    const { width, height } = fit(state);
    return { box: expandedBox(width, height, notchW, point), opacity: 1 };
  };

  let pose = poseFor(store.getState());
  let raf = 0;
  const apply = (p: Pose, state: State) => {
    const { width, height, sides: placement } = fit(state);
    const { w, h } = p.box;
    const below = placement === 'below';
    const point = cssPx('--pt', 1);
    shape.style.width = `${w}px`;
    shape.style.height = `${h}px`;
    shape.style.clipPath = `path('${notchPath(p.box)}')`;
    frame.dataset.sides = placement;
    frame.style.width = `${below ? w : w + 2 * SIDE_INSET * point}px`;
    frame.style.height = `${below ? h + SIDE_ROW : Math.max(h, height)}px`;
    video.style.width = `${width}px`;
    video.style.height = `${height}px`;
    const o = Math.min(1, Math.max(0, p.opacity));
    video.style.opacity = sides.style.opacity = String(o);
    sides.style.setProperty('--sides-top', `${(below ? h : cssPx('--notch-h', 32)) + SIDE_BUTTON_GAP * point}px`);
    const shown = o > 0 || store.getState().open;
    frame.style.visibility = shown ? 'visible' : 'hidden';
    frame.toggleAttribute('inert', !store.getState().open);
  };

  const animateTo = (target: Pose, spring: typeof OPEN_SPRING) => {
    cancelAnimationFrame(raf);
    const from = pose;
    if (reducedMotion()) {
      pose = target;
      apply(pose, store.getState());
      return;
    }
    const start = performance.now();
    const tick = (now: number) => {
      const t = (now - start) / 1000;
      const k = springProgress(t, spring);
      const done = t >= springSettleTime(spring);
      pose = done
        ? target
        : { box: lerpBox(from.box, target.box, k), opacity: from.opacity + (target.opacity - from.opacity) * k };
      apply(pose, store.getState());
      if (!done) raf = requestAnimationFrame(tick);
    };
    raf = requestAnimationFrame(tick);
  };

  const render = (state: State, prev?: State) => {
    for (const [source, button] of sourceButtons) {
      const active = source === state.source;
      button.setAttribute('aria-pressed', String(active));
      button.classList.toggle('is-selected', active);
    }
    video.classList.toggle('is-paused', state.paused);
    video.classList.toggle('is-muted', state.muted);
    if (!prev || prev.open !== state.open || prev.panelSize !== state.panelSize) {
      animateTo(poseFor(state), state.open ? OPEN_SPRING : CLOSE_SPRING);
    }
  };

  render(store.getState());
  apply(pose, store.getState());
  store.subscribe(render);
  // A rotation or a resize moves the target, so jump to it rather than spring from a stale box.
  window.addEventListener('resize', () => {
    cancelAnimationFrame(raf);
    pose = poseFor(store.getState());
    apply(pose, store.getState());
  });
  return { el: frame };
}

function flash(mark: HTMLElement): void {
  mark.classList.remove('is-flashing');
  void mark.offsetWidth;
  mark.classList.add('is-flashing');
}

function sideButton(icon: string, size: number, label: string, tooltip: string): HTMLButtonElement {
  const button = el('button', 'side-button', { type: 'button', 'aria-label': label, title: tooltip });
  button.append(glyph(icon, size));
  button.addEventListener('mousedown', (e) => e.preventDefault());
  return button;
}
