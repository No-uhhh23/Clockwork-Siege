// Builds the HD mob models: V6.2's own page builds them (its mob kit, traits and wind-up key) with tools/models/kit.js's smooth shapes and
// the redesigned builders in tools/models/mobs/<model>.js (a mob without one keeps V6.2's builder, smoothed), bakes occlusion, writes GLB.
// usage: node tools/models/build.js <outDir> [enemy ids, or model names, comma separated; default all] [--tol=0.0045] [--stats: triangles by shape]
const fs = require('fs'), path = require('path'); const { open } = require('../extract/lib');
const SRC = process.env.V62 || path.join(process.env.HOME, 'v62.html'), OUT = process.argv[2], IDS = (process.argv[3] || '').startsWith('--') ? [] : (process.argv[3] || '').split(',').filter(Boolean);
const NAMES = ['MB', 'THREE', 'MOBS', 'ENEMY_DEFS', 'SIZE', 'mulberry32', 'lerp', 'clamp', 'TAU', 'mixHex', 'vividHex', 'swingD', 'swingT', 'swingW', 'mobRing', 'buildRam', 'FIN', 'glow'];
(async () => {
  let html = fs.readFileSync(SRC, 'utf8'); html = html.replace('window.__ks = {', `window.__ksx = { ${NAMES.join(', ')} };\nwindow.__ks = {`);
  const tmp = `/tmp/v62_models_${process.pid}.html`; fs.writeFileSync(tmp, html);
  const { b, p } = await open({ html: tmp, exporter: true });
  try {
    await p.addScriptTag({ path: path.join(__dirname, '../extract/conv.js') }); await p.addScriptTag({ path: path.join(__dirname, 'kit.js') });
    const dir = path.join(__dirname, 'mobs'), have = fs.readdirSync(dir).filter(f => f.endsWith('.js')).map(f => f.slice(0, -3));
    for (const f of have) await p.evaluate(([n, src]) => { const X = window.__ksx; X.MOBS[n] = eval(src); X.MOBS[n].hd = true; }, [f, fs.readFileSync(path.join(dir, f + '.js'), 'utf8')]);
    const ids = (await p.evaluate(() => window.__ksx.ENEMY_DEFS.map(d => [d.id, d.model]))).filter(([i, m]) => !IDS.length || IDS.includes(i) || IDS.includes(m));
    fs.mkdirSync(OUT, { recursive: true }); let bad = 0;
    for (const [id, model] of ids) {
      const t0 = Date.now();
      try {
        const r = await p.evaluate(async ([id, tol]) => {
          const X = window.__ksx, d = X.ENEMY_DEFS.find(e => e.id === id), f = X.MOBS[d.model];
          X.MOBS[d.model] = (B, K) => { HD.u = K.u; HD.tol = K.u * tol * ({ XS: 2.4, S: 1.9, M: 1.5, L: 1.2, XL: 1.05 }[d.size] || 1); return f(B, HD.kit(B, K), HD); };
          let m; HD.stats = {}; HD.enable(true); try { m = X.buildRam(d); } finally { HD.enable(false); X.MOBS[d.model] = f; }
          HD.bakeAO(m.geo); const g = KX.fromGeo(m.geo, id); return { stats: HD.stats, glb: await KX.glb(g), tris: m.geo.attributes.position.count / 3, verts: g.geometry.attributes.position.count, meta: { keyPos: m.keyPos, center: m.center, rad: m.rad, kite: m.kite } };
        }, [id, +((process.argv.find(a => a.startsWith('--tol=')) || '').slice(6) || 0.0045)]);
        const buf = Buffer.from(r.glb, 'base64'); fs.writeFileSync(`${OUT}/${id}.glb`, buf); fs.writeFileSync(`${OUT}/${id}.json`, JSON.stringify(r.meta));
        if (process.argv.includes('--stats')) console.log('  ' + Object.entries(r.stats).sort((a, b) => b[1][1] - a[1][1]).map(([k, v]) => `${k} x${v[0]}: ${v[1]}`).join(', '));
        console.log(`${id} (${model}${have.includes(model) ? '' : ', V6.2 shape'}): ${r.tris} tris, ${r.verts} verts, ${(buf.length / 1e6).toFixed(2)} MB, ${Date.now() - t0} ms`);
      } catch (e) { bad++; console.log('FAIL', id, String(e).split('\n').slice(0, 3).join(' | ').slice(0, 400)); }
    }
    process.exitCode = bad ? 1 : 0;
  } finally { await b.close(); fs.unlinkSync(tmp); }
})();
