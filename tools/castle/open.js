// Opens V6.2 with the HD castle kit in it: the page's castle code (KitB, CB, the stages) runs as it is, with smoother shapes swapped in by
// tools/models/kit.js (HD: V6.2's primitives, rounded), kit.js (stones, tiles, ridges, windows, gates), then every file in pieces/ (one per
// kind of thing: yard, crown, guns...). Used by tools/extract/export_castle.js. KS_V62LOOK=1 leaves all of it out (V6.2's own shapes).
const fs = require('fs'), path = require('path'); const { open } = require('../extract/lib');
const NAMES = ['MB', 'THREE', 'KitB', 'CB', 'FIN', 'MAT', 'Castle', 'CASTLE_MODELS', 'CASTLE_FEATURES', 'mulberry32', 'lerp', 'clamp', 'TAU', 'swingT', 'World', 'Keep'];
// [text in the page, what it becomes, how often it is there (1)]: spots inside long KitB functions that only need another number or shape
const SWAP = [
  ['this.courses(st, -1, 1, 0, 1, 8, Math', 'this.courses(st, -1, 1, 0, 1, 12, Math'],
  ['const nU = K ? 8 : 4;', 'const nU = window.CK ? (K ? 16 : 8) : K ? 8 : 4;'],
  ['const ro = [], ri = [];\n', 'if (window.CK) { this.stone(poly, cx, cy, g, bv, dep, map, kt, tl); this.c = c0; continue; } const ro = [], ri = [];\n'],
  ['this.obox([px, py, 0], [1, 0, 0]', 'if (window.CK) this.gegyo([px, py + ps * 0.8, 0], [s, 0, 0], ps * 2.3); else this.obox([px, py, 0], [1, 0, 0]'],
  ['this.obox([px, py - ps * 0.9, 0]', 'if (!window.CK) this.obox([px, py - ps * 0.9, 0]'],
  ['this.box(0, gy, zf + 0.05 / W, gs * 1.1, gs * 1.5, 0.05 / W); this.obox([0, gy - gs, zf', 'if (window.CK) this.gegyo([0, gy + gs * 0.8, zf + 0.05 / W], [0, 0, 1], gs * 2.3); else this.box(0, gy, zf + 0.05 / W, gs * 1.1, gs * 1.5, 0.05 / W); if (!window.CK) this.obox([0, gy - gs, zf'],
  ['this.mat(cap); this.box(p[0], y + ph + 0.04 / W, p[2], 0.1 / W, 0.1 / W, 0.1 / W, 4);', 'this.mat(cap); if (window.CK) this.giboshi(p[0], y + ph, p[2], 0.075 / W, cap); else this.box(p[0], y + ph + 0.04 / W, p[2], 0.1 / W, 0.1 / W, 0.1 / W, 4);'],
  ['.t(-1, 1.3, -6.2).box(3.6, 0.6, 0.35)', '.t(-1, 1.3, -6.2)[window.CK ? "sheaves" : "box"](3.6, 0.6, 0.35)'],
  ['.t(4.3, 1.3, 5.6).box(2.2, 0.6, 0.35)', '.t(4.3, 1.3, 5.6)[window.CK ? "sheaves" : "box"](2.2, 0.6, 0.35)'],
  [".rx(sz * 0.42).box(0.18, ax + 0.35, 0.18)", ".rx(sz * (window.CK ? -0.2 : 0.42)).box(0.18, ax + 0.35, 0.18)"],   // the trebuchet's legs meet at the axle (V6.2's splayed open like a V)
  // the ring wall's stones: one eighth of the ring, drawn eight times (the pattern wraps, so no seam shows)
  ["K.mat(F); K.rubble(TAU * R, h, 0.78 / K.S,", "if (window.CK) CK.ringStones(B, R, h, rad, F, K.S); else K.mat(F), K.rubble(TAU * R, h, 0.78 / K.S,"],
  ["K.coping(seg + 0.06, 1.1, 0.34, hs + hw, m >= 3 ? ['#e3bb55', 0.25, 1, 0.1] : FIN.tile);", "const cf = m >= 3 ? ['#e3bb55', 0.25, 1, 0.1] : FIN.tile; if (window.CK) { B.push().t(0, hs + hw, 0); B.kd.proto(B, 'ocope|' + seg.toFixed(3) + (m >= 3), 1, K => K.coping(seg + 0.06, 1.1, 0.34, 0, cf)); B.pop(); } else K.coping(seg + 0.06, 1.1, 0.34, hs + hw, cf);"],
  // the works and the crown (tools/castle/pieces/machines.js)
  ["B.mat(crude ? 'wood' : 'urushi').push().t(0, 0.2, 0).cyl(2.3, 2.5, 0.4, 8).pop();", "if (window.CK) CK.deck(B, crude); else B.mat(crude ? 'wood' : 'urushi').push().t(0, 0.2, 0).cyl(2.3, 2.5, 0.4, 8).pop();"],
  ["H.mat(crude ? 'wood' : 'urushi').push().t(0, 0.2, 0).box(half * 2 + 0.5, 0.32, 1.7).pop();", "if (window.CK) CK.yoke(H, crude, half); else H.mat(crude ? 'wood' : 'urushi').push().t(0, 0.2, 0).box(half * 2 + 0.5, 0.32, 1.7).pop();", 2],
  ["for (const sx of [-1, 1]) { H.mat(crude ? 'wood' : 'urushi').push()", "if (!window.CK) for (const sx of [-1, 1]) { H.mat(crude ? 'wood' : 'urushi').push()", 2],
  ["C.mat(crude ? 'wood' : 'shu').push().t(tx, ty, len / 2 - 1.0)", "if (window.CK) { CK.rocketTube(C, crude, T, tx, ty, rr, len); continue; } C.mat(crude ? 'wood' : 'shu').push().t(tx, ty, len / 2 - 1.0)"],
  ["for (const s of [-1, 1]) { bar([x + s * 0.14, 0.08, zb]", "if (window.CK) CK.bowArms(C, x, zb, arm, tipZ, crude, T); else for (const s of [-1, 1]) { bar([x + s * 0.14, 0.08, zb]"],
  ["if (T >= 3) { C.mat('gold').push().t(x, 0.02, zb + 0.2)", "if (T >= 3 && window.CK) CK.dragonProw(C, x, zb); else if (T >= 3) { C.mat('gold').push().t(x, 0.02, zb + 0.2)"],
  ["for (let i = 0; i < n; i++) B.mat(i % 2 ? 'brass' : 'copper').push().t(0, 1.5 + i * 0.55, 0)", "if (window.CK) CK.coil(B, n); else for (let i = 0; i < n; i++) B.mat(i % 2 ? 'brass' : 'copper').push().t(0, 1.5 + i * 0.55, 0)"],
  ["B.mat('iron'); for (let q = 0; q < 3; q++) { const b = q / 3 * TAU; B.push().t(Math.cos(b) * 0.18 * k", "if (window.CK) { CK.brazier(B, k, great); B.pop(); return; } B.mat('iron'); for (let q = 0; q < 3; q++) { const b = q / 3 * TAU; B.push().t(Math.cos(b) * 0.18 * k"],
  ["B.mat('iron').push().t(0, 0.2 * k, 0).box(0.6 * k, 0.4 * k, 0.6 * k).pop();", "if (window.CK) { CK.rod(B, k); B.pop(); return; } B.mat('iron').push().t(0, 0.2 * k, 0).box(0.6 * k, 0.4 * k, 0.6 * k).pop();"],
  ["B.mat(['#efe4cc', 0.5, 0, 0.6]).push().t(0, 12.95, 2.5).rx(Math.PI / 2).cyl(1.3, 1.3, 0.1, 16).pop();", "if (window.CK) { B.push().t(0, 12.95, 2.8); B.mat('woodDark').push().t(0, 0, -0.2).rx(Math.PI / 2).cyl(1.42, 1.42, 0.3).pop(); CK.clock(B, 1.33); B.pop(); } else B.mat(['#efe4cc', 0.5, 0, 0.6]).push().t(0, 12.95, 2.5).rx(Math.PI / 2).cyl(1.3, 1.3, 0.1, 16).pop();"],
  ["B.mat('gold').push().t(0, 12.95, 2.57)", "if (!window.CK) B.mat('gold').push().t(0, 12.95, 2.57)"],
  [".t(0, 13.45, 2.62).box(0.08, 1.0, 0.04)", ".t(0, 13.45, 2.92)[window.CK ? 'clockHand' : 'box'](0.08, 1.0, 0.04)"],
  ["B.mat(['#efe4cc', 0.5, 0, 0.8]).push().rx(Math.PI / 2).cyl(0.85, 0.85, 0.06, 16).pop();", "if (window.CK) { B.t(0, 0, 0.26); B.mat('woodDark').push().t(0, 0, -0.17).rx(Math.PI / 2).cyl(0.93, 0.93, 0.26).pop(); CK.clock(B, 0.87, true); B.pop(); continue; } B.mat(['#efe4cc', 0.5, 0, 0.8]).push().rx(Math.PI / 2).cyl(0.85, 0.85, 0.06, 16).pop();"],
  [".gear(2.6, 2.2, 18, 0.35, 0.5)", "[window.CK ? 'bigGear' : 'gear'](2.6, 2.2, 18, 0.35, 0.5)"], [".gear(1.4, 1.15, 12, 0.3, 0.3)", "[window.CK ? 'bigGear' : 'gear'](1.4, 1.15, 12, 0.3, 0.3)"],
  [".gear(1.0, 0.82, 12, 0.22, 0.25)", "[window.CK ? 'bigGear' : 'gear'](1.0, 0.82, 12, 0.22, 0.25)"], [".gear(0.62, 0.5, 10, 0.16, 0.18)", "[window.CK ? 'bigGear' : 'gear'](0.62, 0.5, 10, 0.16, 0.18)"],
  [".box(0.45, 0.6, 0.45)", "[window.CK ? 'skyLantern' : 'box'](0.45, 0.6, 0.45)"],
];
exports.openCastle = async () => {
  if (process.env.KS_V62LOOK) return open({ exporter: true });
  let html = fs.readFileSync(process.env.KS_HTML || path.join(process.env.HOME, 'v62.html'), 'utf8').replace(/\r\n/g, '\n');
  const swap = (a, b, n = 1) => { const c = html.split(a); if (c.length !== n + 1) throw new Error(`V6.2 page: expected ${n}, found ${c.length - 1}: ${a.slice(0, 80)}`); html = c.join(b); };
  for (const [a, b, n] of SWAP) swap(a, b, n);
  swap('window.__ks = {', `window.__ksx = { ${NAMES.join(', ')}, set(n, f) { if (n === 'farmCannon') farmCannon = f; else if (n === 'epicCannon') epicCannon = f; else throw new Error('no setter for ' + n); }, get farmCannon() { return farmCannon; }, get epicCannon() { return epicCannon; } };\nwindow.__ks = {`);
  const tmp = `/tmp/v62_castle_${process.pid}.html`; fs.writeFileSync(tmp, html);
  let r; try { r = await open({ html: tmp, exporter: true }); } finally { fs.unlinkSync(tmp); }
  const add = f => r.p.addScriptTag({ path: f });
  await add(path.join(__dirname, '../models/kit.js')); await add(path.join(__dirname, 'kit.js'));
  const dir = path.join(__dirname, 'pieces'); if (fs.existsSync(dir)) for (const f of fs.readdirSync(dir).filter(f => f.endsWith('.js')).sort()) await add(path.join(dir, f));
  return r;
};
