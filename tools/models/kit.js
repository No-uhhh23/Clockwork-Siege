// Clockwork Siege: the HD modelling kit (runs inside the V6.2 page, see build.js). It replaces V6.2's mesh builder (MB) primitives with
// smooth ones, so every V6.2 builder comes out rounder without being touched, and adds the shapes the redesigned mobs are made of
// (tools/models/mobs/<model>.js): sculpted bodies, swept tubes, bent armour shells, thorns, treads, cloth. Notes: tools/models/README.md
window.HD = (() => {
  const { MB, THREE, mulberry32, lerp, clamp, TAU } = window.__ksx;
  const HD = { tol: 0.004, u: 1, on: false, wear: 1 };
  const V = (x = 0, y = 0, z = 0) => new THREE.Vector3(x, y, z);
  const sm = (a, b, x) => { const t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); };
  const cat = (a, b, c, d, t) => 0.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t);
  HD.V = V; HD.smooth = sm;
  // sides a circle of radius r (model metres) needs to look round at the kit's tolerance
  HD.sides = (r, lo = 6, hi = 40) => { const k = Math.min(0.9, HD.tol / Math.max(1e-5, r)); return clamp(Math.ceil(Math.PI / Math.acos(1 - k) / 2) * 2, lo, hi); };
  const scaleOf = (B) => { const e = B.m.elements; return Math.cbrt(Math.abs(B.m.determinant())) || 1; };

  // ------------------------------------------------------------------------------------------------ the one way geometry is made
  // verts [[x,y,z]...], faces [[i,j,k(,l)]...] in local space. Normals: smoothed over every edge softer than o.angle degrees.
  // Closed shapes turn themselves outward (o.open: as given; o.two: both sides). Convex edges are rubbed brighter (o.wear 0..1).
  // o.col(i) -> a material (as B.mat takes) or null: paint by vertex. o.nrm: normals given per vertex.
  MB.prototype.mesh = function (verts, faces, o = {}) {
    if (this.warp) verts = verts.map(v => this.warp(v[0], v[1], v[2]));
    const m = this.m, key = new Map(), id = new Int32Array(verts.length), P = [], cos = Math.cos((o.angle ?? 42) * Math.PI / 180);
    let bb = 0; for (const v of verts) bb = Math.max(bb, Math.abs(v[0]), Math.abs(v[1]), Math.abs(v[2]));
    const q = 1 / Math.max(1e-7, bb * 2e-5);
    verts.forEach((v, i) => { const k = Math.round(v[0] * q) + ',' + Math.round(v[1] * q) + ',' + Math.round(v[2] * q); let j = key.get(k); if (j === undefined) { j = P.length; key.set(k, j); P.push(V(v[0], v[1], v[2]).applyMatrix4(m)); } id[i] = j; });
    const T = [];
    for (const f of faces) for (let k = 1; k < f.length - 1; k++) { const a = id[f[0]], b = id[f[k]], c = id[f[k + 1]]; if (a !== b && b !== c && a !== c) T.push([a, b, c, f[0], f[k], f[k + 1]]); }
    const fn = [], ab = V(), ac = V(); let vol = 0;
    for (const t of T) { const A = P[t[0]]; ab.subVectors(P[t[1]], A); ac.subVectors(P[t[2]], A); const n = V().crossVectors(ab, ac); fn.push(n); }
    if (!o.open && !o.two) { const c = V(); P.forEach(p => c.add(p)); c.multiplyScalar(1 / Math.max(1, P.length)); T.forEach((t, i) => { vol += fn[i].dot(ab.subVectors(P[t[0]], c)); }); if (vol < 0) { T.forEach((t, i) => { let x = t[1]; t[1] = t[2]; t[2] = x; x = t[4]; t[4] = t[5]; t[5] = x; fn[i].negate(); }); } }
    const adj = P.map(() => []); T.forEach((t, i) => { if (fn[i].lengthSq() > 1e-26) { adj[t[0]].push(i); adj[t[1]].push(i); adj[t[2]].push(i); } });
    const un = fn.map(n => n.clone().normalize());
    // convexity: how far a vertex stands out from its neighbours along its normal
    const cx = new Float32Array(P.length), wk = (o.wear ?? 1) * HD.wear;
    if (wk > 0) for (let i = 0; i < P.length; i++) { if (!adj[i].length) continue; const n = V(), c = V(); let k = 0, L = 0; for (const f of adj[i]) { n.add(un[f]); for (const j of T[f].slice(0, 3)) if (j !== i) { c.add(P[j]); k++; L += P[j].distanceTo(P[i]); } } c.multiplyScalar(1 / k); cx[i] = n.normalize().dot(ab.subVectors(P[i], c)) / Math.max(1e-6, L / k); }
    const cu0 = this.cur, paint = new Map();
    const matOf = (vi) => { if (!o.col) return cu0; const mt = o.col(vi, verts[vi]); if (!mt) return cu0; if (mt.c && Array.isArray(mt.c)) return mt; let r = paint.get(mt); if (!r) { this.mat(mt); r = this.cur; paint.set(mt, r); this.cur = cu0; } return r; };
    const n = V();
    const nmat = o.nrm ? new THREE.Matrix3().getNormalMatrix(m) : null;
    const put = (i, vi, f, s) => {
      if (o.nrm) { const g = o.nrm[vi]; n.set(g[0], g[1], g[2]).applyMatrix3(nmat).normalize(); }
      else { n.set(0, 0, 0); for (const g of adj[i]) if (un[g].dot(un[f]) >= cos) n.add(fn[g]); if (n.lengthSq() < 1e-26) n.copy(un[f]); n.normalize(); }
      const cu = matOf(vi), w = cu.e > 0.2 ? 0 : sm(0.13, 0.5, cx[i]) * wk, k = 1 + w * (0.25 + 0.45 * cu.m), a = w * 0.02;
      this.P.push(P[i].x, P[i].y, P[i].z); this.N.push(n.x * s, n.y * s, n.z * s);
      this.C.push(Math.min(1, cu.c[0] * k + a), Math.min(1, cu.c[1] * k + a), Math.min(1, cu.c[2] * k + a)); this.F.push(Math.max(0.12, cu.r - w * 0.14), cu.m, cu.e);
      this.SC.push(...this.spinC); this.SA.push(...this.spinA); this.PT.push(this.part); if (this._cu) this._cu.push(cu);   // (_cu: tower_kit.js, which paint each vertex got)
    };
    T.forEach((t, f) => { if (fn[f].lengthSq() < 1e-26) return; put(t[0], t[3], f, 1); put(t[1], t[4], f, 1); put(t[2], t[5], f, 1); if (o.two) { put(t[0], t[3], f, -1); put(t[2], t[5], f, -1); put(t[1], t[4], f, -1); } });
    return this;
  };
  // rows of points -> a surface. o.close: rows are rings; o.loop: the last row joins the first
  MB.prototype.surf = function (rows, o = {}) {
    const n = rows[0].length, vs = [], fs = []; rows.forEach(r => r.forEach(p => vs.push(p)));
    const R = rows.length, rr = o.loop ? R : R - 1, cc = o.close ? n : n - 1;
    for (let j = 0; j < rr; j++) for (let i = 0; i < cc; i++) { const j2 = (j + 1) % R, i2 = (i + 1) % n; fs.push([j * n + i, j2 * n + i, j2 * n + i2, j * n + i2]); }
    return this.mesh(vs, fs, o);
  };
  // round the corners of a 2D line [[r,y]...] (closed: a loop); corners softer than 25 degrees stay
  const fillet = (pr, rad, seg = 2, closed = false) => {
    const out = [], N = pr.length;
    for (let i = 0; i < N; i++) {
      const p = pr[i]; if (!closed && (i === 0 || i === N - 1)) { out.push(p); continue; }
      const a = pr[(i - 1 + N) % N], b = pr[(i + 1) % N], la = Math.hypot(a[0] - p[0], a[1] - p[1]), lb = Math.hypot(b[0] - p[0], b[1] - p[1]);
      if (la < 1e-7 || lb < 1e-7) { out.push(p); continue; }
      const ua = [(a[0] - p[0]) / la, (a[1] - p[1]) / la], ub = [(b[0] - p[0]) / lb, (b[1] - p[1]) / lb], c = ua[0] * ub[0] + ua[1] * ub[1];
      if (c < -0.9) { out.push(p); continue; }
      const r = Math.min(typeof rad === 'function' ? rad(i) : rad, la * 0.46, lb * 0.46), A = [p[0] + ua[0] * r, p[1] + ua[1] * r], E = [p[0] + ub[0] * r, p[1] + ub[1] * r];
      for (let k = 0; k <= seg; k++) { const t = k / seg, s = 1 - t; out.push([s * s * A[0] + 2 * s * t * p[0] + t * t * E[0], s * s * A[1] + 2 * s * t * p[1] + t * t * E[1]]); }
    }
    return out;
  };
  HD.fillet = fillet;
  // the point of an ellipsoid at (az, el) in B.shell's degrees, h above it; the outward direction there
  HD.at = (c, r, az, el, h = 0) => { const a = az * Math.PI / 180, e = el * Math.PI / 180, n = [Math.cos(e) * Math.sin(a), Math.cos(e) * Math.cos(a), Math.sin(e)], g = n.map((v, i) => v / r[i]), l = Math.hypot(...g) || 1; return n.map((v, i) => c[i] + v * r[i] + g[i] / l * h); };
  HD.out = (r, az, el) => { const a = HD.at([0, 0, 0], r, az, el), g = a.map((v, i) => v / (r[i] * r[i])), l = Math.hypot(...g) || 1; return g.map(v => v / l); };
  MB.prototype.revolve = function (prof, n, o = {}) { const rows = prof.map(([r, y]) => { const a = []; for (let i = 0; i < n; i++) { const t = (o.rot || 0) + i / n * TAU; a.push([Math.cos(t) * r, y, Math.sin(t) * r]); } return a; }); return this.surf(rows, Object.assign({ close: true }, o)); };

  // ------------------------------------------------------------------------------------------------ V6.2's primitives, smooth
  const old = {}; for (const k of ['box', 'tbox', 'cyl', 'cone', 'tube', 'torus', 'sphere', 'gem', 'extrude', 'lathe', 'gear', 'wheel', 'loft', 'quad', 'tri']) old[k] = MB.prototype[k];
  const hd = {
    // rounded box: three rings of arc on each edge for big ones, one for small
    box(w, h, d, bev) {
      const x = w / 2, y = h / 2, z = d / 2, mn = Math.min(x, y, z), S = scaleOf(this);
      const b = Math.min(mn * 0.98, bev ?? Math.max(mn * 0.3, Math.min(mn * 0.9, HD.tol * 2 / S)));
      if (mn * S < HD.tol * 0.9) { const p = [[-x, -y, -z], [x, -y, -z], [x, y, -z], [-x, y, -z], [-x, -y, z], [x, -y, z], [x, y, z], [-x, y, z]]; return this.mesh(p, [[4, 5, 6, 7], [1, 0, 3, 2], [5, 1, 2, 6], [0, 4, 7, 3], [7, 6, 2, 3], [0, 1, 5, 4]], { wear: 0 }); }
      const fine = b * S > HD.tol * 4, L = fine ? [[-1, -1], [-0.414, -1], [0, -1], [0, 1], [0.414, 1], [1, 1]] : [[-1, -1], [0, -1], [0, 1], [1, 1]], n = L.length;
      const vs = [], fs = [], N = [], ax = [[0, 1, 2], [1, 2, 0], [2, 0, 1]], H = [x, y, z];
      for (const [i, j, k] of ax) for (const s of [-1, 1]) {
        const o = vs.length;
        for (const [a, ca] of L) for (const [c, cc] of L) { const g = [0, 0, 0]; g[i] = s; g[j] = a; g[k] = c; const l = Math.hypot(...g); g[0] /= l; g[1] /= l; g[2] /= l; const p = [0, 0, 0]; p[i] = s * (H[i] - b); p[j] = ca * (H[j] - b); p[k] = cc * (H[k] - b); vs.push([p[0] + g[0] * b, p[1] + g[1] * b, p[2] + g[2] * b]); N.push(g); }
        for (let a = 0; a < n - 1; a++) for (let c = 0; c < n - 1; c++) { const q = o + a * n + c; fs.push(s > 0 ? [q, q + n, q + n + 1, q + 1] : [q, q + 1, q + n + 1, q + n]); }
      }
      return this.mesh(vs, fs, this.warp ? { angle: 60 } : { nrm: N });
    },
    tbox(w0, d0, w1, d1, h, ox = 0, oz = 0) {
      const W = Math.max(w0, w1, 1e-4), D = Math.max(d0, d1, 1e-4), up = this.warp;
      this.warp = (x, y, z) => { const t = clamp(y / h + 0.5, 0, 1), p = [x * lerp(w0, w1, t) / W + ox * t, y, z * lerp(d0, d1, t) / D + oz * t]; return up ? up(...p) : p; };
      hd.box.call(this, W, h, D); this.warp = up; return this;
    },
    cyl(r0, r1, h, n = 8, caps = true, rot = 0) {
      const S = scaleOf(this), R = Math.max(r0, r1); if (R < 1e-6) return this;
      if (Math.min(r0, r1) < R * 0.02) return this.thorn(R, h, r0 < r1);   // cones are thorns
      const N = n <= 4 ? Math.max(6, HD.sides(R * S, 6)) : HD.sides(R * S), y = h / 2, bv = Math.min(R * 0.16, h * 0.2);
      if (!caps) return this.revolve([[r0, -y], [r1, y]], N, { open: true, rot });
      return this.revolve(fillet([[0, -y], [r0, -y], [r1, y], [0, y]], bv, R * S > HD.tol * 14 ? 2 : 1), N, { rot, angle: 50 });
    },
    cone(r, h) { return this.thorn(r, h); },
    tube(rO, rI, h) {
      const S = scaleOf(this), y = h / 2, t = rO - rI, b = Math.min(t, h) * 0.3, N = HD.sides(rO * S, 10), rows = fillet([[rI, -y], [rO, -y], [rO, y], [rI, y]], b, 1, true).map(([r, yy]) => { const a = []; for (let i = 0; i < N; i++) { const q = i / N * TAU; a.push([Math.cos(q) * r, yy, Math.sin(q) * r]); } return a; });
      return this.surf(rows, { close: true, loop: true, angle: 50 });
    },
    torus(R, r, segR, segT, arc = TAU) {
      const S = scaleOf(this), full = arc > TAU - 1e-3, N = Math.max(8, Math.ceil(HD.sides(R * S, 10) * arc / TAU)), M = HD.sides(r * S, 5, 14), rows = [];
      for (let i = 0; i < (full ? N : N + 1); i++) { const u = i / N * arc, a = []; for (let j = 0; j < M; j++) { const v = j / M * TAU, rr = R + Math.cos(v) * r; a.push([Math.cos(u) * rr, Math.sin(v) * r, Math.sin(u) * rr]); } rows.push(a); }
      if (!full) { const cp = (u) => Array.from({ length: M }, () => [Math.cos(u) * R, 0, Math.sin(u) * R]); rows.unshift(cp(0)); rows.push(cp(arc)); }
      return this.surf(rows, { close: true, loop: full, angle: 60 });
    },
    sphere(r) {
      const S = scaleOf(this), d = clamp(Math.round(HD.sides(r * S, 6, 40) / 5.2) - 1, 1, 7), g = new THREE.IcosahedronGeometry(r, d), p = g.attributes.position.array, vs = [], fs = [], N = [];
      for (let i = 0; i < p.length; i += 3) { vs.push([p[i], p[i + 1], p[i + 2]]); N.push([p[i], p[i + 1], p[i + 2]]); if (i % 9 === 0) fs.push([i / 3, i / 3 + 1, i / 3 + 2]); }
      g.dispose(); return this.mesh(vs, fs, this.warp ? { wear: 0, angle: 90 } : { nrm: N, wear: 0 });
    },
    // a flat shape: bevelled edges
    extrude(pts, depth) {
      const v2 = pts.map(p => new THREE.Vector2(p[0], p[1])), A = THREE.ShapeUtils.area(v2); if (A < 0) { pts = pts.slice().reverse(); }
      const n = pts.length, S = scaleOf(this), z = depth / 2, b = Math.min(z * 0.6, HD.tol * 2.2 / S, Math.sqrt(Math.abs(A)) * 0.04);
      const ins = pts.map((p, i) => { const a = pts[(i - 1 + n) % n], c = pts[(i + 1) % n]; let ax = p[0] - a[0], ay = p[1] - a[1], cx = c[0] - p[0], cy = c[1] - p[1]; const la = Math.hypot(ax, ay) || 1, lc = Math.hypot(cx, cy) || 1; let nx = -ay / la - cy / lc, ny = ax / la + cx / lc; const l = Math.hypot(nx, ny) || 1; const k = Math.min(1.6, 2 / Math.max(0.5, l)) * b; return [p[0] + nx / l * k, p[1] + ny / l * k]; });
      const tr = THREE.ShapeUtils.triangulateShape(pts.map(p => new THREE.Vector2(p[0], p[1])), []), vs = [], fs = [];
      for (const [q, zz] of [[ins, z], [pts, z - b], [pts, -z + b], [ins, -z]]) q.forEach(p => vs.push([p[0], p[1], zz]));
      for (const t of tr) { fs.push([t[0], t[1], t[2]]); fs.push([t[0] + 3 * n, t[2] + 3 * n, t[1] + 3 * n]); }
      for (let r = 0; r < 3; r++) for (let i = 0; i < n; i++) { const j = (i + 1) % n; fs.push([r * n + i, (r + 1) * n + i, (r + 1) * n + j, r * n + j]); }
      return this.mesh(vs, fs, { angle: 35 });
    },
    lathe(prof) { const S = scaleOf(this), R = Math.max(...prof.map(p => p[0])); return this.revolve(prof, HD.sides(R * S, 10), { open: true, angle: 50 }); },
    // a cast gear lying in XZ: rounded teeth, a raised rim, a dished web with lightening dimples, a domed hub
    gear(rO, rI, teeth, th, hub = 0) {
      const S = scaleOf(this), big = rO * S > HD.tol * 60, d = TAU / teeth, prof = big ? [[0, 0], [0.16, 0.75], [0.24, 1], [0.44, 1], [0.52, 0.75], [0.68, 0]] : [[0, 0], [0.2, 1], [0.48, 1], [0.68, 0]];
      const an = [], tr = []; for (let i = 0; i < teeth; i++) for (const [a, k] of prof) { an.push((i + a - 0.34) * d); tr.push(k); }
      const y = th / 2, web = y * 0.45, hr = hub || rO * 0.26, ring = (f, yy) => an.map((a, i) => { const r = f(tr[i]); return [Math.cos(a) * r, yy, Math.sin(a) * r]; });
      const rim = rI * 0.76, b = Math.min(y * 0.4, (rO - rI) * 0.3), half = (s) => { const R = [];
        R.push(ring(() => 0, s * y * 1.5), ring(() => hr * 0.7, s * y * 1.45), ring(() => hr, s * y * 1.15), ring(() => hr * 1.04, s * web), ring(() => rim * 0.97, s * web), ring(() => rim, s * y), ring(k => lerp(rI, rO, k) - b, s * y), ring(k => lerp(rI, rO, k), s * (y - b))); return R; };
      return this.surf([...half(1), ...half(-1).reverse()], { close: true, angle: 40 });
    },
    wheel(r, w, spokes = 6, rim = 0.18) {
      this.push().rz(Math.PI / 2); hd.tube.call(this, r, r * (1 - rim), w); this.revolve(fillet([[0, -w * 0.7], [r * 0.24, -w * 0.62], [r * 0.24, w * 0.62], [0, w * 0.7]], r * 0.07, 2), HD.sides(r * 0.24 * scaleOf(this), 8));
      for (let i = 0; i < spokes; i++) { this.push().ry(i / spokes * TAU).t(r * 0.54, 0, 0).rz(Math.PI / 2).s(1, 1, 0.7); this.revolve([[r * 0.085, -r * 0.34], [r * 0.05, 0], [r * 0.075, r * 0.34]], 6, { open: true }); this.pop(); }
      this.pop(); return this;
    },
    // sections along z: curved through (Catmull-Rom), ring resampled, ends domed over
    loft(sec, c0 = true, c1 = true) {
      const S = scaleOf(this), n0 = sec[0].pts.length, R = Math.max(...sec[0].pts.map(p => Math.abs(p[0]))), n = Math.max(n0, HD.sides(Math.max(R, 1e-3) * S * 1.3, 12, 36));
      const rs = (pts) => Array.from({ length: n }, (_, i) => { const t = i / n * n0, k = Math.floor(t), f = t - k, g = (q) => pts[(k + q + n0) % n0]; return [0, 1].map(c => cat(g(-1)[c], g(0)[c], g(1)[c], g(2)[c], f)); });
      const Rr = sec.map(s => ({ z: s.z, p: rs(s.pts) })), rows = [], K = Rr.length, sub = K > 7 ? 2 : 4;
      for (let k = 0; k < K - 1; k++) { const A = Rr[Math.max(0, k - 1)], B0 = Rr[k], C = Rr[k + 1], D = Rr[Math.min(K - 1, k + 2)]; for (let q = 0; q < sub; q++) { const t = q / sub; rows.push(B0.p.map((p, i) => [cat(A.p[i][0], p[0], C.p[i][0], D.p[i][0], t), cat(A.p[i][1], p[1], C.p[i][1], D.p[i][1], t), lerp(B0.z, C.z, t)])); } }
      rows.push(Rr[K - 1].p.map(p => [p[0], p[1], Rr[K - 1].z]));
      const cap = (row, s) => { const c = row.reduce((a, p) => [a[0] + p[0] / n, a[1] + p[1] / n], [0, 0]), r = Math.max(...row.map(p => Math.hypot(p[0] - c[0], p[1] - c[1]))); return [[0.93, 0.13], [0.75, 0.24], [0.45, 0.32], [0, 0.35]].map(([k, d]) => row.map(p => [c[0] + (p[0] - c[0]) * k, c[1] + (p[1] - c[1]) * k, p[2] + s * d * r])); };
      const s = Math.sign(Rr[K - 1].z - Rr[0].z) || 1, out = [...(c0 ? cap(rows[0], -s).reverse() : []), ...rows, ...(c1 ? cap(rows[rows.length - 1], s) : [])];
      return this.surf(out, { close: true, open: !(c0 && c1), angle: 70 });
    },
  };
  // triangles by shape (build.js --stats): the outermost kit call that made them
  let depth = 0; HD.count = (name, f) => function (...a) { if (depth++) { try { return f.apply(this, a); } finally { depth--; } } const n = this.P.length; try { return f.apply(this, a); } finally { depth--; const s = (HD.stats ||= {})[name] ||= [0, 0]; s[0]++; s[1] += (this.P.length - n) / 9; } };
  HD.enable = (v) => { HD.on = v; for (const k in old) MB.prototype[k] = v && hd[k] ? hd[k] : old[k]; };

  // ------------------------------------------------------------------------------------------------ new shapes
  // a thorn / horn / fang along +Y (centred like cone): flared foot, slight belly, needle tip
  MB.prototype.thorn = function (r, h, down = false) {
    const n = HD.sides(r * scaleOf(this), 6, 14), pr = n > 7 ? [[0, -0.5], [1.12, -0.5], [0.95, -0.42], [0.74, -0.2], [0.48, 0.12], [0.2, 0.38], [0, 0.5]] : [[0, -0.5], [1.08, -0.5], [0.8, -0.28], [0.42, 0.16], [0, 0.5]];
    return this.revolve(pr.map(([a, b]) => [a * r, (down ? -b : b) * h]), n, { angle: 75, wear: 0.4 });
  };
  // a tube through points (curved), radius r or [r0, r1, ...] or t => r. o: n sides, sub steps a span, flat [kx, ky] section, caps 'dome'|'none' (an open tube: flip turns its outside out), twist
  MB.prototype.sweep = function (pts, r, o = {}) {
    const K = pts.length, loop = !!o.loop, sub = o.sub ?? (K === 2 ? 1 : 4), path = [], T = [];
    const g = (i) => loop ? pts[(i + K) % K] : (i < 0 ? pts[0].map((v, c) => 2 * v - pts[1][c]) : i >= K ? pts[K - 1].map((v, c) => 2 * v - pts[K - 2][c]) : pts[i]);
    const spans = loop ? K : K - 1;
    for (let k = 0; k < spans; k++) for (let q = 0; q < sub; q++) { const t = q / sub; path.push(V(...[0, 1, 2].map(c => cat(g(k - 1)[c], g(k)[c], g(k + 1)[c], g(k + 2)[c], t)))); T.push((k + t) / spans); }
    if (!loop) { path.push(V(...pts[K - 1])); T.push(1); }
    const rad = typeof r === 'function' ? r : Array.isArray(r) ? (t) => { const x = t * (r.length - 1), i = Math.min(r.length - 2, Math.floor(x)); return lerp(r[i], r[i + 1], sm(0, 1, x - i) * 0.5 + (x - i) * 0.5); } : () => r;
    const S = scaleOf(this), R = Math.max(...T.map(rad)), n = o.n || HD.sides(R * S * 0.85, 6, 28), [kx, ky] = o.flat || [1, 1], rows = [], N = path.length;
    const tan = path.map((p, i) => V().subVectors(path[loop ? (i + 1) % N : Math.min(N - 1, i + 1)], path[loop ? (i - 1 + N) % N : Math.max(0, i - 1)]).normalize());
    let up = o.up ? V(...o.up) : (Math.abs(tan[0].y) < 0.9 ? V(0, 1, 0) : V(0, 0, 1)); const sec = [];
    for (let i = 0; i < N; i++) { const x = V().crossVectors(up, tan[i]).normalize(); up = V().crossVectors(tan[i], x).normalize(); sec.push([x, up.clone()]); }
    for (let i = 0; i < N; i++) { const rr = rad(T[i]), a = [], tw = (o.twist || 0) * T[i], [x, y] = sec[i]; for (let j = 0; j < n; j++) { const t = j / n * TAU + tw, c = Math.cos(t) * rr * kx, s = Math.sin(t) * rr * ky; a.push([path[i].x + x.x * c + y.x * s, path[i].y + x.y * c + y.y * s, path[i].z + x.z * c + y.z * s]); } rows.push(a); }
    if (!loop && o.caps !== 'none') { const dome = (i, s) => { const rr = rad(T[i]) * Math.min(kx, ky), row = rows[i], p = path[i], d = tan[i]; return (rr * S > HD.tol * 9 ? [[0.8, 0.35], [0.4, 0.6], [0, 0.68]] : rr * S > HD.tol * 2 ? [[0.66, 0.42], [0, 0.6]] : [[0, 0.5]]).map(([k, q]) => row.map(v => [0, 1, 2].map(c => p.getComponent(c) + (v[c] - p.getComponent(c)) * k + d.getComponent(c) * s * q * rr))); }; const a = dome(0, -1).reverse(), b = dome(N - 1, 1); rows.unshift(...a); rows.push(...b); }
    return this.surf(o.flip ? rows.reverse() : rows, { close: true, loop, open: !loop && o.caps === 'none', angle: o.angle ?? 65, wear: o.wear ?? 0.5 });
  };
  // a bent armour plate lying on an ellipsoid (centre c, radii r): az0..az1 round the z axis (0 = up, + = +x), el0..el1 along z (-90..90,
  // degrees), thick t. o: rim (raised lip, x t), out (lift off the ellipsoid), rivets [count along, count across], riv (material), rr (size),
  // edge(t) -> how far the az edges wave in, axis 'y': wraps the y axis instead (el from bottom to top, az 0 = +z), bulge
  MB.prototype.shell = function (c, r, az0, az1, el0, el1, t, o = {}) {
    const S = scaleOf(this), D = Math.PI / 180, ra = Math.max(r[0], r[1]), nu = Math.max(3, Math.ceil(0.8 * HD.sides(ra * S, 12, 44) * Math.abs(az1 - az0) / 360)), nv = Math.max(3, Math.ceil(0.7 * HD.sides(Math.max(r[2], ra) * S, 12, 44) * Math.abs(el1 - el0) / 360 * 1.2));
    const at = (u, v, h) => { const az = lerp(az0, az1, u) * D, el = lerp(el0, el1, v) * D, ce = Math.cos(el), n = o.axis === 'y' ? [ce * Math.sin(az), Math.sin(el), ce * Math.cos(az)] : [ce * Math.sin(az), ce * Math.cos(az), Math.sin(el)];
      const g = [n[0] / r[0], n[1] / r[1], n[2] / r[2]], l = Math.hypot(...g) || 1; const H = h + (o.out || 0) + (o.bulge || 0) * Math.sin(u * Math.PI) * Math.sin(v * Math.PI); return [c[0] + n[0] * r[0] + g[0] / l * H, c[1] + n[1] * r[1] + g[1] / l * H, c[2] + n[2] * r[2] + g[2] / l * H]; };
    const lu = Math.abs(az1 - az0) * D * ra, lv = Math.abs(el1 - el0) * D * Math.max(r[2], ra * 0.6), lip = o.rim ?? 0.5, w = Math.min(t * 1.5, lu * 0.12, lv * 0.12), eu = w / lu, ev = w / lv;
    const axis = (n, e) => [[0, -1], [0, 0.7 + lip * 0.5], [e * 0.6, 1 + lip], [e * 1.3, 1], ...Array.from({ length: n - 1 }, (_, i) => [lerp(e * 1.3, 1 - e * 1.3, (i + 1) / n), 1]), [1 - e * 1.3, 1], [1 - e * 0.6, 1 + lip], [1, 0.7 + lip * 0.5], [1, -1]];
    const U = axis(nu, eu), Vv = axis(nv, ev), rows = Vv.map(([v, hv]) => U.map(([u, hu]) => { const edge = Math.min(hv, hu), h = edge < 1 ? edge : Math.max(hv, hu); const uu = o.edge ? lerp(o.edge(v), 1 - o.edge(v), u) : u; return at(uu, v, h * t); }));
    this.surf(o.axis === 'y' ? rows.reverse() : rows, { open: true, angle: 50 });
    // (rows run v up, u across: turn the surface outward by hand, an open sheet cannot tell)
    if (o.rivets) { const c0 = this.cur, [ru, rv] = o.rivets, rr = o.rr || t * 0.8; if (o.riv) this.mat(o.riv); const iu = Math.min(0.2, eu * 2.4), iv = Math.min(0.2, ev * 2.4), put = (u, v) => { const uu = o.edge ? lerp(o.edge(v), 1 - o.edge(v), u) : u; this.rivet(at(uu, v, t * 0.9), at(uu, v, t * 2), rr); };
      for (let i = 0; i < ru; i++) { const f = ru === 1 ? 0.5 : lerp(iu, 1 - iu, i / (ru - 1)); put(f, iv); put(f, 1 - iv); } for (let i = 1; i < rv - 1; i++) { const f = lerp(iv, 1 - iv, i / (rv - 1)); put(iu, f); put(1 - iu, f); } this.cur = c0; }
    return this;
  };
  // a bent plate on a body of revolution (y axis): rad(y) -> radius; a0..a1 degrees from +z toward +x, y0..y1, thick t. o: out, rim, rivets [across, up], riv, rr
  MB.prototype.wrap = function (rad, a0, a1, y0, y1, t, o = {}) {
    const S = scaleOf(this), D = Math.PI / 180, R = rad((y0 + y1) / 2), nu = Math.max(3, Math.ceil(0.8 * HD.sides(R * S, 12, 44) * (a1 - a0) / 360)), nv = o.nv || 4, lip = o.rim ?? 0.5, lu = (a1 - a0) * D * R, lv = y1 - y0, w = Math.min(t * 1.5, lu * 0.12, lv * 0.12);
    const at = (u, v, h) => { const a = lerp(a0, a1, u) * D, y = lerp(y0, y1, v), r = rad(y) + (o.out || 0) + h; return [Math.sin(a) * r, y, Math.cos(a) * r]; };
    const axis = (n, e) => [[0, -1], [0, 0.7 + lip * 0.5], [e * 0.6, 1 + lip], [e * 1.3, 1], ...Array.from({ length: n - 1 }, (_, i) => [lerp(e * 1.3, 1 - e * 1.3, (i + 1) / n), 1]), [1 - e * 1.3, 1], [1 - e * 0.6, 1 + lip], [1, 0.7 + lip * 0.5], [1, -1]];
    const U = axis(nu, w / lu), W = axis(nv, w / lv), rows = W.map(([v, hv]) => U.map(([u, hu]) => { const e = Math.min(hv, hu); return at(u, v, (e < 1 ? e : Math.max(hv, hu)) * t); }));
    this.surf(rows.reverse(), { open: true, angle: 50 });
    if (o.rivets) { const c0 = this.cur, [ru, rv] = o.rivets, rr = o.rr || t * 0.8, iu = Math.min(0.2, w / lu * 2.4), iv = Math.min(0.2, w / lv * 2.4), put = (u, v) => this.rivet(at(u, v, t * 0.9), at(u, v, t * 2), rr); if (o.riv) this.mat(o.riv);
      for (let i = 0; i < ru; i++) { const f = lerp(iu, 1 - iu, ru === 1 ? 0.5 : i / (ru - 1)); put(f, iv); put(f, 1 - iv); } for (let i = 1; i < rv - 1; i++) { const f = lerp(iv, 1 - iv, i / (rv - 1)); put(iu, f); put(1 - iu, f); } this.cur = c0; }
    return this;
  };
  // a domed rivet at p, facing q
  MB.prototype.rivet = function (p, q, r) {
    const d = V(q[0] - p[0], q[1] - p[1], q[2] - p[2]).normalize(); this.push().t(p[0], p[1], p[2]); this.m.multiply(new THREE.Matrix4().makeRotationFromQuaternion(new THREE.Quaternion().setFromUnitVectors(V(0, 1, 0), d)));
    this.revolve([[r, -r * 0.2], [r * 0.82, r * 0.42], [0, r * 0.72]], r * scaleOf(this) > HD.tol * 8 ? 8 : 6, { open: true, angle: 80, wear: 0 }); return this.pop();
  };
  // cloth / membrane: f(u, v) -> point, both sides
  MB.prototype.sheet = function (nu, nv, f, o = {}) { const rows = []; for (let j = 0; j <= nv; j++) { const a = []; for (let i = 0; i <= nu; i++) a.push(f(i / nu, j / nv)); rows.push(a); } return this.surf(rows, Object.assign({ two: true, angle: 80, wear: 0 }, o)); };
  // a sculpted body: soft unions of round shapes, skinned as one smooth surface.
  // parts: { b: [c, r3, (rx, ry, rz)] ellipsoid | s: [a, b, ra, rb] tapered limb | q: [c, half3, round, (rx,ry,rz)] rounded block, k: blend width, m: material, cut: true (carve), mir: true (mirror in x) }
  // o: base: true (parts without a material keep the current one; without it they take the nearest painted part's), cell (grid size), groove: [{ n: axis index, at, w, d, (lim: (x,y,z)=>bool) }] engraved lines
  MB.prototype.sculpt = function (parts, o = {}) {
    const P = []; for (const p of parts) { const rot = p.b ? p.b[2] : p.q ? p.q[3] : null; const e = { ...p, k: p.k ?? o.k ?? HD.u * 0.08 }; if (rot) e.inv = new THREE.Matrix4().makeRotationFromEuler(new THREE.Euler(...rot)).transpose().elements; P.push(e); }
    const prim = (p, x, y, z) => {
      if (p.s) { const [a, b, ra, rb] = p.s, dx = b[0] - a[0], dy = b[1] - a[1], dz = b[2] - a[2], t = clamp(((x - a[0]) * dx + (y - a[1]) * dy + (z - a[2]) * dz) / (dx * dx + dy * dy + dz * dz || 1), 0, 1); return Math.hypot(x - a[0] - dx * t, y - a[1] - dy * t, z - a[2] - dz * t) - lerp(ra, rb, t); }
      const c = p.b ? p.b[0] : p.q[0]; let X = x - c[0], Y = y - c[1], Z = z - c[2]; if (p.inv) { const m = p.inv, a = m[0] * X + m[4] * Y + m[8] * Z, b = m[1] * X + m[5] * Y + m[9] * Z; Z = m[2] * X + m[6] * Y + m[10] * Z; X = a; Y = b; }
      if (p.b) { const r = p.b[1], k0 = Math.hypot(X / r[0], Y / r[1], Z / r[2]), k1 = Math.hypot(X / (r[0] * r[0]), Y / (r[1] * r[1]), Z / (r[2] * r[2])); return k1 < 1e-9 ? -Math.min(...r) : k0 * (k0 - 1) / k1; }
      const h = p.q[1], r = p.q[2], a = Math.abs(X) - h[0] + r, b = Math.abs(Y) - h[1] + r, d = Math.abs(Z) - h[2] + r; return Math.hypot(Math.max(a, 0), Math.max(b, 0), Math.max(d, 0)) + Math.min(Math.max(a, b, d), 0) - r;
    };
    const one = (p, x, y, z) => p.mir ? Math.min(prim(p, x, y, z), prim(p, -x, y, z)) : prim(p, x, y, z);
    const F = (x, y, z) => { let d = 1e3; for (const p of P) { const e = one(p, x, y, z), k = p.k; if (p.cut) { const h = Math.max(k - Math.abs(-e - d), 0) / k; d = Math.max(d, -e) + h * h * k * 0.25; } else { const h = Math.max(k - Math.abs(e - d), 0) / k; d = Math.min(d, e) - h * h * k * 0.25; } }
      if (o.groove) for (const g of o.groove) { const q = [x, y, z][g.n] - g.at; if (Math.abs(q) < g.w * 2 && (!g.lim || g.lim(x, y, z))) d += g.d * Math.exp(-(q * q) / (g.w * g.w) * 2); } return d; };
    const lo = [1e9, 1e9, 1e9], hi = [-1e9, -1e9, -1e9], ex = (x, y, z, r) => { [x, y, z].forEach((v, i) => { lo[i] = Math.min(lo[i], v - r); hi[i] = Math.max(hi[i], v + r); }); };
    for (const p of P) if (!p.cut) for (const s of p.mir ? [1, -1] : [1]) { if (p.s) { ex(s * p.s[0][0], p.s[0][1], p.s[0][2], p.s[2]); ex(s * p.s[1][0], p.s[1][1], p.s[1][2], p.s[3]); } else { const c = (p.b || p.q)[0], r = (p.b || p.q)[1]; const R = p.inv ? Math.hypot(...r) : 0; ex(s * c[0] - (R || r[0]), c[1] - (R || r[1]), c[2] - (R || r[2]), 0); ex(s * c[0] + (R || r[0]), c[1] + (R || r[1]), c[2] + (R || r[2]), 0); } }
    const cell = o.cell || HD.u * 0.05, G = [0, 1, 2].map(i => Math.ceil((hi[i] - lo[i]) / cell) + 5), O = lo.map((v, i) => (i ? v - cell * 2 : -(G[0] - 1) / 2 * cell + (lo[0] + hi[0]) / 2)), [gx, gy, gz] = G;
    const D = new Float32Array(gx * gy * gz), I = (i, j, k) => i + gx * (j + gy * k);
    for (let k = 0; k < gz; k++) for (let j = 0; j < gy; j++) for (let i = 0; i < gx; i++) D[I(i, j, k)] = F(O[0] + i * cell, O[1] + j * cell, O[2] + k * cell);
    const vi = new Int32Array(D.length).fill(-1), vs = [], fs = [], N = [];
    const grad = (x, y, z) => { const e = cell * 0.35, a = F(x + e, y, z) - F(x - e, y, z), b = F(x, y + e, z) - F(x, y - e, z), c = F(x, y, z + e) - F(x, y, z - e), l = Math.hypot(a, b, c) || 1; return [a / l, b / l, c / l]; };
    for (let k = 0; k < gz - 1; k++) for (let j = 0; j < gy - 1; j++) for (let i = 0; i < gx - 1; i++) {
      let s = [0, 0, 0], n = 0; const c = []; for (let q = 0; q < 8; q++) c.push(D[I(i + (q & 1), j + (q >> 1 & 1), k + (q >> 2))]);
      let m = 0; for (let q = 0; q < 8; q++) if (c[q] < 0) m |= 1 << q; if (m === 0 || m === 255) continue;
      for (let a = 0; a < 8; a++) for (const ax of [1, 2, 4]) { const b = a | ax; if (b === a || (c[a] < 0) === (c[b] < 0)) continue; const t = c[a] / (c[a] - c[b]); s[0] += (a & 1) + (ax === 1 ? t : 0); s[1] += (a >> 1 & 1) + (ax === 2 ? t : 0); s[2] += (a >> 2) + (ax === 4 ? t : 0); n++; }
      let p = [O[0] + (i + s[0] / n) * cell, O[1] + (j + s[1] / n) * cell, O[2] + (k + s[2] / n) * cell];
      for (let q = 0; q < 2; q++) { const g = grad(...p), d = clamp(F(...p), -cell, cell) * 0.9; p = [p[0] - g[0] * d, p[1] - g[1] * d, p[2] - g[2] * d]; }
      vi[I(i, j, k)] = vs.length; vs.push(p); N.push(grad(...p));
    }
    const st = [1, gx, gx * gy]; for (let k = 1; k < gz - 1; k++) for (let j = 1; j < gy - 1; j++) for (let i = 1; i < gx - 1; i++) for (let a = 0; a < 3; a++) {
      const q = I(i, j, k), d0 = D[q], d1 = D[q + st[a]]; if ((d0 < 0) === (d1 < 0)) continue; const u = st[(a + 1) % 3], v = st[(a + 2) % 3], f = [vi[q], vi[q - u], vi[q - u - v], vi[q - v]]; if (f.some(x => x < 0)) continue; fs.push(d0 < 0 ? f : f.reverse()); }
    const pm = P.some(p => p.m) ? (i, v) => { let b = null, bd = 1e9; for (const p of P) if (p.m || o.base) { const d = Math.abs(one(p, v[0], v[1], v[2])) * (p.cut ? 0.6 : 1); if (d < bd) { bd = d; b = p.m || null; } } return b; } : null;
    return this.mesh(vs, fs, { nrm: this.warp ? null : N, col: o.col || pm, angle: 80, wear: o.wear ?? 0.6 });
  };

  // a thick bent plate over any curved patch: f(u, v) -> point, u and v 0..1. o.c: a point behind the plate (its outside faces away from it),
  // rim (raised lip, x t), thin (no lip, fewer triangles: scales)
  MB.prototype.bent = function (f, nu, nv, t, o = {}) {
    const e = 1e-3, g = (u, v) => V(...f(u, v)), nr = (u, v) => V().crossVectors(V().subVectors(g(u, Math.min(1, v + e)), g(u, Math.max(0, v - e))), V().subVectors(g(Math.min(1, u + e), v), g(Math.max(0, u - e), v))).normalize();
    const s = o.c && nr(0.5, 0.5).dot(g(0.5, 0.5).sub(V(...o.c))) < 0 ? -1 : 1, lip = o.rim ?? 0.5, lu = g(0, 0.5).distanceTo(g(0.5, 0.5)) + g(0.5, 0.5).distanceTo(g(1, 0.5)), lv = g(0.5, 0).distanceTo(g(0.5, 1)), w = Math.min(t * 1.5, lu * 0.12, lv * 0.12);
    const axis = (n, l) => { const q = w / l, m = Array.from({ length: n - 1 }, (_, i) => [lerp(q * 1.3, 1 - q * 1.3, (i + 1) / n), 1]); return o.thin ? [[0, -0.6], [0, 1], ...m, [1, 1], [1, -0.6]] : [[0, -1], [0, 0.7 + lip * 0.5], [q * 0.6, 1 + lip], [q * 1.3, 1], ...m, [1 - q * 1.3, 1], [1 - q * 0.6, 1 + lip], [1, 0.7 + lip * 0.5], [1, -1]]; };
    const U = axis(nu, lu), W = axis(nv, lv), rows = W.map(([v, hv]) => U.map(([u, hu]) => { const m = Math.min(hv, hu), h = m < 1 ? m : Math.max(hv, hu), p = g(u, v), n = nr(u, v); return [p.x + n.x * s * h * t, p.y + n.y * s * h * t, p.z + n.z * s * h * t]; }));
    return this.surf(s < 0 ? rows.reverse() : rows, { open: true, angle: o.angle ?? 50 });
  };

  for (const k in hd) hd[k] = HD.count(k, hd[k]);
  for (const k of ['thorn', 'sweep', 'shell', 'wrap', 'rivet', 'sheet', 'sculpt', 'revolve', 'surf', 'bent']) MB.prototype[k] = HD.count(k, MB.prototype[k]);

  // ------------------------------------------------------------------------------------------------ the mob kit, HD versions
  HD.kit = (B, K) => {
    const u = K.u, sw = window.__ksx;
    // the shared palette: aged brass, old ivory and grey steel (V6.2's were tuned for flat shapes and burn out on rounded, mirrored ones)
    K.brass = ['#94703c', 0.36, 1, 0]; K.bone = ['#b5a37e', 0.5, 0, 0]; K.spike = ['#8b8479', 0.32, 1, 0]; K.steel = ['#6f6b66', 0.34, 1, 0];
    // a pipe / rod from a to b with an optional collar at each end; tapers like V6.2's
    const seg0 = K.seg; K.seg = (a, b, r0, r1 = r0, n = 6) => seg0(a, b, r0, r1, n);
    K.ball = (x, y, z, r, sx = 1, sy = 1, sz = 1) => { B.push().t(x, y, z).s(sx, sy, sz).sphere(r, 1).pop(); return K; };
    K.nub = (x, y, z, r) => { B.push().t(x, y, z).s(1, 0.8, 1).sphere(r, 1).pop(); return K; };
    // a curved spike: bends by `hook` (fraction of its length) toward `to`
    K.horn = (p, d, len, r, hook = 0.25, to = [0, 0, -1]) => { const l = Math.hypot(...d) || 1, q = (t) => [0, 1, 2].map(c => p[c] + d[c] / l * len * t + to[c] * len * hook * t * t); B.sweep([q(-0.08), q(0.3), q(0.68), q(1)], [r * 1.1, r * 0.86, r * 0.5, r * 0.06], { sub: len > HD.tol * 70 ? 2 : 1, wear: 0.3, n: HD.sides(r, 5, 14) }); return K; };
    K.sweep = (pts, r, o) => { B.sweep(pts, r, o); return K; };
    // a coil spring from a to b
    K.spring = (a, b, R, r, turns) => { const d = V(b[0] - a[0], b[1] - a[1], b[2] - a[2]), L = d.length(), pts = [], n = Math.ceil(turns * 7); for (let i = 0; i <= n; i++) { const t = i / n * turns * TAU; pts.push([Math.cos(t) * R, i / n * L, Math.sin(t) * R]); } B.push().t(...a); B.m.multiply(new THREE.Matrix4().makeRotationFromQuaternion(new THREE.Quaternion().setFromUnitVectors(V(0, 1, 0), d.normalize()))); B.sweep(pts, r, { sub: 1, n: 5, angle: 80 }); B.pop(); return K; };
    // an eye: a dark socket ring, a burning lens, a heavy iron lid (o.lid: tilt, 0 = none)
    K.lens = (x, y, z, r, d = [0, 0, 1], o = {}) => { for (const s of o.one ? [1] : [1, -1]) { B.push().t(s * x, y, z); B.m.multiply(new THREE.Matrix4().makeRotationFromQuaternion(new THREE.Quaternion().setFromUnitVectors(V(0, 1, 0), V(s * d[0], d[1], d[2]).normalize())));
      B.mat(o.rim || K.brass); hd.torus.call(B, r * 1.12, r * 0.24); B.mat(K.dark); B.push().t(0, -r * 0.25, 0); B.revolve([[r * 1.15, -r * 0.3], [r * 1.1, 0], [0, 0]], 12, { open: true }); B.pop(); B.mat(K.eye); B.push().t(0, -r * 0.12, 0).s(1, 0.62, 1); hd.sphere.call(B, r * 0.92); B.pop(); B.pop(); }
      if (o.lid) for (const s of o.one ? [1] : [1, -1]) { B.mat(o.lidM || K.iron); B.push().t(s * x, y, z).rz(-s * o.lid); B.shell([0, 0, -r * 0.5], [r * 1.34, r * 1.34, r * 1.5], -66, 66, 0, 62, r * 0.22, { rim: 0.2 }); B.pop(); } return K; };
    // chain of real links
    K.chain = (a, b, n, r) => { const d = V(b[0] - a[0], b[1] - a[1], b[2] - a[2]), L = d.length() / n, q = new THREE.Quaternion().setFromUnitVectors(V(0, 1, 0), d.clone().normalize()); for (let i = 0; i < n; i++) { const f = (i + 0.5) / n; B.push().t(a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f); B.m.multiply(new THREE.Matrix4().makeRotationFromQuaternion(q)); B.ry(i % 2 ? Math.PI / 2 : 0); const w = r * 1.5, h = L * 0.62; B.sweep([[w, -h * 0.5, 0], [w, h * 0.5, 0], [0, h + w * 0.2, 0], [-w, h * 0.5, 0], [-w, -h * 0.5, 0], [0, -h - w * 0.2, 0]], r * 0.55, { loop: true, sub: 2, n: 5, wear: 0 }); B.pop(); } return K; };
    // tank tread as one belt with raised, rounded links round its road wheels
    K.tread = (x, len, h, w, z0 = 0) => {
      const R = h * 0.5, a = len / 2 - R, per = 4 * a + TAU * R, nl = Math.max(12, Math.round(per / (h * 0.36))), pts = [], T = 0.17 * R;
      const on = (s, r) => { s = ((s % per) + per) % per; if (s < 2 * a) return [z0 - a + s, R + r]; s -= 2 * a; if (s < Math.PI * R) { const t = s / R; return [z0 + a + Math.sin(t) * r, R + Math.cos(t) * r]; } s -= Math.PI * R; if (s < 2 * a) return [z0 + a - s, R - r]; s -= 2 * a; const t = s / R; return [z0 - a - Math.sin(t) * r, R - Math.cos(t) * r]; };
      const rows = []; for (let i = 0; i < nl; i++) for (const [f, o, k] of [[0, -T, 0.94], [0.16, 0, 1], [0.72, 0, 1], [0.88, -T, 0.94]]) { const s = (i + f) / nl * per, row = []; for (const [xx, r] of [[-1, R - T * 2.2], [-1, R + o - T * 0.5], [-0.86, R + o], [0.86, R + o], [1, R + o - T * 0.5], [1, R - T * 2.2]]) { const p = on(s, r); row.push([x + xx * k * w / 2, p[1], p[0]]); } rows.push(row); }
      B.mat(K.dark); B.surf(rows, { close: true, loop: true, angle: 38 });
      const wr = R * 0.78, n = Math.max(3, Math.round(len / (wr * 2.15))), out = Math.sign(x || 1);
      B.mat(K.iron); hd.box.call(B.push().t(x, R, z0), w * 0.5, h * 0.42, len - h * 0.8); B.pop();   // the frame between the wheels
      for (let i = 0; i < n; i++) { const zz = z0 - a + i / (n - 1) * 2 * a; B.spin(x, R, zz, 1, 0, 0, 1 / R, 0); B.push().t(x + out * w * 0.36, R, zz).rz(-out * Math.PI / 2);
        B.mat(K.rust); B.revolve(HD.fillet([[wr, -w * 0.1], [wr, w * 0.1], [wr * 0.72, w * 0.12], [wr * 0.62, w * 0.02], [wr * 0.36, w * 0.04]], wr * 0.05, 1), HD.sides(wr, 12, 22), { open: true, angle: 40 }); B.mat(K.brass); B.revolve([[wr * 0.36, w * 0.02], [wr * 0.32, w * 0.16], [wr * 0.16, w * 0.21], [0, w * 0.22]], 10, { open: true, angle: 50 });
        B.mat(K.steel); for (let q = 0; q < 5; q++) { const t = q / 5 * TAU; B.rivet([Math.cos(t) * wr * 0.5, w * 0.03, Math.sin(t) * wr * 0.5], [Math.cos(t) * wr * 0.5, w, Math.sin(t) * wr * 0.5], wr * 0.09); } B.pop(); B.nospin(); }
      return K;
    };
    // a leg of the walkers: a muscled thigh under a bent plate, a brass axle for a knee, a shin with a piston behind it, a clawed foot
    K.leg = (hip, knee, foot, r, om, ph, amp = 0.45, ax = [1, 0, 0], claw = true, knob = true) => {
      sw.swingD(B, hip[0], hip[1], hip[2], ax[0], ax[1], ax[2], amp, om, ph);
      const mid = (a, b, f, o = [0, 0, 0]) => [0, 1, 2].map(c => lerp(a[c], b[c], f) + o[c] * r), out = Math.sign(hip[0]) || 1;
      B.mat(K.iron); B.sweep([hip, mid(hip, knee, 0.4, [0, 0, 0.25]), knee], [r * 1.15, r * 1.45, r * 0.8], { sub: 3 });
      B.mat(K.dark); B.sweep([knee, mid(knee, foot, 0.35, [0, 0, -0.18]), foot], [r * 0.72, r * 0.86, r * 0.5], { sub: 3 });
      if (knob) {
        B.mat(K.rust); { const a = mid(hip, knee, 0.14), b = mid(hip, knee, 0.8), c = mid(a, b, 0.5), L = Math.hypot(b[0] - a[0], b[1] - a[1], b[2] - a[2]); B.push().t(...c); B.m.multiply(new THREE.Matrix4().makeRotationFromQuaternion(new THREE.Quaternion().setFromUnitVectors(V(0, 0, 1), V(b[0] - a[0], b[1] - a[1], b[2] - a[2]).normalize()))); B.rz(-out * Math.PI / 2); B.shell([0, 0, 0], [r * 1.5, r * 1.5, L * 0.72], -62, 62, -48, 48, r * 0.22, { rim: 0.4, rivets: [2, 2], riv: K.brass, rr: r * 0.15 }); B.pop(); }
        B.mat(K.brass); B.push().t(...knee).rz(Math.PI / 2); B.revolve(fillet([[0, -r * 1.05], [r * 0.7, -r * 1.0], [r * 0.95, -r * 0.55], [r * 0.95, r * 0.55], [r * 0.7, r * 1.0], [0, r * 1.05]], r * 0.2, 1), HD.sides(r, 10, 16)); B.pop();
        B.mat(K.steel); K.seg(mid(knee, foot, 0.06, [0, 0, -1.05]), mid(knee, foot, 0.62, [0, 0, -0.95]), r * 0.2); B.mat(K.brass); K.seg(mid(knee, foot, 0.36, [0, 0, -1.0]), mid(knee, foot, 0.72, [0, 0, -0.9]), r * 0.32);
      } else { B.mat(K.brass); K.ball(...knee, r * 1.02); }
      if (claw) { const y = Math.max(foot[1], r * 0.55); B.mat(K.iron); K.ball(foot[0], y, foot[2] + r * 0.25, r * 0.78, 1.05, 0.72, 1.3); B.mat(K.spike); for (const f of knob ? [-1, 0, 1] : [0]) K.horn([foot[0] + f * r * 0.5, y * 0.8, foot[2] + r * 0.85], [f * 0.35, 0.05, 1], r * 1.15, r * 0.3, 0.45, [0, -1, 0]); }
      B.nospin(); return K;
    };
    // a heavy beast's leg (the ram bulls): a thick thigh under two lapped plates, a brass axle with an iron cap, a greave over the shin, a broad
    // iron hoof with toe caps that swings with the leg. r = V6.2's leg radius
    K.bigLeg = (hip, knee, foot, r, om, ph, amp = 0.4) => {
      sw.swingD(B, hip[0], hip[1], hip[2], 1, 0, 0, amp, om, ph);
      const out = Math.sign(hip[0]) || 1, q = [foot[0], r * 1.1, foot[2] - r * 0.1], mid = (a, b, f, o = [0, 0, 0]) => [0, 1, 2].map(c => lerp(a[c], b[c], f) + o[c] * r);
      const along = (a, b) => { const c = mid(a, b, 0.5); B.push().t(...c); B.m.multiply(new THREE.Matrix4().makeRotationFromQuaternion(new THREE.Quaternion().setFromUnitVectors(V(0, 0, 1), V(b[0] - a[0], b[1] - a[1], b[2] - a[2]).normalize()))); return Math.hypot(b[0] - a[0], b[1] - a[1], b[2] - a[2]); };
      B.mat(K.iron); B.sweep([hip, mid(hip, knee, 0.45, [0, 0, 0.2]), knee], [r * 1.5, r * 1.7, r * 0.95], { sub: 2 });
      for (const [f0, f1, w, m] of [[0.42, 1.0, 1.62, K.iron], [-0.12, 0.66, 1.95, K.rust]]) { B.mat(m); const L = along(mid(hip, knee, f0), mid(hip, knee, f1)); B.rz(-out * Math.PI / 2); B.shell([0, 0, 0], [r * w, r * w, L * 0.8], -74, 74, -46, 46, r * 0.2, { rim: 0.6, rivets: [2, 2], riv: K.brass, rr: r * 0.14 }); B.pop(); }
      B.mat(K.brass); B.push().t(...knee).rz(Math.PI / 2); B.revolve(fillet([[0, -r * 1.2], [r * 0.75, -r * 1.15], [r * 1.0, -r * 0.6], [r * 1.0, r * 0.6], [r * 0.75, r * 1.15], [0, r * 1.2]], r * 0.2, 1), HD.sides(r, 10, 18)); B.pop();
      B.mat(K.dark); B.sweep([knee, mid(knee, q, 0.45, [0, 0, -0.12]), q], [r * 0.85, r * 0.98, r * 0.8], { sub: 2 });
      B.mat(K.iron); { const c = mid(knee, q, 0.42), L = Math.abs(knee[1] - q[1]); B.shell(c, [r * 1.12, L * 0.85, r * 1.14], -82, 82, -38, 58, r * 0.17, { axis: 'y', rim: 0.7, rivets: [2, 2], riv: K.brass, rr: r * 0.11 }); }
      B.mat(K.steel); K.seg(mid(knee, q, 0.08, [0, 0, -1.15]), mid(knee, q, 0.8, [0, 0, -1.1]), r * 0.2); B.mat(K.brass); K.seg(mid(knee, q, 0.45, [0, 0, -1.13]), mid(knee, q, 0.9, [0, 0, -1.08]), r * 0.32);
      B.mat(K.dark); B.push().t(foot[0], 0, foot[2] + r * 0.18).s(1, 1, 1.22); B.revolve(fillet([[0, 0], [r * 1.48, 0], [r * 1.5, r * 0.42], [r * 1.12, r * 0.95], [r * 0.86, r * 1.3], [0, r * 1.42]], r * 0.22, 2), HD.sides(r * 1.5, 12, 22)); B.pop();
      B.mat(K.brass); B.push().t(foot[0], r * 1.22, foot[2] + r * 0.12).s(1, 1, 1.15); hd.torus.call(B, r * 0.92, r * 0.14); B.pop();
      B.mat(K.spike); for (const f of [-1, 0, 1]) K.horn([foot[0] + f * r * 0.72, r * 0.42, foot[2] + r * (1.75 - Math.abs(f) * 0.28)], [f * 0.35, 0.12, 1], r * 0.85, r * 0.34, 0.5, [0, -1, 0]);
      B.nospin(); return K;
    };
    // a spider leg: plated thigh, geared brass knee with a spur, and a sickle of a shin that ends in a point
    K.bugLeg = (sx, hip, reach, kneeH, z, r, om, ph, amp = 0.45, fz = 0) => {
      const knee = [hip[0] + sx * reach * 0.55, hip[1] + kneeH, hip[2] + z * 0.4], foot = [hip[0] + sx * reach, 0, hip[2] + z + fz], at = (a, b, f, o = [0, 0, 0]) => [0, 1, 2].map(c => lerp(a[c], b[c], f) + o[c] * r);
      sw.swingD(B, hip[0], hip[1], hip[2], 0, 1, -sx * 0.55, amp, om, ph);
      B.mat(K.dark); K.ball(...hip, r * 1.35);
      B.mat(K.iron); B.sweep([hip, at(hip, knee, 0.5, [0, 0.45, 0]), knee], [r * 0.95, r * 1.15, r * 0.7], { sub: 3 });
      B.mat(K.rust); B.sweep([at(hip, knee, 0.16, [0, 0.2, 0]), at(hip, knee, 0.45, [0, 0.62, 0]), at(hip, knee, 0.84, [0, 0.3, 0])], [r * 1.35, r * 1.75, r * 1.05], { sub: 3, wear: 1 });
      B.mat(K.brass); for (const f of [0.2, 0.8]) { const p = at(hip, knee, f, [0, f < 0.5 ? 0.25 : 0.32, 0]), q = at(hip, knee, f + 0.05, [0, 0.3, 0]); K.seg(p, q, r * (f < 0.5 ? 1.5 : 1.22)); }
      B.push().t(...knee).rx(Math.PI / 2); B.revolve(fillet([[0, -r * 1.1], [r * 0.6, -r * 1.05], [r * 1.05, -r * 0.6], [r * 1.05, r * 0.6], [r * 0.6, r * 1.05], [0, r * 1.1]], r * 0.2, 1), HD.sides(r * 1.1, 8, 16)); B.pop();
      B.mat(K.spike); K.horn(at(knee, knee, 0, [0, 0.6, 0]), [sx * 0.35, 1, 0], r * 2.4, r * 0.42, 0.3, [sx, 0, 0]);
      const L = foot[0] - knee[0], H = knee[1]; B.mat(K.dark); B.sweep([knee, [knee[0] + L * 0.62, H * 0.66, at(knee, foot, 0.34)[2]], [knee[0] + L * 0.95, H * 0.3, at(knee, foot, 0.7)[2]], [foot[0], r * 0.9, foot[2]]], [r * 0.82, r * 0.95, r * 0.66, r * 0.42], { sub: 3 });
      B.mat(K.iron); B.sweep([[knee[0] + L * 0.5, H * 0.74, at(knee, foot, 0.26)[2]], [knee[0] + L * 0.72, H * 0.55, at(knee, foot, 0.45)[2]], [knee[0] + L * 0.86, H * 0.42, at(knee, foot, 0.58)[2]]], [r * 0.98, r * 1.2, r * 0.85], { sub: 2, wear: 1 });
      B.mat(K.spike); K.seg([foot[0], r * 1.3, foot[2]], [foot[0] + sx * r * 0.2, 0, foot[2] + r * 0.2], r * 0.5, 0); B.nospin(); return K;
    };
    // a back plate of the serpents: bent over a body of radius r at z, its rear edge flared over the next one. o: az [from, to] degrees (0 = up,
    // + = +x), wx / wy (width, height x r), flare, peak / lobe (how far the rear edge reaches back at the middle / the ends, x len), rivets
    K.tergite = (z, y, r, len, o = {}) => { const [a0, a1] = o.az || [-108, 108], D = Math.PI / 180, wx = o.wx || 1, wy = o.wy || 1, fl = o.flare ?? 0.14, t = o.t || r * 0.09, S = HD.sides(r, 14, 40);
      const f = (q, v) => { const a = lerp(a0, a1, q) * D, k = 1 + (o.out || 0) + fl * v * v, e = Math.abs(q * 2 - 1), back = (o.peak || 0) * Math.max(0, 1 - e * 2.6) + (o.lobe || 0) * Math.max(0, e * 1.7 - 0.7); return [Math.sin(a) * r * wx * k, y + Math.cos(a) * r * wy * k, z + len * (0.5 - v * (1 + back))]; };
      B.bent(f, Math.max(4, Math.ceil(S * (a1 - a0) / 360)), o.nv || 3, t, { c: [0, y, z], rim: o.rim ?? 0.6 });
      if (o.rivets) { const c = B.cur; B.mat(o.riv || K.brass); for (let i = 0; i < o.rivets; i++) { const p = f(lerp(0.09, 0.91, i / (o.rivets - 1)), 0.68); B.rivet([p[0], p[1] + (p[1] - y) / r * t, p[2]], [p[0] * 2, p[1] * 2 - y, p[2]], o.rr || r * 0.055); } B.cur = c; } return K; };
    // V6.2's trainWheels, turned on a lathe: a tyre with raked thorns, a dished disc, a steel hub
    K.wheels = (n, segL, r0, taper, wr, xk, o = {}) => { const N = HD.sides(wr, 12, 26), w = wr * 0.42; for (let i = 0; i < n; i++) { const z = -i * segL, x = r0 * (1 - i / (n + taper)) * xk + wr * 0.3; B.mat(K.dark); K.seg([-x, wr, z], [x, wr, z], wr * 0.16);
      for (const sx of [-1, 1]) { B.spin(sx * x, wr, z, 1, 0, 0, 1 / Math.max(0.05, wr), 0); B.push().t(sx * x, wr, z).rz(-sx * Math.PI / 2);
        B.mat(K.iron); B.revolve([[0, -w * 0.4], [wr * 0.86, -w * 0.48], [wr, -w * 0.3], [wr, w * 0.3], [wr * 0.9, w * 0.52], [wr * 0.76, w * 0.46]], N, { open: true, angle: 40 }); B.mat(K.rust); B.revolve([[wr * 0.76, w * 0.46], [wr * 0.7, w * 0.12], [wr * 0.36, w * 0.24]], N, { open: true, angle: 40 }); B.mat(K.steel); B.revolve([[wr * 0.36, w * 0.24], [wr * 0.33, w * 0.62], [wr * 0.18, w * 0.78], [0, w * 0.82]], 10, { open: true, angle: 45 });
        B.mat(K.steel); const m = o.bolts ?? 5; for (let k = 0; k < m; k++) { const a = (k + 0.5) / m * TAU, c = Math.cos(a) * wr * 0.54, d = Math.sin(a) * wr * 0.54; B.rivet([c, w * 0.18, d], [c, w * 2, d], wr * 0.075); } B.pop();
        B.mat(K.spike); for (let k = 0; k < 5; k++) { const a = k / 5 * TAU; K.spk([sx * x, wr + Math.cos(a) * wr * 0.95, z + Math.sin(a) * wr * 0.95], [0, Math.cos(a), Math.sin(a)], wr * 0.3, wr * 0.1); } B.nospin(); } } return K; };
    // an armoured tentacle through pts, radius r0 -> r1: a smooth core under n lapped cuffs, thorns on its back, suckers below
    K.tentacle = (pts, r0, r1, o = {}) => { const m = pts.length - 1, n = o.n || 5, to = o.to || 0.8, rad = (t) => lerp(r0, r1, Math.pow(t, 0.85)), at = (t) => { const x = clamp(t, 0, 1) * m, i = Math.min(m - 1, Math.floor(x)), g = (k) => pts[clamp(k, 0, m)]; return [0, 1, 2].map(c => cat(g(i - 1)[c], g(i)[c], g(i + 1)[c], g(i + 2)[c], x - i)); };
      B.mat(K.dark); B.sweep(pts, rad, { sub: 2, n: HD.sides(r0, 8, 12) });
      for (let i = 0; i < n; i++) { const a = i / n * to, b = (i + 1.06) / n * to, R = rad((a + b) / 2); B.mat(i % 2 ? K.iron : K.rust); B.sweep([at(a), at(lerp(a, b, 0.5)), at(b)], (t) => rad(lerp(a, b, t)) * (1.07 + 0.24 * t * t), { sub: 2, n: HD.sides(R * 1.2, 10, 16), caps: 'none', flip: true, wear: 1 });
        const p = at(lerp(a, b, 0.62)), q = at(lerp(a, b, 0.72)), l = Math.hypot(q[0] - p[0], q[1] - p[1], q[2] - p[2]) || 1, d = [0, 1, 2].map(c => (q[c] - p[c]) / l), up = V(0, 1, 0).addScaledVector(V(...d), -d[1]).normalize(); B.mat(K.spike); K.horn([p[0] + up.x * R, p[1] + up.y * R, p[2] + up.z * R], [up.x - d[0] * 0.3, up.y - d[1] * 0.3, up.z - d[2] * 0.3], R * 1.7, R * 0.3, 0.3, d); }
      B.mat(K.bone); const k = o.suckers ?? 8; for (let i = 0; i < k; i++) { const t = lerp(0.3, 0.96, i / (k - 1)), p = at(t), q = at(t + 0.02), d = V(q[0] - p[0], q[1] - p[1], q[2] - p[2]).normalize(), up = V(0, 1, 0).addScaledVector(d, -d.y).normalize(), sd = V().crossVectors(up, d), R = rad(t) * (t < to ? 1.2 : 0.95); for (const s of [-1, 1]) { const v = sd.clone().multiplyScalar(s * 0.8).addScaledVector(up, -0.6); B.rivet([p[0] + v.x * R, p[1] + v.y * R, p[2] + v.z * R], [p[0] + v.x * R * 2, p[1] + v.y * R * 2, p[2] + v.z * R * 2], R * 0.3); } } return K; };
    // the self-winding spring's green gear (V6.2 mobTraits' regen, facing z) with a light glowing part, so the distance meshes can keep it: return regen: 1
    K.regen = (x, y, z, r) => { B.spin(x, y, z, 0, 0, 1, 0, -3); B.push().t(x, y, z).rx(Math.PI / 2); B.mat(['#4fe08c', 0.3, 0.2, 1.6]); B.revolve([[r * 0.78, r * 0.16], [r * 0.9, 0], [r * 0.78, -r * 0.16], [r * 0.62, 0], [r * 0.78, r * 0.16]], 14, { open: true, wear: 0 }); B.mat(K.brass); for (let i = 0; i < 8; i++) { const a = i / 8 * TAU; B.push().ry(a).t(r * 0.94, 0, 0).box(r * 0.2, r * 0.2, r * 0.24).pop(); } B.pop(); B.nospin(); return K; };
    // a slender spider leg (same hip, reach and swing as bugLeg): one tapering limb, pinched at its joints, lapped cuffs, a row of thorns, a hooked toe
    K.spiderLeg = (sx, hip, reach, kneeH, z, r, om, ph, amp = 0.45, o = {}) => {
      const knee = [hip[0] + sx * reach * 0.5, hip[1] + kneeH, hip[2] + z * 0.4], foot = [hip[0] + sx * reach, 0, hip[2] + z], L = foot[0] - knee[0], H = knee[1], mz = (f) => lerp(knee[2], foot[2], f);
      const F = [hip, [lerp(hip[0], knee[0], 0.42), lerp(hip[1], knee[1], 0.42) + r * 0.9, lerp(hip[2], knee[2], 0.42)], knee], T = [knee, [knee[0] + L * 0.42, H * 0.86, mz(0.2)], [knee[0] + L * 0.78, H * 0.52, mz(0.5)], [knee[0] + L * 0.96, H * 0.2, mz(0.8)], [foot[0], r * 0.5, foot[2]]];
      const at = (P, t) => { const x = t * (P.length - 1), i = Math.min(P.length - 2, Math.floor(x)), q = (k) => P[clamp(i + k, 0, P.length - 1)]; return [0, 1, 2].map(c => cat(q(-1)[c], q(0)[c], q(1)[c], q(2)[c], x - i)); }, cut = (P, a, b, n = 4) => Array.from({ length: n }, (_, i) => at(P, lerp(a, b, i / (n - 1))));
      const cuff = (P, a, b, rr) => B.sweep(cut(P, a, b), (t) => { const x = t * 2, k = Math.min(1, Math.floor(x)); return r * lerp(rr[k], rr[k + 1], x - k) * (t < 0.01 || t > 0.99 ? 0.72 : 1); }, { sub: 2, caps: 'none', flat: [-1, 1], wear: 1 });   // flat -1: an open sweep faces inward without it
      sw.swingD(B, hip[0], hip[1], hip[2], 0, 1, -sx * 0.55, amp, om, ph);
      B.mat(K.dark); K.ball(...hip, r * 1.5); B.sweep(F, (t) => r * (0.8 + 0.45 * Math.sin(t * Math.PI)), { sub: 2, n: 6 }); B.sweep(T, (t) => r * (0.24 + 0.66 * (1 - t) + 0.12 * Math.sin(t * Math.PI * 3)), { sub: 2, n: 7 });
      B.mat(o.m || K.rust); cuff(F, 0.12, 0.52, [1.2, 1.7, 1.36]); B.mat(o.m2 || K.iron); cuff(F, 0.46, 0.92, [1.24, 1.48, 1.0]);
      B.mat(o.m || K.rust); cuff(T, 0.05, 0.4, [0.95, 1.32, 0.92]); B.mat(o.m2 || K.iron); cuff(T, 0.46, 0.74, [0.82, 1.0, 0.66]);
      B.mat(K.brass); B.push().t(...knee).rx(Math.PI / 2); B.revolve(fillet([[0, -r * 1.15], [r * 0.6, -r * 1.1], [r * 0.98, -r * 0.7], [r * 0.98, r * 0.7], [r * 0.6, r * 1.1], [0, r * 1.15]], r * 0.2, 1), HD.sides(r, 8, 16)); B.pop();
      B.mat(o.spur || K.spike); K.horn([knee[0], knee[1] + r * 0.6, knee[2]], [sx * 0.5, 1, 0], r * 2.6, r * 0.44, 0.35, [sx, 0, 0]);
      for (const t of o.thorns || [0.24, 0.42, 0.6]) { const p = at(T, t); K.horn([p[0] + sx * r * 0.7, p[1], p[2]], [sx, 0.55, 0], r * 1.7 * (1.2 - t), r * 0.24, 0.3, [0, -1, 0]); }
      B.sweep([at(T, 0.93), [foot[0], r * 0.55, foot[2]], [foot[0] + sx * r * 0.35, 0, foot[2] + r * 0.45]], [r * 0.42, r * 0.3, r * 0.04], { sub: 2 }); B.nospin(); return K;
    };
    // a round head of iron with thorns all over it
    K.mace = (x, y, z, r, n = 10) => { B.mat(K.dark); K.ball(x, y, z, r); B.mat(K.iron); for (const a of [0, 1]) { B.push().t(x, y, z); if (a) B.rx(Math.PI / 2); hd.torus.call(B, r * 0.985, r * 0.09); B.pop(); } K.spikes(x, y, z, r, r, r, n, r * 0.72, r * 0.2, 7, -0.95); return K; };
    // spikes on an ellipsoid, as horns raked back
    K.spikes = (cx, cy, cz, rx, ry, rz, n, len, r, seed = 3, yMin = 0.05) => { const rnd = mulberry32(seed); B.mat(K.spike); for (let i = 0; i < n; i++) { const a = (i / n) * TAU * 2.618 + rnd() * 0.6, ny = yMin + (1 - yMin) * ((i + 0.5) / n), nr = Math.sqrt(Math.max(0, 1 - ny * ny)), nx = Math.cos(a) * nr, nz = Math.sin(a) * nr, L = len * (0.75 + rnd() * 0.5); K.spk([cx + nx * rx * 0.95, cy + ny * ry * 0.95, cz + nz * rz * 0.95], [nx / rx, ny / ry, nz / rz], L, r); } return K; };
    // a stack: flared, banded, glowing inside
    K.stack = (x, y, z, r, h, fire = true) => { B.push().t(x, y, z); const n = HD.sides(r, 10, 22); B.mat(K.dark); B.revolve(HD.fillet([[r * 1.25, -h * 0.05], [r * 1.25, h * 0.06], [r * 0.9, h * 0.12], [r * 0.82, h * 0.72], [r * 1.2, h * 0.96], [r * 1.28, h], [r * 1.02, h * 1.01], [r * 0.7, h * 0.8]], r * 0.12, 2), n, { open: true, angle: 45 }); B.mat(K.brass); for (const f of [0.3, 0.62]) { B.push().t(0, h * f, 0); hd.torus.call(B, r * 0.88, r * 0.11); B.pop(); } B.mat(fire ? K.fire : K.dark); B.push().t(0, h * 0.82, 0); B.revolve([[r * 0.8, 0], [0, 0.0001]], n, { open: true, wear: 0 }); B.pop(); B.pop(); return K; };
    // a war banner: a bent, wind-filled cloth with a torn hem
    K.banner = (x, y, z, h, w, m = K.cloth) => { const rr = mulberry32(((x * 97 + y * 13 + z * 31) * 1000) | 0), tear = Array.from({ length: 9 }, () => rr()); B.mat(K.woodD); B.sweep([[x, y, z], [x, y + h * 0.5, z], [x, y + h * 1.02, z]], [h * 0.026, h * 0.022, h * 0.018], { sub: 1 }); B.mat(K.spike); B.push().t(x, y + h * 1.09, z).s(1, 1, 0.35).thorn(h * 0.05, h * 0.2).pop(); B.mat(K.brass); K.ball(x, y + h * 1.0, z, h * 0.034);
      window.__ksx.swingT(B, x, y + h, z, 0, 1, 0, 0.35, 3.1 + (x * 7 % 1), x > 0);
      const at = (f, v) => { const hem = 0.78 + 0.22 * tear[Math.round(f * 8)] - (Math.round(f * 8) % 2) * 0.12; return [x + Math.sin(f * 5.2 + v * 1.6) * w * 0.1 * f, y + h * 0.97 - v * h * 0.62 * hem - f * f * h * 0.05, z - w * f * (1 - 0.06 * v)]; };
      B.mat(m); B.sheet(8, 7, (f, v) => at(f, v), { col: (i, p) => { const v = (y + h * 0.97 - p[1]) / (h * 0.62); return v < 0.1 ? K.clothD : null; } });
      B.mat(K.bone); const c = at(0.52, 0.4); B.push().t(c[0], c[1], c[2]).rz(Math.PI / 2); hd.torus.call(B, w * 0.17, w * 0.032); B.pop(); B.push().t(c[0], c[1], c[2]).rz(Math.PI / 2).s(1, 0.5, 1); hd.sphere.call(B, w * 0.055); B.pop(); B.nospin(); return K; };
    K.ropeBand = (x, y, z, rx, ry, rot = 0, axis = 'z') => { B.mat(K.rope); B.push().t(x, y, z); if (axis === 'z') B.rx(Math.PI / 2); if (rot) B.rz(rot); const r = Math.max(0.012, rx * 0.055), n = 40, pts = [[], []]; for (let i = 0; i < n; i++) { const a = i / n * TAU, t = a * 13; for (const s of [0, 1]) { const q = t + s * Math.PI, R = rx + Math.cos(q) * r * 0.5; pts[s].push([Math.cos(a) * R, Math.sin(q) * r * 0.5, Math.sin(a) * R * ry / rx]); } } for (const p of pts) B.sweep(p, r * 0.62, { loop: true, sub: 1, n: 5, wear: 0 }); B.pop(); return K; };
    // ---- flyers: wings, rotors, feathers, talons
    // a leaf-shaped blade / feather from p along d, its flat side facing nrm: width w, thickness th, bend (x length, toward nrm). o.k: where it is
    // widest (0..1), o.tip: 0 = rounded point, 1 = blunt, -0.22 = spear, o.n: points round it
    K.leaf = (p, d, nrm, len, w, th, bend = 0, o = {}) => { const D = V(...d).normalize(), S = V().crossVectors(V(...nrm), D).normalize(), N = V().crossVectors(D, S), n = o.n || 8, k = o.k ?? 0.35, m = o.st || 7, rows = [];
      for (let i = 0; i <= m; i++) { const t = i / m, f = t < k ? 0.42 + 0.58 * HD.smooth(0, k, t) : Math.max(0.02, Math.pow(1 - Math.pow((t - k) / (1 - k), 1.7 + (o.tip || 0) * 3), 0.8)), r = []; for (let j = 0; j < n; j++) { const a = j / n * TAU, x = Math.cos(a) * w * 0.5 * f, y = Math.sin(a) * th * 0.5 * Math.min(1, f * 1.6) + bend * len * t * t; r.push([0, 1, 2].map(c => p[c] + D.getComponent(c) * len * t + S.getComponent(c) * x + N.getComponent(c) * y)); } rows.push(r); }
      const c = (r) => { const q = [0, 1, 2].map(c => r.reduce((a, v) => a + v[c], 0) / n); return r.map(() => q); }; B.surf([c(rows[0]), ...rows, c(rows[m])], { close: true, angle: 50, wear: o.wear ?? 0.7 }); return K; };
    // V6.2's rotor (same mast, reach and spin) with twisted, round-tipped blades, a collar and a domed spinner
    K.prop = (x, y, z, r, nb = 3, rate = 26, o = {}) => { const w = (o.w || 0.17) * r; B.mat(K.dark); K.seg([x, y - r * (o.mast ?? 0.3), z], [x, y + r * 0.04, z], r * 0.06, r * 0.05); B.mat(K.brass); B.push().t(x, y - r * 0.05, z); hd.torus.call(B, r * 0.085, r * 0.028); B.pop();
      B.spin(x, y, z, 0, 1, 0, 0, rate); for (let i = 0; i < nb; i++) { B.push().t(x, y + r * 0.08, z).ry(-i / nb * TAU); B.mat(K.iron); const rows = [], st = [[0.04, 0.3], [0.14, 0.34], [0.26, 0.8], [0.42, 1], [0.62, 0.96], [0.82, 0.84], [0.93, 0.66], [0.985, 0.36], [1, 0.02]]; for (const [t, k] of st) { const a = lerp(0.62, 0.12, t), c = Math.cos(a), s = Math.sin(a), row = []; for (let j = 0; j < 8; j++) { const q = j / 8 * TAU, u0 = Math.cos(q) * w * 0.5 * k - w * 0.1 * t, v0 = Math.sin(q) * w * (t < 0.2 ? 0.13 : 0.085) * Math.min(1, k * 2) + r * 0.05 * t * t; row.push([t * r, v0 * c + u0 * s, u0 * c - v0 * s]); } rows.push(row); } B.surf(rows, { close: true, angle: 50 }); B.mat(K.brass); K.seg([r * 0.1, 0, 0], [r * 0.2, 0, 0], r * 0.042); B.pop(); }
      B.mat(K.brass); B.push().t(x, y, z); B.revolve([[0, 0], [r * 0.1, r * 0.01], [r * 0.115, r * 0.07], [r * 0.09, r * 0.14], [r * 0.045, r * 0.19], [0, r * 0.205]], HD.sides(r * 0.11, 10, 18), { angle: 60 }); B.pop(); B.nospin(); return K; };
    // a bat's wing where V6.2's K.wing was (same root, span, flap): an elbowed arm, n fingers fanning from the wrist, one billowing membrane
    // with a scalloped hem. o: m2 (hem / patch material), tear (ragged hem 0..1), bone (finger material)
    K.batWing = (sx, root, span, chord, amp, rate, m = K.clothD, n = 4, o = {}) => { sw.swingT(B, root[0], root[1], root[2], 0, 0, sx, amp, rate, 0);
      const arm = [[0, 0, 0], [0.24, 0.13, 0.1], [0.46, 0.25, 0.2], [0.74, 0.29, 0.08], [1, 0.22, -0.3]], P = arm.map(([a, b, c]) => [root[0] + sx * a * span, root[1] + b * span, root[2] + c * chord]), rnd = mulberry32(o.seed || 17 + n), rag = Array.from({ length: n * 6 + 1 }, () => rnd());
      const L = (s) => { const x = clamp(s, 0, 1) * 4, i = Math.min(3, Math.floor(x)), g = (q) => q < 0 ? P[0].map((v, c) => 2 * v - P[1][c]) : q > 4 ? P[4].map((v, c) => 2 * v - P[3][c]) : P[q]; return [0, 1, 2].map(c => cat(g(i - 1)[c], g(i)[c], g(i + 1)[c], g(i + 2)[c], x - i)); };
      const at = (a, v, up = 0) => { const s = a < 0.5 ? a : 0.5 + (a - 0.5) * 0.3, p = L(s), sc = Math.abs(Math.sin(a * n * Math.PI)), i = Math.round(a * n * 6), cut = 0.2 * sc + (o.tear || 0) * 0.22 * rag[i] * (i % n * 6 ? 1 : 0) * Math.min(1, sc * 2); const reach = chord * lerp(1.12, 0.92, a) * (1 - HD.smooth(0.7, 1, a) * 0.2);
        const e = a > 0.999 ? P[4] : [root[0] + sx * span * (0.05 + a * 0.95), root[1] + span * (0.02 + 0.2 * a) - chord * 0.28 * Math.sin(Math.min(1, a * 1.15) * Math.PI * 0.8), root[2] - lerp(reach, chord * 0.3, Math.pow(a, 4))], k = v * (1 - cut);
        return [lerp(p[0], e[0], k), lerp(p[1], e[1], k) + Math.sin(k * Math.PI) * chord * (0.07 + 0.1 * sc) + up, lerp(p[2], e[2], k)]; };
      B.mat(m); B.sheet(n * 6, 6, (a, v) => at(a, v), { col: o.m2 ? (i) => { const row = Math.floor(i / (n * 6 + 1)), q = Math.floor((i % (n * 6 + 1)) / 6); return row === 6 || (o.patch && q === o.patch && row > 2) ? o.m2 : null; } : null });
      B.mat(o.bone || K.woodD); const br = chord * 0.026; for (let i = 0; i < n; i++) { const a = i / n; B.sweep([at(a, 0), at(a, 0.35, br * 0.3), at(a, 0.7, br * 0.3), at(a, 1.03)], [br * 1.15, br, br * 0.8, br * 0.3], { sub: 2, n: 6 }); }
      B.mat(K.iron); B.sweep(P, [chord * 0.062, chord * 0.05, chord * 0.046, chord * 0.032, chord * 0.014], { sub: 4 }); B.mat(K.brass); for (const i of [1, 2]) K.ball(...P[i], chord * 0.068); B.mat(K.dark); K.ball(...root, chord * 0.1);
      B.mat(K.spike); K.horn(P[2], [sx * 0.15, 0.5, 1], chord * 0.3, chord * 0.042, 0.4, [0, -1, 0]); K.horn(L(0.97), [sx, 0.1, -0.5], chord * 0.26, chord * 0.03, 0.2, [0, -1, 0]); B.nospin(); return K; };
    // a paper lantern's skin round y: radius r, half height h, n hoops, the paper billowing between them. o.paper / o.rib materials, o.top (where the
    // caps cut it, 0..1 of h), o.burn: [[angle, height, size]] scorched spots
    K.lanternSkin = (r, h, n, o = {}) => { const N = HD.sides(r, 24, 40), m = 4, rows = [], top = o.top || 0.93, prof = (t) => r * Math.sqrt(Math.max(0, 1 - Math.pow(Math.abs(t), 2.3))), ys = []; for (let j = 0; j <= n * m; j++) ys.push(lerp(-top, top, j / (n * m)));
      ys.forEach((t, j) => { const b = Math.sin((j % m) / m * Math.PI), rr = prof(t) * (0.965 + 0.05 * b), a = []; for (let i = 0; i < N; i++) { const q = i / N * TAU; a.push([Math.sin(q) * rr, t * h, Math.cos(q) * rr]); } rows.push(a); });
      const pc = o.paper || K.paper, c1 = o.shade || o.rib || K.woodD, hot = o.hot || pc; rows.reverse(); B.mat(pc); B.surf(rows, { close: true, open: true, wear: 0, angle: 80, col: (i, p) => { const j = Math.floor(i / N) % m; for (const [a, y, s] of o.burn || []) { const d = Math.hypot(p[0] - Math.sin(a) * r, p[1] - y * h, p[2] - Math.cos(a) * r) / (s * r) + 0.25 * Math.sin(p[0] / r * 13 + p[1] / r * 17); if (d < 1) return ['#1c110b', 0.95, 0, 0]; if (d < 1.35) return ['#5a3014', 0.9, 0, 0.3]; } return j === 0 ? c1 : j === 2 ? hot : pc; } });
      B.mat(o.rib || K.woodD); for (let k = 1; k < n; k++) { const t = lerp(-top, top, k / n); B.push().t(0, t * h, 0); hd.torus.call(B, prof(t) * 0.985, r * 0.02); B.pop(); } return K; };
    // a bird's leg: feathered thigh, thin shin, three hooked toes and a spur
    K.talon = (hip, foot, r, len) => { const mid = [0, 1, 2].map(c => lerp(hip[c], foot[c], 0.45) + (c === 2 ? -r * 1.6 : 0)); B.mat(K.iron); B.sweep([hip, [0, 1, 2].map(c => lerp(hip[c], mid[c], 0.5)), mid], [r * 2, r * 1.9, r * 0.9], { sub: 3 }); B.mat(K.dark); B.sweep([mid, [0, 1, 2].map(c => lerp(mid[c], foot[c], 0.6)), foot], [r * 0.85, r * 0.7, r * 0.85], { sub: 2 }); B.mat(K.brass); K.ball(...mid, r * 1.05); B.mat(K.dark); K.ball(...foot, r * 1.15);
      B.mat(K.spike); for (const [a, b] of [[-0.55, 0.8], [0, 1], [0.55, 0.8], [0, -0.8]]) K.horn(foot, [a, -0.35, b], len * (b < 0 ? 0.75 : 1), r * 0.62, 0.55, [0, -1, 0]); return K; };
    // a furnace mouth: a dished iron frame with rounded bars over the fire
    const g0 = K.grille; K.grille = (x, y, z, w, h, n = 4, d = 0.04) => { B.mat(K.fire); hd.box.call(B.push().t(x, y, z - d * 0.2), w * 1.02, h * 1.02, d * 0.5); B.pop(); B.mat(K.dark); for (let i = 0; i <= n; i++) { const X = x + (i / n - 0.5) * w; B.sweep([[X, y - h * 0.55, z], [X, y, z + d * 1.4], [X, y + h * 0.55, z]], w / n * 0.17, { sub: 2, n: 6 }); } for (const s of [-1, 1]) B.sweep([[x - w * 0.56, y + s * h * 0.55, z], [x, y + s * h * 0.58, z + d * 0.6], [x + w * 0.56, y + s * h * 0.55, z]], Math.min(w, h) * 0.08, { sub: 2 }); return K; };
    // a tongue of fire along d: a curling outer flame with a hotter core
    K.flame = (p, d, len, r, mo = K.fire, mi = mo, bend = 1) => { const l = Math.hypot(...d) || 1, s = [d[1] / l, -d[0] / l, 0.35], q = (t, k) => [0, 1, 2].map(c => p[c] + d[c] / l * len * t + s[c] * r * bend * k); B.mat(mo); B.sweep([q(0, 0), q(0.3, 0.45), q(0.65, -0.35), q(1, 0.35)], [r * 0.72, r, r * 0.5, r * 0.03], { sub: 3, wear: 0 }); if (mi !== mo) { B.mat(mi); B.sweep([[0, 1, 2].map(c => p[c] + d[c] / l * r * 0.2 + (c === 2 ? r * 0.35 : 0)), [0, 1, 2].map(c => q(0.32, 0.4)[c] + (c === 2 ? r * 0.35 : 0)), q(0.62, -0.2)], [r * 0.45, r * 0.62, r * 0.05], { sub: 3, wear: 0 }); } return K; };
    // a hanging strip of torn cloth: from (x, y, z) down L, folded and blown toward `out` (x, z), w wide, turned by `ry`
    K.strip = (x, y, z, w, L, m = K.cloth, o = {}) => { const rr = mulberry32(((x * 97 + y * 13 + z * 31 + L * 7) * 1000) | 0), k = rr() * 6, n = 5, tear = Array.from({ length: n + 1 }, (_, i) => (i % 2 ? 0.86 : 1) - rr() * 0.12), [ox, oz] = o.out || [0, 0], c = Math.cos(o.ry || 0), s = Math.sin(o.ry || 0); B.mat(m);
      B.sheet(n, 6, (u, v) => { const h = v * tear[Math.round(u * n)], a = (u - 0.5) * w * (1 - v * 0.12), f = Math.sin(u * 7 + v * 2.4 + k) * w * 0.1 * (0.35 + v); return [x + a * c + f * s + ox * v * v, y - h * L, z - a * s + f * c + oz * v * v]; }); return K; };
    // ---------------------------------------------------------------- what titans carry with them
    // a dead man's skull, r wide, looking along +Z turned by ry and tipped by rx; `eye`: a light left in its sockets
    K.skullet = (p, r, ry = 0, rx = 0, m = K.bone, o = {}) => { B.push().t(...p).ry(ry).rx(rx).s(r, r, r); B.mat(m);
      B.sculpt([{ b: [[0, 0.28, -0.05], [0.74, 0.72, 0.9]] }, { b: [[0, -0.28, 0.5], [0.46, 0.46, 0.4]], k: 0.2 }, { b: [[0.46, -0.12, 0.5], [0.2, 0.14, 0.3]], mir: true, k: 0.1 },
        { b: [[0.3, 0.06, 0.86], [0.23, 0.21, 0.34], [0, 0, 0.25]], mir: true, cut: true, k: 0.05, m: o.hole || ['#0c0a08', 0.9, 0, 0] }, { b: [[0, -0.24, 0.92], [0.09, 0.15, 0.2]], cut: true, k: 0.03, m: o.hole || ['#0c0a08', 0.9, 0, 0] }, { b: [[0, -0.66, 0.9], [0.34, 0.06, 0.4]], cut: true, k: 0.04, m: o.hole || ['#0c0a08', 0.9, 0, 0] }], { cell: o.cell || 0.17, base: true });
      if (o.eye) { B.mat(o.eye); for (const s of [-1, 1]) K.ball(s * 0.3, 0.05, 0.7, 0.09); } B.pop(); return K; };
    // a spear or arrow broken off in its hide: from p outward along d
    K.stuck = (p, d, len, r, m = ['#3a2a1c', 0.8, 0, 0], rag = K.cloth) => { const l = Math.hypot(...d) || 1, q = (t, j = 0) => [p[0] + d[0] / l * len * t + j, p[1] + d[1] / l * len * t, p[2] + d[2] / l * len * t]; B.mat(m); B.sweep([q(-0.1), q(0.5, r * 0.4), q(0.96)], [r, r * 0.92, r * 0.85], { sub: 1, n: 6 }); B.sweep([q(0.94), q(1.05, r * 0.8)], [r * 0.7, r * 0.05], { sub: 1, n: 5 });
      B.mat(K.dark); B.sweep([q(0.0), q(0.06)], r * 1.5, { sub: 1, n: 7 }); if (rag) K.strip(...q(0.72), len * 0.2, len * 0.42, rag, { out: [d[0] / l * 0.2, d[2] / l * 0.2 - len * 0.1] }); return K; };
    // a crack with fire in it: jagged through pts, with side cracks
    K.gash = (pts, r, hot, seed = 1) => { const rr = mulberry32(seed * 977), j = r * 2.2; B.mat(hot); const P = pts.map((p, i) => i && i < pts.length - 1 ? [p[0] + (rr() - 0.5) * j, p[1] + (rr() - 0.5) * j, p[2]] : p); B.sweep(P, t => r * (0.15 + 0.85 * Math.sin(Math.PI * Math.min(1, t * 0.94 + 0.03))), { sub: 1, n: 5, wear: 0 });
      for (let i = 1; i < P.length - 1; i++) { const a = P[i], b = P[i + 1], L = Math.hypot(b[0] - a[0], b[1] - a[1], b[2] - a[2]), s = i % 2 ? 1 : -1; B.sweep([a, [a[0] + s * L * 0.3, a[1] + (b[1] - a[1]) * 0.25, a[2] + (b[2] - a[2]) * 0.25 - r * 0.6], [a[0] + s * L * 0.5, a[1] + (b[1] - a[1]) * 0.65, a[2] + (b[2] - a[2]) * 0.6 - r * 1.4]], [r * 0.6, r * 0.4, r * 0.04], { sub: 1, n: 5, wear: 0 }); } return K; };
    // a cage on a chain with what is left of someone in it
    K.gibbet = (p, L, r, o = {}) => { const y = p[1] - L - r * 1.7; B.mat(o.chain || K.iron); K.chain(p, [p[0], p[1] - L, p[2]], Math.max(3, Math.round(L / (r * 0.9))), r * 0.14); B.mat(o.iron || K.dark);
      for (let i = 0; i < 7; i++) { const a = i / 7 * Math.PI * 2, c = Math.cos(a), s = Math.sin(a); B.sweep([[p[0], y + r * 1.7, p[2]], [p[0] + c * r * 0.75, y + r * 1.05, p[2] + s * r * 0.75], [p[0] + c * r, y, p[2] + s * r], [p[0] + c * r * 0.62, y - r * 1.1, p[2] + s * r * 0.62], [p[0], y - r * 1.5, p[2]]], r * 0.075, { sub: 2, n: 5 }); }
      for (const [h, k] of [[0.75, 0.9], [-0.4, 0.94]]) B.push().t(p[0], y + r * h, p[2]).rx(0).torus(r * k, r * 0.07).pop(); K.skullet([p[0], y - r * 0.15, p[2] + r * 0.1], r * 0.55, o.ry || 0.3, 0.35, o.bone || K.bone, o); return K; };
    // ---------------------------------------------------------------- armoured beasts (shell-backs)
    // what follows pulls back into the body when the beast is struck (V6.2 SHELL_PART); end it with B.setPart(-1)
    K.tuck = (d) => { B.setPart(40 + clamp(Math.round(d * 10), 1, 60)); return K; };
    // a stout beast's leg in one skin from hip to sole, a round plate on the shoulder, a cuff, claws set into the toes.
    // o: skin, plate (material or false), claws, clawL, clawM, knee (how far the knee stands out, x r), back (+ = knee forward), n (segments)
    K.stump = (hip, foot, r, om, ph, amp, o = {}) => {
      sw.swingD(B, hip[0], hip[1], hip[2], 1, 0, 0, amp, om, ph);
      const out = Math.sign(hip[0]) || 1, h = hip[1], kn = [lerp(hip[0], foot[0], 0.65) + out * r * (o.knee ?? 0.3), h * 0.5, lerp(hip[2], foot[2], 0.5) + r * (o.back ?? 0.3)];
      B.mat(o.skin || K.iron); B.sweep([hip, [lerp(hip[0], kn[0], 0.6), h * 0.74, lerp(hip[2], kn[2], 0.6)], kn, [foot[0], r * 0.85, foot[2] - r * 0.08], [foot[0], r * 0.3, foot[2]]], [r * 1.3, r * 1.42, r * 1.02, r * 0.86, r * 1.06], { sub: 3 });
      K.ball(foot[0], r * 0.36, foot[2] + r * 0.26, r, 1.14, 0.36, 1.26);
      const n = o.claws ?? 4, cl = o.clawL ?? 0.75; B.mat(o.clawM || K.bone);
      for (let i = 0; i < n; i++) { const a = lerp(-0.62, 0.62, n === 1 ? 0.5 : i / (n - 1)), dx = Math.sin(a), dz = Math.cos(a); K.horn([foot[0] + dx * r * 1.02, r * 0.36, foot[2] + r * 0.26 + dz * r * 1.05], [dx * 0.7, 0.18, dz], r * cl, r * 0.23, 0.42, [0, -1, 0]); }
      B.mat(K.brass); B.push().t(foot[0], r * 1.02, foot[2] - r * 0.06).rx(0.08); hd.torus.call(B, r * 0.9, r * 0.13); B.pop();
      if (o.plate !== false) { B.mat(o.plate || K.rust); const c = [lerp(hip[0], kn[0], 0.42), h * 0.8, lerp(hip[2], kn[2], 0.42)]; B.push().t(...c).rz(out * 0.16); B.shell([0, 0, 0], [r * 1.5, r * 1.75, r * 1.62], out > 0 ? 12 : -148, out > 0 ? 148 : -12, -58, 58, r * 0.17, { rim: 0.6, rivets: [4, 2], riv: K.brass, rr: r * 0.12 }); B.pop(); }
      B.nospin(); return K;
    };
    // a leaf of metal (scale, back plate, fin): from p along d, its face toward n; length L, width w, thickness t.
    // o: prof(v) half-width 0..1, bend (tip rises along n, x L), ridge, cup (sides fall away), nv, edge (material of the rim), xs
    K.petal = (p, d, n, L, w, t, o = {}) => {
      const D = V(...d).normalize(), X = V().crossVectors(V(...n), D).normalize(), N = V().crossVectors(D, X).normalize(), xs = o.xs || [-1, -0.55, 0, 0.55, 1], m = xs.length, nv = o.nv || 6, rows = [];
      const prof = o.prof || ((v) => Math.pow(Math.max(0, Math.sin(Math.PI * (0.2 + 0.8 * v))), 0.75)), rg = o.ridge ?? 0.6;
      for (let j = 0; j <= nv; j++) { const v = j / nv, hw = w / 2 * Math.max(0.012, prof(v)), lf = (o.bend || 0) * L * v * v, th = t * (1 - 0.6 * v * v), row = [];
        const put = (x, h) => { const q = h + lf - (o.cup || 0) * x * x * hw; row.push([p[0] + D.x * v * L + X.x * x * hw + N.x * q, p[1] + D.y * v * L + X.y * x * hw + N.y * q, p[2] + D.z * v * L + X.z * x * hw + N.z * q]); };
        for (const x of xs) put(x, th * (0.6 * (1 - x * x) + rg * (1 - Math.abs(x)))); for (let i = m - 2; i > 0; i--) put(xs[i], (o.two ? -1 : -0.45) * th * (0.6 * (1 - xs[i] * xs[i]) + (o.two ? rg * (1 - Math.abs(xs[i])) : 0))); rows.push(row); }
      const k = rows[0].length, c = rows[0].reduce((a, q) => a.map((z, i) => z + q[i] / k), [0, 0, 0]); rows.unshift(rows[0].map(() => c));
      B.surf(rows, { close: true, angle: 72, wear: 0.7, col: o.edge ? (i) => { const q = i % k; return i >= k && (q === 0 || q === m - 1 || i >= k * (nv + 1)) ? o.edge : null; } : null }); return K;
    };
    // a tortoise's shell on an ellipsoid (centre c, radii r): 5 scutes down the back, 4 a side, a flared rim of o.rim plates.
    // The scutes are cut in a flat map (0 = the crown, 1 = the shell's edge). o: mat(kind 'v'|'c'|'m', i), horn(kind, i) -> [length, r] | null,
    // t (thickness), peak (height of a scute's crown), flare, base (what shows in the seams), parts (scutes break off with the plate HP), gap
    K.tortoise = (c, r, o = {}) => {
      const t = o.t || r[1] * 0.075, pk = o.peak ?? 2.2, gap = o.gap ?? 0.018, S = scaleOf(B); let part = 0;
      const nrm = (s, q) => { const rho = Math.hypot(s, q), el = (1 - rho) * Math.PI / 2, az = Math.atan2(s, q), ce = Math.cos(el); return [ce * Math.sin(az), Math.sin(el), ce * Math.cos(az)]; };
      const out = (n) => { const g = n.map((x, i) => x / r[i]), l = Math.hypot(...g); return g.map(x => x / l); };
      const at = (s, q, h) => { const n = nrm(s, q), g = out(n), f = sm(0.76, 1.06, Math.hypot(s, q)) * (o.flare ?? 0.1) * r[0], l = Math.hypot(n[0], n[2]) || 1; return [c[0] + n[0] * r[0] + g[0] * h + n[0] / l * f, c[1] + n[1] * r[1] + g[1] * h, c[2] + n[2] * r[2] + g[2] * h + n[2] / l * f]; };
      B.mat(o.base || K.dark); { const n = HD.sides(r[0] * S, 16, 36), rows = []; for (let j = 0; j <= 8; j++) { const a = []; for (let i = 0; i < n; i++) { const z = i / n * TAU, q = 0.02 + j / 8 * 1.03; a.push(at(Math.sin(z) * q, Math.cos(z) * q, 0)); } rows.push(a); } B.surf(rows, { close: true, wear: 0 }); }
      const scute = (poly, kind, i) => {
        const g = poly.reduce((a, p) => [a[0] + p[0] / poly.length, a[1] + p[1] / poly.length], [0, 0]), sh = poly.map(p => { const l = Math.hypot(p[0] - g[0], p[1] - g[1]); return [p[0] - (p[0] - g[0]) / l * gap * 1.3, p[1] - (p[1] - g[1]) / l * gap * 1.3]; });
        const f = fillet(sh, 0.05, 2, true), L = [0]; f.forEach((p, k) => { const b = f[(k + 1) % f.length]; L.push(L[k] + Math.hypot(b[0] - p[0], b[1] - p[1])); }); const tot = L[f.length], N = kind === 'm' ? 12 : clamp(Math.round(tot * r[0] * S / (HD.tol * 14)), 14, 26), ring = [];
        for (let k = 0, j = 0; k < N; k++) { const d = k / N * tot; while (L[j + 1] < d) j++; const w = (d - L[j]) / Math.max(1e-6, L[j + 1] - L[j]), a = f[j], b = f[(j + 1) % f.length]; ring.push([lerp(a[0], b[0], w), lerp(a[1], b[1], w)]); }
        const hk = kind === 'm' ? 0 : (o.hook ?? 0.03), P = kind === 'm' ? [[1, -0.8], [1, 0.55], [0.86, 1], [0.5, 1.15], [0, 1.2]] : [[1, -0.8], [1, 0.6], [0.94, 0.98], [0.8, 1.08], [0.77, 0.86], [0.7, 1.2], [0.52, lerp(1.2, pk, 0.3)], [0.49, lerp(1.0, pk, 0.24)], [0.4, lerp(1.2, pk, 0.5)], [0.18, lerp(1.2, pk, 0.88)], [0, pk]];
        if (o.parts) B.setPart(part++ % 4); B.mat(o.mat ? o.mat(kind, i) : i % 2 ? K.rust : K.plate);
        B.surf(P.map(([k, h]) => ring.map(p => at(g[0] + (p[0] - g[0]) * k, g[1] + (p[1] - g[1]) * k - hk * (1 - k), h * t))), { close: true, angle: 48, wear: 0.9 });
        const H = o.horn && o.horn(kind, i); if (H) { const s = g[0], q = g[1] - hk, n = out(nrm(s, q)); B.mat(K.spike); K.horn(at(s, q, t * (kind === 'm' ? 0.9 : pk * 0.9)), [n[0], n[1], n[2] - 0.15], H[0], H[1], 0.28); }
        if (o.parts) B.setPart(-1); };
      const w = 0.19, wb = 0.27, J = [0.5, 0.17, -0.17, -0.5], M = [0.62, 0.335, 0, -0.335, -0.62], A = [27, 60, 90, 120, 153], Ro = 0.79, arc = (a0, a1) => [0, 0.25, 0.5, 0.75, 1].map(f => { const a = lerp(a0, a1, f) * Math.PI / 180; return [Math.sin(a) * Ro, Math.cos(a) * Ro]; });
      scute([[-w, J[0]], [-wb, M[0]], ...arc(-A[0], A[0]), [wb, M[0]], [w, J[0]]], 'v', 0);
      for (let i = 1; i < 4; i++) scute([[-w, J[i]], [-wb, M[i]], [-w, J[i - 1]], [w, J[i - 1]], [wb, M[i]], [w, J[i]]], 'v', i);
      scute([[w, J[3]], [wb, M[4]], ...arc(A[4], 360 - A[4]), [-wb, M[4]], [-w, J[3]]], 'v', 4);
      for (const s of [1, -1]) for (let i = 0; i < 4; i++) { const p = [[wb, M[i]], ...arc(A[i], A[i + 1]), [wb, M[i + 1]], [w, J[i]]].map(q => [q[0] * s, q[1]]); scute(s > 0 ? p : p.reverse(), 'c', i + (s > 0 ? 0 : 4)); }
      const nm = o.rim || 22; for (let i = 0; i < nm; i++) { const a0 = (i - 0.5) / nm * TAU, a1 = (i + 0.5) / nm * TAU, q = (a, R) => [Math.sin(a) * R, Math.cos(a) * R]; scute([q(a0, 0.8), q((a0 + a1) / 2, 0.8), q(a1, 0.8), q(a1, 1.05), q((a0 + a1) / 2, 1.09), q(a0, 1.05)], 'm', i); }
      return K;
    };
    return K;
  };

  // ------------------------------------------------------------------------------------------------ baked occlusion (0..1 per vertex -> COLOR.a)
  HD.bakeAO = (geo, o = {}) => {
    const p = geo.attributes.position.array, nn = geo.attributes.normal.array, F = geo.attributes.pbr.array, nT = p.length / 9, dist = o.dist || HD.u * 0.55, rays = o.rays || 28;
    const cen = new Float32Array(nT * 3), idx = new Uint32Array(nT); for (let t = 0; t < nT; t++) { idx[t] = t; for (let c = 0; c < 3; c++) cen[t * 3 + c] = (p[t * 9 + c] + p[t * 9 + 3 + c] + p[t * 9 + 6 + c]) / 3; }
    const nodes = []; const build = (s, e) => { const b = [1e9, 1e9, 1e9, -1e9, -1e9, -1e9]; for (let i = s; i < e; i++) for (let v = 0; v < 3; v++) for (let c = 0; c < 3; c++) { const x = p[idx[i] * 9 + v * 3 + c]; if (x < b[c]) b[c] = x; if (x > b[c + 3]) b[c + 3] = x; } const id = nodes.length, nd = { b, s, e, l: -1, r: -1 }; nodes.push(nd); if (e - s > 6) { let ax = 0; for (let c = 1; c < 3; c++) if (b[c + 3] - b[c] > b[ax + 3] - b[ax]) ax = c; const sub = idx.slice(s, e).sort((x, y) => cen[x * 3 + ax] - cen[y * 3 + ax]); idx.set(sub, s); const m = (s + e) >> 1; nd.l = build(s, m); nd.r = build(m, e); } return id; }; build(0, nT);
    const st = new Int32Array(64); const hit = (ox, oy, oz, dx, dy, dz) => { let best = dist, sp = 0; st[sp++] = 0; const ix = 1 / (dx || 1e-9), iy = 1 / (dy || 1e-9), iz = 1 / (dz || 1e-9);
      while (sp) { const n = nodes[st[--sp]], b = n.b; let a = (b[0] - ox) * ix, c = (b[3] - ox) * ix, lo = Math.min(a, c), hi = Math.max(a, c); a = (b[1] - oy) * iy; c = (b[4] - oy) * iy; lo = Math.max(lo, Math.min(a, c)); hi = Math.min(hi, Math.max(a, c)); a = (b[2] - oz) * iz; c = (b[5] - oz) * iz; lo = Math.max(lo, Math.min(a, c)); hi = Math.min(hi, Math.max(a, c)); if (hi < Math.max(lo, 0) || lo > best) continue; if (n.l >= 0) { st[sp++] = n.l; st[sp++] = n.r; continue; }
        for (let i = n.s; i < n.e; i++) { const t = idx[i] * 9, x0 = p[t], y0 = p[t + 1], z0 = p[t + 2], e1x = p[t + 3] - x0, e1y = p[t + 4] - y0, e1z = p[t + 5] - z0, e2x = p[t + 6] - x0, e2y = p[t + 7] - y0, e2z = p[t + 8] - z0, px = dy * e2z - dz * e2y, py = dz * e2x - dx * e2z, pz = dx * e2y - dy * e2x, det = e1x * px + e1y * py + e1z * pz; if (Math.abs(det) < 1e-14) continue; const inv = 1 / det, tx = ox - x0, ty = oy - y0, tz = oz - z0, U = (tx * px + ty * py + tz * pz) * inv; if (U < 0 || U > 1) continue; const qx = ty * e1z - tz * e1y, qy = tz * e1x - tx * e1z, qz = tx * e1y - ty * e1x, W = (dx * qx + dy * qy + dz * qz) * inv; if (W < 0 || U + W > 1) continue; const d = (e2x * qx + e2y * qy + e2z * qz) * inv; if (d > 1e-5 && d < best) best = d; } } return best; };
    const dirs = []; for (let i = 0; i < rays; i++) { const z = Math.sqrt(1 - (i + 0.5) / rays), r = Math.sqrt(1 - z * z), a = i * 2.39996; dirs.push([Math.cos(a) * r, Math.sin(a) * r, z]); }
    const nV = p.length / 3, ao = new Float32Array(nV), memo = new Map(), eps = HD.tol * 0.6;
    for (let i = 0; i < nV; i++) { if (F[i * 3 + 2] > 0.2) { ao[i] = 1; continue; } const x = p[i * 3], y = p[i * 3 + 1], z = p[i * 3 + 2], a = nn[i * 3], b = nn[i * 3 + 1], c = nn[i * 3 + 2], k = x.toFixed(4) + y.toFixed(4) + z.toFixed(4) + a.toFixed(1) + b.toFixed(1) + c.toFixed(1); let v = memo.get(k);
      if (v === undefined) { const tx = Math.abs(a) > 0.8 ? [0, 1, 0] : [1, 0, 0]; let ux = b * tx[2] - c * tx[1], uy = c * tx[0] - a * tx[2], uz = a * tx[1] - b * tx[0]; const l = Math.hypot(ux, uy, uz); ux /= l; uy /= l; uz /= l; const wx = b * uz - c * uy, wy = c * ux - a * uz, wz = a * uy - b * ux; let s = 0; for (const d of dirs) { const h = hit(x + a * eps, y + b * eps, z + c * eps, ux * d[0] + wx * d[1] + a * d[2], uy * d[0] + wy * d[1] + b * d[2], uz * d[0] + wz * d[1] + c * d[2]); s += h >= dist ? 1 : Math.pow(h / dist, 0.7); } v = Math.pow(s / rays, 1.15); memo.set(k, v); } ao[i] = v; }
    geo.setAttribute('ao', new THREE.BufferAttribute(ao, 1)); return geo;
  };
  return HD;
})();
