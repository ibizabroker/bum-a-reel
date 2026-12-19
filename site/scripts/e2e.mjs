// Builds the site as Pages does, serves it under /bum-a-reel/ and drives the whole desktop in Chromium.
// Usage: npm run e2e [-- <screenshot dir>]
import { chromium } from 'playwright';
import { spawn, spawnSync } from 'node:child_process';
import { mkdirSync, readFileSync } from 'node:fs';

const shots = process.argv[2] ?? 'e2e-shots';
mkdirSync(shots, { recursive: true });

const releaseEnv = Object.fromEntries(
  spawnSync('bash', ['scripts/release-env.sh'], { encoding: 'utf8' })
    .stdout.split('\n')
    .filter((line) => line.startsWith('VITE_RELEASE_'))
    .map((line) => [line.slice(0, line.indexOf('=')), line.slice(line.indexOf('=') + 1)]),
);
const env = { ...process.env, ...releaseEnv, ...pick(process.env, 'VITE_RELEASE_DMG_URL', 'VITE_RELEASE_VERSION') };
const REPO = 'https://github.com/ibizabroker/bum-a-reel';
const DOWNLOAD = env.VITE_RELEASE_DMG_URL || `${REPO}/releases/latest`;
console.log(`download url: ${DOWNLOAD}`);

if (spawnSync('npm', ['run', 'build'], { env, stdio: 'inherit' }).status !== 0) process.exit(1);

const port = 4317;
const url = `http://localhost:${port}/bum-a-reel/`;
const server = spawn('npx', ['vite', 'preview', '--port', String(port), '--strictPort'], { env, stdio: 'ignore' });
process.on('exit', () => server.kill());
for (let i = 0; i < 50 && !(await fetch(url).then((r) => r.ok, () => false)); i++) await sleep(200);

let failed = 0;
const check = (name, ok, detail = '') => {
  console.log(`${ok ? 'ok  ' : 'FAIL'} ${name}${ok || !detail ? '' : `  (${detail})`}`);
  if (!ok) failed++;
};
const near = (a, b, tolerance = 0.5) => Math.abs(a - b) <= tolerance;
const problems = [];

const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_PATH || undefined });

async function open(viewport, options = {}) {
  const context = await browser.newContext({ viewport, ...options });
  // Outside links are answered locally, so a popup proves its URL without leaving the machine.
  await context.route(/^https?:\/\/(?!localhost)/, (route) => route.fulfill({ status: 200, body: 'stub' }));
  const page = await context.newPage();
  page.on('console', (m) => m.type() === 'error' && problems.push(`console: ${m.text()}`));
  page.on('pageerror', (e) => problems.push(`pageerror: ${e.message}`));
  page.on('requestfailed', (r) => problems.push(`requestfailed: ${r.url()}`));
  page.on('response', (r) => r.status() >= 400 && problems.push(`http ${r.status()}: ${r.url()}`));
  await page.goto(url);
  return page;
}

const rect = (page, selector) => page.locator(selector).first().evaluate((n) => n.getBoundingClientRect().toJSON());
const visible = (page, selector) => page.locator(selector).first().isVisible();
const readout = (page) => page.locator('.keys-hud__readout').innerText();
const settle = (page) => page.waitForTimeout(900);
const isOpen = async (page) => (await rect(page, '.bar-panel__shape')).height > 100;
const settingsOpen = (page) => visible(page, '.sw');
const shot = (page, name) => page.screenshot({ path: `${shots}/${name}.png` });
const overlaps = (a, b) => a.left < b.right && b.left < a.right && a.top < b.bottom && b.top < a.bottom;

async function setSize(page, label) {
  await page.locator('.dock-item', { hasText: 'Settings' }).click();
  await page.getByRole('radio', { name: label }).click();
  await page.locator('.sw-close').click();
}

const page = await open({ width: 1440, height: 900 });
const loadedAt = Date.now();

const clock = await page.locator('.menu-clock').innerText();
const expected = await page.evaluate(() => {
  const now = new Date();
  const part = (o) => new Intl.DateTimeFormat('en-US', o).format(now);
  return `${part({ weekday: 'short' })} ${part({ month: 'short' })} ${now.getDate()}  ${part({ hour: 'numeric', minute: '2-digit' })}`;
});
check('clock shows the local day, date and time', clock.replace(/\s+/g, ' ') === expected.replace(/\s+/g, ' '), `${clock} vs ${expected}`);

const menubar = await rect(page, '.menubar');
const notch = await rect(page, '[data-notch]');
check('notch is as tall as the menu bar', near(notch.height, menubar.height) && near(menubar.height, 32), `${notch.height} / ${menubar.height}`);
check('notch is 185 wide between its shoulders', near(notch.width, 185 + 20));
check('notch is centred', near(notch.left + notch.width / 2, 720));

const icons = await rect(page, '.desktop-icons');
check('desktop icons sit at the top right under the menu bar', icons.top >= menubar.bottom && icons.top <= menubar.bottom + 12 && icons.right > 1400);
await page.waitForSelector('.banner.is-shown');
const banner = await rect(page, '.banner');
const bannerOnTop = await page.evaluate(({ x, y }) => !!document.elementFromPoint(x, y)?.closest('.banner'), {
  x: (icons.left + icons.right) / 2,
  y: banner.bottom - 8,
});
check('notification overlays the desktop icons', overlaps(banner, icons) && bannerOnTop);
await shot(page, '1440-closed-banner');

await page.mouse.click(720, 12);
await settle(page);
check('clicking the notch opens the panel', await isOpen(page));
const shapeOpen = await rect(page, '.bar-panel__shape');
check('panel drops from the top edge', shapeOpen.top === 0 && near(shapeOpen.left + shapeOpen.width / 2, 720));
const sidesTop = await rect(page, '.side-button');
check('side buttons start one gap below the notch', near(sidesTop.top, 32 + 8));

await page.keyboard.press('Escape');
await settle(page);
check('esc closes the panel', !(await isOpen(page)));
const outline = await page.evaluate(() => ({
  shape: document.querySelector('.bar-panel__shape').style.clipPath,
  notch: document.querySelector('[data-notch]').style.clipPath,
  box: document.querySelector('.bar-panel__shape').getBoundingClientRect().toJSON(),
}));
check('closed panel ends exactly on the notch outline', outline.shape === outline.notch && near(outline.box.width, notch.width) && near(outline.box.height, notch.height), JSON.stringify(outline));
check('closed panel is hidden and inert', !(await visible(page, '.bar-panel')) && (await page.locator('.bar-panel').getAttribute('inert')) !== null);

const status = page.locator('[data-status-item]');
await status.click();
await settle(page);
check('status item opens the panel', (await isOpen(page)) && (await status.getAttribute('aria-pressed')) === 'true');
await status.click();
await settle(page);
check('status item closes the panel', !(await isOpen(page)) && (await status.getAttribute('aria-pressed')) === 'false');

const dockApp = page.locator('.dock-item[data-running]');
await dockApp.click();
await settle(page);
check('dock app icon opens the panel', await isOpen(page));
await dockApp.click();
await settle(page);
check('dock app icon closes the panel', !(await isOpen(page)));

await page.keyboard.press('j');
check('j while closed explains how to open', (await readout(page)).includes('closed'));
await page.keyboard.press('Control+Alt+KeyR');
await settle(page);
check('control-option-R opens the panel', await isOpen(page));

for (const [key, text] of [['j', 'Next reel'], ['ArrowDown', 'Next reel'], ['k', 'Previous reel'], ['ArrowUp', 'Previous reel']]) {
  await page.keyboard.press(key);
  check(`${key} steps`, (await readout(page)) === text);
}
await page.keyboard.press('Space');
check('space pauses', (await readout(page)) === 'Paused' && (await page.locator('.bar-panel__video.is-paused').count()) === 1);
await page.keyboard.press('Space');
check('space resumes', (await readout(page)) === 'Playing');
await page.keyboard.press('m');
check('m unmutes', (await readout(page)) === 'Sound on');
await page.keyboard.press('m');
check('m mutes', (await readout(page)) === 'Muted');
await page.keyboard.down('j');
check('keycap presses with the real key', await page.getByRole('button', { name: 'J, next' }).evaluate((n) => n.classList.contains('is-pressed')));
await page.keyboard.up('j');
check('keycap releases with the real key', !(await page.getByRole('button', { name: 'J, next' }).evaluate((n) => n.classList.contains('is-pressed'))));
await page.getByRole('button', { name: 'Space, pause' }).click();
check('keycap click pauses', (await readout(page)) === 'Paused');
await page.getByRole('button', { name: 'Space, pause' }).click();
check('keycap click keeps the panel open', await isOpen(page));

for (const [chord, name] of [['Meta+2', 'TikTok'], ['Meta+3', 'YouTube Shorts'], ['Meta+1', 'Instagram Reels']]) {
  await page.keyboard.press(chord);
  check(`${chord} switches to ${name}`, (await page.getByRole('button', { name, exact: true }).getAttribute('aria-pressed')) === 'true');
}

await page.mouse.move(720, 300);
await page.mouse.wheel(0, 120);
check('wheel flick steps next', (await readout(page)) === 'Next reel');
await page.waitForTimeout(300);
await page.mouse.wheel(0, -120);
check('wheel flick steps previous', (await readout(page)) === 'Previous reel');

for (const name of ['TikTok', 'YouTube Shorts', 'Instagram Reels']) {
  await page.getByRole('button', { name, exact: true }).click();
  const pressed = await page.locator('.bar-panel .side-button[aria-pressed="true"]').getAttribute('aria-label');
  check(`side button selects ${name}`, pressed === name);
}
check('clicks inside the panel keep it open', await isOpen(page));

await page.mouse.click(200, 400);
await settle(page);
check('clicking the empty desktop closes the panel', !(await isOpen(page)));

await page.keyboard.press('Control+Alt+KeyR');
await settle(page);
await page.locator('.menu-item', { hasText: 'File' }).click();
await settle(page);
check('clicking the menu bar closes the panel', !(await isOpen(page)));

await page.keyboard.press('Control+Alt+KeyR');
await settle(page);
await page.locator('.bar-panel .side-button[aria-label="Settings"]').click();
await settle(page);
check('panel gear closes the panel and opens Settings', !(await isOpen(page)) && (await settingsOpen(page)));
const settingsBox = await rect(page, '.sw');
const centredPanel = { left: 720 - 190, right: 720 + 190, top: 0, bottom: 640 };
check('Settings opens over the panel area', overlaps(settingsBox, centredPanel));
await shot(page, '1440-settings');
await page.locator('.sw-close').click();
check('red light closes Settings', !(await settingsOpen(page)));

await page.keyboard.press('Control+Alt+KeyR');
await settle(page);
await page.locator('.dock-item', { hasText: 'Settings' }).click();
await settle(page);
check('dock gear closes the panel and opens Settings', !(await isOpen(page)) && (await settingsOpen(page)));
const focusInSettings = () => page.evaluate(() => document.querySelector('.sw').contains(document.activeElement));
check('Settings takes focus', await focusInSettings());
for (let i = 0; i < 12; i++) await page.keyboard.press('Tab');
check('Settings keeps Tab inside', await focusInSettings());
await page.getByRole('radio', { name: 'Medium' }).focus();
await page.keyboard.press('ArrowRight');
check('arrow keys move the size control', (await page.getByRole('radio', { name: 'Large' }).getAttribute('aria-checked')) === 'true');
await page.keyboard.press('ArrowLeft');

const titlebar = await rect(page, '.sw-titlebar');
await page.mouse.move(titlebar.left + 200, titlebar.top + 26);
await page.mouse.down();
await page.mouse.move(titlebar.left + 200 - (settingsBox.left - 12), titlebar.top + 26 + 260, { steps: 8 });
await page.mouse.up();
const dragged = await rect(page, '.sw');
check('Settings drags by its title bar', near(dragged.left, 12, 1) && near(dragged.top, settingsBox.top + 260, 1), JSON.stringify(dragged));
await page.mouse.move(dragged.left + 200, dragged.top + 10);
await page.mouse.down();
await page.mouse.move(dragged.left + 200, -200, { steps: 4 });
await page.mouse.up();
check('Settings never drags under the menu bar', near((await rect(page, '.sw')).top, 32, 1));
await page.mouse.move(dragged.left + 200, 52);
await page.mouse.down();
await page.mouse.move(dragged.left + 200, 52 + 300, { steps: 4 });
await page.mouse.up();

await status.click();
await settle(page);
check('status item opens the panel while Settings is open', await isOpen(page));
for (const [label, w, h] of [['Small', 288, 512], ['Large', 432, 768], ['Medium', 360, 640]]) {
  await page.getByRole('radio', { name: label }).click();
  await settle(page);
  const video = await rect(page, '.bar-panel__video');
  const shape = await rect(page, '.bar-panel__shape');
  check(`${label} resizes the open panel to ${w}x${h}`, video.width === w && video.height === h && shape.width === w + 20 && shape.height === h, `${video.width}x${video.height}, shape ${shape.width}x${shape.height}`);
}
check('clicks in Settings keep the panel open', await isOpen(page));
await page.keyboard.press('Escape');
await settle(page);
check('first esc closes the panel and keeps Settings', !(await isOpen(page)) && (await settingsOpen(page)));
await page.keyboard.press('Escape');
check('second esc closes Settings', !(await settingsOpen(page)));
check('esc that closed Settings left the readout alone', !(await readout(page)).includes('to open it'));

const widget = await rect(page, '.keys-hud');
await page.locator('.dock-item[data-running]').hover();
await page.waitForTimeout(300);
const dockItems = await page.locator('.dock-item').evaluateAll((nodes) => nodes.map((n) => n.getBoundingClientRect().toJSON()));
check('dock magnifies under the pointer', dockItems[0].width > 70);
check('keys widget never overlaps the dock', dockItems.every((d) => !overlaps(d, widget)));
await shot(page, '1440-dock-magnified');
await page.mouse.move(700, 400);

const download = page.locator('.dicon', { hasText: 'Download' });
const source = page.locator('.dicon', { hasText: 'Source code' });
check('download icon links to the release', (await download.getAttribute('href')) === DOWNLOAD, await download.getAttribute('href'));
check('source code icon links to the repo', (await source.getAttribute('href')) === REPO);
check('dock download links to the release', (await page.locator('.dock-item', { hasText: 'Download' }).getAttribute('href')) === DOWNLOAD);
await download.click();
check('single click selects a desktop icon', (await download.getAttribute('class')).includes('is-selected') && page.url() === url);
const popup = page.waitForEvent('popup');
await source.dblclick();
check('double click opens the icon link', (await (await popup).url()).startsWith(REPO));
await page.mouse.click(300, 500);
check('clicking the desktop deselects icons', !(await download.getAttribute('class')).includes('is-selected'));

const html = readFileSync('dist/index.html', 'utf8');
check('noscript and JSON-LD carry the release url', !html.includes('__DOWNLOAD_URL__') && html.split(DOWNLOAD).length === 3);

await page.waitForTimeout(Math.max(0, loadedAt + 11_000 - Date.now()));
check('notification dismisses itself', !(await page.locator('.banner').evaluate((n) => n.classList.contains('is-shown'))));
await page.context().close();

for (const viewport of [{ width: 1440, height: 900 }, { width: 1512, height: 982 }]) {
  const p = await open(viewport);
  const tag = viewport.width;
  await p.waitForTimeout(1600);
  await shot(p, `${tag}-closed`);
  for (const [label, w, h] of [['Small', 288, 512], ['Medium', 360, 640], ['Large', 432, 768]]) {
    await setSize(p, label);
    await p.keyboard.press('Control+Alt+KeyR');
    await settle(p);
    const video = await rect(p, '.bar-panel__video');
    check(`${tag}: ${label} opens at ${w}x${h}`, video.width === w && video.height === h);
    await shot(p, `${tag}-open-${label.toLowerCase()}`);
    await p.keyboard.press('Escape');
    await settle(p);
  }
  await p.locator('.dock-item', { hasText: 'Settings' }).click();
  await shot(p, `${tag}-settings`);
  await p.locator('.sw-close').click();
  await p.locator('.dock-item', { hasText: 'Settings' }).hover();
  await p.waitForTimeout(300);
  await shot(p, `${tag}-dock-magnified`);
  await p.context().close();
}

const narrow = await open({ width: 800, height: 640 });
await narrow.locator('.dock-item').first().hover();
await narrow.waitForTimeout(300);
const narrowWidget = await rect(narrow, '.keys-hud');
const narrowDock = await narrow.locator('.dock-item').evaluateAll((nodes) => nodes.map((n) => n.getBoundingClientRect().toJSON()));
check('800 wide: keys widget never overlaps the magnified dock', narrowDock.every((d) => !overlaps(d, narrowWidget)));
const legal = await rect(narrow, '.legal-desk');
check('800 wide: the legal line never runs under the dock', narrowDock.every((d) => !overlaps(d, legal)));
await shot(narrow, '800-dock-magnified');
await narrow.context().close();

const phone = await open({ width: 390, height: 844 }, { isMobile: true, hasTouch: true, deviceScaleFactor: 3 });
check('phone shows the phone page', (await visible(phone, '.phone')) && !(await visible(phone, '.desk')));
check('phone hides the panel, keys widget and Settings', !(await visible(phone, '.bar-panel')) && !(await visible(phone, '.keys-hud')) && !(await visible(phone, '.sw')));
await phone.keyboard.press('Control+Alt+KeyR');
check('phone ignores the panel shortcut', !(await visible(phone, '.bar-panel')));
check('phone download links to the release', (await phone.locator('.phone-btn-primary').getAttribute('href')) === DOWNLOAD);
await shot(phone, '390-phone');
await phone.locator('.phone-btn', { hasText: 'GitHub' }).click();
await phone.waitForURL(REPO);
check('phone GitHub link navigates', phone.url() === REPO);
await phone.context().close();

const calm = await open({ width: 1440, height: 900 }, { reducedMotion: 'reduce' });
check('reduced motion marks the page', (await calm.locator('html').getAttribute('class'))?.includes('reduce-motion'));
await calm.keyboard.press('Control+Alt+KeyR');
await calm.waitForTimeout(50);
check('reduced motion opens the panel at once', (await rect(calm, '.bar-panel__shape')).height === 640);
await calm.locator('.dock-item').first().hover();
await calm.waitForTimeout(100);
check('reduced motion keeps the dock still', (await rect(calm, '.dock-item')).width === 52);
await calm.context().close();

check('no console errors and no failed requests', problems.length === 0, problems.join('; '));
await browser.close();
console.log(failed ? `${failed} failed` : 'all passed');
process.exit(failed ? 1 : 0);

function sleep(ms) {
  return new Promise((r) => setTimeout(r, ms));
}

function pick(source, ...keys) {
  return Object.fromEntries(keys.filter((k) => source[k]).map((k) => [k, source[k]]));
}
