// Renders scripts/og/og.html, which draws the site's own wallpaper, to public/og.png (1200x630).
//   node scripts/og/generate.mjs
import { fileURLToPath } from 'node:url';
import { chromium } from 'playwright';
import { createServer } from 'vite';

const here = (p) => fileURLToPath(new URL(p, import.meta.url));
const server = await createServer({ root: here('../..'), server: { port: 0 }, logLevel: 'error' });
await server.listen();
const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_PATH || undefined });
const page = await browser.newPage({ viewport: { width: 1200, height: 630 } });
await page.goto(`${server.resolvedUrls.local[0]}scripts/og/og.html`);
await page.locator('.wallpaper svg').waitFor();
await page.evaluate(() => Promise.all([...document.images].map((i) => i.decode())));
await page.screenshot({ path: here('../../public/og.png') });
await browser.close();
await server.close();
