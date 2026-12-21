// In-page helpers (injected): convert a three.js model built by the game into glTF-friendly meshes and export GLB.
// Vertex layout written for Godot (see scripts/render/README in the Godot project):
//   COLOR_0 = sRGB-encoded rgb, 1 (decode in the shader; 8-bit linear bands the darks) | TEXCOORD_0 = (roughness, metalness) | TEXCOORD_1 = (emissive, part)
//   TEXCOORD_2/3 = spinC.xy / spinC.zw | TEXCOORD_4/5 = spinA.xy / spinA.zw   (Godot: UV, UV2, CUSTOM0, CUSTOM1)
window.KX = (() => {
  const T = window.__ks.B30.THREE;
  const sr = (x) => x <= 0.0031308 ? 12.92 * Math.max(0, x) : Math.min(1, 1.055 * Math.pow(x, 1 / 2.4) - 0.055);
  const spinUsed = (B) => { if (!B.spinC) return false; const a = B.spinC.array, b = B.spinA.array; for (let i = 0; i < a.length; i++) if (a[i] !== 0) return true; for (let i = 0; i < b.length; i += 4) if (b[i] !== 0 || b[i+1] !== 1 || b[i+2] !== 0 || b[i+3] !== 0) return true; return false; };
  const convGeo = (g) => {
    if (g.userData.ksConv) return g;   // converted already (fromGeo, then conv on the tree): a second pass would encode the colours twice and drop the pbr
    const A = g.attributes, n = A.position.count, out = new T.BufferGeometry();
    const nonIdx = g.index ? g.toNonIndexed() : g; const B = nonIdx.attributes, m = B.position.count;
    out.setAttribute('position', new T.BufferAttribute(Float32Array.from(B.position.array), 3));
    if (B.normal) out.setAttribute('normal', new T.BufferAttribute(Float32Array.from(B.normal.array), 3));
    else { out.computeVertexNormals(); }
    const col = new Float32Array(m * 4), uv = new Float32Array(m * 2), uv2 = new Float32Array(m * 2);
    const u3 = new Float32Array(m * 2), u4 = new Float32Array(m * 2), u5 = new Float32Array(m * 2), u6 = new Float32Array(m * 2);
    const pb = B.pbr || B.pbrP, ps = pb ? pb.itemSize : 0;
    for (let i = 0; i < m; i++) {
      const c = B.color; col[i*4] = c ? sr(c.getX(i)) : 0.5; col[i*4+1] = c ? sr(c.getY(i)) : 0.5; col[i*4+2] = c ? sr(c.getZ(i)) : 0.5; col[i*4+3] = B.ao ? Math.max(0, Math.min(1, B.ao.getX(i))) : 1;   // alpha = the hero's baked AO (capBakeAO)
      uv[i*2] = pb ? pb.array[i*ps] : 0.6; uv[i*2+1] = pb ? pb.array[i*ps+1] : 0;
      uv2[i*2] = pb ? pb.array[i*ps+2] : 0; uv2[i*2+1] = B.part ? B.part.getX(i) : (ps === 4 ? pb.array[i*4+3] : -1);
      if (B.spinC) { u3[i*2] = B.spinC.getX(i); u3[i*2+1] = B.spinC.getY(i); u4[i*2] = B.spinC.getZ(i); u4[i*2+1] = B.spinC.getW(i); }
      if (B.spinA) { u5[i*2] = B.spinA.getX(i); u5[i*2+1] = B.spinA.getY(i); u6[i*2] = B.spinA.getZ(i); u6[i*2+1] = B.spinA.getW(i); } else u5[i*2+1] = 1;
    }
    out.setAttribute('color', new T.BufferAttribute(col, 4)); out.setAttribute('uv', new T.BufferAttribute(uv, 2)); out.setAttribute('uv2', new T.BufferAttribute(uv2, 2));
    if (B.skinIndex && B.skinWeight) { out.setAttribute('skinIndex', new T.BufferAttribute(Float32Array.from(B.skinIndex.array), 4)); out.setAttribute('skinWeight', new T.BufferAttribute(Float32Array.from(B.skinWeight.array), 4)); }
    if (spinUsed(B)) { out.setAttribute('uv3', new T.BufferAttribute(u3, 2)); out.setAttribute('uv4', new T.BufferAttribute(u4, 2)); out.setAttribute('uv5', new T.BufferAttribute(u5, 2)); out.setAttribute('uv6', new T.BufferAttribute(u6, 2)); }
    const w = weld(out); w.userData.ksConv = true; return w;
  };
  // weld identical vertices (every attribute equal) into an indexed mesh: ~35-50% smaller files, same triangles
  const weld = (g) => {
    const names = Object.keys(g.attributes), arrs = names.map(k => [g.attributes[k].array, g.attributes[k].itemSize]), n = g.attributes.position.count;
    const map = new Map(), idx = new Uint32Array(n), keep = []; const f = new Float32Array(1), u = new Uint32Array(f.buffer);
    for (let i = 0; i < n; i++) { let key = ''; for (const [a, s] of arrs) for (let j = 0; j < s; j++) { f[0] = a[i * s + j]; key += u[0].toString(36) + ','; }
      let v = map.get(key); if (v === undefined) { v = keep.length; map.set(key, v); keep.push(i); } idx[i] = v; }
    const out = new T.BufferGeometry();
    names.forEach((k, ai) => { const [a, s] = arrs[ai], o = new Float32Array(keep.length * s); keep.forEach((src, d) => { for (let j = 0; j < s; j++) o[d * s + j] = a[src * s + j]; }); out.setAttribute(k, new T.BufferAttribute(o, s)); });
    out.setIndex(new T.BufferAttribute(idx, 1)); return out;
  };
  const mats = new Map();
  const matFor = (src) => {
    const key = (src && src.name) || 'ks';
    if (!mats.has(key)) { const mm = new T.MeshStandardMaterial({ vertexColors: true, roughness: 1, metalness: 1, transparent: !!(src && src.transparent) }); mm.name = key; mats.set(key, mm); }
    return mats.get(key);
  };
  // Deep copy of the visible hierarchy as plain Object3D/Mesh with converted geometry; userData carries anything JSON-able.
  // A SkinnedMesh (the captain's one skin, capSkin) keeps its skeleton: the bones are re-bound to their copies after the walk.
  let skinned = null;
  const conv = (o, top = true) => {
    if (top) skinned = { map: new Map(), list: [] };
    let c;
    if (o.isSkinnedMesh && o.geometry && o.skeleton) {
      c = new T.SkinnedMesh(convGeo(o.geometry), matFor(Array.isArray(o.material) ? o.material[0] : o.material));
      skinned.list.push([c, o]);
    } else if ((o.isMesh || o.isInstancedMesh) && o.geometry && o.geometry.attributes.position && o.geometry.attributes.position.count > 0) {
      c = new T.Mesh(convGeo(o.geometry), matFor(Array.isArray(o.material) ? o.material[0] : o.material));
    } else c = new T.Object3D();
    c.name = o.name || ''; c.position.copy(o.position); c.quaternion.copy(o.quaternion); c.scale.copy(o.scale); c.visible = o.visible;
    skinned.map.set(o, c);
    for (const ch of o.children) if (!ch.isLight && !ch.isCamera && !ch.isPoints && !ch.isLine && !ch.isSprite) c.add(conv(ch, false));
    if (top) for (const [cm, om] of skinned.list) {
      const bones = om.skeleton.bones.map(b => skinned.map.get(b)); if (bones.some(b => !b)) continue;
      cm.bind(new T.Skeleton(bones, om.skeleton.boneInverses.map(m => m.clone())), om.bindMatrix.clone());
    }
    return c;
  };
  const glb = (obj) => new Promise((res, rej) => new window.GLTFExporter().parse(obj, r => {
    const u = new Uint8Array(r); let s = ''; for (let i = 0; i < u.length; i += 0x8000) s += String.fromCharCode.apply(null, u.subarray(i, i + 0x8000)); res(btoa(s)); }, rej, { binary: true, onlyVisible: false }));
  const fromGeo = (geo, name) => { const m = new T.Mesh(geo, matFor({ name: 'ks' })); m.name = name || 'mesh'; return conv(m); };
  // name unnamed Object3Ds after the keys the game's builder returned them under (bones, pivots: 'armR.fore', 'headG')
  const nameKeys = (r, pre = '', d = 0, seen = new Set()) => { if (!r || typeof r !== 'object' || d > 3 || seen.has(r)) return; seen.add(r);
    for (const [k, v] of Object.entries(r)) { if (v && v.isObject3D) { if (!v.name) v.name = pre + k; } else if (v && typeof v === 'object' && !v.isBufferGeometry && !v.isMaterial) nameKeys(v, pre + k + '.', d + 1, seen); } };
  const meta = (r) => { const o = {}; for (const [k, v] of Object.entries(r || {})) { if (v == null || typeof v === 'function' || (typeof v === 'object' && (v.isObject3D || v.isMaterial || v.isBufferGeometry))) continue;
    try { const s = JSON.stringify(v, (kk, vv) => vv && typeof vv === 'object' && (vv.isObject3D || vv.isMaterial || vv.isBufferGeometry || vv.isTexture) ? undefined : (vv && vv.isVector3 ? [vv.x, vv.y, vv.z] : vv)); if (s && s.length < 20000) o[k] = JSON.parse(s); } catch (e) {} } return o; };
  return { convGeo, conv, glb, fromGeo, nameKeys, meta, T };
})();
