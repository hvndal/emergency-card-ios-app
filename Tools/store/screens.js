// Stand-in app screens for drafting the store images before real captures exist. They mirror the SwiftUI
// views with the app's own strings, fonts and art. Never upload these: run the "Store screenshots"
// workflow for real captures.
const { RTL, numbers, translator, term, fonts, stacks, art } = require('./data');

const PHONE = { width: 440, height: 956, scale: 3 };     // 1320 x 2868
const WATCH = { width: 208, height: 248, scale: 2 };     // 416 x 496
const DEMO = { allergies: ['penicillin', 'peanuts'], conditions: ['type1_diabetes'], blood: 'O+', contact: 'Sam',
  phone: '+44 7700 900123', region: 'JP', medicine: 'Lantus', inn: 'Insulin glargine' };

const THEMES = {
  white: { bg: '#FFFFFF', surface: '#F4F4F6', ink: '#111113', ink2: '#57575C', accent: '#C4472A', alert: '#B3261E', line: '#E2E2E7' },
  black: { bg: '#000000', surface: '#121214', ink: '#F5F5F7', ink2: '#AEAEB2', accent: '#E9A23B', alert: '#FF5A4F', line: '#2C2C2E' },
};

function page(lang, size, body, { dark = false, css = '' } = {}) {
  const f = stacks(lang);
  const dir = RTL.has(lang) ? 'rtl' : 'ltr';
  return `<!doctype html><html lang="${lang}" dir="${dir}"><meta charset="utf-8"><style>${fonts()}
*{box-sizing:border-box;margin:0;padding:0}
html,body{width:${size.width}px;height:${size.height}px;overflow:hidden}
body{font-family:${f.ui};background:${dark ? '#000' : '#fff'};color:${dark ? '#F5F5F7' : '#111113'};position:relative;-webkit-font-smoothing:antialiased}
.d{font-family:${f.display}}
.status{position:absolute;top:18px;left:0;right:0;height:22px;display:flex;justify-content:space-between;align-items:center;padding:0 34px;font-size:17px;font-weight:700;direction:ltr}
.status .icons{display:flex;gap:6px;align-items:center}
.nav{position:absolute;top:58px;left:0;right:0;height:48px;display:flex;align-items:center;justify-content:center;font-size:17px;font-weight:700}
.nav .l{position:absolute;inset-inline-start:16px}.nav .r{position:absolute;inset-inline-end:16px}
.pill{height:38px;min-width:38px;padding:0 13px;border-radius:19px;background:${dark ? '#1C1C1E' : '#F2F2F4'};display:flex;align-items:center;justify-content:center;gap:6px;font-size:15px;font-weight:600}
.tint{color:#D9694F}
.group{margin:0 16px;background:${dark ? '#1C1C1E' : '#fff'};border-radius:22px;overflow:hidden}
.row{min-height:50px;padding:12px 18px;display:flex;align-items:center;justify-content:space-between;gap:12px;font-size:17px;border-bottom:0.5px solid ${dark ? '#38383A' : '#E5E5EA'}}
.row:last-child{border-bottom:0}
.head{font-size:13px;font-weight:600;color:#86868B;margin:18px 34px 7px}
.foot{font-size:12.5px;color:#86868B;margin:7px 34px 0;line-height:1.35}
.sw{width:51px;height:31px;border-radius:16px;background:#E9E9EB;position:relative;flex:none}
.sw.on{background:#D9694F}.sw:after{content:'';position:absolute;top:2px;width:27px;height:27px;border-radius:50%;background:#fff;box-shadow:0 2px 4px #0003;inset-inline-start:2px}
.sw.on:after{inset-inline-start:22px}
.muted{color:#86868B}
${css}</style><body>${body}</body></html>`;
}

// Line icons standing in for SF Symbols.
const icon = (d, size = 17) => `<svg width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" style="vertical-align:-3px">${d}</svg>`;
const ICONS = {
  people: '<circle cx="9" cy="8" r="3.5"/><path d="M3 20c.5-4 3-6 6-6s5.5 2 6 6"/><circle cx="17" cy="9" r="2.5"/><path d="M16 14c2.5 0 4.5 2 5 5"/>',
  gear: '<circle cx="12" cy="12" r="3"/><path d="M12 2.5v3M12 18.5v3M2.5 12h3M18.5 12h3M5.3 5.3l2.1 2.1M16.6 16.6l2.1 2.1M18.7 5.3l-2.1 2.1M7.4 16.6l-2.1 2.1"/>',
  phone: '<rect x="7" y="2.5" width="10" height="19" rx="2.5"/><path d="M10.5 5h3"/>',
  speaker: '<path d="M4 9v6h4l5 4V5L8 9z"/><path d="M16.5 8.5a5 5 0 0 1 0 7M19 6a8.5 8.5 0 0 1 0 12"/>',
  call: '<path d="M5 3h4l2 5-2.5 1.5a11 11 0 0 0 6 6L16 13l5 2v4a2 2 0 0 1-2 2A16 16 0 0 1 3 5a2 2 0 0 1 2-2z"/>',
};

const statusBar = (color) => `<div class="status" style="color:${color}"><span>9:41</span><span class="icons">
<svg width="18" height="12" viewBox="0 0 18 12" fill="currentColor"><rect x="0" y="8" width="3" height="4" rx="1"/><rect x="5" y="5" width="3" height="7" rx="1"/><rect x="10" y="2.5" width="3" height="9.5" rx="1"/><rect x="15" y="0" width="3" height="12" rx="1"/></svg>
<svg width="16" height="12" viewBox="0 0 16 12" fill="currentColor"><path d="M8 11.6 5.6 9.2a3.4 3.4 0 0 1 4.8 0zM3.5 7.1 2 5.6a8.5 8.5 0 0 1 12 0l-1.5 1.5a6.4 6.4 0 0 0-9 0z"/></svg>
<svg width="27" height="13" viewBox="0 0 27 13" fill="none"><rect x="0.5" y="0.5" width="23" height="12" rx="3.5" stroke="currentColor" opacity="0.4"/><rect x="2" y="2" width="20" height="9" rx="2" fill="currentColor"/><path d="M25 4.5v4a2 2 0 0 0 0-4" fill="currentColor" opacity="0.5"/></svg></span></div>`;

/** The wallpaper the app draws (LockScreenCanvasView), in logical points inside `box`. */
function card(lang, theme, box, { face = 'adult' } = {}) {
  const c = THEMES[theme];
  const ui = (id) => term('ui', id, lang);
  const jp = numbers.countries.find((n) => n.code === DEMO.region);
  const chips = [[jp.ambulance, [ui('ambulance'), ui('fire')]], [jp.police, [ui('police')]]];
  const label = (text, alert) => `<div style="display:flex;align-items:center;gap:8px;font-size:14px;font-weight:700;color:${alert ? c.alert : c.ink2}">${alert ? `<span style="width:10px;height:10px;border-radius:50%;background:${c.alert}"></span>` : ''}${text}</div>`;
  return `<div style="position:absolute;left:${box.x}px;top:${box.y}px;width:${box.w}px;height:${box.h}px;overflow:hidden;display:flex;flex-direction:column;gap:16px;color:${c.ink}">
<div style="display:flex;gap:10px;flex-wrap:wrap">${chips.map(([n, l]) => `<div style="display:flex;align-items:center;gap:10px;padding:9px 14px;border-radius:14px;background:${c.surface};border:1px solid ${c.line}"><span class="d" style="font-size:30px;font-weight:600;color:${c.accent};direction:ltr">${n}</span><span style="font-size:13px;font-weight:700">${l.join(' · ')}</span></div>`).join('')}</div>
<div>${label(ui('severe_allergies'), true)}${DEMO.allergies.map((a) => `<div style="font-size:40px;font-weight:700;line-height:1.18">${term('allergies', a, lang)}</div>`).join('')}</div>
<div style="display:flex;align-items:center;gap:16px"><div style="flex:1">${label(ui('blood_type'))}<div class="d" style="font-size:60px;font-weight:600;color:${c.accent};line-height:1.1;direction:ltr;text-align:${RTL.has(lang) ? 'right' : 'left'}">${DEMO.blood}</div></div><img src="${art(face)}" style="width:76px;height:76px"></div>
<div>${label(ui('conditions'))}${DEMO.conditions.map((x) => `<div style="font-size:24px;font-weight:700">${term('conditions', x, lang)}</div>`).join('')}</div>
<div>${label(ui('medications'))}<div style="font-size:15px;font-weight:600">${DEMO.inn} (${DEMO.medicine})</div></div>
<div>${label(ui('emergency_contact'))}<div style="font-size:21px;font-weight:600"><bdi>${DEMO.contact}  ·  ${DEMO.phone}</bdi></div></div>
<div>${label(ui('organ_donor'))}</div></div>`;
}

function lockscreen(lang) {
  const w = PHONE.width, h = PHONE.height;
  const button = (side) => `<div style="position:absolute;bottom:46px;${side}:46px;width:50px;height:50px;border-radius:50%;background:#ffffff1f"></div>`;
  return page(lang, PHONE, `${statusBar('#fff')}
<div style="position:absolute;top:60px;left:0;right:0;text-align:center;font-size:96px;font-weight:300;color:#ffffff6e;direction:ltr;line-height:1.1">9:41</div>
${card(lang, 'black', { x: 24, y: 212, w: w - 48, h: h - 212 - 126 })}${button('left')}${button('right')}`,
  { dark: true });
}

function home(lang, dark) {
  const t = translator(lang);
  const theme = dark ? 'black' : 'white';
  const c = THEMES[theme];
  const scale = 0.7, W = 402, H = 874;
  const inner = card(lang, theme, { x: 24, y: 212, w: W - 48, h: H - 212 - 126 });
  return page(lang, PHONE, `${statusBar(dark ? '#fff' : '#000')}
<div class="nav"><span class="l pill">${icon(ICONS.people)} Alex</span>${t('Emergency Card')}<span class="r pill">${icon(ICONS.gear, 19)}</span></div>
<div style="position:absolute;top:122px;left:${(w => (w - W * scale) / 2)(PHONE.width)}px;width:${W * scale}px;height:${H * scale}px;border-radius:${44 * scale}px;overflow:hidden;border:0.5px solid ${c.line};box-shadow:0 8px 28px #00000024">
<div style="position:relative;width:${W}px;height:${H}px;background:${c.bg};transform:scale(${scale});transform-origin:0 0">${inner}</div></div>
<div style="position:absolute;bottom:118px;left:0;right:0;display:flex;justify-content:center;gap:26px;font-size:15px;font-weight:600" class="tint"><span>${icon(ICONS.phone)} ${t('Try it on a lock screen')}</span><span>${icon(ICONS.speaker)} ${t('Read aloud')}</span></div>
<div style="position:absolute;bottom:44px;left:0;right:0;display:flex;justify-content:center;gap:16px">
<span style="background:#6F9462;color:#fff;font-size:17px;font-weight:700;padding:15px 40px;border-radius:30px">${t('Edit')}</span>
<span style="background:#D9694F;color:#fff;font-size:17px;font-weight:700;padding:15px 40px;border-radius:30px">${t('Save it')}</span></div>`, { dark });
}

function editor(lang) {
  const t = translator(lang);
  const chev = `<span class="muted">${RTL.has(lang) ? '‹' : '›'}</span>`;
  const list = (ids, section) => ids.map((i) => `<div class="row">${term(section, i, lang)}</div>`).join('');
  return page(lang, PHONE, `<div style="position:absolute;inset:0;background:#F2F2F7"></div><div style="position:relative">${statusBar('#000')}
<div class="nav">${t('Your card')}<span class="r pill tint">${t('Done')}</span></div></div>
<div style="position:absolute;top:110px;left:0;right:0">
<div class="head">${t('This card is for')}</div><div class="group"><div class="row">Alex</div></div>
<div class="head">${t('Severe allergies')}</div><div class="group">${list(DEMO.allergies, 'allergies')}
<div class="row tint">${t('Choose from the list')}<span class="muted">⌃⌄</span></div><div class="row muted">${t('Or type another')}</div></div>
<div class="head">${t('Blood type')}</div><div class="group"><div class="row">${t('Blood type')}<span class="muted" style="direction:ltr">${DEMO.blood} ⌃⌄</span></div><div class="row tint">♥︎ ${t('Fill in from Apple Health')}</div></div>
<div class="head">${t('Emergency contact')}</div><div class="group"><div class="row">${DEMO.contact}</div><div class="row"><bdi>${DEMO.phone}</bdi></div></div>
<div class="head">${t("Where you're going")}</div><div class="group"><div class="row">${t('Country')}<span>${countryName(lang)} ${chev}</span></div></div>
<div class="head">${t('Medical conditions')}</div><div class="group">${list(DEMO.conditions, 'conditions')}<div class="row tint">${t('Choose from the list')}<span class="muted">⌃⌄</span></div></div>
<div class="head">${t('Medicines')}</div><div class="group"><div class="row"><div>${DEMO.medicine}<div class="muted" style="font-size:12px">${DEMO.inn}</div></div></div></div></div>`);
}

function countryName(lang) {
  return new Intl.DisplayNames([lang === 'nb' ? 'no' : lang], { type: 'region' }).of(DEMO.region);
}

function exportScreen(lang) {
  const t = translator(lang);
  const rows = [['phone', 'Lock screen picture', 'Sized for this iPhone', 'Save to Photos'],
    ['card', 'QR card', 'Any camera reads it, no app needed', 'Save to Photos'],
    ['shield', 'Wallet-size card to print', 'Fold, cut and keep in your wallet', 'Make PDF'],
    ['card', 'NFC tag or bracelet', 'Anyone who taps the tag can read it', 'Write tag']];
  return page(lang, PHONE, `${statusBar('#000')}<div class="nav"><span class="l pill tint">${RTL.has(lang) ? '›' : '‹'}</span>${t('Save it')}</div>
<div style="position:absolute;top:118px;left:24px;right:24px;display:flex;flex-direction:column;gap:14px">
${rows.map(([image, title, detail, action]) => `<div style="display:flex;gap:16px;align-items:center;padding:16px;border-radius:22px;background:#F2F2F7">
<img src="${art(image)}" style="width:64px;height:64px"><div style="display:flex;flex-direction:column;gap:4px;align-items:flex-start">
<div style="font-size:17px;font-weight:700">${t(title)}</div><div class="muted" style="font-size:13px">${t(detail)}</div>
<span style="margin-top:4px;background:#D9694F22;color:#C4472A;font-weight:600;font-size:15px;padding:7px 14px;border-radius:18px">${t(action)}</span></div></div>`).join('')}
<div class="muted" style="font-size:14px;text-align:center;line-height:1.4;padding:8px 6px">${t('To set it as your wallpaper: open Photos, choose the picture, tap Share, then Use as Wallpaper.')}</div>
<div class="tint" style="font-size:15px;font-weight:600;text-align:center">${t('Show it with a travel Focus')}</div></div>`);
}

function watch(lang) {
  const t = translator(lang);
  const block = (title, body) => `<div style="margin-bottom:10px"><div style="font-size:11px;font-weight:700;color:#EB785C;text-transform:uppercase">${title}</div>${body}</div>`;
  return page(lang, WATCH, `<div style="position:absolute;top:10px;inset-inline-end:18px;font-size:15px;color:#fff;direction:ltr">9:41</div>
<div style="position:absolute;top:34px;left:12px;right:12px;color:#fff">
<div style="font-size:16px;font-weight:700;color:#EB785C;margin-bottom:8px">Alex</div>
${block(t('Allergies'), '<div style="font-size:16px;font-weight:600">Penicillin, Peanuts</div>')}
${block(t('Blood type'), `<div class="d" style="font-size:34px;font-weight:700;direction:ltr">${DEMO.blood}</div>`)}
${block(t('Conditions'), '<div style="font-size:15px">Type 1 diabetes</div>')}
<div style="background:#1F5130;color:#5BE07A;border-radius:22px;padding:10px;text-align:center;font-size:15px;font-weight:600">${icon(ICONS.call, 15)} ${DEMO.contact}</div></div>`, { dark: true });
}

const screens = {
  lockscreen: { size: PHONE, html: lockscreen },
  home: { size: PHONE, html: (lang) => home(lang, false) },
  'home-dark': { size: PHONE, html: (lang) => home(lang, true) },
  editor: { size: PHONE, html: editor },
  export: { size: PHONE, html: exportScreen },
  watch: { size: WATCH, html: watch },
};

module.exports = { screens };
