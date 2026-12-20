// Exports every campaign map's world, as V6.2's World.build(MAPS[i]) makes it, for the Godot World autoload.
// usage: node export_world.js <godotRoot> [mapIndex ...]
// Writes, per map id:  assets/world/<id>/world.glb  (terrain, far rings, ridges, water, plot pads, bridges, banners, volcano...)
//                      assets/world/<id>/world.json (plots, bridges, rivers + levels, lakes, rocks, gates, prop instances, V6.2 nav routes)
//                      assets/world/<id>/h_core.bin (World.H: float32 225x225, CORE grid -112..112 step 1)
//                      assets/world/<id>/h_far.bin  (World.hFar on a 4 m grid, 320x320 from -640: the hFarC cache, filled)
// and once per region:  assets/world/props/<region>/<kind>[@far].glb  (the tree / rock / grass geometries the props instance)
//                      assets/world/<id>/terrain.bin, far_N.bin (the ground meshes as grids: float32 heights nC*nC, then RGBA8
//                      colour (sRGB, alpha = mud); -1e9 = no vertex. Godot rebuilds them exactly like World._gridGeometry)
// Node names in world.glb say what each mesh is: ridge_N (unlit
// vertex colour), water (gets the water shader), pad_N, sigil (the plot glyph, once), static_N (bridges, banners, volcano).
const fs = require('fs'); const { open } = require('./lib');
const OUT = process.argv[2], ONLY = process.argv.slice(3).map(Number);
(async () => {
  const { b, p } = await open({ exporter: true }); await p.addScriptTag({ path: __dirname + '/conv.js' });
  await p.evaluate(() => { window.K = window.__ks; window.X = window.KX; });
  const n = await p.evaluate(() => K.MAPS.length), done = new Set();
  for (let i = 0; i < n; i++) {
    if (ONLY.length && !ONLY.includes(i)) continue;
    const r = await p.evaluate(async (i) => {
      const W = K.World, T = X.T, m = K.MAPS[i];
      const f32 = a => { const u = new Uint8Array(a.buffer, a.byteOffset, a.byteLength); let s = ''; for (let k = 0; k < u.length; k += 0x8000) s += String.fromCharCode.apply(null, u.subarray(k, k + 0x8000)); return btoa(s); };
      W.build(m);
      const meadow = K.B46 && K.B46.Meadow ? K.B46.Meadow.mesh : null;
      const root = new T.Object3D(); root.name = m.id;
      const padOf = new Map(); W.plots.forEach((pl, k) => { padOf.set(pl.pad, 'pad_' + k); padOf.set(pl.ring, 'ring'); padOf.set(pl.sigil, 'sigil'); });
      // a ground mesh back to its grid: heights (float32) + colour (sRGB rgb, mud in alpha) per grid vertex; '-1e9' = no vertex
      const sr = v => Math.round(255 * (v <= 0.0031308 ? 12.92 * Math.max(0, v) : Math.min(1, 1.055 * Math.pow(v, 1 / 2.4) - 0.055)));
      const gridOf = (o) => { const A = o.geometry.attributes, P = A.position.array, C = A.color.array, F = A.pbr.array;
        let x0 = 1e9, x1 = -1e9; for (let v = 0; v < P.length; v += 3) { x0 = Math.min(x0, P[v]); x1 = Math.max(x1, P[v]); }
        let S = 1e9; for (let v = 3; v < Math.min(P.length, 3000); v += 3) { const d = Math.abs(P[v] - P[v - 3]); if (d > 1e-3) S = Math.min(S, d); }
        const nC = Math.round((x1 - x0) / S) + 1, H = new Float32Array(nC * nC).fill(-1e9), Cl = new Uint8Array(nC * nC * 4);
        for (let v = 0; v < P.length / 3; v++) { const i = Math.round((P[v * 3] - x0) / S), j = Math.round((P[v * 3 + 2] - x0) / S), k = j * nC + i;
          H[k] = P[v * 3 + 1]; Cl[k * 4] = sr(C[v * 3]); Cl[k * 4 + 1] = sr(C[v * 3 + 1]); Cl[k * 4 + 2] = sr(C[v * 3 + 2]); Cl[k * 4 + 3] = Math.round(255 * Math.min(1, F[v * 3 + 2])); }
        return { name: o === W.terrain ? 'terrain' : 'far_' + nf++, x0, S, nC, rough: F[0], ground: o.material === W.terrain.material, shadow: o.receiveShadow, h: f32(H), c: f32(Cl) }; };
      const grids = [];
      const props = [], skipped = []; let nf = 0, nr = 0, ns = 0, sigil = false;
      for (const o of W.group.children) {
        if (o === W.sky) { skipped.push('sky'); continue; }
        if (o.isInstancedMesh) continue;   // props, below
        if (o.geometry && o.geometry.attributes.iOff) { skipped.push('meadow'); continue; }
        if (!o.isMesh) { skipped.push(o.type); continue; }
        let name;
        if (o === W.terrain || o.name === 'far') { grids.push(gridOf(o)); continue; }   // rebuilt in Godot from the grids
        if (W.water.includes(o)) name = 'water';
        else if (padOf.has(o)) { name = padOf.get(o); if (name === 'ring') continue; if (name === 'sigil') { if (sigil) continue; sigil = true; } }
        else if (o.material && o.material.isMeshBasicMaterial && !o.geometry.attributes.pbr) name = 'ridge_' + nr++;
        else name = 'static_' + ns++;
        const c = X.conv(o); c.name = name; if (name === 'sigil') c.position.set(0, 0, 0);
        root.add(c);
      }
      const glb = await X.glb(root);
      // prop instances: [x, y, z, rotY, scale] (the matrix V6.2 composes), and their geometry once per region
      const geos = {};
      for (const pr of W.props) {
        const far = !pr.mesh.castShadow && pr.type !== 'grass';   // V6.2's '<kind>@far' meshes: light trees, no shadow
        const pts = pr.pts.map(([x, z, rot, sc]) => [+x.toFixed(3), +(W.heightAt(x, z) - 0.05).toFixed(3), +z.toFixed(3), +rot.toFixed(4), +sc.toFixed(4)]);
        props.push({ kind: pr.type, far, shadow: pr.mesh.castShadow, flora: pr.mesh.material.name || '', pts, _g: pr.mesh.geometry.uuid });
        geos[pr.mesh.geometry.uuid] = pr.mesh.geometry;
      }
      const propGlb = {};
      for (const q of props) { const key = q.kind + (q.far ? '@far' : ''); q.key = key; if (!propGlb[key]) propGlb[key] = await X.glb(X.fromGeo(geos[q._g], key)); delete q._g; }
      // heights
      
      const NF = 320, far = new Float32Array(NF * NF);
      for (let j = 0; j < NF; j++) for (let k = 0; k < NF; k++) far[j * NF + k] = W.hFar(-640 + k * 4, -640 + j * 4);
      const meta = {
        id: m.id, index: i, region: m.region, seed: m.seed, waterY: W.waterY, castleH: W.castleH, gw: W.gw, gh: W.gh,
        plots: W.plots.map(pl => ({ x: pl.x, z: pl.z, y: pl.y, lvl: pl.lvl, open: pl.open, post: pl.post })),
        posts: (() => { const all = K.B38.plotLayout(W, m, 16); return all.slice(W.plots.length).map(q => [q[0], q[1]]); })(),
        bridges: W.bridges.map(br => ({ x: br.x, z: br.z, ax: br.ax, az: br.az, half: br.half, hw: br.hw, y: br.y, river: W.rivers.indexOf(br.river) })),
        rivers: W.rivers.map(rv => ({ n: rv.n, d: rv.d, a1: rv.a1, f1: rv.f1, p1: rv.p1, a2: rv.a2, f2: rv.f2, p2: rv.p2, w: rv.w, t0: rv.t0, dt: rv.dt, wl: Array.from(rv.wl || [], v => +v.toFixed(3)) })),
        lakes: W.lakes, groves: m.groves || [], rocks: m.rocks || [], rockSolids: W.rockSolids || [],
        spawns: m.spawns, gates: m.gates, gateRoutes: W.gateRoutes,
        routes: W.paths.length ? K.Nav.build(W).map(rt => ({ si: rt.si, extN: rt.extN, pts: rt.pts.map(q => [+q[0].toFixed(3), +q[1].toFixed(3)]) })) : [],
        navMs: K.Nav.ms, props, skipped, grids: grids.map(g => ({ name: g.name, x0: g.x0, S: g.S, nC: g.nC, rough: g.rough, ground: g.ground, shadow: g.shadow })),
      };
      return { glb, propGlb, meta, core: f32(W.H), far: f32(far), grids };
    }, i);
    const d = `${OUT}/assets/world/${r.meta.id}`; fs.mkdirSync(d, { recursive: true });
    fs.writeFileSync(`${d}/world.glb`, Buffer.from(r.glb, 'base64'));
    fs.writeFileSync(`${d}/h_core.bin`, Buffer.from(r.core, 'base64'));
    fs.writeFileSync(`${d}/h_far.bin`, Buffer.from(r.far, 'base64'));
    for (const g of r.grids) fs.writeFileSync(`${d}/${g.name}.bin`, Buffer.concat([Buffer.from(g.h, 'base64'), Buffer.from(g.c, 'base64')]));
    fs.writeFileSync(`${d}/world.json`, JSON.stringify(r.meta));
    const pd = `${OUT}/assets/world/props/${r.meta.region}`; fs.mkdirSync(pd, { recursive: true });
    for (const [k, g] of Object.entries(r.propGlb)) if (!done.has(r.meta.region + k)) { fs.writeFileSync(`${pd}/${k}.glb`, Buffer.from(g, 'base64')); done.add(r.meta.region + k); }
    console.log(i, r.meta.id, r.meta.region, 'glb', (Buffer.from(r.glb, 'base64').length / 1e6).toFixed(2) + 'MB', 'props', r.meta.props.map(q => q.key + ':' + q.pts.length).join(' '), 'skip', r.meta.skipped.join(','));
  }
  await b.close();
})();
