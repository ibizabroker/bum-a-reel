// Drives the Settings window in a real browser. Needs `npm run dev` running and playwright-core:
//   CHROME_PATH=/path/to/chrome (optional) PW_DIR=/path/with/node_modules/playwright-core SHOTS=/out/dir node scripts/verify-settings.mjs
import { createRequire } from 'node:module';
import { mkdirSync } from 'node:fs';

const { chromium } = createRequire(`${process.env.PW_DIR}/`)('playwright-core');
const url = process.env.SITE_URL ?? 'http://localhost:5173/bum-a-reel/';
const shots = process.env.SHOTS ?? '.';
mkdirSync(shots, { recursive: true });

const checks = [];
const check = (name, ok) => {
  checks.push([name, ok]);
  console.log(`${ok ? 'PASS' : 'FAIL'} ${name}`);
};

const browser = await chromium.launch({ executablePath: process.env.CHROME_PATH });
const page = await browser.newPage({ viewport: { width: 1280, height: 800 }, deviceScaleFactor: 2 });
await page.goto(url);
await page.evaluate(async () => {
  const base = '/bum-a-reel/src';
  const { createStore } = await import(`${base}/state.ts`);
  const { mount } = await import(`${base}/settings/index.ts`);
  document.querySelector('[data-slot="settings"]').replaceChildren();
  const root = document.createElement('div');
  document.body.append(root);
  window.__store = createStore();
  mount(root, window.__store);
});

const win = page.locator('.sw');
const state = () => page.evaluate(() => window.__store.getState());
const dispatch = (a) => page.evaluate((a) => window.__store.dispatch(a), a);

check('hidden before open', await win.isHidden());
await dispatch({ type: 'openSettings' });
check('opens on openSettings', await win.isVisible());
check('focus moved inside', await page.evaluate(() => document.querySelector('.sw').contains(document.activeElement)));
await page.screenshot({ path: `${shots}/settings-open.png` });

await page.getByRole('radio', { name: 'Large' }).click();
check('segmented control sets size', (await state()).size === 'large');
await dispatch({ type: 'setSize', size: 'small' });
check('control follows store', (await page.getByRole('radio', { name: 'Small' }).getAttribute('aria-checked')) === 'true');
await page.getByRole('radio', { name: 'Small' }).press('ArrowRight');
check('arrow key picks next size', (await state()).size === 'medium');

const link = page.getByRole('link', { name: /Check for Updates/ });
check('updates link targets releases', (await link.getAttribute('href')).endsWith('/releases/latest'));

for (let i = 0; i < 12; i++) await page.keyboard.press('Tab');
check('focus trapped after 12 tabs', await page.evaluate(() => document.querySelector('.sw').contains(document.activeElement)));
await page.keyboard.press('Shift+Tab');
check('focus trapped on shift tab', await page.evaluate(() => document.querySelector('.sw').contains(document.activeElement)));

const before = await win.boundingBox();
await page.mouse.move(before.x + 200, before.y + 20);
await page.mouse.down();
await page.mouse.move(before.x + 260, before.y + 80, { steps: 5 });
await page.mouse.up();
const after = await win.boundingBox();
check('title bar drags', Math.round(after.x - before.x) === 60 && Math.round(after.y - before.y) === 60);
await page.mouse.move(after.x + 200, after.y + 20);
await page.mouse.down();
await page.mouse.move(-500, -500, { steps: 5 });
await page.mouse.up();
const edge = await win.boundingBox();
check('stays inside viewport', edge.x >= 0 && edge.y >= 24);
await page.screenshot({ path: `${shots}/settings-dragged.png` });

await dispatch({ type: 'open' });
await page.keyboard.press('Escape');
check('Esc ignored while panel is open', (await state()).settingsOpen === true);
await dispatch({ type: 'close' });
await page.keyboard.press('Escape');
check('Esc closes', (await state()).settingsOpen === false && (await win.isHidden()));

await dispatch({ type: 'openSettings' });
await page.locator('.sw-close').click();
check('red light closes', (await state()).settingsOpen === false && (await win.isHidden()));

await page.setViewportSize({ width: 390, height: 700 });
await dispatch({ type: 'openSettings' });
const phone = await win.boundingBox();
check('fits a phone viewport', phone.x >= 0 && phone.x + phone.width <= 390);
await page.screenshot({ path: `${shots}/settings-phone.png` });

await browser.close();
process.exit(checks.every(([, ok]) => ok) ? 0 : 1);
