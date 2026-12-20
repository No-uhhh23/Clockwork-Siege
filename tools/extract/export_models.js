// Exports every model the V6.2 game builds into GLB files for Godot (+ a sidecar .json of builder metadata).
// usage: node export_models.js <outDir> [category ...]   categories: towers vows enemies bosses units captain relics projectiles
const fs = require('fs'); const { open } = require('./lib');
const OUT = process.argv[2], CATS = process.argv.slice(3);
const JOBS = {
  towers: { list: `Object.keys(K.TOWERS)`, build: `(id) => { const m = K.buildTowerModel(id, null); X.nameKeys(m); return { obj: m.group, meta: X.meta(m), dispose: () => K.disposeTowerModel(m) }; }` },
  vows: { list: `Object.keys(K.VOWS)`, build: `(id) => { const m = K.buildTowerModel(K.VOWS[id].form, id); X.nameKeys(m); return { obj: m.group, meta: Object.assign({ form: K.VOWS[id].form }, X.meta(m)), dispose: () => K.disposeTowerModel(m) }; }` },
  enemies: { list: `K.ENEMY_DEFS.map(d => d.id)`, build: `(id) => { const md = K.Enemies.models[id]; return { obj: X.fromGeo(md.geo, id), meta: { keyPos: md.keyPos, center: md.center, rad: md.rad, kite: md.kite } }; }` },
  bosses: { list: `Object.keys(K.B30.BOSS_DEFS).filter(id => K.Bosses.ensureGeo && (() => { try { K.Bosses.ensureGeo(id); return true; } catch (e) { return false; } })())`,
    build: `(id) => { const g = K.Bosses.ensureGeo(id), root = new X.T.Object3D(); root.name = id; const body = X.fromGeo(g.bodyGeo, 'body'); root.add(body); const pivots = {};
      for (const [k, p] of Object.entries(g.parts)) { const piv = new X.T.Object3D(); piv.name = k; const pos = p.pos || [0, 0, 0]; piv.position.set(pos[0] || pos.x || 0, pos[1] || pos.y || 0, pos[2] || pos.z || 0); piv.add(X.fromGeo(p.geo, k + '_mesh')); root.add(piv); pivots[k] = p.pos; }
      return { obj: root, meta: { parts: pivots } }; }` },
  units: { list: `Object.keys(K.B18.UNIT_TYPES).filter(k => K.B18.UNIT_TYPES[k].geo)`, build: `(id) => { const B = new K.MB(); K.B18.UNIT_TYPES[id].geo(B); const u = K.B18.UNIT_TYPES[id]; return { obj: X.fromGeo(B.geometry(true), id), meta: X.meta(u) }; }` },
  captain: { list: `K.Cap.CAP_STAGES.map((s, i) => i).filter(i => K.Cap.CAP_STAGES[i])`, build: `(i) => { const p = K.Cap.buildCaptainModel(+i, {}); X.nameKeys(p); return { obj: p.g, meta: X.meta(p) }; }` },
  projectiles: { list: `Object.keys(K.Combat.meshes)`, build: `(id) => ({ obj: X.fromGeo(K.Combat.meshes[id].mesh.geometry, id), meta: { cap: K.Combat.meshes[id].cap } })` },
  relics: { list: `K.RELIC_DEFS.map(r => r.id)`, build: `(id) => ({ obj: X.fromGeo(K.Castle.relicGeo(id), id), meta: {} })` },
};
(async () => {
  const { b, p } = await open({ exporter: true }); await p.addScriptTag({ path: __dirname + '/conv.js' });
  await p.evaluate(() => { window.K = window.__ks; window.X = window.KX; });
  const cats = CATS.length ? CATS : Object.keys(JOBS); let total = 0;
  for (const cat of cats) {
    const J = JOBS[cat]; const ids = await p.evaluate(`(${J.list})`); fs.mkdirSync(`${OUT}/${cat}`, { recursive: true });
    let n = 0, bytes = 0, fails = [];
    for (const id of ids) {
      try {
        const r = await p.evaluate(async ([id, build]) => { const f = eval(build); const o = f(id); const c = X.conv(o.obj); const glb = await X.glb(c); try { o.dispose && o.dispose(); } catch (e) {} return { glb, meta: o.meta }; }, [id, J.build]);
        const buf = Buffer.from(r.glb, 'base64'); fs.writeFileSync(`${OUT}/${cat}/${id}.glb`, buf);
        if (r.meta && Object.keys(r.meta).length) fs.writeFileSync(`${OUT}/${cat}/${id}.json`, JSON.stringify(r.meta));
        n++; bytes += buf.length;
      } catch (e) { fails.push(id + ': ' + String(e).split('\n')[0].slice(0, 160)); }
    }
    total += bytes; console.log(cat, n + '/' + ids.length, (bytes / 1e6).toFixed(1) + 'MB', fails.length ? '\n  FAIL ' + fails.join('\n  FAIL ') : '');
  }
  console.log('total', (total / 1e6).toFixed(1), 'MB'); await b.close();
})();
