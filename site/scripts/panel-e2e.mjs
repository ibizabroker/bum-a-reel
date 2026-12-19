import { chromium } from 'playwright';
import { spawn } from 'node:child_process';
import { mkdirSync } from 'node:fs';

const shots = process.argv[2] ?? 'panel-shots';
mkdirSync(shots, { recursive: true });
const port = 5188;
const url = `http://localhost:${port}/bum-a-reel/`;
const server = spawn('npx', ['vite', '--port', String(port), '--strictPort'], { stdio: 'ignore' });
const stop = () => server.kill();
process.on('exit', stop);

for (let i = 0; i < 50; i++) {
  if (await fetch(url).then((r) => r.ok, () => false)) break;
  await new Promise((r) => setTimeout(r, 200));
}

const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_PATH || undefined });
const page = await browser.newPage({ viewport: { width: 1440, height: 900 } });
const errors = [];
page.on('pageerror', (e) => errors.push(e.message));
await page.goto(url);

let failed = 0;
const check = (name, ok) => {
  console.log(`${ok ? 'ok  ' : 'FAIL'} ${name}`);
  if (!ok) failed++;
};
const readout = () => page.locator('.keys-hud__readout').innerText();
const settle = () => page.waitForTimeout(900);
const isOpen = async () => (await page.locator('.bar-panel__shape').evaluate((n) => n.getBoundingClientRect().height)) > 100;
const cap = (name) => page.getByRole('button', { name });

await page.keyboard.press('j');
check('j while closed explains', (await readout()).includes('closed'));

await page.keyboard.press('Control+Alt+KeyR');
await settle();
check('ctrl-opt-R opens', await isOpen());
check('readout says opened', (await readout()) === 'Panel opened');

const shape = await page.locator('.bar-panel__shape').boundingBox();
check('medium shape is 380x640 at the top', Math.round(shape.width) === 380 && Math.round(shape.height) === 640 && shape.y === 0);
const video = await page.locator('.bar-panel__video').boundingBox();
check('video is 360x640 from the very top', Math.round(video.width) === 360 && Math.round(video.height) === 640 && video.y === 0);

await page.keyboard.press('j');
check('j next', (await readout()) === 'Next reel');
await page.keyboard.press('ArrowUp');
check('up arrow previous', (await readout()) === 'Previous reel');
await page.keyboard.press('k');
check('k previous', (await readout()) === 'Previous reel');

await page.keyboard.press('Space');
check('space pauses', (await readout()) === 'Paused' && (await page.locator('.bar-panel__video.is-paused').count()) === 1);
await page.keyboard.press('Space');
check('space resumes', (await readout()) === 'Playing');
await page.keyboard.press('m');
check('m unmutes', (await readout()) === 'Sound on');

await page.keyboard.down('j');
check('keycap animates on real key', await cap('J, next').evaluate((n) => n.classList.contains('is-pressed')));
await page.keyboard.up('j');
check('keycap releases', !(await cap('J, next').evaluate((n) => n.classList.contains('is-pressed'))));

await cap('Space, pause').click();
check('keycap click pauses', (await readout()) === 'Paused');
await cap('M, mute').click();
check('keycap click mutes', (await readout()) === 'Muted');
check('keycap click does not close the panel', await isOpen());

await page.mouse.move(720, 300);
await page.mouse.wheel(0, 120);
check('wheel flick steps next', (await readout()) === 'Next reel');
await page.mouse.wheel(0, -120);
await page.waitForTimeout(300);
await page.mouse.wheel(0, -120);
check('wheel flick steps previous', (await readout()) === 'Previous reel');

for (const [chord, text] of [['Meta+2', 'TikTok'], ['Meta+3', 'YouTube Shorts'], ['Meta+1', 'Instagram Reels']]) {
  await page.keyboard.press(chord);
  check(`${chord} switches source`, (await readout()).includes(text));
}
await page.getByRole('button', { name: 'TikTok' }).click();
check('side button switches source', (await page.getByRole('button', { name: 'TikTok' }).getAttribute('aria-pressed')) === 'true');
check('instagram button deselected', (await page.getByRole('button', { name: 'Instagram Reels' }).getAttribute('aria-pressed')) === 'false');
check('side button tooltip', (await page.getByRole('button', { name: 'TikTok' }).getAttribute('title')) === 'TikTok (⌘2)');

await page.mouse.click(720, 300);
await page.getByRole('button', { name: 'YouTube Shorts' }).click();
check('clicks inside the panel keep it open', await isOpen());

let bubbled = 0;
await page.evaluate(() => document.addEventListener('click', () => (window.__bubbled = (window.__bubbled ?? 0) + 1)));
await page.mouse.click(720, 300);
await page.getByRole('button', { name: 'Space, pause' }).click();
bubbled = await page.evaluate(() => window.__bubbled ?? 0);
check('panel and widget clicks never reach document', bubbled === 0);

await page.keyboard.press('Escape');
await settle();
check('esc closes', !(await isOpen()));

await page.keyboard.press('Control+Alt+KeyR');
await settle();
check('ctrl-opt-R reopens', await isOpen());
await page.keyboard.press('Control+Alt+KeyR');
await settle();
check('ctrl-opt-R closes', !(await isOpen()));

const dispatch = (action) => page.evaluate((a) => window.__store.dispatch(a), action);
for (const size of ['small', 'medium', 'large']) {
  for (const source of ['instagram', 'tiktok', 'youtube']) {
    await dispatch({ type: 'setSize', size });
    await dispatch({ type: 'setSource', source });
    await dispatch({ type: 'open' });
    await settle();
    await page.screenshot({ path: `${shots}/${size}-${source}.png` });
    await dispatch({ type: 'close' });
    await settle();
  }
}
await dispatch({ type: 'setSize', size: 'medium' });
await dispatch({ type: 'open' });
await dispatch({ type: 'togglePause' });
await settle();
await page.screenshot({ path: `${shots}/medium-paused.png` });
await page.screenshot({ path: `${shots}/medium-mid-open.png` }).catch(() => {});

check('no page errors', errors.length === 0);
if (errors.length) console.log(errors);
await browser.close();
stop();
process.exit(failed ? 1 : 0);
