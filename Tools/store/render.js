// Lays out the App Store screenshots: six panels drawn as one continuous panorama (a carousel), so the
// pencil pulse line and stickers flow from one screenshot into the next. Also writes a contact sheet and
// a preview of the search result. Usage: node Tools/store/render.js [locale ...]   (default: all locales)
//
// Real captures (Design/store/captures/<locale or language>/<name>.png) are used when present and go to
// Design/store/screenshots/. Otherwise stand-in screens are drawn and the set goes to screenshots-draft/.
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');
const { ROOT, LOCALES, RTL, stacks, fonts, art } = require('./data');
const { screens } = require('./screens');

const W = 1320, H = 2868, N = 6;
const SCREEN_W = 940, SCREEN_H = Math.round(SCREEN_W * H / W), BEZEL = 18, DEVICE_TOP = 708;
const STORE = path.join(ROOT, 'Design/store');
const PANEL_SCREENS = ['lockscreen', 'editor', 'home', 'export', 'watch', 'home-dark'];

const png = (file) => `data:image/png;base64,${fs.readFileSync(file).toString('base64')}`;

async function capture(browser, lang, locale, name) {
  for (const dir of [locale, lang]) {
    const real = path.join(STORE, 'captures', dir, `${name}.png`);
    if (fs.existsSync(real)) return { src: png(real), real: true };
  }
  const cached = path.join(STORE, '.mock', lang, `${name}.png`);
  if (!fs.existsSync(cached)) {
    const { size, html } = screens[name];
    const page = await browser.newPage({ viewport: { width: size.width, height: size.height }, deviceScaleFactor: size.scale });
    await page.setContent(html(lang), { waitUntil: 'load' });
    await page.evaluate(() => document.fonts.ready);
    fs.mkdirSync(path.dirname(cached), { recursive: true });
    await page.screenshot({ path: cached });
    await page.close();
  }
  return { src: png(cached), real: false };
}

function device(x, image, { dark = false } = {}) {
  return `<div style="position:absolute;left:${x}px;top:${DEVICE_TOP}px;width:${SCREEN_W + 2 * BEZEL}px;height:${SCREEN_H + 2 * BEZEL}px;
border-radius:150px;background:#0B0B0C;box-shadow:0 30px 80px ${dark ? '#00000090' : '#0000002e'},inset 0 0 0 ${dark ? '5px #6b6b72' : '3px #3a3a3e'};z-index:3">
<img src="${image}" style="position:absolute;left:${BEZEL}px;top:${BEZEL}px;width:${SCREEN_W}px;height:${SCREEN_H}px;border-radius:132px;object-fit:cover">
<div style="position:absolute;left:50%;transform:translateX(-50%);top:${BEZEL + 26}px;width:270px;height:80px;border-radius:40px;background:#000"></div></div>`;
}

function watchFrame(x, y, image) {
  return `<div style="position:absolute;left:${x}px;top:${y}px;width:470px;height:552px;border-radius:130px;background:#161617;box-shadow:0 30px 70px #00000040,inset 0 0 0 4px #4a4a4e;z-index:4">
<img src="${image}" style="position:absolute;left:27px;top:28px;width:416px;height:496px;border-radius:104px">
<div style="position:absolute;right:-18px;top:150px;width:22px;height:110px;border-radius:11px;background:#2b2b2e"></div></div>`;
}

/** One coloured-pencil pulse line across the whole panorama, in the browser. */
function pulse(rtl) {
  return `<canvas id="pulse" width="${W * N}" height="${H}" style="position:absolute;left:0;top:0;z-index:2"></canvas>
<script>(() => {
  let seed = 11; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
  const g = document.getElementById('pulse').getContext('2d');
  const W = ${W}, N = ${N}, y = 648, pts = [[-20, y]];
  for (let k = 0; k < N; k++) {
    const x = k * W;
    pts.push([x + W * 0.30, y], [x + W * 0.34, y - 14], [x + W * 0.38, y]);
    if (k < N - 1) { const b = x + W; pts.push([b - 120, y], [b - 74, y + 24], [b - 34, y - 112], [b + 10, y + 70], [b + 48, y - 22], [b + 86, y]); }
  }
  pts.push([N * W + 20, y]);
  const dark = ${rtl ? 'x => x < W' : 'x => x >= (N - 1) * W'};
  for (let pass = 0; pass < 5; pass++) {
    for (let i = 1; i < pts.length; i++) {
      const [ax, ay] = pts[i - 1], [bx, by] = pts[i];
      g.strokeStyle = dark((ax + bx) / 2) ? '#E9A23B' : '#D9694F';
      g.lineCap = 'round'; g.lineWidth = pass ? 4 + rnd() * 3 : 9; g.globalAlpha = pass ? 0.45 : 0.85;
      const j = () => (rnd() - 0.5) * (pass ? 7 : 3);
      g.beginPath(); g.moveTo(ax + j(), ay + j()); g.quadraticCurveTo((ax + bx) / 2 + j() * 2, (ay + by) / 2 + j() * 2, bx + j(), by + j()); g.stroke();
    }
  }
  g.globalCompositeOperation = 'destination-out';
  for (let i = 0; i < 26000; i++) { g.globalAlpha = 0.25 + rnd() * 0.5; g.fillRect(rnd() * W * N, y - 140 + rnd() * 240, 3, 3); }
})();</script>`;
}

function panorama(lang, copy, images) {
  const rtl = RTL.has(lang);
  const f = stacks(lang);
  const slot = (i) => (rtl ? N - 1 - i : i) * W;                 // story panel i -> x position
  const parts = [];
  for (let i = 0; i < N; i++) {
    const x = slot(i), dark = i === N - 1, panel = copy.panels[i];
    parts.push(`<div style="position:absolute;left:${x}px;top:0;width:${W}px;height:${H}px;background:${dark ? '#000' : '#fff'}"></div>`);
    parts.push(`<div dir="${rtl ? 'rtl' : 'ltr'}" style="position:absolute;left:${x + 70}px;top:150px;width:${W - 140}px;height:440px;display:flex;flex-direction:column;align-items:center;justify-content:center;text-align:center;z-index:5">
<h1 class="fit" style="font-family:${f.display};font-weight:700;font-size:118px;line-height:1.08;word-break:${/\u200B/.test(panel.headline) ? 'keep-all' : 'normal'};color:${dark ? '#F5F5F7' : '#111113'};max-width:1160px;text-wrap:balance">${panel.headline}</h1>
<p style="font-family:${f.ui};font-weight:500;font-size:52px;line-height:1.3;margin-top:30px;color:${dark ? '#AEAEB2' : '#57575C'};max-width:1080px;text-wrap:balance">${panel.sub}</p></div>`);
    const devicex = x + (W - SCREEN_W - 2 * BEZEL) / 2;
    if (PANEL_SCREENS[i] === 'watch') {
      parts.push(device(devicex, images.home.src));
      parts.push(watchFrame(rtl ? x + 60 : x + W - 530, 1900, images.watch.src));
    } else {
      parts.push(device(devicex, images[PANEL_SCREENS[i]].src, { dark }));
    }
  }
  // Stickers sit on the panel edges, so half of each shows on two neighbouring screenshots.
  const edge = (i) => rtl ? slot(i) : slot(i) + W;              // edge between story panel i and i+1
  const sticker = (i, name, y, size, tilt) => `<img src="${art(name)}" style="position:absolute;left:${edge(i) - size / 2}px;top:${y}px;width:${size}px;height:${size}px;transform:rotate(${rtl ? -tilt : tilt}deg);z-index:6;filter:drop-shadow(0 14px 22px #00000026)">`;
  parts.push(sticker(0, 'adult', 1560, 300, -8), sticker(1, 'kid', 2260, 280, 9),
    sticker(2, 'shield', 1180, 290, -10), sticker(3, 'phone', 2320, 330, 8), sticker(4, 'card', 1100, 360, -6));
  parts.push(pulse(rtl));
  return `<!doctype html><html lang="${lang}"><meta charset="utf-8"><style>${fonts()}*{margin:0;padding:0;box-sizing:border-box}
body{width:${W * N}px;height:${H}px;position:relative;overflow:hidden;-webkit-font-smoothing:antialiased}</style><body>${parts.join('\n')}
<script>for (const h of document.querySelectorAll('.fit')) { let size = 118; while (h.getBoundingClientRect().height > 262 && size > 60) { size -= 4; h.style.fontSize = size + 'px'; } }</script></body></html>`;
}

const sheet = (files, rtl) => `<!doctype html><body style="margin:0;background:#E9E9EE;display:flex;gap:18px;padding:30px;flex-direction:${rtl ? 'row-reverse' : 'row'};width:max-content">
${files.map((f) => `<img src="${png(f)}" style="width:300px;height:${Math.round(300 * H / W)}px;border-radius:28px;box-shadow:0 8px 24px #0003">`).join('')}</body>`;

function searchResult(locale, lang, copy, files) {
  const listing = (file) => fs.readFileSync(path.join(ROOT, 'aso_metadata', locale, file), 'utf8').trim();
  const has = fs.existsSync(path.join(ROOT, 'aso_metadata', locale, 'name.txt'));
  const name = has ? listing('name.txt') : 'Emergency Card';
  const subtitle = has ? listing('subtitle.txt') : '';
  const f = stacks(lang);
  const dir = RTL.has(lang) ? 'rtl' : 'ltr';
  return `<!doctype html><html lang="${lang}" dir="${dir}"><meta charset="utf-8"><style>${fonts()}*{margin:0;padding:0;box-sizing:border-box}
body{width:440px;height:620px;padding-top:62px;font-family:${f.ui};background:#fff;color:#111113;position:relative;overflow:hidden}</style><body>
<div style="position:absolute;top:18px;left:34px;font-size:17px;font-weight:700;direction:ltr">9:41</div>
<div style="margin:0 16px;height:44px;border-radius:22px;background:#F2F2F4;display:flex;align-items:center;gap:8px;padding:0 16px;font-size:17px">
<span style="color:#86868B">⌕</span>${copy.search_query}</div>
<div style="display:flex;gap:12px;align-items:center;padding:20px 16px 12px">
<img src="${art('icon')}" style="width:64px;height:64px;border-radius:15px;border:0.5px solid #0001">
<div style="flex:1;min-width:0"><div style="font-size:17px;font-weight:700;white-space:nowrap;overflow:hidden;text-overflow:ellipsis">${name}</div>
<div style="font-size:13px;color:#86868B;margin-top:2px">${subtitle}</div></div>
<span style="background:#F2F2F4;color:#007AFF;font-weight:700;font-size:15px;padding:7px 16px;border-radius:18px;direction:ltr">$3.99</span></div>
<div style="display:flex;gap:8px;padding:0 16px">${files.slice(0, 3).map((file) => `<img src="${png(file)}" style="width:${Math.floor((408 - 16) / 3)}px;border-radius:14px;border:0.5px solid #0001">`).join('')}</div>
<div style="margin:26px 16px;border-top:0.5px solid #E5E5EA;padding-top:14px;font-size:12px;color:#86868B;text-align:center">Preview of the search result (illustration, not an App Store screenshot)</div></body></html>`;
}

async function render(browser, locale) {
  const lang = LOCALES[locale];
  if (!lang) throw new Error(`Unknown locale ${locale}`);
  const copyFile = path.join(STORE, 'copy', `${locale}.json`);
  const copy = JSON.parse(fs.readFileSync(fs.existsSync(copyFile) ? copyFile : path.join(STORE, 'copy/en-US.json'), 'utf8'));
  if (!fs.existsSync(copyFile)) console.warn(`${locale}: no copy file, using English`);
  const images = {};
  for (const name of new Set(PANEL_SCREENS.concat('home'))) images[name] = await capture(browser, lang, locale, name);
  const real = Object.values(images).every((i) => i.real);
  const out = path.join(STORE, real ? 'screenshots' : 'screenshots-draft', locale);
  fs.mkdirSync(out, { recursive: true });

  const page = await browser.newPage({ viewport: { width: W * N, height: H } });
  await page.setContent(panorama(lang, copy, images), { waitUntil: 'load' });
  await page.evaluate(() => document.fonts.ready);
  const files = [];
  for (let i = 0; i < N; i++) {
    const x = (RTL.has(lang) ? N - 1 - i : i) * W;
    const file = path.join(out, `${String(i + 1).padStart(2, '0')}_6.9.png`);
    await page.screenshot({ path: file, clip: { x, y: 0, width: W, height: H } });
    files.push(file);
    // The medium iPhone size (1206 x 2622) App Store Connect also asks for.
    const small = await browser.newPage({ viewport: { width: 1206, height: 2622 } });
    await small.setContent(`<body style="margin:0"><img src="${png(file)}" style="width:1206px;height:2622px;display:block">`, { waitUntil: 'load' });
    await small.screenshot({ path: path.join(out, `${String(i + 1).padStart(2, '0')}_6.3.png`) });
    await small.close();
  }
  await page.close();

  fs.mkdirSync(path.join(STORE, 'sheets'), { recursive: true });
  const overview = await browser.newPage({ viewport: { width: 400, height: 400 } });
  await overview.setContent(sheet(files, RTL.has(lang)), { waitUntil: 'load' });
  await overview.screenshot({ path: path.join(STORE, 'sheets', `${locale}.jpg`), fullPage: true, type: 'jpeg', quality: 86 });
  await overview.close();

  fs.mkdirSync(path.join(STORE, 'search'), { recursive: true });
  const search = await browser.newPage({ viewport: { width: 440, height: 620 }, deviceScaleFactor: 2 });
  await search.setContent(searchResult(locale, lang, copy, files), { waitUntil: 'load' });
  await search.screenshot({ path: path.join(STORE, 'search', `${locale}.jpg`), type: 'jpeg', quality: 90 });
  await search.close();
  console.log(`${locale}: ${real ? 'final' : 'draft'} set in ${path.relative(ROOT, out)}`);
}

(async () => {
  const wanted = process.argv.slice(2);
  const browser = await chromium.launch();
  for (const locale of wanted.length ? wanted : Object.keys(LOCALES)) await render(browser, locale);
  await browser.close();
})().catch((error) => { console.error(error); process.exit(1); });
