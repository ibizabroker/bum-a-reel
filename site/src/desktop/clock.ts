const WEEKDAY = new Intl.DateTimeFormat('en-US', { weekday: 'short' });
const MONTH = new Intl.DateTimeFormat('en-US', { month: 'short' });
const TIME = new Intl.DateTimeFormat('en-US', { hour: 'numeric', minute: '2-digit' });

// macOS menu bar format: "Fri Dec 19  9:41 PM". The day is its own node so a narrow menu bar can drop it.
export function startClock(node: HTMLElement): void {
  const day = document.createElement('span');
  day.className = 'menu-clock-day';
  const time = document.createElement('span');
  node.append(day, time);
  const tick = () => {
    const now = new Date();
    const dayText = `${WEEKDAY.format(now)} ${MONTH.format(now)} ${now.getDate()}\u00a0\u00a0`;
    const timeText = TIME.format(now);
    if (day.textContent !== dayText) day.textContent = dayText;
    if (time.textContent !== timeText) time.textContent = timeText;
    setTimeout(tick, 60_000 - (now.getSeconds() * 1000 + now.getMilliseconds()) + 50);
  };
  tick();
}
