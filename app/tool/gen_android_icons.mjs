// Renders the Android launcher icons from assets/icons/mark.svg.
//
//   npm i playwright-core      (once, in any folder)
//   NODE_PATH=<that folder>/node_modules node tool/gen_android_icons.mjs
//
// Uses Microsoft Edge or Chrome if found, otherwise Playwright's bundled
// Chromium. Override with CHROME_PATH=/path/to/chrome.
//
// Output:
//   android/app/src/main/res/mipmap-<density>/ic_launcher.png            48dp
//   android/app/src/main/res/mipmap-<density>/ic_launcher_foreground.png 108dp
//   android/app/src/main/res/mipmap-<density>/ic_launcher_monochrome.png 108dp

import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import fs from 'node:fs';
import path from 'node:path';

const require = createRequire(import.meta.url);
const { chromium } = require('playwright-core');

const HERE = path.dirname(fileURLToPath(import.meta.url));
const APP = path.resolve(HERE, '..');
const MARK = fs.readFileSync(path.join(APP, 'assets', 'icons', 'mark.svg'), 'utf8');
const RES = path.join(APP, 'android', 'app', 'src', 'main', 'res');

const INK = '#1D1D1B';
const PAPER = '#F6F7F4';
const ACCENT = '#FEE951';

// The artwork inside mark.svg sits at x 7.2–24.8, y 1.2–25.9 on a 32-unit
// grid. Centre that box rather than the grid so the mark sits truly centred.
const BBOX_CX = 16;
const BBOX_CY = 13.55;

const CHROME_CANDIDATES = [
  process.env.CHROME_PATH,
  'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',
  'C:/Program Files/Microsoft/Edge/Application/msedge.exe',
  'C:/Program Files/Google/Chrome/Application/chrome.exe',
].filter(Boolean);
const executablePath = CHROME_CANDIDATES.find((p) => fs.existsSync(p));

const DENSITIES = [
  ['mdpi', 1],
  ['hdpi', 1.5],
  ['xhdpi', 2],
  ['xxhdpi', 3],
  ['xxxhdpi', 4],
];

/** Recolours the three paths of mark.svg. Missing options keep the originals. */
function recolor(svg, { head = ACCENT, leaf = INK, face = INK } = {}) {
  return svg
    .replace(/fill="#FEE951"/g, `fill="${head}"`)
    .replace(/fill="#1D1D1B"/g, `fill="${leaf}"`)
    .replace(/stroke="#1D1D1B"/g, `stroke="${face}"`);
}

/** Single-colour silhouette for Android 13+ themed icons (the face is a cut). */
function monochrome(svg) {
  return recolor(
    svg.replace(/\s*<path[^>]*stroke="#1D1D1B"[^>]*\/>/, ''),
    { head: '#FFFFFF', leaf: '#FFFFFF', face: '#FFFFFF' },
  );
}

/** The mark in its brand colours. */
const BRAND = recolor(MARK);
/** On the ink launcher tile: paper leaves + ink face stay readable. */
const ON_INK = recolor(MARK, { leaf: PAPER, face: INK });
const SILHOUETTE = monochrome(MARK);

function layerHtml(svg, { scale, cx, cy }, k) {
  const box = 32 * scale * k;
  const left = (cx - BBOX_CX * scale) * k;
  const top = (cy - BBOX_CY * scale) * k;
  const sized = svg.replace('<svg ', '<svg width="100%" height="100%" ');
  return `<div style="position:absolute;left:${left}px;top:${top}px;width:${box}px;height:${box}px">${sized}</div>`;
}

function html({ sizePx, canvasDp, background = 'transparent', radiusDp = 0, layers }) {
  const k = sizePx / canvasDp;
  const radius = radiusDp * k;
  return `<!doctype html><html><head><meta charset="utf-8"><style>
    html,body{margin:0;padding:0;background:transparent}
    .tile{position:relative;width:${sizePx}px;height:${sizePx}px;overflow:hidden;
      background:${background};border-radius:${radius}px}
    svg{display:block}
  </style></head><body><div class="tile">${layers
    .map((l) => layerHtml(l.svg, l, k))
    .join('')}</div></body></html>`;
}

async function main() {
  const browser = await chromium.launch({ executablePath, headless: true });
  const context = await browser.newContext({
    deviceScaleFactor: 1,
    viewport: { width: 432, height: 432 },
  });
  const page = await context.newPage();

  async function shot(sizePx, markup, outPath) {
    await page.setViewportSize({ width: sizePx, height: sizePx });
    await page.setContent(markup, { waitUntil: 'load' });
    fs.mkdirSync(path.dirname(outPath), { recursive: true });
    await page.screenshot({
      path: outPath,
      omitBackground: true,
      clip: { x: 0, y: 0, width: sizePx, height: sizePx },
    });
  }

  // Adaptive icon layers use a 108dp canvas. The artwork is sized so its
  // bounding circle is ~29.6dp, comfortably inside the 33dp safe radius.
  const ADAPTIVE = { scale: 1.95, cx: 54, cy: 54 };
  // Legacy icons use a 48dp tile: ink rounded square with the mark at ~70%.
  const LEGACY = { scale: 1.36, cx: 24, cy: 24 };

  for (const [density, d] of DENSITIES) {
    const dir = path.join(RES, `mipmap-${density}`);

    // Legacy launcher icon.
    await shot(
      Math.round(48 * d),
      html({
        sizePx: Math.round(48 * d),
        canvasDp: 48,
        background: INK,
        radiusDp: 11,
        layers: [{ svg: ON_INK, ...LEGACY }],
      }),
      path.join(dir, 'ic_launcher.png'),
    );

    // Adaptive foreground (transparent; background comes from colors.xml).
    await shot(
      Math.round(108 * d),
      html({
        sizePx: Math.round(108 * d),
        canvasDp: 108,
        layers: [{ svg: ON_INK, ...ADAPTIVE }],
      }),
      path.join(dir, 'ic_launcher_foreground.png'),
    );

    // Themed icon silhouette.
    await shot(
      Math.round(108 * d),
      html({
        sizePx: Math.round(108 * d),
        canvasDp: 108,
        layers: [{ svg: SILHOUETTE, ...ADAPTIVE }],
      }),
      path.join(dir, 'ic_launcher_monochrome.png'),
    );
  }

  // A 512px store-style preview for docs and visual checks.
  const previewDir = path.join(APP, 'tool', 'preview');
  await shot(
    512,
    html({
      sizePx: 512,
      canvasDp: 48,
      background: INK,
      radiusDp: 11,
      layers: [{ svg: ON_INK, ...LEGACY }],
    }),
    path.join(previewDir, 'icon_legacy_512.png'),
  );
  await shot(
    512,
    html({
      sizePx: 512,
      canvasDp: 108,
      background: INK,
      radiusDp: 54, // circle mask preview
      layers: [{ svg: ON_INK, ...ADAPTIVE }],
    }),
    path.join(previewDir, 'icon_adaptive_circle_512.png'),
  );
  await shot(
    512,
    html({
      sizePx: 512,
      canvasDp: 108,
      background: PAPER,
      radiusDp: 54,
      layers: [{ svg: BRAND, scale: 2.6, cx: 54, cy: 54 }],
    }),
    path.join(previewDir, 'splash_preview_512.png'),
  );

  await browser.close();
  console.log('Rendered launcher icons into', path.relative(APP, RES));
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
