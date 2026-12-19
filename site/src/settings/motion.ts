const QUERY = '(prefers-reduced-motion: reduce)';

export function prefersReducedMotion(): boolean {
  return window.matchMedia(QUERY).matches;
}

/** Mirrors the media query onto `<html class="reduce-motion">` so CSS and JS can share one switch. */
export function trackReducedMotion(): void {
  const query = window.matchMedia(QUERY);
  const apply = () => document.documentElement.classList.toggle('reduce-motion', query.matches);
  apply();
  query.addEventListener('change', apply);
}
