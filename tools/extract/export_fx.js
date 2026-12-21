// FX thread export: everything V6.2's FX / Ground / Frac *build* at load, dumped from the running original.
// Usage: node export_fx.js <project root>      (KS_HTML = path of Clockwork_SiegeV6.2.html)
// Writes assets/fx/<name>.png   the particle sprites (TEX.get / TEX.puff / TEX.crisp / TEX.flame) and Ground's mark atlas
//        assets/fx/geo.json     the debris shapes (chunks, gears, keys, plates) and Frac's clockwork guts (+ which piece each
//                               triangle belongs to), as plain non-indexed triangle arrays
//        data/fx_consts.json    the closure-only tables (GTINT, GHOT, GCELL, GMARK, FRAC, DEATH_CROWD, STORM)
const fs = require('fs'), path = require('path'), { chromium } = require('playwright');
const ROOT = process.argv[2] || path.resolve(__dirname, '../..');
const SRC = process.env.KS_HTML || '/home/user/Clockwork-Siege/Clockwork_SiegeV6.2.html';
(async () => {
  let html = fs.readFileSync(SRC, 'utf8');
  const NAMES = ['GTINT', 'GHOT', 'GCELL', 'GMARK', 'FRAC', 'DEATH_CROWD', 'STORM', 'TEX', 'Ground', 'FX', 'Frac'];
  const grab = NAMES.map(n => `${n}: (() => { try { return ${n}; } catch (e) { return undefined; } })()`).join(',');
  html = html.replace('window.__ks = {', `window.__ksf = {${grab}};\nwindow.__ks = {`);
  const tmp = '/tmp/v62_fx_probe.html'; fs.writeFileSync(tmp, html);
  const b = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
  const p = await b.newPage({ viewport: { width: 640, height: 360 } });
  p.on('pageerror', e => console.error('PAGEERR', String(e).slice(0, 200)));
  await p.goto('file://' + tmp);
  await p.waitForFunction(() => window.__ksf && window.__ks && window.__ks.Game, null, { timeout: 120000 });
  await p.waitForTimeout(1000);
  const X = await p.evaluate(() => {
    const F = window.__ksf, T = F.TEX, png = t => (t.image || t.source.data).toDataURL('image/png').split(',')[1];
    if (!F.FX.add) F.FX.init();
    if (!F.Frac.guts) F.Frac.init();
    const tex = {};
    for (const n of ['soft', 'smoke', 'spark', 'ring', 'petal', 'ink', 'square']) tex[n] = png(T.get(n));
    tex.puff = png(T.puff()); tex.flame = png(T.flame());
    for (const n of ['mote', 'glint', 'burst']) tex[n] = png(T.crisp(n));
    tex.ground_atlas = png(F.Ground.atlas());
    const tri = g => { if (g.index) g = g.toNonIndexed(); const A = g.attributes, o = {}; for (const k of Object.keys(A)) o[k] = { n: A[k].itemSize, a: Array.from(A[k].array, v => Math.round(v * 1e5) / 1e5) }; return o; };
    const geo = { chunks: tri(F.FX.chunks.mesh.geometry), gears: tri(F.FX.gears.mesh.geometry), keys: tri(F.FX.keys.mesh.geometry), plates: tri(F.FX.plates.mesh.geometry),
      guts: Object.assign(tri(F.Frac.guts), { own: Array.from(F.Frac.gutsOwn) }) };
    const set = v => v instanceof Set ? [...v] : v;
    const consts = {}; for (const k of ['GTINT', 'GHOT', 'GCELL', 'GMARK', 'FRAC', 'DEATH_CROWD', 'STORM']) consts[k] = JSON.parse(JSON.stringify(F[k], (kk, v) => typeof v === 'function' ? { __fn: v.toString() } : set(v)));
    return { tex, geo, consts };
  });
  await b.close();
  const fdir = path.join(ROOT, 'assets/fx'); fs.mkdirSync(fdir, { recursive: true });
  for (const [k, v] of Object.entries(X.tex)) fs.writeFileSync(path.join(fdir, k + '.png'), Buffer.from(v, 'base64'));
  fs.writeFileSync(path.join(fdir, 'geo.json'), JSON.stringify(X.geo));
  fs.writeFileSync(path.join(ROOT, 'data/fx_consts.json'), JSON.stringify(X.consts, null, 1));
  console.log('textures', Object.keys(X.tex).length, '| geo', Object.keys(X.geo).map(k => k + ':' + X.geo[k].position.a.length / 9).join(' '), '| consts', Object.keys(X.consts).filter(k => X.consts[k] != null).join(' '));
})();
