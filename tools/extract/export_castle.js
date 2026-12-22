// Exports the castle's looks from V6.2 (section 20 CASTLE): every relic stage 1..50, the castle works' dressing, the cannon
// turntables, the outer wall sections and the spike ring, and the keep weapons. GLBs go to <outDir>/castle/ (NOT the Godot project:
// tools/castle_pack.gd turns them into compressed Godot scenes in assets/castle/, ~5x smaller than the GLBs).
// usage: node export_castle.js <outDir> [stages|works|perim|guns|keep|boons|asc|gold|banners ...] [--ash]
//   stage_<s>.glb       nodes body (shapes + spin parts), kit (the castle kit's shapes), kit_det (its fine relief, hidden on low tiers)
//   stage_<s>.json      wallH, top, weaponAt, shrine, vents, pillars, gates, keepSpec, wr, S, k, cannons (works slots), sniper windows
//   works_<s>.glb       meshes <piece>_body / _kit / _kit_det per works piece: cannon_1..6 (timber platforms, tiers 1-2), bell, forge, shrine_1..4, gate_1..5,
//                       treasury_1, treasury_3, hall_2 (each shows when the castle has that many levels of the work)
//   perim_<b>_<m>.glb   the outer wall's 8 sections + the spike ring at stage bucket b (see perim.json), material / grade m 0..4
//   gun_farm_<L>.glb / gun_epic.glb   the works cannon on its turntable (Castle.ensureCannonMeshes)
const fs = require('fs'); const { openCastle } = require('../castle/open');   // V6.2's page with the HD castle kit (tools/castle/) in it
const OUT = process.argv[2] + '/castle', ARGS = process.argv.slice(3), ASH = ARGS.includes('--ash');
const CATS = ARGS.filter(a => !a.startsWith('--')); const want = c => !CATS.length || CATS.includes(c);
const SUF = ASH ? '_ash' : '';
(async () => {
  fs.mkdirSync(OUT, { recursive: true });
  const { b, p } = await openCastle();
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
          const some = m => !m.geometry.index || m.geometry.index.count > 0;
          if (o.userData.spinY) continue;   // the relics over the shrine: Godot draws them from assets/models/relics
          const det = o.children.find(c => c.userData.kitDet);
          if (det) { if (some(o)) take(o, 'kit'); if (some(det)) take(det, 'kit_det'); } else if (!some(o)) continue; else take(o, bi++ ? 'body' + bi : 'body');
        }
        return root;
      },
      // an MB build (with a kit) as { body, kit, kit_det }
      // share: { } to fill with the shared pieces it copies (left out of its own meshes, like a stage's)
      piece(name, fn, s, share) {
        const B = new K.MB(); B.kd = new window.KitB(s || 1); if (share) window.PREC = true; fn(B); window.PREC = null;
        const g = new T.Group(); const geo = B.geometry(true);
        if (geo.attributes.position && geo.attributes.position.count) g.add(new T.Mesh(geo, K.MAT.get('castle')));
        if (B.kd.n) g.add(B.kd.mesh('castleK'));
        if (share) Object.assign(share, window.stripKit(g));
        return this.split(g, name);
      },
      async glb(o) { return KX.glb(KX.conv(o)); },
    };
  }, ASH);
  // ---- the castle kit's prototypes (KitB.proto: a turret, a gatehouse, the keep... made once, copied in under a matrix) are NOT
  // merged into each stage's kit mesh: they go once into kitp.glb (node p_<id> with kit / kit_det meshes) and every stage lists its
  // copies (stage_<s>.json "protos": {id: [[m0..m8 rows, tx, ty, tz], ...]}, in the stage kit mesh's frame). castle_pack.gd draws them
  // as MultiMeshes over shared mesh resources: the same piece is stored once for all 50 stages.
  await p.evaluate(() => {
    const KB = window.KitB, P0 = KB.prototype.proto;
    window.PLIB = {}; window.PREC = null;
    window.PID = key => { let h = 2166136261; for (let i = 0; i < key.length; i++) { h ^= key.charCodeAt(i); h = Math.imul(h, 16777619); } return (h >>> 0).toString(16); };
    // the copy is made as in V6.2 and its vertex/index ranges noted on the kit; only the stage kit's copies are later cut out of it
    // (stripKit), so pieces nested in other pieces and copies in other kits (walls, works) stay as they are
    KB.prototype.proto = function (B, key, W, gen) {
      if (!window.PREC) return P0.call(this, B, key, W, gen);
      const o = this.n, a = this.I0.length, b = this.I1.length;
      P0.call(this, B, key, W, gen);
      const p = KB.cache.get(key), id = window.PID(key); window.PLIB[id] = p; const use = (window.PUSE = window.PUSE || {})[key] = window.PUSE[key] || { shapes: p.I0.length / 3, relief: p.I1.length / 3, copies: 0 }; use.copies++;
      (this._prec = this._prec || []).push({ id, M: this.M.slice(), o, n: p.n, a, ae: this.I0.length, b, be: this.I1.length });
    };
    const M0 = KB.prototype.mesh;
    KB.prototype.mesh = function (kind) { const m = M0.call(this, kind); m.userData.kb = this; return m; };
    // the stage kit mesh without its proto copies -> { id: [M, ...] }
    window.stripKit = group => {
      const out = {};
      for (const o of group.children) {
        const kb = o.userData && o.userData.kb; if (!kb || !kb._prec || !kb._prec.length) continue;
        const R = kb._prec, cut = new Uint8Array(kb.n), map = new Int32Array(kb.n);
        for (const r of R) { cut.fill(1, r.o, r.o + r.n); (out[r.id] = out[r.id] || []).push(r.M); }
        let m = 0; for (let i = 0; i < kb.n; i++) map[i] = cut[i] ? -1 : m++;
        const sub = (I, key) => { const keep = new Uint8Array(I.length); keep.fill(1); for (const r of R) keep.fill(0, r[key], r[key === 'a' ? 'ae' : 'be']); const J = []; for (let i = 0; i < I.length; i++) if (keep[i]) J.push(map[I[i]]); return J; };
        const t = { n: m, P: new Float32Array(m * 3), N: new Float32Array(m * 3), C: new Float32Array(m * 3), F: new Float32Array(m * 3), I0: sub(kb.I0, 'a'), I1: sub(kb.I1, 'b'), A: kb.A ? [] : null };
        for (let i = 0; i < kb.n; i++) if (map[i] >= 0) for (const k of ['P', 'N', 'C', 'F']) for (let c = 0; c < 3; c++) t[k][map[i] * 3 + c] = kb[k][i * 3 + c];
        if (t.A) for (let i = 0; i < kb.n; i++) if (map[i] >= 0) t.A[map[i]] = kb.A[i];
        if (t.I0.some(v => v < 0) || t.I1.some(v => v < 0)) throw new Error('stripKit: an index still points into a cut copy');
        const g = KB.prototype.geometry.call(t); o.geometry = g;
        const det = o.children.find(c => c.userData.kitDet);
        if (det) { const d = new KX.T.BufferGeometry(); for (const k in g.attributes) d.setAttribute(k, g.attributes[k]); d.setIndex(new KX.T.BufferAttribute(Uint32Array.from(t.I1), 1)); det.geometry = d; }
      }
      return out;
    };
  });
  const save = (name, b64, meta) => { fs.writeFileSync(`${OUT}/${name}.glb`, Buffer.from(b64, 'base64')); if (meta) fs.writeFileSync(`${OUT}/${name}.json`, JSON.stringify(meta)); };
  // ---- stages + works ----
  const SL = process.env.STAGES ? process.env.STAGES.split(',').map(Number) : [...Array(50).keys()].map(i => i + 1);
  for (const s of SL) { if (!(want('stages') || want('works'))) break;
    const r = await p.evaluate(async ([s, doStage, doWorks]) => {
      const C = K.Castle; window.PREC = doStage; K.castleStage(s, {}, null); window.PREC = null; const protos = doStage ? window.stripKit(C.group) : null;
      const out = {};
      const k = C._k, rk = C._S / k, info = C.info;
      if (doStage) {
        const sn = []; for (let n = 0; n < 16; n++) { const w = C.sniperWin(n); sn.push(w ? { a: w.a, x: w.x, y: w.y, z: w.z, mx: w.mx, my: w.my, mz: w.mz } : null); }
        out.stage = await XC.glb(XC.split(C.group, 'stage_' + s));
        // cannon slots (works 'cannon'): what addWorks records, for 6 cannons
        C.P.works = { cannon: 6 }; const B0 = new K.MB(); B0.kd = new window.KitB(1); B0.push().s(k); C.addWorks(B0, info, { rk }); B0.pop();
        out.meta = { stage: s, tier: C.level, wallH: C.wallH, top: C.top, weaponAt: C.weaponAt, shrine: info.shrine.map(v => v * k), shrineLocal: info.shrine,
          vents: C.vents, pillars: C.pillars, gates: C.gateAngles, keepSpec: C.keepSpec || null, wr: C._wr, S: C._S, k, rk, base: info.base || 0,
          cannons: C.cannons.map(c => ({ x: c.x, y: c.y, z: c.z, yaw: c.yaw })), snipers: sn, forgePos: null, protos };
        C.P.works = { forge: 1 }; const B1 = new K.MB(); B1.kd = new window.KitB(1); B1.push().s(k); C.addWorks(B1, info, { rk }); B1.pop(); out.meta.forgePos = C.forgePos;
        C.P.works = {};
      }
      if (doWorks) {
        const W = new KX.T.Object3D(), wp = {}; W.name = 'works_' + s;
        const add = (name, works) => { const n = XC.piece(name, B => { C.P.works = works; B.push().s(k); C.addWorks(B, info, { rk }); B.pop(); }, 900 + s, wp[name] = {}); for (const ch of n.children.slice()) { ch.name = name + '_' + ch.name; W.add(ch); } };
        if (C.level < 3) for (let i = 1; i <= 6; i++) add('cannon_' + i, { cannon: i });
        add('bell', { bell: 1 }); add('forge', { forge: 1 });
        for (let i = 1; i <= 4; i++) add('shrine_' + i, { shrine: i });
        for (let i = 1; i <= 5; i++) add('gate_' + i, { gate: i });
        add('treasury_1', { treasury: 1 }); add('treasury_3', { treasury: 3 }); add('hall_2', { hall: 2 });
        C.P.works = {};
        out.works = await XC.glb(W); out.wp = wp;
      }
      return out;
    }, [s, want('stages'), want('works')]);
    if (r.stage) save('stage_' + s + SUF, r.stage, r.meta);
    if (r.works) { save('works_' + s + SUF, r.works); fs.writeFileSync(`${OUT}/works_${s}.protos.json`, JSON.stringify(r.wp)); }   // which shared pieces each work copies
    process.stdout.write(s + ' ');
  }
  // ---- outer wall + spike ring: V6.2's own rebuildPerim with every section standing, at 7 stages (the ring widens with the stage) ----
  // perim_<b>_<m>.glb: nodes wall_<j>_body/kit/kit_det for the 8 sections (j = sector, angle j*45 deg), spikes (all 8 sections merged;
  // the packer splits it by sector). m = wall material / spike grade 0..4 (works walls / stakes = 8 + m).
  if (want('perim')) {
    const r = await p.evaluate(async (BK) => {   // PERIM=0,3: only those radius buckets, and perim.json is left as it is
      const C = K.Castle, out = { files: {}, meta: { stages: [1, 17, 33, 50], radii: [], stageR: [] } };
      if (!BK) for (let s = 1; s <= 50; s++) { K.castleStage(s, {}, null); out.meta.stageR.push(C.outerR()); }
      for (let bi = 0; bi < out.meta.stages.length; bi++) {
        if (BK && !BK.includes(bi)) continue;
        for (let m = 0; m <= 4; m++) {
          K.castleStage(out.meta.stages[bi], { walls: 8 + m, stakes: 8 + m }, null);
          if (!m) out.meta.radii.push(C.outerR());
          C.order = [0, 1, 2, 3, 4, 5, 6, 7]; window.PREC = true; C.rebuildPerim(true); window.PREC = null; const share = {};
          const root = new KX.T.Object3D(); root.name = 'perim';
          C.sec.forEach((sc, j) => { if (!sc.mesh) return; const pr = window.stripKit(sc.mesh); if (j) return; share.wall_0 = pr;   /* the other sections are turned copies of this one */ const n = XC.split({ children: [sc.mesh].concat(sc.mesh.children) }, 'wall_' + j);
            for (const ch of n.children.slice()) { ch.name = 'wall_' + j + '_' + ch.name; root.add(ch); } });
          const sp = C.perimG.children.find(o => !C.sec.some(sc => sc.mesh === o)); if (sp) { const m2 = new KX.T.Mesh(sp.geometry, sp.material); m2.name = 'spikes'; root.add(m2); }
          out.files[`perim_${bi}_${m}`] = await XC.glb(root); (out.protos = out.protos || {})[`perim_${bi}_${m}`] = share;
        }
      }
      return out;
    }, process.env.PERIM ? process.env.PERIM.split(',').map(Number) : null).catch(e => ({ err: String(e) }));
    if (r.err) console.log('\nperim FAIL', r.err.slice(0, 300));
    else { for (const k in r.files) { save(k + SUF, r.files[k]); fs.writeFileSync(`${OUT}/${k}.protos.json`, JSON.stringify(r.protos[k])); } if (!process.env.PERIM) fs.writeFileSync(`${OUT}/perim${SUF}.json`, JSON.stringify(r.meta)); console.log('\nperim', Object.keys(r.files).length); }
  }
  if (want('stages') || want('works') || want('perim')) {   // the prototypes the stages, works and outer walls copied, once each
    const r = await p.evaluate(async () => {
      const root = new KX.T.Object3D(); root.name = 'kitp'; let n = 0;
      for (const id in window.PLIB) { const m = window.PLIB[id].mesh('castleK'), g = new KX.T.Group(); g.add(m); const node = XC.split(g, 'p_' + id); root.add(node); n++; }
      return { glb: await XC.glb(root), n, use: window.PUSE };
    });
    save('kitp' + SUF, r.glb); console.log('\nkit prototypes', r.n);
    if (process.env.COSTS) for (const [k, u] of Object.entries(r.use).sort((a, b) => (b[1].shapes + b[1].relief) * b[1].copies - (a[1].shapes + a[1].relief) * a[1].copies).slice(0, 30)) console.log(k.slice(0, 60).padEnd(60), 'shapes', u.shapes, 'relief', u.relief, 'x', u.copies);
  }
  // ---- the keep's weapon (Castle.rebuildWeapon): keep_<tree>_<stage>_<p2>.glb, nodes weapon > base, head > head_mesh, cradle > cradle_mesh
  // (head turns with the aim's yaw, cradle pitches; tesla has no cradle). Stages: 6 (tier I), 16 (II crude), 20, 26, 36, 46 (V); p2 =
  // the tier II card ('a' signature / 'b' alternative), which changes the build. keep.json: tubes, len, muzzleLen, orbY per file.
  if (want('keep')) {
    await p.evaluate(() => CK.near(true));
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
    await p.evaluate(() => CK.near(true));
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
  // ---- the ascension parts (Castle.ascPart) and the workshop's sky artillery (SkyMissiles), in their OWN frame (+z = out over the
  // field, k = 1): Godot places them at Castle.asc_slot() and scales by k. asc.glb holds one node per variant (each with body / kit /
  // kit_det meshes): gun0_farm<1..3>, gun0_epic<gunL> (battlement gun), gun1_farm<n> / gun1_epic<gunL> (port gun, scale = slot sc),
  // gun2_win, gun2_nest_farm / gun2_nest_epic / gun2_nest_brass, turret, fire, fire_great, fire_ground, fire_ground_great, rod, iron
  // (one closed port plate), ward_<wl>_<v> (a crystal on its plinth, turned for a = 0.2: Godot turns it by -(a - 0.2)),
  // sky_<treb|mortar|missile> (the frame / rack), sky_arm, sky_barrel, sky_stone. gold_<s>.glb (stages 1..50): gold_0..gold_7 in the
  // castle's frame (gold_4 = the lanterns of ONE gate at angle pi/2: Godot turns a copy to each gate).
  await p.evaluate(() => CK.near(false));
  if (want("asc") || want("asc_only") || want("gold")) {   // 'gold': only the golden roofs (gold_<s>, honours STAGES)
    const r = await p.evaluate(async ([doAsc, doGold, SL]) => {
      const C = K.Castle, out = {}, T = KX.T, GUNL = [1, 4, 6, 9, 10, 11];
      const root = new T.Object3D(); root.name = 'asc';
      const put = (name, fn) => { CK.near(true); const n = XC.piece(name, fn, 800); CK.near(false); if (n.children.length) root.add(n); };
      const slot0 = C.ascSlot, gl0 = C.gunL, or0 = C.outerR, wo0 = C.wardOrder, gy0 = K.World.groundY;
      let S = {};
      C.ascSlot = () => Object.assign({ a: Math.PI / 2, x: 0, z: 0, R: 0, y: 0, face: 0, sc: 1, sec: -1, outer: false, row: 0 }, S);
      const lvStage = { 1: 1, 2: 5, 3: 11, 4: 20 };
      const at = (lv) => { K.castleStage(lvStage[lv], {}, null); C._k = 1; C._S = 1; };
      for (const L of [1, 2, 3]) {
        at(L); C.gunL = () => 1;
        S = { row: 0 }; put('gun0_farm' + L, B => C.ascPart(B, 'gun', 0));
        S = { row: 1, face: 0, sc: 1 }; put('gun1_farm' + L, B => C.ascPart(B, 'gun', 0));
      }
      at(4);
      for (const g of GUNL) {
        C.gunL = () => g;
        S = { row: 0 }; put('gun0_epic' + g, B => C.ascPart(B, 'gun', 0));
        S = { row: 1, face: 0, sc: 1 }; put('gun1_epic' + g, B => C.ascPart(B, 'gun', 0));
      }
      C.gunL = () => 1; S = { row: 2, win: true, x: 0, y: 0, z: 0 }; put('gun2_win', B => C.ascPart(B, 'gun', 0));
      S = { row: 2 }; put('gun2_nest_epic', B => C.ascPart(B, 'gun', 0));
      C.gunL = () => 13; put('gun2_nest_brass', B => C.ascPart(B, 'gun', 48));
      at(1); C.gunL = () => 1; put('gun2_nest_farm', B => C.ascPart(B, 'gun', 0));
      at(4); C.gunL = gl0;
      S = { outer: true }; put('turret', B => C.ascPart(B, 'turret', 0));
      for (const [nm, lv, gr] of [['fire', 1, false], ['fire_great', 6, false], ['fire_ground', 1, true], ['fire_ground_great', 6, true]]) {
        C.P.asc.fire = lv; S = { outer: true, ground: gr }; put(nm, B => C.ascPart(B, 'fire', 0));
      }
      S = { outer: true }; put('rod', B => C.ascPart(B, 'rod', 0));
      put('iron', B => { B.push(); C.portFrame(B, 1, false); B.mat('steel').push().t(0, -0.75, 0.3).rx(Math.PI / 2).cone(0.12, 0.55, 5).pop(); B.pop(); });
      // the ward's crystals: four sizes, six cuts each (slot s = 8 + 2v picks the cut); the channel and strands are drawn in Godot
      K.World.groundY = () => C.y; C.outerR = () => -2.4 + 1e-3;
      for (const wl of [1, 4, 7, 10]) for (let v = 0; v < 6; v++) {
        C.P.asc.ward = wl; const N = C.wardN(), s = 8 + 2 * v; C.wardOrder = () => { const o = []; o[s] = 0; return o; };
        put(`ward_${wl}_${v}`, B => C.wardPart(B, 1 + v));
      }
      C.wardOrder = wo0; C.outerR = or0; K.World.groundY = gy0; C.ascSlot = slot0;
      // the sky artillery: frame/rack, the swinging arm, the mortar barrel, the stone in the sling
      const SM = K.SkyMissiles || (Object.values(K).find(v => v && v.SkyMissiles) || {}).SkyMissiles;
      if (SM) {
        put('sky_treb', B => SM.buildTreb(B)); put('sky_mortar', B => SM.buildMortarBed(B)); put('sky_missile', B => SM.buildRack(B));
        put('sky_arm', B => SM.buildArm(B)); put('sky_barrel', B => SM.buildBarrel(B));
      }
      if (doAsc) out.asc = await XC.glb(root);
      // the golden roofs, stage by stage (they sit on the keep's top and the wall's crown)
      if (doGold) for (const st of SL) {
        K.castleStage(st, {}, null); C.P.asc.gold = 8;
        const g = new T.Object3D(); g.name = 'gold_' + st;
        const ga0 = C.gateAngles;
        for (let i = 0; i < 8; i++) {
          C.gateAngles = i === 4 ? [Math.PI / 2] : ga0;
          // the crest (6, 7) is the same at every stage but for its size and height: built in its own frame, so the packer stores it once
          const own = i >= 6, k = C._k, top = C.top;
          const n = XC.piece('gold_' + i, B => { if (own) B.push().s(1 / k).t(0, -top, 0); C.ascPart(B, 'gold', i); if (own) B.pop(); }, 800);
          if (own) { n.position.y = top; n.scale.setScalar(k); }
          if (n.children.length) g.add(n);
        }
        C.gateAngles = ga0;
        out['gold_' + st] = await XC.glb(g);
      }
      return out;
    }, [want("asc") || want("asc_only"), want("asc") || want("gold"), SL]).catch(e => ({ err: String(e) + (e.stack || '') }));
    if (r.err) console.log('\nasc FAIL', r.err.slice(0, 600));
    else { for (const k in r) save(k + SUF, r[k]); console.log('\nasc', Object.keys(r).length); }
  }
  // ---- the nobori banners along the castle wall (Castle.bannerGeo, batch 8): banners.glb, nodes ban_0..ban_3 (white, red, indigo,
  // gold: banners 0-15, 16-31, 32-47, 48-63), each one banner in its own frame at k = 1 (+z out, the pole at the origin)
  if (want('banners')) {
    const r = await p.evaluate(async () => {
      const C = K.Castle, T = KX.T, root = new T.Object3D(); root.name = 'banners';
      K.castleStage(1, {}, null);
      const ba0 = C.bannerAt; C.bannerAt = () => Math.PI / 2; C._S = 0.1 / 8.4; C._k = 1; C.wallH = -0.45;
      for (let c = 0; c < 4; c++) {
        const m = C.bannerGeo(c * 16, c * 16 + 1), g = new T.Object3D(); g.name = 'ban_' + c;
        const q = new T.Mesh(m.geometry, m.material); q.name = 'body'; g.add(q); root.add(g);
      }
      C.bannerAt = ba0;
      return { glb: await XC.glb(root) };
    }).catch(e => ({ err: String(e) }));
    if (r.err) console.log('\nbanners FAIL', r.err.slice(0, 300)); else { save('banners', r.glb); console.log('\nbanners'); }
  }
  // ---- the works cannon on its turntable ----
  if (want('guns')) {
    await p.evaluate(() => CK.near(true));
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
