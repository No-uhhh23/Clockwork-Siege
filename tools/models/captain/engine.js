// The captain's modelling engine (runs inside the V6.2 page after kit.js, see ../build_captain.js): soft-blended solids meshed at any
// fineness (HERO.Field), one skin with smooth joints, baked shade. Everything is in the model's space: metres, +Z his front, +X his left,
// ground at 0. Bodies and clothes are sculpted with the arms held out (the A-pose, TH) so armpits and shoulders come out right, then
// folded back to the bones' rest pose; his skin's bind pose does the reverse.
window.HERO = (() => {
  const X = window.__ksx, { MB, THREE, lerp, clamp, mulberry32, TAU, shade, mixHex } = X, V = HD.V, ss = HD.smooth;
  const H = { TH: 0.82 };
  // what a surface is made of (UV2.y): shaders/ks_captain.gdshader gives each its own grain and sheen
  const K = H.K = { plain: 0, skin: 1, cloth: 2, silk: 3, lacquer: 4, iron: 5, gold: 6, leather: 7, hair: 8, straw: 9, eye: 10, cord: 11, wood: 12, steel: 13, wheel: 14, stone: 15 };
  const sr = (x) => x <= 0.0031308 ? 12.92 * Math.max(0, x) : Math.min(1, 1.055 * Math.pow(x, 1 / 2.4) - 0.055);
  const hex = H.hex = (c) => { const n = parseInt(c.slice(1), 16); return [(n >> 16 & 255) / 255, (n >> 8 & 255) / 255, (n & 255) / 255]; };
  // a material: [colour, roughness, metal, glow, kind]
  H.mat = { skin: c => [c, 0.52, 0, 0, K.skin], cloth: c => [c, 0.9, 0, 0, K.cloth], silk: c => [c, 0.62, 0, 0, K.silk], lacq: c => [c, 0.24, 0.05, 0, K.lacquer], iron: (c, r = 0.42) => [c, r, 0.9, 0, K.iron],
    gold: (c = '#dd9a3e', r = 0.27) => [c, r, 1, 0.03, K.gold], leather: c => [c, 0.68, 0, 0, K.leather], hair: c => [c, 0.62, 0, 0, K.hair], straw: c => [c, 0.9, 0, 0, K.straw], cord: c => [c, 0.8, 0, 0, K.cord], wood: c => [c, 0.6, 0, 0, K.wood], glow: (c, e = 1.8) => [c, 0.4, 0, e, K.plain], plain: (c, r = 0.6) => [c, r, 0, 0, K.plain], eye: c => [c, 0.08, 0, 0, K.eye] };

  // ------------------------------------------------------------------------------------------------ solids
  const rotM = (r) => new THREE.Matrix4().makeRotationFromEuler(new THREE.Euler(r[0], r[1], r[2])).transpose().elements;
  class Field {
    constructor(k = 0.02) { this.P = []; this.k = k; this.fr = null; this.km = 1; this.disp = null; this.dispR = 0; }
    // work in a frame (a Matrix4): the arm's or the head's own space
    frame(m) { this.fr = m ? { inv: m.clone().invert().elements, m: m.elements } : null; return this; }
    add(f, c, r, o = {}) {
      let g = f, ctr = c; const fr = this.fr;
      if (fr) { const e = fr.inv, m = fr.m; g = (x, y, z) => f(e[0] * x + e[4] * y + e[8] * z + e[12], e[1] * x + e[5] * y + e[9] * z + e[13], e[2] * x + e[6] * y + e[10] * z + e[14]); ctr = [m[0] * c[0] + m[4] * c[1] + m[8] * c[2] + m[12], m[1] * c[0] + m[5] * c[1] + m[9] * c[2] + m[13], m[2] * c[0] + m[6] * c[1] + m[10] * c[2] + m[14]]; }
      this.P.push({ f: g, c: ctr, r, k: (o.k ?? this.k) * (o.cut ? 1 : this.km), cut: !!o.cut, tag: o.tag || 0, asym: !!o.asym }); return this;
    }
    ell(c, r, rot, o) { if (rot && !Array.isArray(rot)) { o = rot; rot = null; } const [a, b, d] = r.map(v => Math.max(0.0015, v)), R = Math.max(a, b, d), mn = Math.min(a, b, d), q = rot ? rotM(rot) : null;
      return this.add((x, y, z) => { x -= c[0]; y -= c[1]; z -= c[2]; if (q) { const u = q[0] * x + q[4] * y + q[8] * z, v = q[1] * x + q[5] * y + q[9] * z; z = q[2] * x + q[6] * y + q[10] * z; x = u; y = v; } const k0 = Math.sqrt(x * x / (a * a) + y * y / (b * b) + z * z / (d * d)), k1 = Math.sqrt(x * x / (a * a * a * a) + y * y / (b * b * b * b) + z * z / (d * d * d * d)); return k1 < 1e-9 ? -mn : k0 * (k0 - 1) / k1; }, c, R, o); }
    cap(a, b, ra, rb = ra, o) { const dx = b[0] - a[0], dy = b[1] - a[1], dz = b[2] - a[2], L = dx * dx + dy * dy + dz * dz || 1; return this.add((x, y, z) => { const t = clamp(((x - a[0]) * dx + (y - a[1]) * dy + (z - a[2]) * dz) / L, 0, 1), u = x - a[0] - dx * t, v = y - a[1] - dy * t, w = z - a[2] - dz * t; return Math.sqrt(u * u + v * v + w * w) - ra - (rb - ra) * t; }, [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2], Math.sqrt(L) / 2 + Math.max(ra, rb), o); }
    // a limb through points with radii, [kx, kz] flattening
    limb(pts, rs, o) { for (let i = 0; i < pts.length - 1; i++) this.cap(pts[i], pts[i + 1], rs[i], rs[i + 1], o); return this; }
    box(c, h, r, rot, o) { const q = rot ? rotM(rot) : null; return this.add((x, y, z) => { x -= c[0]; y -= c[1]; z -= c[2]; if (q) { const u = q[0] * x + q[4] * y + q[8] * z, v = q[1] * x + q[5] * y + q[9] * z; z = q[2] * x + q[6] * y + q[10] * z; x = u; y = v; } const a = Math.abs(x) - h[0] + r, b = Math.abs(y) - h[1] + r, d = Math.abs(z) - h[2] + r; return Math.hypot(Math.max(a, 0), Math.max(b, 0), Math.max(d, 0)) + Math.min(Math.max(a, b, d), 0) - r; }, c, Math.hypot(...h), o); }
    // distance over a list of parts (this.P or a block's own)
    ev(L, x, y, z) {
      let d = 1; const ax = Math.abs(x);
      for (let i = 0; i < L.length; i++) { const p = L[i], e = p.f(p.asym ? x : ax, y, z), k = p.k;
        if (p.cut) { const q = k > 0 ? Math.max(k - Math.abs(-e - d), 0) / k : 0; d = Math.max(d, -e) + q * q * k * 0.25; } else { const q = k > 0 ? Math.max(k - Math.abs(e - d), 0) / k : 0; d = Math.min(d, e) - q * q * k * 0.25; } }
      return d;
    }
    at(x, y, z) { let d = this.ev(this.P, x, y, z); if (this.disp && Math.abs(d) < 0.05) d += this.disp(x, y, z, d); return d; }
    grad(x, y, z, e = 0.002) { const a = this.at(x + e, y, z) - this.at(x - e, y, z), b = this.at(x, y + e, z) - this.at(x, y - e, z), c = this.at(x, y, z + e) - this.at(x, y, z - e), l = Math.hypot(a, b, c) || 1; return [a / l, b / l, c / l]; }
    // surface nets over the box lo..hi; clip(x, y, z) false drops a face. Blocks far from the surface are skipped, and each block only asks the solids near it.
    mesh(cell, lo, hi, clip) {
      const S = 8, n = [0, 1, 2].map(i => Math.ceil((hi[i] - lo[i]) / cell / S) * S + 1), [nx, ny, nz] = n, D = new Float32Array(nx * ny * nz).fill(1), I = (i, j, k) => i + nx * (j + ny * k), BR = S * cell * 0.87, lists = new Map(), dR = this.dispR;
      for (let bk = 0; bk < nz - 1; bk += S) for (let bj = 0; bj < ny - 1; bj += S) for (let bi = 0; bi < nx - 1; bi += S) {
        const cx = lo[0] + (bi + S / 2) * cell, cy = lo[1] + (bj + S / 2) * cell, cz = lo[2] + (bk + S / 2) * cell, d0 = this.ev(this.P, cx, cy, cz); if (Math.abs(d0) > BR * 1.7 + dR) { if (d0 < 0) for (let k = bk; k <= bk + S; k++) for (let j = bj; j <= bj + S; j++) for (let i = bi; i <= bi + S; i++) if (D[I(i, j, k)] === 1) D[I(i, j, k)] = -1; continue; }
        const L = this.P.filter(p => { const dc = Math.hypot((p.asym ? cx : Math.abs(cx)) - p.c[0], cy - p.c[1], cz - p.c[2]) - p.r; return p.cut ? dc < BR + p.k + 0.01 : dc < BR + Math.max(0, d0) + p.k + 0.03 + dR; }); lists.set(bi + ',' + bj + ',' + bk, L);
        for (let k = bk; k <= bk + S; k++) for (let j = bj; j <= bj + S; j++) for (let i = bi; i <= bi + S; i++) { const x = lo[0] + i * cell, y = lo[1] + j * cell, z = lo[2] + k * cell; let d = this.ev(L, x, y, z); if (this.disp && Math.abs(d) < 0.05) d += this.disp(x, y, z, d); D[I(i, j, k)] = d; }
      }
      const vi = new Int32Array(D.length).fill(-1), P = [], N = [], F = [], c = new Float32Array(8);
      for (let k = 0; k < nz - 1; k++) for (let j = 0; j < ny - 1; j++) for (let i = 0; i < nx - 1; i++) {
        let m = 0; for (let q = 0; q < 8; q++) { c[q] = D[I(i + (q & 1), j + (q >> 1 & 1), k + (q >> 2))]; if (c[q] < 0) m |= 1 << q; } if (m === 0 || m === 255) continue;
        let sx = 0, sy = 0, sz = 0, w = 0; for (let a = 0; a < 8; a++) for (const ax of [1, 2, 4]) { const b = a | ax; if (b === a || (c[a] < 0) === (c[b] < 0)) continue; const t = c[a] / (c[a] - c[b]); sx += (a & 1) + (ax === 1 ? t : 0); sy += (a >> 1 & 1) + (ax === 2 ? t : 0); sz += (a >> 2) + (ax === 4 ? t : 0); w++; }
        const L = lists.get((i - i % S) + ',' + (j - j % S) + ',' + (k - k % S)); if (!L) continue;
        const f = (x, y, z) => { let d = this.ev(L, x, y, z); if (this.disp && Math.abs(d) < 0.05) d += this.disp(x, y, z, d); return d; }, e = Math.min(0.0025, cell * 0.45);
        let p = [lo[0] + (i + sx / w) * cell, lo[1] + (j + sy / w) * cell, lo[2] + (k + sz / w) * cell], g;
        const gr = () => { const a = f(p[0] + e, p[1], p[2]) - f(p[0] - e, p[1], p[2]), b = f(p[0], p[1] + e, p[2]) - f(p[0], p[1] - e, p[2]), h = f(p[0], p[1], p[2] + e) - f(p[0], p[1], p[2] - e), l = Math.hypot(a, b, h) || 1; return [a / l, b / l, h / l]; };
        for (let q = 0; q < 2; q++) { g = gr(); const d = clamp(f(...p), -cell * 0.6, cell * 0.6) * 0.9; p = [p[0] - g[0] * d, p[1] - g[1] * d, p[2] - g[2] * d]; }
        vi[I(i, j, k)] = P.length; P.push(p); N.push(gr());
      }
      const st = [1, nx, nx * ny];
      for (let k = 1; k < nz - 1; k++) for (let j = 1; j < ny - 1; j++) for (let i = 1; i < nx - 1; i++) { const q = I(i, j, k), d0 = D[q]; for (let a = 0; a < 3; a++) { const d1 = D[q + st[a]]; if ((d0 < 0) === (d1 < 0)) continue; const u = st[(a + 1) % 3], v = st[(a + 2) % 3], f = [vi[q], vi[q - u], vi[q - u - v], vi[q - v]]; if (f[0] < 0 || f[1] < 0 || f[2] < 0 || f[3] < 0) continue;
        if (d0 >= 0) f.reverse();
        const e02 = V(...P[f[0]]).distanceToSquared(V(...P[f[2]])), e13 = V(...P[f[1]]).distanceToSquared(V(...P[f[3]])); if (e02 <= e13) F.push([f[0], f[1], f[2]], [f[0], f[2], f[3]]); else F.push([f[1], f[2], f[3]], [f[1], f[3], f[0]]); } }
      if (!clip) return { P, N, F };
      // cut along the clip's own line (found by halving), not along the cells: clean hems and armholes
      const on = P.map(p => clip(...p)), cut = new Map(), G = [], mid = (a, b) => { const key = Math.min(a, b) + ',' + Math.max(a, b); if (cut.has(key)) return cut.get(key); let i = on[a] ? a : b, o = i === a ? b : a, t0 = 0, t1 = 1; const at = t => P[i].map((q, e) => lerp(q, P[o][e], t)); for (let k = 0; k < 7; k++) { const t = (t0 + t1) / 2; if (clip(...at(t))) t0 = t; else t1 = t; } P.push(at(t0)); N.push(N[i].map((q, e) => lerp(q, N[o][e], t0))); cut.set(key, P.length - 1); return P.length - 1; };
      for (const t of F) { const n = t.filter(i => on[i]).length; if (n === 3) G.push(t); else if (n) { const q = []; for (let e = 0; e < 3; e++) { const a = t[e], b = t[(e + 1) % 3]; if (on[a]) q.push(a); if (on[a] !== on[b]) q.push(mid(a, b)); } for (let e = 1; e < q.length - 1; e++) G.push([q[0], q[e], q[e + 1]]); } }
      const id = new Map(), P2 = [], N2 = []; for (const t of G) for (let e = 0; e < 3; e++) { let q = id.get(t[e]); if (q === undefined) { q = P2.length; id.set(t[e], q); P2.push(P[t[e]]); N2.push(N[t[e]]); } t[e] = q; }
      return { P: P2, N: N2, F: G };
    }
  }
  H.Field = Field;

  // ------------------------------------------------------------------------------------------------ the skin being built
  // bones: { name: [x, y, z] } in the rest pose; A(name) turns a rest-pose point of the arm chain into the A-pose
  class Skin {
    constructor(bones, order) { this.b = bones; this.order = order; this.idx = Object.fromEntries(order.map((n, i) => [n, i])); this.P = []; this.N = []; this.C = []; this.M = []; this.G = []; this.R = []; this.S = []; this.F = []; this.FL = []; this.FT = []; this.slot = 'body';
      this.mA = {}; for (const n of order) { const sd = n === 'sodes.0' || n === 'sodes.1', s = sd ? (bones[n][0] < 0 ? -1 : 1) : n.startsWith('armR') ? -1 : n.startsWith('armL') ? 1 : 0; this.mA[n] = new THREE.Matrix4(); if (s) { const o = sd ? bones[n] : bones[(s < 0 ? 'armR' : 'armL') + '.up']; this.mA[n].makeTranslation(o[0], o[1], o[2]).multiply(new THREE.Matrix4().makeRotationZ(s * H.TH * (sd ? 0.55 : 1))).multiply(new THREE.Matrix4().makeTranslation(-o[0], -o[1], -o[2])); } } }
    blend(w) { const e = new Float64Array(16); let t = 0; for (const [n, k] of w) t += k; for (const [n, k] of w) { const m = this.mA[n].elements; for (let i = 0; i < 16; i++) e[i] += m[i] * k / t; } return new THREE.Matrix4().fromArray(e); }
    vert(p, n, m, w, wave, rp) { if (!(Math.abs(p[0] + p[1] + p[2] + n[0] + n[1] + n[2]) < 99)) throw new Error('not a number in ' + JSON.stringify([p, n, w])); let sum = 0; w = w.filter(q => q[1] > 0.004).sort((a, b) => b[1] - a[1]).slice(0, 4); for (const q of w) sum += q[1]; w = w.map(q => [this.idx[q[0]], q[1] / sum]); this.P.push(p); this.N.push(n); this.C.push(m); this.S.push(w); this.G.push(wave || 0); this.R.push(rp || null); return this.P.length - 1; }
    // a sculpted mesh made in the A-pose: weigh(p) -> [[bone, k]...], paint(p, n) -> material (its colour may be [r, g, b] 0..1)
    sculpt(M, weigh, paint, o = {}) {
      const base = this.P.length, nm = new THREE.Matrix3(), v = V();
      M.P.forEach((p, i) => { const w = weigh(p), m = this.blend(w).invert(), q = v.set(...p).applyMatrix4(m).toArray(); nm.setFromMatrix4(m); const n = v.set(...M.N[i]).applyMatrix3(nm).normalize().toArray(); this.vert(q, n, paint(p, M.N[i]), w, o.wave ? o.wave(p) : 0); });
      for (const f of M.F) { this.F.push([base + f[0], base + f[1], base + f[2]]); this.FL.push(o.hide === false ? 0 : 1); }
      return this;
    }
    // faces whose corner passes f are never dropped as hidden (nostrils are dark, not holes)
    keep(f) { this.F.forEach((t, i) => { if (this.FL[i] && f(this.P[t[0]])) this.FL[i] = 0; }); return this; }
    // kit work (an MB) in a bone's own space: rigid on it, or weigh(p) in rest space. kinds come from the materials (see H.use)
    kit(B, bone, o = {}) {
      if (!B.P.length) return this; const at = o.at || this.b[bone], mx = o.mirror ? -1 : 1, g = B.P.length / 3, key = new Map(), ids = [];
      for (let i = 0; i < g; i++) {
        const a = i * 3, p = [B.P[a] * mx + at[0], B.P[a + 1] + at[1], B.P[a + 2] + at[2]], n = [B.N[a] * mx, B.N[a + 1], B.N[a + 2]], k = [...p.map(v => Math.round(v * 2e4)), ...n.map(v => Math.round(v * 40)), ...[0, 1, 2].map(c => Math.round(B.C[a + c] * 400)), Math.round(B.F[a] * 50), Math.round(B.F[a + 2] * 20), B.PT[i]].join(',');
        let j = key.get(k); if (j === undefined) { const m = [[sr(B.C[a]), sr(B.C[a + 1]), sr(B.C[a + 2])], B.F[a], B.F[a + 1], B.F[a + 2], B.PT[i] < 0 ? 0 : B.PT[i]]; j = this.vert(p, n, m, o.weigh ? o.weigh(p, n) : [[bone, 1]], o.wave ? o.wave(p, n) : 0, o.rp ? o.rp(p) : null); key.set(k, j); } ids.push(j);
      }
      for (let i = 0; i < g; i += 3) if (ids[i] !== ids[i + 1] && ids[i + 1] !== ids[i + 2] && ids[i] !== ids[i + 2]) { this.F.push(mx < 0 ? [ids[i], ids[i + 2], ids[i + 1]] : [ids[i], ids[i + 1], ids[i + 2]]); this.FL.push(0); } return this;
    }
    // which gear slot the faces made since the last call belong to (body, head, legs, banner): each becomes a mesh of its own, so that a
    // helmet can sit on any armour. by(centre) may pick the slot face by face
    tag(slot, by) { for (let i = this.FT.length; i < this.F.length; i++) { const f = this.F[i]; this.FT.push(by ? by([0, 1, 2].map(c => (this.P[f[0]][c] + this.P[f[1]][c] + this.P[f[2]][c]) / 3)) : slot); } return this; }
    // shade baked in the A-pose, hidden skin and cloth cut away; returns the finished geometry, or with o.slots { slot: geometry }
    finish(o = {}) {
      const n = this.F.length, soup = new Float32Array(n * 9), sn = new Float32Array(n * 9), pb = new Float32Array(n * 9), v = V(), nm = new THREE.Matrix3(), AP = [], AN = [], nameOf = this.order;
      this.P.forEach((p, i) => { const m = this.blend(this.S[i].map(([b, k]) => [nameOf[b], k])); AP.push(v.set(...p).applyMatrix4(m).toArray()); nm.setFromMatrix4(m); AN.push(v.set(...this.N[i]).applyMatrix3(nm).normalize().toArray()); });
      this.F.forEach((f, t) => { for (let q = 0; q < 3; q++) for (let c = 0; c < 3; c++) { soup[t * 9 + q * 3 + c] = AP[f[q]][c]; sn[t * 9 + q * 3 + c] = AN[f[q]][c]; } for (let q = 0; q < 3; q++) pb[t * 9 + q * 3 + 2] = this.C[f[q]][3]; });
      const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(soup, 3)); g.setAttribute('normal', new THREE.BufferAttribute(sn, 3)); g.setAttribute('pbr', new THREE.BufferAttribute(pb, 3));
      const tol = HD.tol, bake = (g) => { HD.tol = 0.0012; HD.bakeAO(g, { dist: o.dist || 0.16, rays: o.rays || 24 }); HD.tol = tol; return g.attributes.ao.array; }; const a = bake(g), ao = new Float32Array(this.P.length).fill(1);
      this.F.forEach((f, t) => { for (let q = 0; q < 3; q++) ao[f[q]] = a[t * 3 + q]; });
      // a slot hides and shades itself only: what lies under another slot's piece must look right without it too (half the shade stays)
      if (o.slots) { this.tag('body'); for (const sl of new Set(this.FT)) { const T = []; this.FT.forEach((s, t) => { if (s === sl) T.push(t); }); const g2 = new THREE.BufferGeometry(); for (const [k, src] of [['position', soup], ['normal', sn], ['pbr', pb]]) { const b = new Float32Array(T.length * 9); T.forEach((t, i) => b.set(src.subarray(t * 9, t * 9 + 9), i * 9)); g2.setAttribute(k, new THREE.BufferAttribute(b, 3)); } const a2 = bake(g2); T.forEach((t, i) => { for (let q = 0; q < 3; q++) { const v = this.F[t][q], own = a2[i * 3 + q]; ao[v] = own < 0.075 ? own : Math.max(0.08, own * 0.5 + 0.5 * Math.min(own, a[t * 3 + q])); } }); } }
      if (o.ao) for (let i = 0; i < ao.length; i++) ao[i] = o.ao(this.P[i], ao[i]);   // (a shade that must not be there, e.g. an eye's on lids that can close)
      if (this.bare) for (const i of this.bare) ao[i] = Math.max(ao[i], 0.7);   // (a wrist, inside the sleeve only while it is straight)
      const pack = (sl) => {
      const keep = this.F.filter((f, t) => (!sl || this.FT[t] === sl) && !(this.FL[t] && ao[f[0]] < 0.075 && ao[f[1]] < 0.075 && ao[f[2]] < 0.075)), map = new Int32Array(this.P.length).fill(-1), ord = []; let idx = new Uint32Array(keep.length * 3);
      keep.forEach((f, t) => { for (let q = 0; q < 3; q++) { let j = map[f[q]]; if (j < 0) { j = map[f[q]] = ord.length; ord.push(f[q]); } idx[t * 3 + q] = j; } });
      // fewer triangles where the shape is plain: positions within a third of a millimetre, creases, colours and materials kept
      if (o.err !== 0) {
        const nv = ord.length, ps = new Float32Array(nv * 3), at = new Float32Array(nv * 9), lk = new Uint8Array(nv); ord.forEach((s, i) => { const M = this.C[s], c = Array.isArray(M[0]) ? M[0] : (M.rgb ||= hex(M[0])); ps.set(this.P[s], i * 3); at.set([...this.N[s], ...c, M[4], M[3], ao[s]], i * 9); if (this.G[s]) lk[i] = 1; });
        const [ix] = MeshoptSimplifier.simplifyWithAttributes(idx, ps, 3, at, 9, [0.35, 0.35, 0.35, 0.5, 0.5, 0.5, 2, 1, 0.12], lk, 0, o.err || 0.00045, ['ErrorAbsolute']);
        const mp = new Int32Array(nv).fill(-1), o2 = []; idx = Uint32Array.from(ix, v => { if (mp[v] < 0) { mp[v] = o2.length; o2.push(ord[v]); } return mp[v]; }); ord.length = 0; for (const s of o2) ord.push(s);
      }
      { const [mp] = MeshoptEncoder.reorderMesh(idx, true, true), o2 = []; ord.forEach((s, i) => { o2[mp[i]] = s; }); ord.length = 0; for (const s of o2) ord.push(s); }   // neighbours side by side (idx is renumbered in place): draws and packs better
      const m = ord.length, A = { position: new Float32Array(m * 3), normal: new Float32Array(m * 3), color: new Float32Array(m * 4), uv: new Float32Array(m * 2), uv2: new Float32Array(m * 2), uv3: new Float32Array(m * 2), uv4: new Float32Array(m * 2), skinIndex: new Uint16Array(m * 4), skinWeight: new Float32Array(m * 4) };
      ord.forEach((s, i) => { const M = this.C[s], c = Array.isArray(M[0]) ? M[0] : (M.rgb ||= hex(M[0])); A.position.set(this.P[s], i * 3); A.normal.set(this.N[s], i * 3); A.color.set([...c.map(x => clamp(x, 0, 1)), clamp(ao[s], 0, 1)], i * 4); A.uv.set([M[1], M[2]], i * 2); A.uv2.set([M[3], M[4]], i * 2); const rp = this.R[s] || this.P[s]; A.uv3.set([rp[0], rp[1]], i * 2); A.uv4.set([rp[2], this.G[s]], i * 2); this.S[s].forEach(([b, k], q) => { A.skinIndex[i * 4 + q] = b; A.skinWeight[i * 4 + q] = k; }); });
      // rounded where nobody can see it (0.12 mm, a weight's 1/255): the packed files come out far smaller
      const snap = (a, q) => { for (let i = 0; i < a.length; i++) a[i] = Math.round(a[i] * q) / q; }; snap(A.position, 4096); snap(A.uv, 64); snap(A.uv2, 64); 
      for (let i = 0; i < A.skinWeight.length; i += 4) { let big = i, sum = 0; for (let k = i; k < i + 4; k++) { const w = Math.round(A.skinWeight[k] * 255); A.skinWeight[k] = w / 255; if (!w) A.skinIndex[k] = 0; sum += w; if (A.skinWeight[k] > A.skinWeight[big]) big = k; } A.skinWeight[big] += (255 - sum) / 255; }
      const out = new THREE.BufferGeometry(); for (const [k, s] of Object.entries({ position: 3, normal: 3, color: 4, uv: 2, uv2: 2, uv3: 2, uv4: 2, skinIndex: 4, skinWeight: 4 })) out.setAttribute(k, new THREE.BufferAttribute(A[k], s)); out.setIndex(new THREE.BufferAttribute(idx, 1)); out.userData.ksConv = true; out.userData.cut = n - keep.length; return out;
      };
      return o.slots ? Object.fromEntries([...new Set(this.FT)].map(s => [s, pack(s)])) : pack();
    }
  }
  H.Skin = Skin;
  // an MB whose materials carry their kind: B.use(H.mat.gold())
  H.mb = () => { const B = new MB(); B.use = function (m) { this.mat([Array.isArray(m[0]) ? '#' + m[0].map(v => Math.round(clamp(v, 0, 1) * 255).toString(16).padStart(2, '0')).join('') : m[0], m[1], m[2], m[3]]); this.setPart(m[4]); return this; }; const rv = B.revolve; B.revolve = function (p, n, q) { return rv.call(this, q && q.open && p[0][1] > p[p.length - 1][1] ? p.slice().reverse() : p, n, q); }; return B; };
  // value noise, 3D
  const hs = (x, y, z) => { let h = Math.imul(x | 0, 374761393) ^ Math.imul(y | 0, 668265263) ^ Math.imul(z | 0, 2147483647 / 3 | 0); h = Math.imul(h ^ h >>> 13, 1274126177); return ((h ^ h >>> 16) >>> 0) / 4294967295; };
  H.noise = (x, y, z) => { const i = Math.floor(x), j = Math.floor(y), k = Math.floor(z), u = ss(0, 1, x - i), v = ss(0, 1, y - j), w = ss(0, 1, z - k); return lerp(lerp(lerp(hs(i, j, k), hs(i + 1, j, k), u), lerp(hs(i, j + 1, k), hs(i + 1, j + 1, k), u), v), lerp(lerp(hs(i, j, k + 1), hs(i + 1, j, k + 1), u), lerp(hs(i, j + 1, k + 1), hs(i + 1, j + 1, k + 1), u), v), w); };
  H.mix = (a, b, t) => [0, 1, 2].map(i => lerp(a[i], b[i], clamp(t, 0, 1)));
  return H;
})();
