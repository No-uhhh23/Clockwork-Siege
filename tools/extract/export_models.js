// Exports every model the V6.2 game builds into GLB files for Godot (+ a sidecar .json of builder metadata).
// usage: node export_models.js <outDir> [category ...]   categories: towers vows enemies bosses units captain looks pilot relics projectiles weapons loot finds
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
  // batch 16: in a battle his look comes from the armour (capLookSets: each gear slot's look tier 0-12, his build from their sum).
  // Exported at every tier with all five slots alike (t0..t12); Captain picks the one nearest his armour-weighted average.
  looks: { list: `[...Array(13).keys()].map(i => 't' + i)`, build: `(id) => { const i = +id.slice(1), T = { weapon: i, armor: i, helmet: i, banner: i, boots: i, evo: 0, melee: { key: '' } };
      const p = K.Cap.buildCaptainModel(5, { tiers: T }); X.nameKeys(p); return { obj: p.g, meta: Object.assign(X.meta(p), { tiers: i }) }; }` },
  projectiles: { list: `Object.keys(K.Combat.meshes)`, build: `(id) => ({ obj: X.fromGeo(K.Combat.meshes[id].mesh.geometry, id), meta: { cap: K.Combat.meshes[id].cap } })` },
  // the captain's weapons on their own (weapon space: +Y up the haft from the right hand's grip), so Godot swaps them onto any look:
  // wN = the katana line's look at gear tier N (stick, bokken, katanas), evoN / evo4t = the blade evolutions (Heaven Splitters pair),
  // hammerN / axeN = the hammer and axe lines (twin axes carry weaponL), r_<path>_<stage> = the ranged arms in hand (Arms.build; bows and
  // slings are TPA's rig, exported as built). Sidecar: w = the builder's wInfo (grip points, blade base/tip, kind, pole, heavy, twin).
  weapons: { list: `[...Array(13).keys()].map(i => 'w' + i).concat([1, 2, 3, 4].map(i => 'evo' + i), ['evo4t'], [0, 1, 2, 3, 4].map(i => 'hammer' + i), [0, 1, 2, 3, 4].map(i => 'axe' + i),
      ...['bow', 'sling', 'spear'].map(k => K.B53.ARMS_PATHS[k].stages.map((st, i) => 'r_' + k + '_' + i)))`,
    build: `(id) => {
      const AP = K.B53.ARMS_PATHS, root = new X.T.Object3D(); root.name = id; let meta = {};
      if (id.startsWith('r_')) { const [, k, si] = id.split('_'); const A = K.B53.Arms, g = A.build(k, +si); g.name = 'weapon'; root.add(g); if (A.gunL) { A.gunL.name = 'gunL'; root.add(A.gunL); }
        if (!g.children.length) { const p = K.Cap.buildCaptainModel(5, {}); try { K.B53.TPA.build({ parts: p, g: p.g, x: 0, y: 0, z: 0 }, (K.B53.TPA_KEYS || {})[k] ? K.B53.TPA_KEYS[k][+si] : k); const tr = K.B53.TPA.root; if (tr) { tr.parent && tr.parent.remove(tr); tr.name = 'tpa'; root.add(tr); } } catch (e) {} }
        meta = Object.assign({ path: k, stage: +si }, X.meta(AP[k].stages[+si])); return { obj: root, meta }; }
      const T = {}; let m;
      if ((m = /^w([0-9]+)$/.exec(id))) { T.weapon = +m[1]; T.evo = 0; T.melee = { key: '' }; }
      else if ((m = /^evo([0-9])(t?)$/.exec(id))) { T.evo = +m[1]; T.melee = { key: '' }; }
      else if ((m = /^(hammer|axe)([0-9])$/.exec(id))) { const si = +m[2]; T.evo = 0; T.melee = { key: m[1] + si, line: m[1], look: AP[m[1]].stages[si].look, si }; }
      const p = K.Cap.buildCaptainModel(5, { tiers: T });
      for (const [nm, w] of [['weapon', p.weapon], ['weaponL', p.weaponL]]) if (w && w.isObject3D) { w.parent && w.parent.remove(w); w.name = nm; w.position.set(0, 0, 0); w.quaternion.set(0, 0, 0, 1); root.add(w); }
      return { obj: root, meta: { w: X.meta({ w: p.w }).w, look: { weapon: p.look.weapon, blade: p.look.blade } } }; }` },
  // field loot (Loot.init): coin, gem cuts, gear bundle, armour-upgrade cuirass (tok), weapon-upgrade planted katana (arms)
  loot: { list: `['coin', 'gear', 'tok', 'arms', 'ruby', 'sapphire', 'emerald', 'diamond']`,
    build: `(id) => { const L = K.Loot, g = id === 'coin' ? L.mesh.geometry : id === 'gear' ? L.gearGeo : id === 'tok' ? L.tokGeo : id === 'arms' ? L.armsGeo : L.gemMesh[id].geometry; return { obj: X.fromGeo(g, id), meta: {} }; }` },
  // batch 34/40: the automaton the captain pilots from a barracks (Captain.setPilot): a rig like his, per arms line and grade (0-3)
  pilot: { list: `(process => Object.keys(K.B34.AUTO_ARMS).flatMap(a => [0, 1, 2, 3].map(g => a + '@' + g)))()`,
    build: `(id) => { const [a, gr] = id.split('@'), AR = K.B34.AUTO_ARMS[a], style = { spear: 'acapSpear', sword: 'acapSword', club: 'acapClub', mage: 'acapMage', gun: 'acapGun' }[AR.look] || 'acapSpear';
      const p = K.B34.buildAutomatonRig(style, a, +gr); X.nameKeys(p);
      // its parts are rigid on their groups: bind a one-triangle skin to the joints so Godot imports them as a Skeleton3D like his
      const T = X.T, bones = [p.hips, p.spine, p.neck, ...['armR', 'armL'].flatMap(s => [p[s].up, p[s].fore, p[s].hand]), ...['legR', 'legL'].flatMap(s => [p[s].thigh, p[s].shin, p[s].foot]),
        ...(p.sodes || []), ...(p.skirt || []).map(k => k.piv)].filter(b => b && b.isObject3D);
      p.g.updateMatrixWorld(true);
      const geo = new T.BufferGeometry(); geo.setAttribute('position', new T.BufferAttribute(new Float32Array([0, 0.9, 0, 0.001, 0.9, 0, 0, 0.901, 0]), 3)); geo.setAttribute('normal', new T.BufferAttribute(new Float32Array([0, 0, 1, 0, 0, 1, 0, 0, 1]), 3));
      geo.setAttribute('skinIndex', new T.BufferAttribute(new Uint16Array(12), 4)); geo.setAttribute('skinWeight', new T.BufferAttribute(new Float32Array([1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0]), 4));
      const sm = new T.SkinnedMesh(geo, new T.MeshBasicMaterial()); sm.name = 'skin'; p.g.add(sm); sm.updateMatrixWorld(true); sm.bind(new T.Skeleton(bones), sm.matrixWorld.clone());
      const PX = p.PX || {}, px = { mz: PX.mz ? [PX.mz.x, PX.mz.y, PX.mz.z] : null, parts: Object.keys(PX).filter(k => PX[k] && PX[k].isObject3D) };
      if (PX.bow) px.bow = { LU: PX.bow.LU, LL: PX.bow.LL, bh: PX.bow.bh, arrowL: PX.arrowL };   // PA.post strings the bow between its tips
      return { obj: p.g, meta: Object.assign({ style, arms: a, melee: !!AR.melee }, X.meta(p), { px }) }; }` },
  // WeaponFind.geo: what rises out of the ground when a weapon line or throwable is found (ARMS_FIND); throwables only: a weapon line shows the
  // captain's own model (FoeIntro.find_model). V6.2's geo knows no axe or hammer and gave a ninja star for both
  finds: { list: `K.B40.ARMS_FIND ? K.B40.ARMS_FIND.filter(f => !f.main).map(f => f.id) : []`, build: `(id) => ({ obj: X.fromGeo(K.B40.WeaponFind.geo(id), id), meta: {} })` },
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
