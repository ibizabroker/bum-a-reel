// Renders scripts/og/og.html to public/og.png (1200x630).
//   PW_DIR=/path/with/node_modules/playwright-core CHROME_PATH=... node scripts/og/generate.mjs
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';

const { chromium } = createRequire(`${process.env.PW_DIR}/`)('playwright-core');
const here = (p) => fileURLToPath(new URL(p, import.meta.url));
const browser = await chromium.launch({ executablePath: process.env.CHROME_PATH });
const page = await browser.newPage({ viewport: { width: 1200, height: 630 } });
await page.goto(`file://${here('./og.html')}`);
await page.screenshot({ path: here('../../public/og.png') });
await browser.close();
