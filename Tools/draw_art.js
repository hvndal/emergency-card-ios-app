// Draws the colored-pencil app icon and card faces. Run: node Tools/draw_art.js
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path');
const root = path.resolve(__dirname, '..');

function page() {
  const S = 1024;
  let seed = 7;
  const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
  const j = (a) => (rnd() - 0.5) * 2 * a;
  const cv = document.createElement('canvas'); cv.width = cv.height = S;
  const g = cv.getContext('2d');

  // Coloured-pencil fill: soft base, then many grainy diagonal strokes clipped to the shape.
  function fill(p, color, strength = 1) {
    const l = document.createElement('canvas'); l.width = l.height = S;
    const c = l.getContext('2d');
    c.save(); c.setTransform(g.getTransform()); c.clip(p);        // same transform as the target
    c.globalAlpha = 0.66; c.fillStyle = color; c.fillRect(-S, -S, 3 * S, 3 * S);
    c.strokeStyle = color; c.lineCap = 'round';
    for (let d = -3 * S; d < 2 * S; d += 6) {
      c.globalAlpha = 0.25 + rnd() * 0.55; c.lineWidth = 2 + rnd() * 4;
      c.beginPath(); c.moveTo(d + j(6), 2 * S + j(6));
      c.quadraticCurveTo(d + 1.5 * S + j(16), S / 2 + j(16), d + 3 * S + j(6), -S + j(6)); c.stroke();
    }
    c.setTransform(1, 0, 0, 1, 0, 0);
    c.globalCompositeOperation = 'destination-out';           // paper showing through
    for (let i = 0; i < 52000; i++) { c.globalAlpha = 0.2 + rnd() * 0.55; c.fillRect(rnd() * S, rnd() * S, 3, 3); }
    c.restore();
    g.save(); g.setTransform(1, 0, 0, 1, 0, 0); g.globalAlpha = strength; g.drawImage(l, 0, 0); g.restore();
  }
  // Sketchy outline: a few offset, dashed, translucent passes.
  function line(p, color = '#5A4636', w = 9) {
    g.save(); g.strokeStyle = color; g.lineCap = 'round'; g.lineJoin = 'round';
    for (let k = 0; k < 4; k++) {
      g.globalAlpha = k ? 0.34 : 0.78; g.lineWidth = k ? w * 0.5 : w * 0.8;
      g.setLineDash(k ? [30 + rnd() * 60, 2 + rnd() * 5] : []);
      g.save(); g.translate(j(2.6), j(2.6)); g.stroke(p); g.restore();
    }
    g.restore();
  }
  const P = (d) => new Path2D(d);
  const circle = (x, y, r) => { const p = new Path2D(); p.arc(x, y, r, 0, Math.PI * 2); return p; };
  const ellipse = (x, y, a, b) => { const p = new Path2D(); p.ellipse(x, y, a, b, 0, 0, Math.PI * 2); return p; };
  const rrect = (x, y, w, h, r) => { const p = new Path2D(); p.roundRect(x, y, w, h, r); return p; };
  const solid = (p, c) => { g.fillStyle = c; g.fill(p); };
  const shape = (p, base, colour, w) => { solid(p, base); fill(p, colour); line(p, '#5A4636', w); };
  const dot = (x, y, r, c = '#3D2E24') => solid(circle(x, y, r), c);
  const blush = (x, y, rx) => { g.save(); g.globalAlpha = 0.8; fill(ellipse(x, y, rx, rx * 0.55), '#E98C74'); g.restore(); };

  // Heads are drawn around (0,0), about 300 wide.
  function adult() {
    shape(P('M-150 235 C-140 140 -70 112 0 112 C70 112 140 140 150 235 Z'), '#E99A7E', '#D9694F', 9);
    shape(P('M-44 116 Q0 168 44 116 Z'), '#FADDBB', '#F5C9A0', 8);                 // plain crew-neck jumper
    shape(circle(-102, 6, 28), '#F7D2AC', '#F0BC92', 8); shape(circle(102, 6, 28), '#F7D2AC', '#F0BC92', 8);
    shape(P('M-100 -22 C-100 -100 -54 -108 0 -108 C54 -108 100 -100 100 -22 C104 72 56 120 0 120 C-56 120 -104 72 -100 -22 Z'), '#FADDBB', '#F5C9A0', 9);
    // short, side-parted hair
    shape(P('M-104 0 C-122 -98 -64 -138 6 -134 C78 -140 124 -92 104 0 C96 -30 88 -50 74 -62 C30 -48 -20 -56 -44 -86 C-56 -62 -74 -50 -92 -44 C-96 -30 -101 -16 -104 0 Z'), '#7A553B', '#5E3F2A', 9);
    line(P('M-44 -92 Q-40 -114 -26 -128'), '#4A3122', 7);
    blush(-62, 42, 24); blush(62, 42, 24);
    line(P('M-64 -26 Q-42 -36 -22 -28 M22 -28 Q42 -36 64 -26'), '#5E3F2A', 9);
    dot(-42, 6, 12); dot(42, 6, 12); dot(-38, 1, 4, '#fff'); dot(46, 1, 4, '#fff');
    line(P('M2 18 Q-8 40 6 42'), '#C98760', 7);
    line(P('M-32 68 Q0 96 32 68'), '#7A4A38', 9);
  }
  function kid() {
    shape(P('M-140 235 C-132 142 -68 114 0 114 C68 114 132 142 140 235 Z'), '#B9C6A0', '#7F9470', 9);
    shape(circle(-104, 8, 28), '#F7D2AC', '#F0BC92', 8); shape(circle(104, 8, 28), '#F7D2AC', '#F0BC92', 8);
    shape(P('M-100 -20 C-100 -100 -54 -108 0 -108 C54 -108 100 -100 100 -20 C104 74 56 120 0 120 C-56 120 -104 74 -100 -20 Z'), '#FADDBB', '#F5C9A0', 9);
    shape(P('M-108 -4 C-132 -90 -70 -146 -16 -130 C-6 -164 34 -168 44 -146 C92 -146 132 -86 108 -4 C96 -44 80 -62 56 -72 C20 -40 -40 -38 -78 -50 C-92 -38 -102 -24 -108 -4 Z'), '#8A6244', '#6E4A32', 9);
    blush(-62, 44, 25); blush(62, 44, 25);
    dot(-40, 10, 13); dot(40, 10, 13); dot(-36, 5, 4, '#fff'); dot(44, 5, 4, '#fff');
    const m = P('M-30 52 Q0 92 30 52 Z'); solid(m, '#A0503C'); line(m, '#5A4636', 8);
  }
  const cross = (cx, cy, a, b) => P(`M${cx - a} ${cy - b} Q${cx - a} ${cy - b - 14} ${cx - a + 14} ${cy - b - 14} L${cx + a - 14} ${cy - b - 14} Q${cx + a} ${cy - b - 14} ${cx + a} ${cy - b} L${cx + a} ${cy - a} L${cx + b} ${cy - a} Q${cx + b + 14} ${cy - a} ${cx + b + 14} ${cy - a + 14} L${cx + b + 14} ${cy + a - 14} Q${cx + b + 14} ${cy + a} ${cx + b} ${cy + a} L${cx + a} ${cy + a} L${cx + a} ${cy + b} Q${cx + a} ${cy + b + 14} ${cx + a - 14} ${cy + b + 14} L${cx - a + 14} ${cy + b + 14} Q${cx - a} ${cy + b + 14} ${cx - a} ${cy + b} L${cx - a} ${cy + a} L${cx - b} ${cy + a} Q${cx - b - 14} ${cy + a} ${cx - b - 14} ${cy + a - 14} L${cx - b - 14} ${cy - a + 14} Q${cx - b - 14} ${cy - a} ${cx - b} ${cy - a} L${cx - a} ${cy - a} Z`);

  function paper() {
    g.fillStyle = '#FFFFFF'; g.fillRect(0, 0, S, S);
    for (let i = 0; i < 9000; i++) rnd();   // keep the pencil strokes identical to the approved drawing
  }

  // Icon: an ID card (photo, medical cross, info lines) ringing for attention.
  function icon() {
    paper();
    g.save(); g.translate(512, 530); g.rotate(-0.085); g.translate(-512, -530);
    g.save(); g.globalAlpha = 0.45; fill(rrect(104, 246, 848, 604, 74), darkPaper ? '#000000' : '#D6D6DD'); g.restore();
    const card = rrect(88, 224, 848, 604, 74);
    shape(card, '#FFFFFF', '#F6F6F8', 14);
    g.save(); g.clip(card); const head = P('M80 210 L950 210 L950 372 L80 372 Z'); solid(head, '#E58B72'); fill(head, '#D9694F'); g.restore();
    line(P('M92 372 L934 372'), '#5A4636', 11); line(card, '#5A4636', 14);
    // lanyard slot
    shape(rrect(442, 262, 140, 36, 18), '#FFFFFF', '#E6E6EA', 8);
    // photo
    const photo = rrect(140, 414, 326, 362, 46);
    shape(photo, '#DCE3C8', '#B9C6A0', 11);
    g.save(); g.clip(photo); g.translate(303, 596); g.scale(1.06, 1.06); adult(); g.restore(); line(photo, '#5A4636', 11);
    // green medical cross
    shape(cross(690, 540, 46, 118), '#8FB07E', '#4F8A5B', 12);
    // a friendly face on the cross
    dot(668, 530, 9); dot(712, 530, 9); line(P('M674 552 Q690 570 706 552'), '#3D2E24', 8);
    blush(648, 556, 15); blush(732, 556, 15);
    // details
    for (const [y, w, c] of [[712, 320, '#A89580'], [762, 230, '#D9694F']]) line(P(`M530 ${y} Q${530 + w / 2} ${y - 7} ${530 + w} ${y}`), c, 24);
    g.restore();
    // ringing marks: this is for emergencies
    line(P('M150 196 L112 124 M222 166 L214 86 M96 252 L30 214'), '#D9694F', 22);
    line(P('M832 130 L856 62 M890 164 L948 108 M926 224 L1000 204'), '#D9694F', 22);
  }
  function face(which) {
    g.clearRect(0, 0, S, S);
    const disc = circle(512, 512, 492);
    shape(disc, which === 'kid' ? '#FBE3AE' : '#DCE3C8', which === 'kid' ? '#F2CB77' : '#B9C6A0', 20);
    g.save(); g.clip(disc); g.translate(512, 520); g.scale(2.55, 2.55); (which === 'kid' ? kid : adult)(); g.restore();
    line(disc, '#5A4636', 20);
  }
  // Onboarding spots (transparent background).
  function phone() {
    shape(rrect(292, 70, 440, 884, 80), '#E99A7E', '#D9694F', 14);
    shape(rrect(322, 130, 380, 764, 46), '#FFFFFF', '#F6F6F8', 10);
    shape(rrect(442, 148, 140, 36, 18), '#5A4636', '#3D2E24', 6);
    for (const [y, w, c] of [[300, 180, '#5A4636'], [356, 260, '#D9694F']]) line(P(`M366 ${y} Q${366 + w / 2} ${y - 8} ${366 + w} ${y}`), c, 30);
    shape(cross(512, 540, 34, 94), '#8FB07E', '#4F8A5B', 11);
    dot(492, 532, 8); dot(532, 532, 8); line(P('M496 552 Q512 568 528 552'), '#3D2E24', 7);
    for (const [y, w] of [[716, 300], [774, 220]]) line(P(`M366 ${y} Q${366 + w / 2} ${y - 7} ${366 + w} ${y}`), '#A89580', 22);
    line(P('M236 250 L168 206 M230 350 L150 346 M788 250 L856 206 M794 350 L874 346'), '#D9694F', 22);
  }
  function shield() {
    shape(P('M512 96 C620 168 740 190 850 196 C850 560 746 800 512 928 C278 800 174 560 174 196 C284 190 404 168 512 96 Z'), '#B9C6A0', '#7F9470', 16);
    line(P('M410 500 L410 420 C410 290 614 290 614 420 L614 500'), '#5A4636', 34);
    shape(rrect(356, 480, 312, 252, 50), '#FBD98A', '#F2C25A', 13);
    dot(462, 588, 16); dot(562, 588, 16); line(P('M468 638 Q512 676 556 638'), '#3D2E24', 12);
    blush(420, 634, 28); blush(604, 634, 28);
  }
  function iconVariant(kind) {
    icon();
    const l = document.createElement('canvas'); l.width = l.height = S; const c = l.getContext('2d');
    c.drawImage(cv, 0, 0); g.clearRect(0, 0, S, S);
    if (kind === 'tinted') g.filter = 'grayscale(1) brightness(0.9) contrast(1.15)';
    if (kind === 'dark') g.filter = 'brightness(0.82) saturate(1.05)';
    g.drawImage(l, 0, 0); g.filter = 'none';
  }
  let darkPaper = false, clearPaper = false;
  const basePaper = paper;
  paper = function () {
    basePaper();
    if (clearPaper) g.clearRect(0, 0, S, S);                  // in-app art sits on white or black
    else if (darkPaper) { g.fillStyle = 'rgba(12,12,14,0.96)'; g.fillRect(0, 0, S, S); }
  };
  window.render = (what) => {
    seed = 7; g.clearRect(0, 0, S, S); darkPaper = what === 'dark' || what === 'tinted' || what === 'card-dark';
    clearPaper = what === 'card' || what === 'card-dark';
    if (what === 'icon' || clearPaper) icon(); else if (what === 'phone') phone(); else if (what === 'shield') shield();
    else if (darkPaper) iconVariant(what); else face(what);
    return cv.toDataURL('image/png');
  };
}

(async () => {
  const b = await chromium.launch(); const p = await b.newPage();
  await p.evaluate(`(${page.toString()})()`);
  const save = async (what, file) => {
    const url = await p.evaluate(w => window.render(w), what);
    fs.mkdirSync(path.dirname(path.join(root, file)), { recursive: true });
    fs.writeFileSync(path.join(root, file), Buffer.from(url.split(',')[1], 'base64'));
  };
  const a = 'Resources/Assets.xcassets/';
  await save('icon', 'Design/brand/app-icon.png');
  await save('adult', a + 'FaceAdult.imageset/face.png');
  await save('kid', a + 'FaceKid.imageset/face.png');
  await save('phone', a + 'ArtPhone.imageset/art.png');
  await save('shield', a + 'ArtShield.imageset/art.png');
  await save('card', a + 'ArtCard.imageset/art.png');
  await save('card-dark', a + 'ArtCard.imageset/art-dark.png');
  await save('dark', a + 'AppIcon.appiconset/icon-dark.png');
  await save('tinted', a + 'AppIcon.appiconset/icon-tinted.png');
  // App Store icons must have no alpha channel: a page screenshot writes opaque RGB.
  await p.setViewportSize({ width: 1024, height: 1024 });
  await p.setContent(`<body style="margin:0"><img src="data:image/png;base64,${fs.readFileSync(path.join(root, 'Design/brand/app-icon.png')).toString('base64')}">`);
  await p.screenshot({ path: path.join(root, a + 'AppIcon.appiconset/icon-1024.png') });
  const u = f => 'data:image/png;base64,' + fs.readFileSync(path.join(root, f)).toString('base64');
  const ic = n => `<img src="${u(a + 'AppIcon.appiconset/icon-1024.png')}" style="width:${n}px;height:${n}px;border-radius:${n * .225}px;box-shadow:0 6px 18px #0003">`;
  await p.setViewportSize({ width: 1000, height: 460 });
  await p.setContent(`<body style="margin:0;background:#cdd3d0;display:flex;gap:28px;align-items:center;padding:28px">${ic(400)}${ic(120)}${ic(60)}<img width=150 src="${u(a + 'FaceAdult.imageset/face.png')}"><img width=150 src="${u(a + 'FaceKid.imageset/face.png')}">`);
  await p.screenshot({ path: process.env.SHEET || '/tmp/art-sheet.png' });
  await b.close();
})();
