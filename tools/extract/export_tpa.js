// Exports V6.2's third-person ranged props (TPA.build, batch 32/35/47/50) for Godot: assets/models/tpa/<key>.glb
//   tpa   the props that live in his model space (g): bow (bow > limbU_pv/limbL_pv), strings strA/strB, arrows, sling cords cA/cB, pouch, stone,
//         fork, ramrod (rod), fire-pot (pot), harness links ... (named after TPA's M keys; rods are unit length along +Y)
//   hips  the props worn on the hips bone (quiver, stone bag, harness pivot), placed in that bone's space
//   spine the props worn on the spine bone (javelin holder, ammo drums, hornets' nest, harness back unit)
// Sidecar: limb tips, bh, AL, packP (where the belts leave the pack).
// usage: node export_tpa.js <outDir>
const fs = require('fs'); const { open } = require('./lib');
const OUT = process.argv[2];
(async () => {
  const { b, p } = await open({ exporter: true }); await p.addScriptTag({ path: __dirname + '/conv.js' });
  await p.evaluate(() => { window.K = window.__ks; window.X = window.KX; });
  fs.mkdirSync(OUT, { recursive: true });
  const keys = await p.evaluate(() => { const T = K.B35.TPA_KEYS; const s = new Set(); for (const k in T) for (const v of T[k]) s.add(v); s.add('yumi'); return [...s]; });
  let bytes = 0; const fails = [];
  for (const k of keys) {
    try {
      const r = await p.evaluate(async (k) => {
        const T = X.T, TPA = K.B32.TPA, cp = K.Cap.buildCaptainModel(5, {});
        TPA.dispose(); TPA.build({ parts: cp, g: cp.g, x: 0, y: 0, z: 0 }, k);
        const M = TPA.M, root = new T.Object3D(); root.name = 'tpa_' + k;
        for (const [n, v] of Object.entries(M)) { if (v && v.isObject3D && !v.name) v.name = n;
          else if (v && typeof v === 'object' && !Array.isArray(v) && !v.isVector3) for (const [n2, v2] of Object.entries(v)) if (v2 && v2.isObject3D && !v2.name) v2.name = n + '_' + n2; }
        const tpa = TPA.root; tpa.parent && tpa.parent.remove(tpa); tpa.name = 'tpa'; root.add(tpa);
        const hips = new T.Object3D(); hips.name = 'hips'; root.add(hips); const spine = new T.Object3D(); spine.name = 'spine'; root.add(spine);
        for (const o of [M.quiver, M.bag]) if (o && o.parent === cp.hips) { cp.hips.remove(o); hips.add(o); }
        if (M.back && M.back.parent === cp.spine) { cp.spine.remove(M.back); spine.add(M.back); }
        const meta = {}; for (const [n, v] of Object.entries(M)) { if (v == null) continue; if (typeof v === 'number') meta[n] = v; else if (v.isVector3) meta[n] = [v.x, v.y, v.z];
          else if (v.tip && v.tip.isVector3) meta[n] = { tip: [v.tip.x, v.tip.y, v.tip.z], pv: [v.pv.position.x, v.pv.position.y, v.pv.position.z] };
          else if (typeof v === 'object' && !v.isObject3D && !Array.isArray(v)) { const o = {}; for (const [n2, v2] of Object.entries(v)) if (Array.isArray(v2) && v2.every(x => typeof x === 'number')) o[n2] = v2; else if (typeof v2 === 'number') o[n2] = v2; if (Object.keys(o).length) meta[n] = o; } }
        const c = X.conv(root); const glb = await X.glb(c); return { glb, meta };
      }, k);
      const buf = Buffer.from(r.glb, 'base64'); fs.writeFileSync(`${OUT}/${k}.glb`, buf); fs.writeFileSync(`${OUT}/${k}.json`, JSON.stringify(r.meta)); bytes += buf.length;
    } catch (e) { fails.push(k + ': ' + String(e).split('\n')[0].slice(0, 160)); }
  }
  console.log('tpa', keys.length - fails.length + '/' + keys.length, (bytes / 1e6).toFixed(1) + 'MB', fails.join('\n  ')); await b.close();
})();
