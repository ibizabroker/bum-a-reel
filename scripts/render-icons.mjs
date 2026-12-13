// Regenerates BumAReel/Assets.xcassets from the "Bum one" drawings.
// Usage: node scripts/render-icons.mjs   (needs Playwright's headless Chromium, `npx playwright install chromium`)
import { execFileSync } from 'node:child_process';
import { mkdirSync, readdirSync, writeFileSync } from 'node:fs';
import { homedir, tmpdir } from 'node:os';
import { join } from 'node:path';

const out = new URL('../BumAReel/Assets.xcassets/', import.meta.url).pathname;
const cache = join(homedir(), 'Library/Caches/ms-playwright');
const shell = readdirSync(cache).filter((d) => d.startsWith('chromium_headless_shell-')).sort().at(-1);
const CHROME = join(cache, shell, 'chrome-headless-shell-mac-arm64/chrome-headless-shell');

const PAPER = '#F4F1EA';
const INK = '#111113';
const TAN = '#D9A46C';
const EMBER = '#FF5A1F';
const seq = (n) => [...Array(n).keys()];
const holes = (n, x0, dx, y1, y2, w, h, fill) =>
  seq(n).map((i) => `<rect x="${x0 + i * dx}" y="${y1}" width="${w}" height="${h}" rx="3" fill="${fill}"/><rect x="${x0 + i * dx}" y="${y2}" width="${w}" height="${h}" rx="3" fill="${fill}"/>`).join('');

const appIcon = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">
<defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2A2A2E"/><stop offset="1" stop-color="#0C0C0E"/></linearGradient><clipPath id="c"><rect x="100" y="100" width="824" height="824" rx="185"/></clipPath></defs>
<rect x="100" y="100" width="824" height="824" rx="185" fill="url(#g)"/>
<g clip-path="url(#c)"><g transform="rotate(-24 512 512)">
<rect x="190" y="457" width="644" height="110" rx="16" fill="${PAPER}"/>
<rect x="190" y="457" width="140" height="110" rx="16" fill="${TAN}"/><rect x="314" y="457" width="16" height="110" fill="${TAN}"/>
${holes(12, 348, 36, 468, 542, 18, 14, INK)}
${seq(4).map((i) => `<rect x="${438 + i * 90}" y="490" width="6" height="44" fill="${INK}"/>`).join('')}
<path d="M780 457H818Q834 457 834 473V551Q834 567 818 567H780Z" fill="${EMBER}"/><rect x="800" y="478" width="22" height="68" rx="8" fill="#FFB26B"/>
</g>
<path d="M796 352C836 302 760 270 804 214C836 174 792 150 812 112" fill="none" stroke="${PAPER}" stroke-opacity=".55" stroke-width="20" stroke-linecap="round"/></g>
<rect x="102" y="102" width="820" height="820" rx="183" fill="none" stroke="#FFFFFF" stroke-opacity=".28" stroke-width="4"/>
</svg>`;

const STEP = (x, y) => `<path d="M${x} ${y}h2v-4h-2ZM${x - 2} ${y - 4}h2v-4h-2ZM${x} ${y - 8}h2v-4h-2ZM${x - 2} ${y - 12}h2v-2h-2Z"/>`;
const strip = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 36 36" color="#000"><g fill="#000">
<rect x="2" y="16" width="8" height="12" rx="1"/>
<path fill-rule="evenodd" d="M12 16H26V28H12Z${[14, 18, 22].map((x) => `M${x} 18h2v2h-2ZM${x} 24h2v2h-2Z`).join('')}"/>
<rect x="28" y="16" width="6" height="12" rx="1"/>
${STEP(32, 14)}</g></svg>`;

const jobs = [];
const iconSizes = [16, 32, 128, 256, 512];
const images = [];
for (const s of iconSizes) for (const scale of [1, 2]) {
  const name = `icon_${s}x${s}${scale === 2 ? '@2x' : ''}.png`;
  jobs.push({ name: `AppIcon.appiconset/${name}`, svg: appIcon, px: s * scale });
  images.push({ filename: name, idiom: 'mac', scale: `${scale}x`, size: `${s}x${s}` });
}
const glyphImages = [1, 2].map((scale) => {
  const name = `MenuBarIcon${scale === 2 ? '@2x' : ''}.png`;
  jobs.push({ name: `MenuBarIcon.imageset/${name}`, svg: strip, px: 18 * scale });
  return { filename: name, idiom: 'universal', scale: `${scale}x` };
});

const page = `<!doctype html><pre id="o"></pre><script>
const jobs = ${JSON.stringify(jobs)};
(async () => {
  const res = {};
  for (const j of jobs) {
    const img = new Image();
    await new Promise((ok) => { img.onload = ok; img.src = 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent(j.svg); });
    const c = document.createElement('canvas'); c.width = c.height = j.px;
    const x = c.getContext('2d'); x.imageSmoothingQuality = 'high'; x.drawImage(img, 0, 0, j.px, j.px);
    res[j.name] = c.toDataURL('image/png').split(',')[1];
  }
  document.getElementById('o').textContent = JSON.stringify(res);
})();
</script>`;
const tmp = join(tmpdir(), 'render-icons.html');
writeFileSync(tmp, page);
const dom = execFileSync(CHROME, ['--headless', '--disable-gpu', '--virtual-time-budget=20000', '--dump-dom', `file://${tmp}`], { encoding: 'utf8', maxBuffer: 1 << 28, stdio: ['ignore', 'pipe', 'ignore'] });
const rendered = JSON.parse(dom.match(/<pre id="o">([\s\S]*?)<\/pre>/)[1]);

const info = { version: 1, author: 'xcode' };
const write = (path, data) => { mkdirSync(join(out, path, '..'), { recursive: true }); writeFileSync(join(out, path), data); };
for (const [name, b64] of Object.entries(rendered)) write(name, Buffer.from(b64, 'base64'));
write('Contents.json', JSON.stringify({ info }, null, 2) + '\n');
write('AppIcon.appiconset/Contents.json', JSON.stringify({ images, info }, null, 2) + '\n');
write('MenuBarIcon.imageset/Contents.json', JSON.stringify({ images: glyphImages, info, properties: { 'template-rendering-intent': 'template' } }, null, 2) + '\n');
