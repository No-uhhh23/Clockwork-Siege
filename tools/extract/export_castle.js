// Exports the castle's looks from V6.2 (section 20 CASTLE): every relic stage 1..50, the castle works' dressing, the cannon
// turntables, the outer wall sections and the spike ring, and the keep weapons. GLBs go to <outDir>/castle/ (NOT the Godot project:
// tools/castle_pack.gd turns them into compressed Godot scenes in assets/castle/, ~5x smaller than the GLBs).
// usage: node export_castle.js <outDir> [stages|works|perim|guns|keep|boons ...] [--ash]
//   stage_<s>.glb       nodes body (shapes + spin parts), kit (the castle kit's shapes), kit_det (its fine relief, hidden on low tiers)
//   stage_<s>.json      wallH, top, weaponAt, shrine, vents, pillars, gates, keepSpec, wr, S, k, cannons (works slots), sniper windows
//   works_<s>.glb       meshes <piece>_body / _kit / _kit_det per works piece: cannon_1..6 (timber platforms, tiers 1-2), bell, forge, shrine_1..4, gate_1..5,
//                       treasury_1, treasury_3, hall_2 (each shows when the castle has that many levels of the work)
//   perim_<b>_<m>.glb   the outer wall's 8 sections + the spike ring at stage bucket b (see perim.json), material / grade m 0..4
//   gun_farm_<L>.glb / gun_epic.glb   the works cannon on its turntable (Castle.ensureCannonMeshes)
const fs = require('fs'); const { open } = require('./lib');
const OUT = process.argv[2] + '/castle', ARGS = process.argv.slice(3), ASH = ARGS.includes('--ash');
const CATS = ARGS.filter(a => !a.startsWith('--')); const want = c => !CATS.length || CATS.includes(c);
const SUF = ASH ? '_ash' : '';
(async () => {
  fs.mkdirSync(OUT, { recursive: true });
  const { b, p } = await open({ exporter: true });
  await p.addScriptTag({ path: __dirname + '/conv.js' });
  // in-page helpers: capture the closure-only KitB class (through MB.geometry) and build any piece into { body, kit, kit_det }
  await p.evaluate((ash) => {
    const K = window.K = window.__ks, C = K.Castle, T = KX.T;
    if (ash) { const ri = K.REGIONS.findIndex(r => r.base === 'ash'); const mi = K.MAPS.findIndex(m => m.region === K.REGIONS[ri].id); if (mi >= 0) K.loadMap(mi); }
    const g0 = K.MB.prototype.geometry; K.MB.prototype.geometry = function (...a) { if (this.kd && !window.KitB) window.KitB = this.kd.constructor; return g0.apply(this, a); };
    K.castleStage(2, {}, null);
    window.XC = {
      // three.js node -> plain node with named mesh children (the castle kit mesh carries its relief as a child: split it out)
      split(src, name) {
        const root = new T.Object3D(); root.name = name; let bi = 0;
        const take = (o, nm) => { const m = new T.Mesh(o.geometry, o.material); m.name = nm; m.position.copy(o.position); m.quaternion.copy(o.quaternion); m.scale.copy(o.scale); m.visible = true; root.add(m); };
        for (const o of src.children) {
          if (!o.isMesh || !o.geometry.attributes.position || !o.geometry.attributes.position.count) continue;
          if (o.userData.spinY) continue;   // the relics over the shrine: Godot draws them from assets/models/relics
          const det = o.children.find(c => c.userData.kitDet);
          if (det) { take(o, 'kit'); take(det, 'kit_det'); } else take(o, bi++ ? 'body' + bi : 'body');
        }
        return root;
      },
      // an MB build (with a kit) as { body, kit, kit_det }
      piece(name, fn, s) {
        const B = new K.MB(); B.kd = new window.KitB(s || 1); fn(B);
        const g = new T.Group(); const geo = B.geometry(true);
        if (geo.attributes.position && geo.attributes.position.count) g.add(new T.Mesh(geo, K.MAT.get('castle')));
        if (B.kd.n) g.add(B.kd.mesh('castleK'));
        return this.split(g, name);
      },
      async glb(o) { return KX.glb(KX.conv(o)); },
    };
  }, ASH);
  const save = (name, b64, meta) => { fs.writeFileSync(`${OUT}/${name}.glb`, Buffer.from(b64, 'base64')); if (meta) fs.writeFileSync(`${OUT}/${name}.json`, JSON.stringify(meta)); };
  // ---- stages + works ----
  const SL = process.env.STAGES ? process.env.STAGES.split(',').map(Number) : [...Array(50).keys()].map(i => i + 1);
  for (const s of SL) { if (!(want('stages') || want('works'))) break;
    const r = await p.evaluate(async ([s, doStage, doWorks]) => {
      const C = K.Castle; K.castleStage(s, {}, null);
      const out = {};
      const k = C._k, rk = C._S / k, info = C.info;
      if (doStage) {
        const sn = []; for (let n = 0; n < 16; n++) { const w = C.sniperWin(n); sn.push(w ? { a: w.a, x: w.x, y: w.y, z: w.z, mx: w.mx, my: w.my, mz: w.mz } : null); }
        out.stage = await XC.glb(XC.split(C.group, 'stage_' + s));
        // cannon slots (works 'cannon'): what addWorks records, for 6 cannons
        C.P.works = { cannon: 6 }; const B0 = new K.MB(); B0.kd = new window.KitB(1); B0.push().s(k); C.addWorks(B0, info, { rk }); B0.pop();
        out.meta = { stage: s, tier: C.level, wallH: C.wallH, top: C.top, weaponAt: C.weaponAt, shrine: info.shrine.map(v => v * k), shrineLocal: info.shrine,
          vents: C.vents, pillars: C.pillars, gates: C.gateAngles, keepSpec: C.keepSpec || null, wr: C._wr, S: C._S, k, rk, base: info.base || 0,
          cannons: C.cannons.map(c => ({ x: c.x, y: c.y, z: c.z, yaw: c.yaw })), snipers: sn, forgePos: null };
        C.P.works = { forge: 1 }; const B1 = new K.MB(); B1.kd = new window.KitB(1); B1.push().s(k); C.addWorks(B1, info, { rk }); B1.pop(); out.meta.forgePos = C.forgePos;
        C.P.works = {};
      }
      if (doWorks) {
        const W = new KX.T.Object3D(); W.name = 'works_' + s;
        const add = (name, works) => { const n = XC.piece(name, B => { C.P.works = works; B.push().s(k); C.addWorks(B, info, { rk }); B.pop(); }, 900 + s); for (const ch of n.children.slice()) { ch.name = name + '_' + ch.name; W.add(ch); } };
        if (C.level < 3) for (let i = 1; i <= 6; i++) add('cannon_' + i, { cannon: i });
        add('bell', { bell: 1 }); add('forge', { forge: 1 });
        for (let i = 1; i <= 4; i++) add('shrine_' + i, { shrine: i });
        for (let i = 1; i <= 5; i++) add('gate_' + i, { gate: i });
        add('treasury_1', { treasury: 1 }); add('treasury_3', { treasury: 3 }); add('hall_2', { hall: 2 });
        C.P.works = {};
        out.works = await XC.glb(W);
      }
      return out;
    }, [s, want('stages'), want('works')]);
    if (r.stage) save('stage_' + s + SUF, r.stage, r.meta);
    if (r.works) save('works_' + s + SUF, r.works);
    process.stdout.write(s + ' ');
  }
  // ---- outer wall + spike ring: V6.2's own rebuildPerim with every section standing, at 7 stages (the ring widens with the stage) ----
  // perim_<b>_<m>.glb: nodes wall_<j>_body/kit/kit_det for the 8 sections (j = sector, angle j*45 deg), spikes (all 8 sections merged;
  // the packer splits it by sector). m = wall material / spike grade 0..4 (works walls / stakes = 8 + m).
  if (want('perim')) {
    const r = await p.evaluate(async () => {
      const C = K.Castle, out = { files: {}, meta: { stages: [1, 9, 17, 25, 33, 41, 50], radii: [], stageR: [] } };
      for (let s = 1; s <= 50; s++) { K.castleStage(s, {}, null); out.meta.stageR.push(C.outerR()); }
      for (let bi = 0; bi < out.meta.stages.length; bi++) {
        for (let m = 0; m <= 4; m++) {
          K.castleStage(out.meta.stages[bi], { walls: 8 + m, stakes: 8 + m }, null);
          if (!m) out.meta.radii.push(C.outerR());
          C.order = [0, 1, 2, 3, 4, 5, 6, 7]; C.rebuildPerim(true);
          const root = new KX.T.Object3D(); root.name = 'perim';
          C.sec.forEach((sc, j) => { if (!sc.mesh) return; const n = XC.split({ children: [sc.mesh].concat(sc.mesh.children) }, 'wall_' + j);
            for (const ch of n.children.slice()) { ch.name = 'wall_' + j + '_' + ch.name; root.add(ch); } });
          const sp = C.perimG.children.find(o => !C.sec.some(sc => sc.mesh === o)); if (sp) { const m2 = new KX.T.Mesh(sp.geometry, sp.material); m2.name = 'spikes'; root.add(m2); }
          out.files[`perim_${bi}_${m}`] = await XC.glb(root);
        }
      }
      return out;
    }).catch(e => ({ err: String(e) }));
    if (r.err) console.log('\nperim FAIL', r.err.slice(0, 300));
    else { for (const k in r.files) save(k + SUF, r.files[k]); fs.writeFileSync(`${OUT}/perim${SUF}.json`, JSON.stringify(r.meta)); console.log('\nperim', Object.keys(r.files).length); }
  }
  // ---- the keep's weapon (Castle.rebuildWeapon): keep_<tree>_<stage>_<p2>.glb, nodes weapon > base, head > head_mesh, cradle > cradle_mesh
  // (head turns with the aim's yaw, cradle pitches; tesla has no cradle). Stages: 6 (tier I), 16 (II crude), 20, 26, 36, 46 (V); p2 =
  // the tier II card ('a' signature / 'b' alternative), which changes the build. keep.json: tubes, len, muzzleLen, orbY per file.
  if (want('keep')) {
    const r = await p.evaluate(async () => {
      const C = K.Castle, out = { files: {}, meta: {} };
      for (const tree of ['gun', 'tesla', 'throne']) for (const s of [6, 16, 20, 26, 36, 46]) for (const p2 of s >= 16 ? ['a', 'b'] : ['a']) {
        K.castleStage(s, {}, tree); C.P.keep.picks = { [tree]: { 2: p2, 3: 'a', 4: 'a', 5: 'a' } }; C.rebuildWeapon();
        const W = C.weapon; if (!W) continue;
        const g = new KX.T.Object3D(); g.name = 'weapon';
        const base = W.children.find(o => o.isMesh); if (base) { const m = new KX.T.Mesh(base.geometry, base.material); m.name = 'base'; g.add(m); }
        const hd = W.userData.head, H = new KX.T.Object3D(); H.name = 'head'; H.position.copy(hd.position); g.add(H);
        const hm = hd.children.find(o => o.isMesh); if (hm) { const m = new KX.T.Mesh(hm.geometry, hm.material); m.name = 'head_mesh'; H.add(m); }
        const cr = W.userData.cradle; let ud = {};
        if (cr) { const Cn = new KX.T.Object3D(); Cn.name = 'cradle'; Cn.position.copy(cr.position); H.add(Cn); const cm = cr.userData.mesh; const m = new KX.T.Mesh(cm.geometry, cm.material); m.name = 'cradle_mesh'; m.position.copy(cm.position); Cn.add(m); ud = { tubes: cr.userData.tubes, len: cr.userData.len, ballista: !!cr.userData.ballista }; }
        // anything else on the head (the spire's orb, coils) rides along
        hd.children.filter(o => o !== hm && o !== cr).forEach((o, i) => { if (o.isMesh) { const m = new KX.T.Mesh(o.geometry, o.material); m.name = 'head_extra' + i; m.position.copy(o.position); m.quaternion.copy(o.quaternion); m.scale.copy(o.scale); H.add(m); } });
        W.children.filter(o => o !== base && o !== hd).forEach((o, i) => { if (o.isMesh) { const m = new KX.T.Mesh(o.geometry, o.material); m.name = 'extra' + i; m.position.copy(o.position); m.quaternion.copy(o.quaternion); g.add(m); } });
        const key = `keep_${tree}_${s}_${p2}`;
        out.files[key] = await XC.glb(g);
        out.meta[key] = Object.assign({ muzzleLen: C.muzzleLen, orbY: C.orbY || null, ww: C.weaponWorld() && null }, ud);
      }
      return out;
    }).catch(e => ({ err: String(e) }));
    if (r.err) console.log('\nkeep FAIL', r.err.slice(0, 300));
    else { for (const k in r.files) save(k + SUF, r.files[k]); fs.writeFileSync(`${OUT}/keep${SUF}.json`, JSON.stringify(r.meta)); console.log('\nkeep', Object.keys(r.files).length); }
  }
  // ---- the Castle Dragon boon (Boons.dragonBuild, batch 51): dragon.glb, meshes part_0 (head) .. part_17 (body, tail last); the legs
  // ride their body part as children leg_<k> (Boons.fly paddles them). dragon.json: seg (each part's size), leg phases.
  if (want('boons')) {
    const r = await p.evaluate(async () => {
      const D = K.B47.Boons.dragonBuild(), g = new KX.T.Object3D(); g.name = 'dragon';
      D.parts.forEach((m, i) => {
        const q = new KX.T.Mesh(m.geometry, m.material); q.name = 'part_' + i; g.add(q);
        m.children.forEach(c => { const L = D.legs.findIndex(l => l.m === c); const lm = new KX.T.Mesh(c.geometry, c.material); lm.name = 'leg_' + L; lm.position.copy(c.position); lm.scale.copy(c.scale); q.add(lm); });
      });
      D.g.parent && D.g.parent.remove(D.g);
      return { glb: await XC.glb(g), meta: { seg: D.seg, legs: D.legs.map(l => l.ph) } };
    }).catch(e => ({ err: String(e) }));
    if (r.err) console.log('\nboons FAIL', r.err.slice(0, 300));
    else { save('dragon', r.glb, r.meta); console.log('\nboons dragon'); }
  }
  // ---- the works cannon on its turntable ----
  if (want('guns')) {
    const r = await p.evaluate(async () => {
      const C = K.Castle, out = {};
      for (const [nm, s] of [['gun_farm_1', 1], ['gun_farm_2', 6], ['gun_farm_3', 12], ['gun_epic', 30]]) {
        K.castleStage(s, { cannon: 1 }, null); C.cannonGeo = null; C.ensureCannonMeshes();
        const m = new KX.T.Mesh(C.cannonGeo, K.MAT.get('spin')); m.name = 'gun'; const g = new KX.T.Object3D(); g.name = nm; g.add(m);
        out[nm] = await XC.glb(g);
      }
      return out;
    });
    for (const k in r) save(k + SUF, r[k]); console.log('\nguns', Object.keys(r).length);
  }
  console.log('\ndone'); await b.close();
})();
