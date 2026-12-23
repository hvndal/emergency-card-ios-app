// Shared inputs for the store renderer: translations, glossary terms, numbers, art and fonts.
const fs = require('fs');
const path = require('path');

const ROOT = path.resolve(__dirname, '../..');
const read = (p) => fs.readFileSync(path.join(ROOT, p));
const json = (p) => JSON.parse(read(p));
const dataURL = (p, type) => `data:${type};base64,${read(p).toString('base64')}`;

// App Store locale -> app language (same table as Tools/check_aso.py).
const LOCALES = {
  'en-US': 'en', 'en-GB': 'en', 'en-AU': 'en', 'en-CA': 'en', 'de-DE': 'de', 'fr-FR': 'fr', 'fr-CA': 'fr',
  'es-ES': 'es', 'es-MX': 'es', it: 'it', 'pt-BR': 'pt-BR', 'pt-PT': 'pt-PT', 'nl-NL': 'nl', pl: 'pl', tr: 'tr',
  ja: 'ja', ko: 'ko', 'zh-Hans': 'zh-Hans', 'zh-Hant': 'zh-Hant', da: 'da', no: 'nb', sv: 'sv', fi: 'fi',
  'ar-SA': 'ar', he: 'he', hi: 'hi',
};
const RTL = new Set(['ar', 'he']);

const glossary = json('Packages/EmergencyCore/Sources/EmergencyCore/Resources/medical_glossary.json');
const numbers = json('Packages/EmergencyCore/Sources/EmergencyCore/Resources/emergency_numbers.json');

function translator(lang) {
  const file = `Tools/i18n/${lang}.json`;
  const strings = lang !== 'en' && fs.existsSync(path.join(ROOT, file)) ? json(file).strings : {};
  return (key, ...args) => {
    let text = strings[key] || key;
    let next = 0;
    return text.replace(/%(\d+)\$(@|lld)|%(@|lld)/g, (_, position) =>
      String(args[position ? Number(position) - 1 : next++] ?? ''));
  };
}

function term(section, id, lang) {
  const table = glossary[section][id] || {};
  const key = lang === 'nb' ? 'no' : lang;
  return table[key] || table.en || id;
}

function fonts() {
  const face = (family, weight, file) => `@font-face{font-family:'${family}';font-weight:${weight};` +
    `src:url(${dataURL('Resources/Fonts/' + file, 'font/ttf')}) format('truetype')}`;
  return [face('Fraunces', 600, 'Fraunces-SemiBold.ttf'), face('Fraunces', 700, 'Fraunces-Bold.ttf'),
    face('Hanken', 400, 'HankenGrotesk-Regular.ttf'), face('Hanken', 500, 'HankenGrotesk-Medium.ttf'),
    face('Hanken', 600, 'HankenGrotesk-SemiBold.ttf'), face('Hanken', 700, 'HankenGrotesk-Bold.ttf')].join('');
}

// Latin fonts first, then the script's own face (so Chinese isn't drawn with Japanese glyph shapes).
function stacks(lang) {
  const script = { ja: ['CJK JP'], ko: ['CJK KR'], 'zh-Hans': ['CJK SC'], 'zh-Hant': ['CJK TC'] }[lang];
  const other = { ar: ['Noto Naskh Arabic', 'Noto Sans Arabic'], he: ['Noto Serif Hebrew', 'Noto Sans Hebrew'],
    hi: ['Noto Serif Devanagari', 'Noto Sans Devanagari'] }[lang];
  const serif = script ? [`Noto Serif ${script[0]}`] : other ? [other[0]] : [];
  const sans = script ? [`Noto Sans ${script[0]}`] : other ? [other[1]] : [];
  const list = (names, fallback) => names.map((n) => `'${n}'`).concat(fallback).join(',');
  return { display: list(['Fraunces', ...serif], 'serif'), ui: list(['Hanken', ...sans], 'system-ui,sans-serif') };
}

const art = (name) => {
  const files = {
    card: 'Resources/Assets.xcassets/ArtCard.imageset/art.png',
    cardDark: 'Resources/Assets.xcassets/ArtCard.imageset/art-dark.png',
    phone: 'Resources/Assets.xcassets/ArtPhone.imageset/art.png',
    shield: 'Resources/Assets.xcassets/ArtShield.imageset/art.png',
    adult: 'Resources/Assets.xcassets/FaceAdult.imageset/face.png',
    kid: 'Resources/Assets.xcassets/FaceKid.imageset/face.png',
    icon: 'Resources/Assets.xcassets/AppIcon.appiconset/icon-1024.png',
  };
  return dataURL(files[name], 'image/png');
};

module.exports = { ROOT, LOCALES, RTL, numbers, translator, term, fonts, stacks, art };
