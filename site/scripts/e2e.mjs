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
// The app's sizes in points, and the MacBook screen they were measured on.
const APP = { Small: [288, 512], Medium: [360, 640], Large: [432, 768] };
const pointIn = ({ width, height }) => Math.min(1, width / 1710, height / 1107);
const sizeIn = (viewport, label) => APP[label].map((n) => Math.round(n * pointIn(viewport))).join('x');
const problems = [];

const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_PATH || undefined });

async function open(viewport, options = {}) {
  const context = await browser.newContext({ viewport, ...options });
  // Outside links are answered locally, so a popup proves its URL without leaving the machine.
  await context.route(/^https?:\/\/(?!localhost)/, (route) => route.fulfill({ status: 200, body: 'stub' }));
  const page = await context.newPage();
  page.on('console', (m) => m.type() === 'error' && problems.push(`console: ${m.text()}`));
  page.on('pageerror', (e) => problems.push(`pageerror: ${e.message}`));
  // Chromium cancels a video's range request once it has buffered enough, so an aborted reel is not a failure.
  page.on('requestfailed', (r) => {
    if (r.resourceType() === 'media' && r.failure()?.errorText === 'net::ERR_ABORTED') return;
    problems.push(`requestfailed: ${r.url()}`);
  });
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
const field = (page, label) => page.getByRole('button', { name: new RegExp(`^${label},`) });
const fieldText = (page, label) => field(page, label).innerText();
const overlaps = (a, b) => a.left < b.right && b.left < a.right && a.top < b.bottom && b.top < a.bottom;

async function setSize(page, label) {
  await page.locator('.dock-item', { hasText: 'Settings' }).click();
  await page.getByRole('radio', { name: label }).click();
  await page.locator('.sw-close').click();
}

const desktop = { width: 1440, height: 900 };
const pt = pointIn(desktop);
const page = await open(desktop);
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
check('notch is as tall as the menu bar', near(notch.height, menubar.height) && near(menubar.height, 32 * pt), `${notch.height} / ${menubar.height}`);
check('notch is 185 points wide between its shoulders', near(notch.width, (185 + 20) * pt));
check('notch is centred', near(notch.left + notch.width / 2, 720));

const icons = await rect(page, '.desktop-icons');
check('desktop icons sit at the top right under the menu bar', icons.top >= menubar.bottom && icons.top <= menubar.bottom + 12 && icons.right > 1400);
await page.waitForSelector('.banner.is-shown');
await page.waitForTimeout(600);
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
check('side buttons start one gap below the notch', near(sidesTop.top, (32 + 8) * pt));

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
const reelSrc = () => page.locator('.bar-panel__reel').getAttribute('src');
check('the panel loads the launch film on first open', (await reelSrc()).endsWith('reels/launch.mp4'));

for (const [key, text] of [['j', 'Next reel'], ['ArrowDown', 'Next reel'], ['k', 'Previous reel'], ['ArrowUp', 'Previous reel']]) {
  await page.keyboard.press(key);
  check(`${key} steps`, (await readout(page)) === text);
}
check('stepping next then back lands on the launch film again', (await reelSrc()).endsWith('reels/launch.mp4'));
await page.keyboard.press('Space');
check('space pauses', (await readout(page)) === 'Paused' && (await page.locator('.bar-panel__video.is-paused').count()) === 1);
await page.keyboard.press('Space');
check('space resumes', (await readout(page)) === 'Playing');
await page.keyboard.press('m');
check('m unmutes', (await readout(page)) === 'Sound on');
for (const id of ['launch', 'phone-jail', 'behind-you', 'screen-share', 'fifteen-minutes', 'bean', 'cone', 'humans']) {
  const playing = await page
    .waitForFunction((want) => {
      const v = document.querySelector('.bar-panel__reel');
      return v.currentSrc.endsWith(`/${want}.mp4`) && !v.muted && !v.paused && v.webkitAudioDecodedByteCount > 0;
    }, id, { timeout: 5000 })
    .then(() => true, () => false);
  check(`${id} plays with sound once unmuted`, playing);
  await page.keyboard.press('j');
}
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
const centredPanel = { left: 720 - 190 * pt, right: 720 + 190 * pt, top: 0, bottom: 640 * pt };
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
const settingsText = await page.locator('.sw').innerText();
check('Settings titled like the app', (await page.locator('.sw-title').innerText()) === 'Bum a Reel Settings');
for (const text of ['Panel size', 'Applied the next time the panel opens.', 'Launch at login', 'Check for updates automatically', 'Sources', 'Instagram', 'TikTok', 'YouTube'])
  check(`Settings shows "${text}"`, settingsText.includes(text));
check('Settings drops the version row and the live-resize caption', !/Version|Check for Updates|right away/.test(settingsText));
check('Settings has a log out button per source', (await page.getByRole('button', { name: /Log out and clear data/ }).count()) === 3);
const logout = page.getByRole('button', { name: /Log out and clear data for Instagram/ });
await logout.click();
check('log out button is a harmless press', await settingsOpen(page));
const login = page.getByRole('switch', { name: 'Launch at login' });
const wasOn = (await login.getAttribute('aria-checked')) === 'true';
await login.click();
check('switch toggles', (await login.getAttribute('aria-checked')) === String(!wasOn));
await login.focus();
await page.keyboard.press('Space');
check('switch toggles back with the keyboard', (await login.getAttribute('aria-checked')) === String(wasOn));
check('update switch is a labelled switch', (await page.getByRole('switch', { name: 'Check for updates automatically' }).count()) === 1);
await page.getByRole('radio', { name: 'Medium' }).focus();
await page.keyboard.press('ArrowRight');
check('arrow keys move the size control', (await page.getByRole('radio', { name: 'Large' }).getAttribute('aria-checked')) === 'true');
await page.keyboard.press('ArrowLeft');

const tabNames = await page.getByRole('tab').allInnerTexts();
check('Settings has General and Controls tabs', tabNames.join() === 'General,Controls' && (await page.getByRole('tablist').count()) === 1);
check('General is selected and shows its own panel', (await page.getByRole('tab', { name: 'General' }).getAttribute('aria-selected')) === 'true' && (await page.getByRole('tabpanel').count()) === 1 && (await visible(page, '#sw-panel-general')));
check('Toggle panel moved out of General', !(await page.locator('#sw-panel-general').innerText()).includes('Toggle panel'));
await page.getByRole('tab', { name: 'General' }).focus();
await page.keyboard.press('ArrowRight');
check('arrow right moves to Controls and selects it', (await page.getByRole('tab', { name: 'Controls' }).getAttribute('aria-selected')) === 'true' && (await visible(page, '#sw-panel-controls')) && !(await visible(page, '#sw-panel-general')));
check('the Controls panel is named by its tab', (await page.getByRole('tabpanel', { name: 'Controls' }).count()) === 1);
await page.keyboard.press('Home');
check('Home returns to General', (await page.getByRole('tab', { name: 'General' }).getAttribute('aria-selected')) === 'true');
await page.getByRole('tab', { name: 'Controls' }).click();
const controlsText = await page.locator('#sw-panel-controls').innerText();
for (const text of ['From any app', 'Show or hide the panel', 'While the panel is open', 'Next reel', 'Previous reel', 'Play or pause', 'Mute or unmute', 'Close the panel', 'Esc', 'Switch source', 'Instagram', 'TikTok', 'YouTube', 'The ↑ ↓ keys and a two-finger flick always change reels.', 'Restore Defaults'])
  check(`Controls shows "${text}"`, controlsText.includes(text));
const defaults = ['⌃⌥R', 'J', 'K', 'Space', 'M', '⌘1', '⌘2', '⌘3'];
check('Controls lists the default keys', JSON.stringify(await page.locator('.sw-key').allInnerTexts()) === JSON.stringify(defaults));
check('Esc is shown but not a field', (await page.locator('.sw-key').count()) === 8 && (await page.locator('.sw-fixed').innerText()) === 'Esc');
await shot(page, '1440-settings-controls');

await field(page, 'Next reel').click();
check('a field says "Press keys…" while recording', (await fieldText(page, 'Next reel')) === 'Press keys…' && (await page.locator('#sw-note-next').innerText()) === 'Esc to cancel');
await page.keyboard.press('Escape');
check('esc cancels the recording and keeps Settings open', (await fieldText(page, 'Next reel')) === 'J' && (await settingsOpen(page)));
await field(page, 'Next reel').click();
await page.keyboard.press('k');
check('a clashing key is refused and names its owner', (await page.locator('#sw-note-next').innerText()) === 'K is already used by Previous reel' && (await fieldText(page, 'Next reel')) === 'Press keys…');
check('the refusal is announced', (await page.locator('#sw-note-next').getAttribute('role')) === 'status');
await page.keyboard.press('ArrowDown');
check('arrow keys are refused', (await page.locator('#sw-note-next').innerText()) === 'Arrow keys always change reels');
await shot(page, '1440-settings-clash');
await page.keyboard.press('n');
check('a free key is saved', (await fieldText(page, 'Next reel')) === 'N' && (await page.locator('#sw-note-next').innerText()) === '');
await field(page, 'Mute or unmute').click();
await page.keyboard.press('Control+Alt+KeyR');
check('page shortcuts do not fire while recording', !(await isOpen(page)) && (await page.locator('#sw-note-mute').innerText()).includes('already used by Show or hide the panel'));
await shot(page, '1440-settings-recording');
await page.getByRole('tab', { name: 'General' }).click();
await page.getByRole('tab', { name: 'Controls' }).click();
check('leaving the tab cancels the recording', (await fieldText(page, 'Mute or unmute')) === 'M');
await field(page, 'Mute or unmute').click();
await page.getByRole('button', { name: 'Restore Defaults' }).focus();
check('blur cancels the recording', (await fieldText(page, 'Mute or unmute')) === 'M');
await field(page, 'Show or hide the panel').click();
await page.keyboard.press('t');
check('the panel toggle needs a modifier', (await page.locator('#sw-note-toggle').innerText()).startsWith('Add ⌃, ⌥ or ⌘'));
await page.keyboard.press('Control+Alt+KeyT');
check('the panel toggle takes a chord', (await fieldText(page, 'Show or hide the panel')) === '⌃⌥T');

await page.locator('.sw-close').click();
await page.keyboard.press('Control+Alt+KeyR');
await settle(page);
check('the old toggle stops working', !(await isOpen(page)));
await page.keyboard.press('n');
check('the closed hint names the new toggle', (await readout(page)).includes('Press ⌃⌥T'));
check('the notification names the new toggle', (await page.locator('.banner .on-pointer').textContent()).includes('⌃⌥T'));
await page.keyboard.press('Control+Alt+KeyT');
await settle(page);
check('the new toggle opens the panel', await isOpen(page));
check('the toggle keycap shows the new chord', (await page.getByRole('button', { name: 'Control Option T, toggle' }).innerText()) === '⌃⌥T');
await page.keyboard.press('j');
check('the old Next reel key stops', (await readout(page)) === 'Panel opened');
await page.keyboard.press('n');
check('the new Next reel key works', (await readout(page)) === 'Next reel');
check('the Next reel keycap shows N', (await page.getByRole('button', { name: 'N, next' }).innerText()) === 'N');
await page.keyboard.press('ArrowDown');
check('the arrow keys still change reels', (await readout(page)) === 'Next reel');
await page.keyboard.press('Escape');
await settle(page);
check('esc still closes the panel', !(await isOpen(page)));

await page.locator('.dock-item', { hasText: 'Settings' }).click();
await settle(page);
check('Settings reopens on the Controls tab', await visible(page, '#sw-panel-controls'));
await page.getByRole('button', { name: 'Restore Defaults' }).click();
check('Restore Defaults brings back every default', JSON.stringify(await page.locator('.sw-key').allInnerTexts()) === JSON.stringify(defaults));
await page.locator('.sw-close').click();
await page.keyboard.press('Control+Alt+KeyR');
await settle(page);
await page.keyboard.press('j');
check('restored keys work again', (await isOpen(page)) && (await readout(page)) === 'Next reel');
await page.keyboard.press('Escape');
await settle(page);
await page.locator('.dock-item', { hasText: 'Settings' }).click();
await settle(page);
await page.getByRole('tab', { name: 'General' }).click();
const reopened = await rect(page, '.sw');

const titlebar = await rect(page, '.sw-titlebar');
await page.mouse.move(titlebar.left + 200, titlebar.top + 26);
await page.mouse.down();
await page.mouse.move(titlebar.left + 200 - (reopened.left - 12), titlebar.top + 26 + 260, { steps: 8 });
await page.mouse.up();
const dragged = await rect(page, '.sw');
check('Settings drags by its title bar', near(dragged.left, 12, 1) && near(dragged.top, reopened.top + 260, 1), JSON.stringify(dragged));
await page.mouse.move(dragged.left + 200, dragged.top + 10);
await page.mouse.down();
await page.mouse.move(dragged.left + 200, -200, { steps: 4 });
await page.mouse.up();
check('Settings never drags under the menu bar', near((await rect(page, '.sw')).top, menubar.height, 1));
await page.mouse.move(dragged.left + 200, menubar.height + 20);
await page.mouse.down();
await page.mouse.move(dragged.left + 200, menubar.height + 20 + 300, { steps: 4 });
await page.mouse.up();

await status.click();
await settle(page);
check('status item opens the panel while Settings is open', await isOpen(page));
const panelBox = async () => {
  const video = await rect(page, '.bar-panel__video');
  return `${video.width}x${video.height}`;
};
for (const [label, before] of [['Small', 'Medium'], ['Large', 'Small'], ['Medium', 'Large']]) {
  const now = sizeIn(desktop, before);
  const next = sizeIn(desktop, label);
  await page.getByRole('radio', { name: label }).click();
  await settle(page);
  check(`${label} leaves the open panel at ${now}`, (await panelBox()) === now, await panelBox());
  await page.keyboard.press('Escape');
  await settle(page);
  await page.keyboard.press('Control+Alt+KeyR');
  await settle(page);
  check(`${label} applies at ${next} on the next open`, (await panelBox()) === next, await panelBox());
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

for (const [width, height] of [[1280, 720], [1440, 790], [1512, 860], [1728, 1000], [1920, 1080]]) {
  const viewport = { width, height };
  const p = await open(viewport);
  const tag = viewport.width;
  await p.waitForTimeout(2000);
  await shot(p, `${tag}-closed`);
  for (const label of ['Small', 'Medium', 'Large']) {
    await setSize(p, label);
    await p.keyboard.press('Control+Alt+KeyR');
    await settle(p);
    const video = await rect(p, '.bar-panel__video');
    const barHeight = (await rect(p, '.menubar')).height;
    const [share, appShare] = [video.height / height, APP[label][1] / 1107];
    check(`${tag}: ${label} covers the app's share of the screen height`, near(share, appShare, 0.002), `${share} vs ${appShare}`);
    check(`${tag}: ${label} keeps the app's ratio to the menu bar`, near(video.height / barHeight, APP[label][1] / 32, 0.1));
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

const resized = await open({ width: 1920, height: 1080 });
await resized.keyboard.press('Control+Alt+KeyR');
await settle(resized);
await resized.setViewportSize({ width: 1280, height: 720 });
const after = await rect(resized, '.bar-panel__video');
const followed = [after.height / 720, (await rect(resized, '.menubar')).height / 720, (await rect(resized, '[data-notch]')).height / 720];
check('resizing the window rescales the open panel, menu bar and notch', [640, 32, 32].every((n, i) => near(followed[i], n / 1107, 0.002)), followed.join());
await resized.context().close();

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

const PHONE = { isMobile: true, hasTouch: true, deviceScaleFactor: 3 };
const said = (page) => page.locator('.keys-hud__readout').textContent();
const inside = (box, vp) => box.left >= 0 && box.top >= 0 && box.right <= vp.width + 0.5 && box.bottom <= vp.height + 0.5;
const fitsScreen = (page) =>
  page.evaluate(() => document.documentElement.scrollWidth <= innerWidth && document.documentElement.scrollHeight <= innerHeight);

async function swipe(page, x, fromY, toY) {
  const cdp = await page.context().newCDPSession(page);
  const touch = (type, y) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: y === undefined ? [] : [{ x, y }] });
  await touch('touchStart', fromY);
  for (let i = 1; i <= 6; i++) await touch('touchMove', fromY + ((toY - fromY) * i) / 6);
  await touch('touchEnd');
  await cdp.detach();
}

const phone = await open({ width: 390, height: 844 }, PHONE);
const pvp = { width: 390, height: 844 };
await phone.waitForSelector('.banner.is-shown');
await phone.waitForTimeout(600);
const pBanner = await rect(phone, '.banner');
check('phone: the notification spans the width with equal margins', inside(pBanner, pvp) && near(pBanner.left, pvp.width - pBanner.right), JSON.stringify(pBanner));
check('phone: the desktop, menu bar, notch and dock are on screen', (await visible(phone, '.desk')) && (await visible(phone, '.menubar')) && (await visible(phone, '[data-notch]')) && (await visible(phone, '.dock')));
check('phone: the menu bar keeps the app name, status item and time', (await visible(phone, '.menu-app')) && (await visible(phone, '[data-status-item]')) && !(await visible(phone, '.menu-clock-day')) && /\d:\d\d/.test(await phone.locator('.menu-clock').innerText()));
check('phone: the notification names the tap', (await phone.locator('.banner-line').innerText()).startsWith('Tap the notch'));
check('phone: the keys widget is hidden', !(await visible(phone, '.keys-hud')));
check('phone: nothing scrolls', await fitsScreen(phone));
await shot(phone, '390-phone-closed');

await phone.locator('[data-notch]').tap();
await settle(phone);
check('phone: tapping the notch opens the panel', await isOpen(phone));
const pShape = await rect(phone, '.bar-panel__shape');
const pSides = await phone.locator('.bar-panel .side-button').evaluateAll((n) => n.map((b) => b.getBoundingClientRect().toJSON()));
check('phone: the panel fits the screen', inside(pShape, pvp) && pShape.top === 0, JSON.stringify(pShape));
check('phone: the side buttons sit in a row under the panel', pSides.every((b) => inside(b, pvp) && b.top >= pShape.bottom));
const pVideo = await rect(phone, '.bar-panel__video');
check('phone: the reel keeps the 9:16 shape', Math.abs(pVideo.width / pVideo.height - 9 / 16) < 0.01);
await shot(phone, '390-phone-open');

const mid = pShape.left + pShape.width / 2;
await swipe(phone, mid, 420, 260);
check('phone: swiping up steps to the next reel', (await said(phone)) === 'Next reel');
await phone.waitForTimeout(250);
await swipe(phone, mid, 260, 420);
check('phone: swiping down steps back', (await said(phone)) === 'Previous reel');
await phone.waitForTimeout(250);
await phone.touchscreen.tap(mid, 300);
check('phone: tapping the panel pauses', (await phone.locator('.bar-panel__video.is-paused').count()) === 1);
await phone.touchscreen.tap(mid, 300);
check('phone: tapping again plays', (await phone.locator('.bar-panel__video.is-paused').count()) === 0 && (await isOpen(phone)));
await phone.getByRole('button', { name: 'TikTok', exact: true }).tap();
check('phone: tapping a source button selects it', (await phone.getByRole('button', { name: 'TikTok', exact: true }).getAttribute('aria-pressed')) === 'true');
await phone.touchscreen.tap(30, 700);
await settle(phone);
check('phone: tapping outside closes the panel', !(await isOpen(phone)));

await phone.locator('.dock-item', { hasText: 'Settings' }).tap();
await settle(phone);
check('phone: the dock gear opens Settings on screen', (await settingsOpen(phone)) && inside(await rect(phone, '.sw'), pvp));
await shot(phone, '390-phone-settings');
await phone.getByRole('tab', { name: 'Controls' }).tap();
const pKeys = await phone.locator('.sw-keytext').evaluateAll((n) => n.filter((x) => x.getClientRects().length).map((x) => x.textContent));
check('phone: Controls shows the shortcuts as plain text', pKeys.join() === ['⌃⌥R', 'J', 'K', 'Space', 'M', 'Esc', '⌘1', '⌘2', '⌘3'].join() && (await phone.locator('.sw-key').first().isHidden()) && (await phone.getByRole('button', { name: 'Restore Defaults' }).isHidden()));
check('phone: Controls fits the screen', inside(await rect(phone, '.sw'), pvp));
await shot(phone, '390-phone-controls');
await phone.getByRole('tab', { name: 'General' }).tap();
await phone.getByRole('radio', { name: 'Large' }).tap();
await phone.locator('.sw-close').tap();
check('phone: the red light closes Settings', !(await settingsOpen(phone)));
await phone.locator('[data-notch]').tap();
await settle(phone);
const pLarge = await rect(phone, '.bar-panel__video');
check('phone: Large opens a bigger panel that still fits', pLarge.height > pVideo.height && inside(await rect(phone, '.bar-panel__shape'), pvp), `${pLarge.height} vs ${pVideo.height}`);
await shot(phone, '390-phone-open-large');
await phone.touchscreen.tap(30, 760);
await settle(phone);

const pDownload = phone.locator('.dicon', { hasText: 'Download' });
check('phone: the download icon links to the latest release', (await pDownload.getAttribute('href')) === DOWNLOAD);
check('phone: the dock download links to the latest release', (await phone.locator('.dock-item', { hasText: 'Download' }).getAttribute('href')) === DOWNLOAD);
check('phone: the dock GitHub links to the repo', (await phone.locator('.dock-item', { hasText: 'GitHub' }).getAttribute('href')) === REPO);
await phone.waitForFunction(() => !document.querySelector('.banner').classList.contains('is-shown'), null, { timeout: 15_000 });
let tab = phone.waitForEvent('popup');
await pDownload.tap();
check('phone: one tap on the download icon opens the release', (await (await tab).url()) === DOWNLOAD);
tab = phone.waitForEvent('popup');
await phone.locator('.dicon', { hasText: 'Source code' }).tap();
check('phone: one tap on the source code icon opens GitHub', (await (await tab).url()).startsWith(REPO));
await phone.context().close();

for (const vp of [{ width: 430, height: 932 }, { width: 375, height: 667 }, { width: 844, height: 390 }]) {
  const p = await open(vp, PHONE);
  const tag = `${vp.width}x${vp.height}`;
  await p.waitForSelector('.banner.is-shown');
  await p.waitForTimeout(600);
  const banner = await rect(p, '.banner');
  check(`${tag}: the notification lies inside the screen`, inside(banner, vp) && (vp.width >= 760 || near(banner.left, vp.width - banner.right)), JSON.stringify(banner));
  await shot(p, `${tag}-phone-closed`);
  check(`${tag}: nothing scrolls`, await fitsScreen(p));
  check(`${tag}: the dock and desktop icons are on screen`, inside(await rect(p, '.dock'), vp) && inside(await rect(p, '.desktop-icons'), vp));
  await p.locator('[data-notch]').tap();
  await settle(p);
  const sides = await p.locator('.bar-panel .side-button').evaluateAll((n) => n.map((b) => b.getBoundingClientRect().toJSON()));
  check(`${tag}: the panel and its buttons fit the screen`, (await isOpen(p)) && inside(await rect(p, '.bar-panel__shape'), vp) && sides.every((b) => inside(b, vp)));
  await swipe(p, vp.width / 2, vp.height * 0.6, vp.height * 0.3);
  check(`${tag}: a swipe steps`, (await said(p)) === 'Next reel');
  await shot(p, `${tag}-phone-open`);
  await p.locator('.bar-panel .side-button[aria-label="Settings"]').tap();
  await settle(p);
  check(`${tag}: Settings fits the screen`, (await settingsOpen(p)) && inside(await rect(p, '.sw'), vp));
  await shot(p, `${tag}-phone-settings`);
  await p.getByRole('tab', { name: 'Controls' }).tap();
  const lastRow = p.locator('#sw-panel-controls .sw-row').last();
  await lastRow.scrollIntoViewIfNeeded();
  check(`${tag}: Controls scrolls to its last row inside the window`, inside(await lastRow.evaluate((n) => n.getBoundingClientRect().toJSON()), vp) && inside(await rect(p, '.sw'), vp));
  await shot(p, `${tag}-phone-controls`);
  await p.context().close();
}

const calm = await open({ width: 1440, height: 900 }, { reducedMotion: 'reduce' });
check('reduced motion marks the page', (await calm.locator('html').getAttribute('class'))?.includes('reduce-motion'));
// A key pressed in the same tick as load was sometimes dropped; one painted frame makes the press land.
await calm.evaluate(() => new Promise(requestAnimationFrame));
await calm.keyboard.press('Control+Alt+KeyR');
await calm.waitForTimeout(50);
const calmHeight = (await rect(calm, '.bar-panel__shape')).height;
check('reduced motion opens the panel at once', calmHeight === Math.round(640 * pt), String(calmHeight));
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
