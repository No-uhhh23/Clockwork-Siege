// Exports V6.2's first-person rig (FPV, batch 28/35/47) for Godot: assets/models/fpv/
//   arms.glb          both arms as built for his look: R/L > up, fore, hand (palm + finger joints). The fingers and
//                     thumbs are V6.2's skinTube surfaces, exported as real skinned meshes: each hand's joints become bones under a root
//                     bone `hroot` (fingers f<i>_<j>, thumb t0/t1), with V6.2's per-vertex joint weights, so Godot curls them on the GPU.
//   w_<key>.glb       the weapon as FPV builds it (key = TPA_KEYS: bow musket mini1 mini sling slingshot chistera mortar rocket javelin
//                     arquebus longgun ...). Nodes: g (the weapon, rig space) and ex (loose parts), parts named after FPV's W.p keys.
//   thr_<id>.glb      the throwable held in the hand (shuriken kunai horoku chakram thunder fuuma).
// usage: node export_fpv.js <outDir>
const fs = require('fs'); const { open } = require('./lib');
const OUT = process.argv[2];
(async () => {
  const { b, p } = await open({ exporter: true }); await p.addScriptTag({ path: __dirname + '/conv.js' });
  await p.evaluate(() => { window.K = window.__ks; window.X = window.KX; window.FPV = K.B37.FPV; FPV.init(); });
  fs.mkdirSync(OUT, { recursive: true });
  const save = async (name, js, arg) => {
    const r = await p.evaluate(async ([js, arg]) => { const f = eval(js); const o = f(arg); const c = X.conv(o.obj); const glb = await X.glb(c); return { glb, meta: o.meta }; }, [js, arg]);
    const buf = Buffer.from(r.glb, 'base64'); fs.writeFileSync(`${OUT}/${name}.glb`, buf);
    if (r.meta && Object.keys(r.meta).length) fs.writeFileSync(`${OUT}/${name}.json`, JSON.stringify(r.meta));
    return buf.length;
  };
  // ---------------- the arms
  const ARMS = `(stage) => {
    const T = X.T, C = K.Captain; C.parts = null; C.stage = stage; FPV.arms = null; FPV.buildArms();
    const root = new T.Object3D(); root.name = 'fpv_arms';
    const meta = { arm: { up: 0.36, fore: 0.32 }, hk: {} };
    for (const s of ['R', 'L']) {
      const a = FPV.arms[s], side = new T.Object3D(); side.name = s; root.add(side);
      a.up.name = 'up'; a.fore.name = 'fore'; a.hand.name = 'hand';
      for (const o of [a.up, a.fore, a.hand]) { o.parent && o.parent.remove(o); side.add(o); }
      meta.hk[s] = a.hk;
      // joints -> bones under one root bone; the skin tubes -> SkinnedMeshes on them
      const hand = a.hand, hroot = new T.Bone(); hroot.name = 'hroot'; hand.add(hroot);
      const toBone = (g, name, par) => { const bn = new T.Bone(); bn.name = name; bn.position.copy(g.position); bn.quaternion.copy(g.quaternion); par.add(bn);
        for (const ch of [...g.children]) { if (ch.isMesh) continue; } g.parent && g.parent.remove(g); return bn; };
      const fb = a.fingers.map((segs, i) => { let par = hroot; return segs.map((sg, j) => (par = toBone(sg, 'f' + i + '_' + j, par))); });
      const t0 = a.thumb[0], t1 = a.thumb[1];
      t0.updateMatrix(); const t0m = t0.matrix.clone();
      const tb0 = toBone(t0, 't0', hroot), tb1 = toBone(t1, 't1', tb0);
      hand.updateMatrixWorld(true);
      a.skins.forEach((Kk, n) => {
        const thumb = n === 4, bones = thumb ? [tb0, tb1] : [hroot].concat(fb[n]);
        const geo = Kk.geo.clone(); if (thumb) geo.applyMatrix4(t0m);   // the thumb's surface was built in t0 space: into hand space
        const nv = geo.attributes.position.count, si = new Uint16Array(nv * 4), sw = new Float32Array(nv * 4);
        for (let v = 0; v < nv; v++) for (let f = 0; f < 4; f++) { si[v * 4 + f] = f < bones.length ? f : 0; sw[v * 4 + f] = f < bones.length ? Kk.W[v * 4 + f] : 0; }
        geo.setAttribute('skinIndex', new T.Uint16BufferAttribute(si, 4)); geo.setAttribute('skinWeight', new T.Float32BufferAttribute(sw, 4));
        const sm = new T.SkinnedMesh(geo, Kk.mesh.material); sm.name = thumb ? 'thumb' : 'finger' + n;
        Kk.mesh.parent && Kk.mesh.parent.remove(Kk.mesh);
        hand.add(sm); hand.updateMatrixWorld(true); sm.bind(new T.Skeleton(bones));
      });
    }
    return { obj: root, meta };
  }`;
  let bytes = 0;
  bytes += await save('arms', ARMS, 5);   // the look is the same at every stage today (it follows his gear, not his stage)
  console.log('arms 10', (bytes / 1e6).toFixed(1) + 'MB');
  // ---------------- the weapons
  const keys = await p.evaluate(() => { const T = K.B35.TPA_KEYS || K.TPA_KEYS; const s = new Set(); for (const k in T) for (const v of T[k]) s.add(v); s.add('yumi'); s.add('volley'); s.add('spear'); return [...s]; });
  const WEAP = `(k) => {
    const T = X.T; FPV.W = null; const W = FPV.buildWeapon(k);
    const root = new T.Object3D(); root.name = 'fpv_' + k;
    for (const [n, v] of Object.entries(W.p)) { if (v && v.isObject3D && !v.name) v.name = n;
      else if (v && typeof v === 'object' && !Array.isArray(v)) for (const [n2, v2] of Object.entries(v)) if (v2 && v2.isObject3D && !v2.name) v2.name = n + '_' + n2; }   // limbU.pv -> limbU_pv, R.bar -> R_bar
    if (W.gL) W.gL.name = 'gL';
    W.g.name = 'g'; W.ex.name = 'ex'; W.g.parent && W.g.parent.remove(W.g); W.ex.parent && W.ex.parent.remove(W.ex); root.add(W.g); root.add(W.ex);
    const meta = {}; for (const [n, v] of Object.entries(W.p)) { if (v == null) continue; if (typeof v === 'number') meta[n] = v; else if (v.isVector3) meta[n] = [v.x, v.y, v.z];
      else if (v.tip && v.tip.isVector3) meta[n] = { tip: [v.tip.x, v.tip.y, v.tip.z], pv: [v.pv.position.x, v.pv.position.y, v.pv.position.z] };
      else if (typeof v === 'object' && !v.isObject3D) { const o = {}; for (const [n2, v2] of Object.entries(v)) if (Array.isArray(v2) && v2.every(x => typeof x === 'number')) o[n2] = v2; else if (typeof v2 === 'number') o[n2] = v2; if (Object.keys(o).length) meta[n] = o; } }
    meta.gScale = W.g.scale.x;
    return { obj: root, meta };
  }`;
  bytes = 0; const fails = [];
  for (const k of keys) { try { bytes += await save('w_' + k, WEAP, k); } catch (e) { fails.push(k + ': ' + String(e).split('\n')[0].slice(0, 140)); } }
  console.log('weapons', keys.length - fails.length + '/' + keys.length, (bytes / 1e6).toFixed(1) + 'MB', fails.join('\n  '));
  // ---------------- the throwables
  const THR = `(id) => { const T = X.T, B = new K.MB(); const g = new T.Object3D(); g.name = 'thr_' + id;
    const m = K.B47.THROW_ART.held(id, { shuriken: 0.17, kunai: 0.42, horoku: 0.19, thunder: 0.25, chakram: 0.39, fuuma: 0.6 }[id], (B, one) => one(), g, FPV.artMat); m.name = 'mesh';
    return { obj: g, meta: {} }; }`;
  for (const id of ['shuriken', 'kunai', 'horoku', 'chakram', 'thunder', 'fuuma']) { try { await save('thr_' + id, THR, id); } catch (e) { console.log('thr FAIL', id, String(e).slice(0, 140)); } }
  console.log('done'); await b.close();
})();
