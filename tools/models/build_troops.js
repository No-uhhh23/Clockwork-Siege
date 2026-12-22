// Builds the redesigned barracks troops (tools/models/troops/*.js) in V6.2's own page, like build.js does the foes. See README.md "Troops".
// usage: node tools/models/build_troops.js <outDir> [ids, comma separated: unit types (sword, acap_bow@1), pilot/<arms>@<grade>; `warriors`, `acap`, `pilot` = all of them; default all]
//        [--tol=0.0045] [--stats: triangles by shape]      -> <outDir>/<id>.glb + .json, pilots in <outDir>/pilot/
const fs = require('fs'), path = require('path'); const { open } = require('../extract/lib');
const SRC = process.env.V62 || path.join(process.env.HOME, 'v62.html'), OUT = process.argv[2], IDS = (process.argv[3] || '').startsWith('--') ? [] : (process.argv[3] || '').split(',').filter(Boolean);
const arg = (k, d) => +((process.argv.find(a => a.startsWith(`--${k}=`)) || '').split('=')[1] || d);
const NAMES = ['MB', 'THREE', 'mulberry32', 'lerp', 'clamp', 'TAU', 'mixHex', 'swingD', 'swingT', 'legSwing', 'armSwing', 'strikeSwing', 'UNIT_STRIKE', 'UNIT_TYPES', 'AUTO_ARMS', 'AUTO_GRADE_S', 'mobKit', 'CR', 'capBone', 'MAT', 'acapBake', 'ACAP_BAKE'];
// the pilot rig goes out exactly as tools/extract/export_models.js writes it (joints, props, numbers)
const PILOT = /build: `([\s\S]*?)` }/.exec(fs.readFileSync(path.join(__dirname, '../extract/export_models.js'), 'utf8').split(/\n  pilot: \{/)[1])[1];
(async () => {
  let html = fs.readFileSync(SRC, 'utf8'); html = html.replace('window.__ks = {', `window.__ksx = { ${NAMES.join(', ')}, rig0: () => buildAutomatonRig, setRig: (f) => { buildAutomatonRig = f; } };\nwindow.__ks = {`);
  const tmp = `/tmp/v62_troops_${process.pid}.html`; fs.writeFileSync(tmp, html);
  const { b, p } = await open({ html: tmp, exporter: true });
  try {
    await p.addScriptTag({ path: path.join(__dirname, '../extract/conv.js') }); await p.addScriptTag({ path: path.join(__dirname, 'kit.js') });
    const D = path.join(__dirname, 'troops'); for (const f of ['parts', 'arms', 'looks']) await p.addScriptTag({ path: path.join(D, f + '.js') });
    await p.evaluate(() => { window.TROOPS = {}; });
    for (const f of ['warriors', 'beasts', 'automaton']) if (fs.existsSync(path.join(D, f + '.js'))) await p.evaluate(([f, src]) => { const r = eval(src); if (f === 'automaton') window.TROOP_RIG = r; else Object.assign(window.TROOPS, r); }, [f, fs.readFileSync(path.join(D, f + '.js'), 'utf8')]);
    const all = await p.evaluate(() => { const w = Object.keys(window.TROOPS), a = window.TROOP_RIG ? Object.keys(window.__ksx.UNIT_TYPES).filter(k => k.startsWith('acap_')) : [], l = window.TROOP_RIG ? Object.keys(window.__ksx.AUTO_ARMS).flatMap(k => [0, 1, 2, 3].map(g => `pilot/${k}@${g}`)) : []; return { warriors: w, acap: a, pilot: l }; });
    const ids = (IDS.length ? IDS : ['warriors', 'acap', 'pilot']).flatMap(i => all[i] || [i]); fs.mkdirSync(path.join(OUT, 'pilot'), { recursive: true }); let bad = 0; const bake = {};
    for (const id of ids) {
      const t0 = Date.now();
      try {
        const r = await p.evaluate(async ([id, tol, pilotSrc]) => {
          const X = window.__ksx, pilot = id.startsWith('pilot/'); HD.stats = {}; HD.u = 0.55; HD.tol = tol * (pilot ? 0.85 : id.startsWith('acap') ? 1.25 : 1); HD.enable(true);
          try {
            if (pilot) return Object.assign(await window.TROOP_RIG.pilot(id.slice(6), pilotSrc), { stats: HD.stats });
            const B = new X.MB(); let meta = null; if (id.startsWith('acap')) meta = window.TROOP_RIG.acap(B, id); else window.TROOPS[id](B);
            const g = B.geometry(true); HD.enable(false); HD.bakeAO(g); return { glb: await KX.glb(KX.fromGeo(g, id)), tris: g.attributes.position.count / 3, meta, stats: HD.stats };
          } finally { HD.enable(false); }
        }, [id, arg('tol', 0.0045), PILOT]);
        const buf = Buffer.from(r.glb, 'base64'); fs.writeFileSync(`${OUT}/${id}.glb`, buf); if (r.meta && id.startsWith('pilot/')) fs.writeFileSync(`${OUT}/${id}.json`, JSON.stringify(r.meta)); else if (r.meta) bake[id.slice(5)] = r.meta;
        if (process.argv.includes('--stats')) console.log('  ' + Object.entries(r.stats).sort((a, b) => b[1][1] - a[1][1]).map(([k, v]) => `${k} x${v[0]}: ${v[1]}`).join(', '));
        console.log(`${id}: ${r.tris} tris, ${(buf.length / 1e6).toFixed(2)} MB, ${Date.now() - t0} ms`);
      } catch (e) { bad++; console.log('FAIL', id, String(e.stack || e).split('\n').slice(0, 4).join(' | ').slice(0, 500)); }
    }
    if (Object.keys(bake).length) fs.writeFileSync(`${OUT}/acap_bake_check.json`, JSON.stringify(bake));   // muzzles and hands: must equal data/acap_bake.json
    process.exitCode = bad ? 1 : 0;
  } finally { await b.close(); fs.unlinkSync(tmp); }
})();
