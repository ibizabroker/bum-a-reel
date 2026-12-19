const WEEKDAY = new Intl.DateTimeFormat('en-US', { weekday: 'short' });
const MONTH = new Intl.DateTimeFormat('en-US', { month: 'short' });
const TIME = new Intl.DateTimeFormat('en-US', { hour: 'numeric', minute: '2-digit' });

// macOS menu bar format: "Fri Dec 19  9:41 PM" (two spaces before the time).
export function formatClock(now: Date): string {
  return `${WEEKDAY.format(now)} ${MONTH.format(now)} ${now.getDate()}  ${TIME.format(now)}`;
}

export function startClock(node: HTMLElement): void {
  const tick = () => {
    const now = new Date();
    const text = formatClock(now);
    if (node.textContent !== text) node.textContent = text;
    setTimeout(tick, 60_000 - (now.getSeconds() * 1000 + now.getMilliseconds()) + 50);
  };
  tick();
}
