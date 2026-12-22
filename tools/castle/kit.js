// The HD castle kit: V6.2's KitB (batch 46) keeps its layout (where every tile, stone and window goes); this swaps the shapes it makes for
// rounded ones and adds K.put (any tools/models/kit.js shape inside a kit piece) and baked occlusion on the shared pieces.
// Runs in the page after tools/models/kit.js. Sizes below are metres on the ground: W = this.S (kit units -> metres).
window.CK = (() => {
  const X = window.__ksx, { MB, THREE, KitB, FIN, lerp, clamp, TAU } = X, HD = window.HD, P = KitB.prototype;
  const CK = { tol: 0.013, X }, hyp = Math.hypot;
  const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];

  // ---------------------------------------------------------------- every loose shape of the castle (MB) is built smooth; size decides the roundness
  // near(true): pieces seen close up (the keep's weapons are manned by the captain, the wall's guns, the dragon) are built rounder:
  // there are few of them, and their distance meshes keep them cheap from afar
  CK.close = 1; CK.near = on => { CK.tol = on ? 0.008 : 0.013; CK.close = on ? 0.36 : 1; HD.tol = CK.tol * (on ? 1 : 1.9); };
  HD.u = 1; HD.tol = CK.tol * 1.9; HD.enable(true);   // loose pieces in the stage's own body are bigger and further off than the shared ones

  // ---------------------------------------------------------------- any MB / HD shape as part of a kit piece: fn(b) builds in the kit's own frame
  P.put = function (fn, o = {}) {
    const b = new MB(), t0 = HD.tol, u0 = HD.u; HD.tol = (o.tol || CK.tol) / this.S; HD.u = 1 / this.S;
    try { fn(b); } finally { HD.tol = t0; HD.u = u0; }
    return this.absorb(b, o.det);
  };
  // the triangles of a finished MB, added to this kit piece (det: to its fine relief, which casts no shadow and hides on Low)
  P.absorb = function (b, det) {
    if (!b.P.length) return this;
    if (b.usedSpin) throw new Error('kit piece: turning parts belong in the stage builder B, not in the kit');
    const d0 = this.det, c0 = this.c, f0 = this.f; if (det !== undefined) this.det = det;
    const n = b.P.length / 3, ids = new Int32Array(n), map = new Map(), r = v => Math.round(v * 2e4), rn = v => Math.round(v * 200);
    for (let i = 0; i < n; i++) {
      const j = i * 3, key = [r(b.P[j]), r(b.P[j + 1]), r(b.P[j + 2]), rn(b.N[j]), rn(b.N[j + 1]), rn(b.N[j + 2]), rn(b.C[j]), rn(b.C[j + 1]), rn(b.C[j + 2]), rn(b.F[j]), rn(b.F[j + 1]), rn(b.F[j + 2])].join();
      let v = map.get(key); if (v === undefined) { this.c = [b.C[j], b.C[j + 1], b.C[j + 2]]; this.f = [b.F[j], b.F[j + 1], b.F[j + 2]]; v = this.v(b.P[j], b.P[j + 1], b.P[j + 2], b.N[j], b.N[j + 1], b.N[j + 2]); map.set(key, v); } ids[i] = v;
    }
    const I = this.det ? this.I1 : this.I0; for (let i = 0; i < n; i += 3) if (ids[i] !== ids[i + 1] && ids[i + 1] !== ids[i + 2] && ids[i] !== ids[i + 2]) I.push(ids[i], ids[i + 1], ids[i + 2]);
    this.det = d0; this.c = c0; this.f = f0; return this;
  };
  // the frame (side, up, out) at p for put: fn builds with +z = out
  CK.facing = (b, p, out, s) => { const l = hyp(out[0], out[2]) || 1; return b.push().t(p[0], p[1], p[2]).ry(Math.atan2(out[0] / l, out[2] / l)).s(s); };

  // ---------------------------------------------------------------- baked occlusion on the shared pieces (COLOR.a, as on the mobs)
  const proto0 = P.proto, geo0 = P.geometry;
  CK.bakeAO = (p, dist) => {
    const I = [...p.I0, ...p.I1], n = I.length, g = new THREE.BufferGeometry(), q = new Float32Array(n * 3), N = new Float32Array(n * 3), F = new Float32Array(n * 3);
    for (let i = 0; i < n; i++) for (let c = 0; c < 3; c++) { q[i * 3 + c] = p.P[I[i] * 3 + c]; N[i * 3 + c] = p.N[I[i] * 3 + c]; F[i * 3 + c] = p.F[I[i] * 3 + c]; }
    g.setAttribute('position', new THREE.BufferAttribute(q, 3)); g.setAttribute('normal', new THREE.BufferAttribute(N, 3)); g.setAttribute('pbr', new THREE.BufferAttribute(F, 3));
    const t0 = HD.tol; HD.tol = 0.02; try { HD.bakeAO(g, { dist, rays: 20 }); } finally { HD.tol = t0; }
    const ao = g.attributes.ao.array; p.A = new Float32Array(p.n).fill(1); for (let i = 0; i < n; i++) p.A[I[i]] = ao[i];
  };
  P.proto = function (B, key, W, gen) {
    // V6.2 threw away what a piece drew with its plain builder b: keep it, so a whole house can be one shared piece
    const o = this.n, had = KitB.cache.has(key); proto0.call(this, B, key, W, (p, b) => { gen(p, b); const m = p.M, S = p.S, sc = p.sc; p.M = [1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0]; p.sc = 1; p.absorb(b, false); p.M = m; p.S = S; p.sc = sc; });
    const p = KitB.cache.get(key); if (!had && !p.A && !window.CK_NOAO) CK.bakeAO(p, 0.9 / (p.sc || 1));
    if (p.A) { this.A = this.A || []; for (let i = 0; i < p.n; i++) this.A[o + i] = p.A[i]; }
  };
  P.geometry = function () {
    const g = geo0.call(this), a = new Float32Array(this.n).fill(1);
    if (this.A) for (let i = 0; i < this.n; i++) if (this.A[i] !== undefined) a[i] = this.A[i];
    g.setAttribute('ao', new THREE.BufferAttribute(a, 1)); return g;
  };

  // ---------------------------------------------------------------- beams and boards: rubbed edges
  const obox0 = P.obox;
  P.obox = function (c, ax, ay, az, hx, hy, hz, skip, sh) {
    skip = skip || 0; const H = [hx, hy, hz], mn = Math.min(hx, hy, hz), W = this.S;
    if (mn * W < 0.028 || this.plain) return obox0.call(this, c, ax, ay, az, hx, hy, hz, skip, sh);
    const b = Math.min(mn * 0.45, 0.028 / W), A = [ax, ay, az], on = (k, s) => !(skip & (1 << (k * 2 + (s > 0 ? 1 : 0)))), id = {}, c0 = this.c, k1 = (sh === undefined ? 1 : sh);
    // corner (sx, sy, sz) as seen by face k: pulled in by b along the axes whose neighbour face is there
    const at = (k, s) => { const key = k + ',' + s; if (id[key] !== undefined) return id[key]; const q = [0, 0, 0]; for (let j = 0; j < 3; j++) q[j] = s[j] * (j === k ? H[j] : on(j, s[j]) ? H[j] - b : H[j]);
      const n = A[k].map(v => v * s[k]); return id[key] = this.v(c[0] + ax[0] * q[0] + ay[0] * q[1] + az[0] * q[2], c[1] + ax[1] * q[0] + ay[1] * q[1] + az[1] * q[2], c[2] + ax[2] * q[0] + ay[2] * q[1] + az[2] * q[2], n[0], n[1], n[2], k1); };
    for (let k = 0; k < 3; k++) for (const s of [-1, 1]) { if (!on(k, s)) continue; const u = (k + 1) % 3, w = (k + 2) % 3, C = (i, j) => { const q = [0, 0, 0]; q[k] = s; q[u] = i; q[w] = j; return at(k, q); }; this.q(C(-1, -1), C(1, -1), C(1, 1), C(-1, 1)); }
    for (let e = 0; e < 3; e++) { const k = (e + 1) % 3, u = (e + 2) % 3; for (const s of [-1, 1]) for (const t of [-1, 1]) { if (!on(k, s) || !on(u, t)) continue; const C = (f, z) => { const q = [0, 0, 0]; q[e] = z; q[k] = s; q[u] = t; return at(f, q); }; this.q(C(k, -1), C(k, 1), C(u, 1), C(u, -1)); } }
    for (const x of [-1, 1]) for (const y of [-1, 1]) for (const z of [-1, 1]) if (on(0, x) && on(1, y) && on(2, z)) this.tri(at(0, [x, y, z]), at(1, [x, y, z]), at(2, [x, y, z]));
    this.c = c0;
  };

  // ---------------------------------------------------------------- stones: water-worn boulders, no flat facets
  // poly = the stone's cell in the wall's (u, v); three rings (joint, shoulder, face) and a crown, corners cut round
  P.stone = function (poly, cx, cy, g, bv, dep, map, kt, tl) {
    const n0 = poly.length, pts = []; { const g0 = g; g = lerp(g, 1, 0.7); bv += (g - g0) * 0.8; }   // fitted closely: a dry stone wall
    for (let i = 0; i < n0; i++) { const p = poly[i], a = poly[(i + n0 - 1) % n0], b = poly[(i + 1) % n0], la = hyp(a[0] - p[0], a[1] - p[1]), lb = hyp(b[0] - p[0], b[1] - p[1]); if (Math.min(la, lb) < 0.09 / this.S) { pts.push(p); continue; } const k = 0.17; pts.push([lerp(p[0], a[0], k), lerp(p[1], a[1], k)], [lerp(p[0], b[0], k), lerp(p[1], b[1], k)]); }
    const n = pts.length, C = map(cx, cy, dep * 1.45), R = this.rnd, bump = 0.12, ph = R() * TAU;
    const ring = (k, d, side, sh) => pts.map((p, i) => {
      const u = cx + (p[0] - cx) * k, v = cy + (p[1] - cy) * k, a = i / n * TAU, w = 1 + bump * Math.sin(a * 2 + ph) + bump * 0.6 * Math.sin(a * 3 - ph), O = map(u, v, dep * d * w);
      const ex = O[0][0] - C[0][0], ey = O[0][1] - C[0][1], ez = O[0][2] - C[0][2], m = O[1], dn = ex * m[0] + ey * m[1] + ez * m[2], x = ex - m[0] * dn, y = ey - m[1] * dn, z = ez - m[2] * dn, l = hyp(x, y, z) || 1;
      return this.v(...O[0], m[0] + x / l * side + tl[0] * 0.5, m[1] + y / l * side + tl[1] * 0.5, m[2] + z / l * side + tl[2] * 0.5, kt * sh); });
    const r0 = ring(g, -0.25, 2.2, 0.34), r1 = ring(lerp(g, bv, 0.35), 0.62, 1.05, 0.82), r2 = ring(bv * 0.8, 1.16, 0.34, 1.02), c = this.v(...C[0], C[1][0] + tl[0] * 0.5, C[1][1] + tl[1] * 0.5, C[1][2] + tl[2] * 0.5, kt * 1.05);
    for (let i = 0; i < n; i++) { const j = (i + 1) % n; this.q(r0[i], r0[j], r1[j], r1[i]); this.q(r1[i], r1[j], r2[j], r2[i]); this.tri(c, r2[i], r2[j]); }
  };

  // ---------------------------------------------------------------- round tiles: each its own half-pipe, lipping over the next; a moulded cap at the eave
  const ARC = [0, 1, 2, 3, 4].map(j => [Math.cos(j * Math.PI / 4), Math.sin(j * Math.PI / 4)]);
  P.rib = function (f, u0, u1, nT, r, side, out, sh) {
    for (let t = 0; t < nT; t++) {
      const ua = u0 + (u1 - u0) * t / nT, ub = u0 + (u1 - u0) * (t + 1) / nT, A = f(ua), B = f(ub), k = sh * (0.88 + 0.24 * this.rnd()); let pa = -1, pb = -1;
      for (let j = 0; j < 5; j++) {
        const [cs, sn] = ARC[j], nx = side[0] * cs + A[1][0] * sn, ny = side[1] * cs + A[1][1] * sn, nz = side[2] * cs + A[1][2] * sn, up = sn > 0.1 ? 1 : 0.62;
        const a = this.v(A[0][0] + nx * r, A[0][1] + ny * r, A[0][2] + nz * r, nx, ny, nz, k * 1.12 * up), rb = r * 0.8, b = this.v(B[0][0] + nx * rb, B[0][1] + ny * rb, B[0][2] + nz * rb, nx, ny, nz, k * 0.86 * up);
        if (j) this.q(pa, pb, b, a); pa = a; pb = b;
      }
    }
    if (!out) return;
    const E = f(u0), n = 9, R2 = r * 1.16, th = r * 0.32, c = [0, 1, 2].map(i => E[0][i] + E[1][i] * r * 0.2);
    const ring = (rr, o, ny, nr, s) => { const a = []; for (let j = 0; j < n; j++) { const q = j / n * TAU, cs = Math.cos(q), sn = Math.sin(q); a.push(this.v(c[0] + side[0] * cs * rr + out[0] * o, c[1] + side[1] * cs * rr + sn * rr, c[2] + side[2] * cs * rr + out[2] * o, out[0] * ny + side[0] * cs * nr, sn * nr, out[2] * ny + side[2] * cs * nr, sh * s)); } return a; };
    const a = ring(R2, th * 0.2, 0.25, 1, 1.1), b = ring(R2 * 0.84, th, 1, 0.45, 1.35), d = ring(R2 * 0.62, th * 0.62, 1, -0.5, 0.72), m = this.v(c[0] + out[0] * th * 1.15, c[1], c[2] + out[2] * th * 1.15, out[0], 0, out[2], sh * 1.3);
    for (let j = 0; j < n; j++) { const i = (j + 1) % n; this.q(a[j], a[i], b[i], b[j]); this.q(b[j], b[i], d[i], d[j]); this.tri(m, d[j], d[i]); }
  };

  // ---------------------------------------------------------------- ridges: courses of thin tiles under a white line, round tiles along the top
  P.ridge = function (path, w, h, fin) {
    const W = this.S, L = path.length, det0 = this.det, F = [fin, 0.86], M = [['#ded6c4', 0.9, 0, 0], 0.97], G = [fin, 1.08];
    // the section, left foot over the top to the right foot: [across, up, material, normal across, normal up]
    const half = [[1, -0.05, 0, 1, 0.1], [1.02, 0.2, 0, 1, 0.3], [0.94, 0.27, 0, 0.5, 1], [0.8, 0.28, 1, 1, 0], [0.8, 0.42, 1, 1, 0], [0.94, 0.42, 0, 1, -0.4], [0.97, 0.5, 0, 1, 0.4], [0.86, 0.55, 0, 0.6, 1], [0.78, 0.56, 2, 1, 0], [0.8, 0.66, 2, 1, 0.4], [0.62, 0.72, 2, 0.5, 1]];
    const sec = [...half, ...half.slice().reverse().map(p => [-p[0], p[1], p[2], -p[3], p[4]])], S = [];
    for (let i = 0; i < L; i++) { const a = path[Math.max(0, i - 1)], b = path[Math.min(L - 1, i + 1)], dx = b[0] - a[0], dz = b[2] - a[2], l = hyp(dx, dz) || 1; S.push([dz / l, 0, -dx / l]); }
    this.det = false; let pv = null; const mats = [F, M, G];
    for (let i = 0; i < L; i++) { const p = path[i], s = S[i], row = sec.map(q => { this.mat(mats[q[2]][0], mats[q[2]][1]); return this.v(p[0] + s[0] * q[0] * w, p[1] + q[1] * h, p[2] + s[2] * q[0] * w, s[0] * q[3], q[4], s[2] * q[3]); }); if (pv) for (let j = 0; j < sec.length - 1; j++) this.q(pv[j], pv[j + 1], row[j + 1], row[j]); pv = row; }
    this.mat(fin, 0.8); for (const i of [0, L - 1]) { const p = path[i], s = S[i], g = i ? 1 : -1, n = [-s[2] * g, 0, s[0] * g], c = this.v(p[0], p[1] + h * 0.4, p[2], ...n, 0.8); let a = -1; for (const q of sec) { const v = this.v(p[0] + s[0] * q[0] * w, p[1] + q[1] * h, p[2] + s[2] * q[0] * w, ...n, 0.8); if (a >= 0) this.tri(c, a, v); a = v; } }
    // the round tiles on top, tile by tile
    this.mat(fin, 1.1); let len = 0; for (let i = 1; i < L; i++) len += hyp(path[i][0] - path[i - 1][0], path[i][1] - path[i - 1][1], path[i][2] - path[i - 1][2]);
    const at = u => { const x = clamp(u, 0, 1) * (L - 1), i = Math.min(L - 2, Math.floor(x)), t = x - i, a = path[i], b = path[i + 1], d = [b[0] - a[0], b[1] - a[1], b[2] - a[2]], s = S[i], n = cross(d, s), l = hyp(...n) || 1, k = n[1] < 0 ? -1 / l : 1 / l; return [[a[0] + d[0] * t, a[1] + d[1] * t + h * 0.68, a[2] + d[2] * t], n.map(v => v * k)]; };
    this.rib(at, 0, 1, Math.max(2, Math.round(len * W / 0.42)), w * 0.66, S[Math.floor(L / 2)], null, 1.05);
    this.det = det0;
  };

  // ---------------------------------------------------------------- the demon tile that ends a ridge: scrolled shoulders, a boss in a ring, two horns
  P.oni = function (p, out, s, fin) {
    const m = fin && fin.lin ? { c: fin.lin, r: fin.f[0], m: fin.f[1], e: fin.f[2] } : fin; s *= 0.66;
    this.put(b => { CK.facing(b, p, out, s); const M = k => { if (m.c && Array.isArray(m.c)) b.cur = { c: m.c.map(v => v * k), r: m.r, m: m.m, e: m.e }; else { b.mat(m); b.cur.c = b.cur.c.map(v => v * k); } };
      M(1); const half = [[0, 0.98], [0.2, 0.92], [0.36, 0.76], [0.46, 0.52], [0.6, 0.4], [0.74, 0.24], [0.74, 0.08], [0.6, -0.02], [0.4, 0.04], [0.3, 0]], pts = [...half, ...half.slice().reverse().filter(q => q[0] > 0).map(q => [-q[0], q[1]])];
      b.push().t(0, 0, 0.13).extrude(pts.reverse(), 0.26).pop(); M(1.25);
      b.push().t(0, 0.46, 0.27).rx(Math.PI / 2).torus(0.24, 0.05, 12, 5).pop().push().t(0, 0.46, 0.25).s(1, 1, 0.6).sphere(0.17).pop();
      for (const g of [-1, 1]) { b.push().t(g * 0.56, 0.18, 0.24).s(1, 1, 0.55).sphere(0.13).pop(); b.sweep([[g * 0.16, 0.8, 0.2], [g * 0.34, 1.0, 0.24], [g * 0.4, 1.26, 0.2]], [0.085, 0.06, 0.012], { sub: 2, n: 5 }); }
      b.pop(); }, { det: true, tol: 0.022 });
  };
  // the carved pendant under a gable's peak (a turnip leaf with a six-leaf boss); p = its top
  P.gegyo = function (p, out, s) {
    const c = this.c, f = this.f; this.put(b => { CK.facing(b, p, out, s); b.cur = { c: c.slice(), r: f[0], m: f[1], e: f[2] };
      const h = [[0.16, 0], [0.24, -0.16], [0.46, -0.2], [0.56, -0.36], [0.44, -0.52], [0.26, -0.5], [0.22, -0.64], [0.1, -0.84], [0, -0.98]]; b.extrude([...h, ...h.slice(0, -1).reverse().map(q => [-q[0], q[1]])].reverse(), 0.14);
      b.mat('gold').push().t(0, -0.3, 0.08).s(1, 1, 0.5).sphere(0.13).pop(); b.pop(); }, { det: true, tol: 0.016 });
  };
  // the bronze onion on a rail post
  P.giboshi = function (x, y, z, r, fin) { this.put(b => { b.mat(fin); b.push().t(x, y, z).revolve([[0, 0], [r, 0], [r, r * 0.7], [r * 0.6, r], [r * 0.95, r * 1.7], [r * 0.7, r * 2.4], [0, r * 3.3]], 7, { angle: 70 }).pop(); }, { det: true }); };

  // ---------------------------------------------------------------- the golden dolphin-fish on the great ridge
  P.shachi = function (x, y, z, dir, s) {
    this.put(b => { b.push().t(x, y, z); if (dir < 0) b.ry(Math.PI); b.s(s);   // +x = in along the ridge (where it looks)
      b.mat('gold'); const spine = [[0.42, 0.14, 0], [0.18, 0.16, 0], [-0.1, 0.24, 0], [-0.26, 0.5, 0], [-0.24, 0.84, 0], [-0.08, 1.14, 0], [0.1, 1.34, 0]], rad = [0.13, 0.21, 0.23, 0.19, 0.135, 0.085, 0.045];
      b.sweep(spine, rad, { n: 12, sub: 3, flat: [0.78, 1] });
      b.sculpt([{ b: [[0.38, 0.17, 0], [0.24, 0.17, 0.18]] }, { b: [[0.56, 0.13, 0], [0.16, 0.08, 0.12]] }, { b: [[0.5, 0.0, 0], [0.16, 0.05, 0.1]] }], { cell: 0.045, k: 0.06 });
      for (const g of [-1, 1]) { b.sweep([[0.36, 0.3, g * 0.1], [0.26, 0.42, g * 0.15], [0.12, 0.44, g * 0.18]], [0.04, 0.03, 0.006], { n: 5, sub: 2 });   // horns
        b.mat(['#2a1608', 0.3, 0.4, 0]).push().t(0.44, 0.23, g * 0.14).sphere(0.032).pop(); b.mat('gold');
        b.sweep([[0.56, 0.12, g * 0.06], [0.64, 0.2, g * 0.16], [0.56, 0.3, g * 0.22]], [0.018, 0.013, 0.004], { n: 4, sub: 3 });   // whiskers
        for (let i = 0; i < 4; i++) { const a = -0.25 + i * 0.3, L = 0.25 - 0.025 * i; b.sweep([[0.12 - i * 0.03, 0.15 + i * 0.03, g * 0.17], [0.12 - Math.cos(a) * L * 0.5, 0.15 + Math.sin(a) * L * 0.5 + i * 0.03, g * 0.27], [0.12 - Math.cos(a) * L, 0.17 + Math.sin(a) * L + i * 0.03, g * 0.29]], [0.03, 0.042, 0.004], { n: 6, sub: 2, flat: [1, 0.4] }); } }   // side fins, each of four rays
      // the crest down the back: hooked spikes on the outer side of the curve
      for (let i = 0; i < 9; i++) { const q = 0.7 + i * 0.5, k = Math.min(5, Math.floor(q)), t = q - k, a = spine[k], c = spine[k + 1], px = lerp(a[0], c[0], t), py = lerp(a[1], c[1], t), dx = c[0] - a[0], dy = c[1] - a[1], l = hyp(dx, dy), nx = -dy / l, ny = dx / l, sg = nx * (px - 0.2) + ny * (py - 0.75) > 0 ? 1 : -1, r = lerp(rad[k], rad[k + 1], t), h = 0.15 * (1 - 0.06 * i);
        const ox = nx * sg, oy = ny * sg, at = (u, v) => [px + ox * u + dx / l * v, py + oy * u + dy / l * v, 0]; b.sweep([at(r * 0.8, -0.03), at(r + h * 0.5, 0.0), at(r + h, 0.07)], [0.05, 0.034, 0.004], { n: 5, sub: 2 }); }
      // the tail: two curling flukes, each a fan of rays
      for (const g of [-1, 1]) for (let i = 0; i < 4; i++) { const a = Math.PI / 2 - g * (0.12 + i * 0.3) - 0.15, L = 0.4 - 0.045 * i, c = Math.cos(a), s2 = Math.sin(a); b.sweep([[0.09, 1.3, 0], [0.09 + c * L * 0.55, 1.3 + s2 * L * 0.55, 0.02 * (i % 2 ? 1 : -1)], [0.09 + c * L - g * -0.05, 1.3 + s2 * L, 0]], [0.04, 0.058, 0.005], { n: 6, sub: 2, flat: [1, 0.45] }); }
      b.pop(); }, { det: false, tol: 0.012 });
  };

  // ---------------------------------------------------------------- the castle gate: planks, lapped iron bands with leaf ends, domed nails, ring pulls, a great lintel
  P.gate = function (z, w, h, y, o = {}) {
    const iron = o.iron || 'iron', stud = o.stud || 'gold', R = this.rnd;
    this.det = false; this.mat(['#0f0a07', 0.9, 0, 0]); this.box(0, y + h / 2, z - 0.1, w, h, 0.1, 16);
    this.put(b => {
      for (const s of [-1, 1]) { b.mat(['#3a2516', 0.78, 0, 0]).push().t(s * (w / 2 + 0.17), y + h * 0.53, z + 0.1).box(0.36, h * 1.06, 0.42, 0.05).pop(); }
      b.mat(['#442b19', 0.78, 0, 0]).push().t(0, y + h + 0.2, z + 0.12).box(w + 1.15, 0.42, 0.5, 0.07).pop();
      const n = 8; for (let i = 0; i < n; i++) { const k = 0.85 + 0.3 * R(); b.mat(['#4a3020', 0.78, 0, 0]); b.cur.c = b.cur.c.map(v => v * k); b.push().t(-w / 2 + (i + 0.5) * w / n, y + h / 2, z + 0.02 + 0.015 * R()).box(w / n - 0.02, h - 0.04, 0.12, 0.022).pop(); }
      b.mat(iron); for (const s of [-1, 1]) b.push().t(s * (w / 2 + 0.17), y + 0.18, z + 0.1).box(0.43, 0.36, 0.49, 0.03).pop().push().t(s * (w / 2 + 0.17), y + h * 0.9, z + 0.1).box(0.43, 0.14, 0.49, 0.03).pop().push().t(s * (w / 2 + 0.48), y + h + 0.2, z + 0.12).box(0.2, 0.48, 0.56, 0.04).pop();
    }, { det: false, tol: 0.02 });
    this.put(b => {
      for (const u of [0.16, 0.5, 0.84]) for (const s of [-1, 1]) {
        b.mat(iron).push().t(s * w * 0.255, y + h * u, z + 0.1).box(w * 0.45, 0.13, 0.05, 0.015).pop();
        b.push().t(s * w * 0.045, y + h * u, z + 0.1).s(1, 1.25, 0.35).sphere(0.085).pop();   // the band's leaf end
        b.mat(stud); for (let i = 0; i < 3; i++) b.rivet([s * w * (0.12 + i * 0.145), y + h * u, z + 0.125], [s * w * (0.12 + i * 0.145), y + h * u, z + 1], 0.062);
      }
      b.mat(iron); for (const s of [-1, 1]) { b.push().t(s * 0.17, y + h * 0.42, z + 0.12).rx(Math.PI / 2).cyl(0.075, 0.075, 0.05).pop(); b.push().t(s * 0.17, y + h * 0.42 - 0.09, z + 0.17).rx(Math.PI / 2 - 0.15).torus(0.09, 0.018).pop(); }
      b.mat(stud === 'gold' ? 'gold' : ['#8a7a4a', 0.4, 0.8, 0]); for (const s of [-1, 0, 1]) { const x = s * w * 0.42; b.push().t(x, y + h + 0.2, z + 0.37).rx(Math.PI / 2).revolve([[0, 0.05], [0.05, 0.045], [0.07, 0.02], [0.14, 0.03], [0.15, 0], [0.15, -0.03]], 14, { open: true, angle: 60 }).pop(); }
    }, { det: true, tol: 0.012 });
    this.det = false;
  };

  // ---------------------------------------------------------------- one piece of the yard as a shared piece: drawn once at the origin, copied everywhere it stands
  // CK.piece(name, W, (B, K, ...rest) => ...) replaces CB[name](B, x, z, ry, s, ...rest); W = its usual size on the ground
  CK.piece = (name, W, fn) => { const old = X.CB[name];
    X.CB[name] = function (B, x, z, ry, s, ...rest) { if (!B.kd) return old.call(X.CB, B, x, z, ry, s, ...rest); B.push().t(x, 0, z).ry(ry || 0).s(s === undefined ? 1 : s); CK.share(B, name + '|' + JSON.stringify(rest), W, (K, b) => fn(b, K, ...rest)); B.pop(); }; };
  CK.share = (B, key, W, fn) => { const t0 = HD.tol; B.kd.proto(B, 'hd ' + key, W, (K, b) => { HD.tol = CK.tol / W; HD.u = 1 / W; try { fn(K, b); if (b._fine) K.absorb(b._fine, true); } finally { HD.tol = t0; HD.u = 1; } }); };
  CK.ringStones = (B, R, h, rad, fin, S) => { for (let j = 0; j < 8; j++) { B.push().ry(-j * TAU / 8); B.kd.proto(B, ['ring', R.toFixed(3), h, fin].join('|'), 1, K => { K.mat(fin);
    K.rubble(TAU * R / 8, h, 0.78 / S, (u, v, o) => { const a = u / R, q = rad(v) + o, c = Math.cos(a), s = Math.sin(a); return [[c * q, v, s * q], [c, 0.22, s]]; }, { wrap: true, deep: 1.2 }); }); B.pop(); } };
  // small detail of a shared piece: CK.fine(b) draws at b's place, into the relief that casts no shadow and is left out on Low
  CK.fine = b => { const d = b._fine || (b._fine = new MB()); d.m.copy(b.m); d.cur = b.cur; return d; };
  return CK;
})();
