// What the captain wears, tier by tier (V6.2's look table, ARMOR_SETS, says what; this says how it is made). Notes: README.md
(() => {
  const H = window.HERO, { THREE, lerp, clamp, mulberry32, TAU, shade, MELEE_ART } = window.__ksx, ss = HD.smooth, V = HD.V, K = H.K, m = H.mat, D = Math.PI / 180, PI = Math.PI;
  const isGold = c => /^#(e3bb55|ffd27a|c4923e|ffb84a)$/i.test(c), isIron = c => /^#(8a9096|5e5a56|6a6460|4a4644|c9ced3|5b5a56|3b3936)$/i.test(c);
  // the look table's colours were picked for flat light: deeper here, where lacquer and silk shine
  const DEEP = { '#a3241b': '#861510', '#8a4a2a': '#6e3219', '#5e1410': '#570f0c', '#b8291f': '#8e1a13', '#8a1d15': '#74120d', '#16110f': '#17120f', '#1d1c1f': '#1c1b1e', '#26305a': '#1f2439' };
  const tone = H.tone = c => DEEP[(c || '').toLowerCase()] || c;
  const plate = c => isIron(c) ? m.iron(c, 0.4) : m.lacq(tone(c)), trim = c => isGold(c) ? m.gold() : isIron(c) ? m.iron(c, 0.36) : m.lacq(tone(c));
  const ind = c => { const h = H.hex(c); if (h[2] < h[0]) return c; const l = h[0] * 0.3 + h[1] * 0.55 + h[2] * 0.15; return '#' + h.map((v, i) => Math.round(clamp(lerp(l, v, 0.34) * [1.0, 1.0, 1.0][i], 0, 1) * 255).toString(16).padStart(2, '0')).join(''); };   // indigo as it wears, not electric blue
  H.ind = ind;
  // the silk that ties the plates together, by armour tier
  const LACE = [null, null, null, null, null, '#232a42', '#94876a', '#a8782c', '#8c1c16', '#1b1614', '#d2601c', '#8c1c16', '#b5832f'];

  // ------------------------------------------------------------------------------------------------ helpers
  // how far a solid reaches from the line x = 0, z = cz at height y toward angle a (0 = his front, + = his left), smoothed: R(y, a)
  H.reach = (f, y0, y1, cz = 0, x0 = 0, blur = 2) => {
    const nA = 72, nY = Math.max(2, Math.ceil((y1 - y0) / 0.012)), G = []; for (let j = 0; j <= nY; j++) { const y = lerp(y0, y1, j / nY), r = []; for (let i = 0; i < nA; i++) { const a = i / nA * TAU, s = Math.sin(a), c = Math.cos(a); const lim = x0 > 0 && s < 0 ? (x0 - 0.002) / -s : 0.5; let lo = 0, hi = 0.02; while (hi < lim && f.at(x0 + s * hi, y, cz + c * hi) < 0) { lo = hi; hi += 0.02; } hi = Math.min(hi, lim); for (let q = 0; q < 8; q++) { const t = (lo + hi) / 2; if (f.at(x0 + s * t, y, cz + c * t) < 0) lo = t; else hi = t; } r.push(lo); } G.push(r); }
    for (let b = 0; b < blur; b++) { const Q = G.map(r => r.slice()); for (let j = 0; j <= nY; j++) for (let i = 0; i < nA; i++) G[j][i] = (Q[j][i] * 2 + Q[j][(i + 1) % nA] + Q[j][(i + nA - 1) % nA] + Q[Math.min(nY, j + 1)][i] + Q[Math.max(0, j - 1)][i]) / 6; }
    return (y, a) => { const u = ((a / TAU % 1 + 1) % 1) * nA, v = clamp((y - y0) / (y1 - y0), 0, 1) * nY, i = Math.floor(u) % nA, j = Math.min(nY - 1, Math.floor(v)), fu = u - Math.floor(u), fv = v - j, i2 = (i + 1) % nA; return lerp(lerp(G[j][i], G[j][i2], fu), lerp(G[j + 1][i], G[j + 1][i2], fu), fv); };
  };
  // a flat cord or strap through points, standing h off the surface it lies on (nrm(p) = which way is out). 12-ish triangles a span
  const PRO = [[-0.5, -0.4], [-0.42, 0.7], [0, 1], [0.42, 0.7], [0.5, -0.4]], FLAT = [[-0.5, -0.5], [-0.34, 0.9], [0.34, 0.9], [0.5, -0.5]];
  const cord = H.cord = (B, pts, nrm, w, h, lo, tp) => {
    const n = pts.length, rows = [], w0 = w, h0 = h; for (let i = 0; i < n; i++) { if (tp) { const q = tp[Math.min(i, tp.length - 1)] * (i === n - 1 ? 0.25 : 1); w = w0 * (0.45 + 0.55 * q); h = h0 * q; } const p = V(...pts[i]), t = V(...pts[Math.min(n - 1, i + 1)]).sub(V(...pts[Math.max(0, i - 1)])).normalize(), N = V(...(typeof nrm === 'function' ? nrm(pts[i], i) : nrm)), s = V().crossVectors(t, N).normalize(); N.crossVectors(s, t).normalize(); rows.push((lo ? FLAT : PRO).map(([a, b]) => [p.x + s.x * a * w + N.x * b * h, p.y + s.y * a * w + N.y * b * h, p.z + s.z * a * w + N.z * b * h])); }
    B.surf(rows.reverse(), { open: true, angle: 80, wear: 0 }); return B;
  };
  // a row of armour plates, each overlapping the one below, tied with silk. at(a, y, off) -> point; rows [[yTop, yBottom, off, flare]...]
  // o: col, edge (rim colour), lace (silk colour, null: riveted), gap (between cords), scal (scalloped lower edge), t, knots, c (a point behind them)
  const lames = H.lames = (B, at, a0, a1, len, rows, o) => {
    const t = o.t || 0.0032, N = Math.max(3, Math.round(len / (o.gap || 0.0115))), nu = o.lace && o.scal !== 0 ? N * 2 : Math.max(8, Math.round(len / 0.014));
    rows.forEach(([yt, yb, off = 0, fl = 0.004], j) => {
      const f = (u, v) => at(lerp(a0, a1, u), lerp(yb, yt, v) - (o.lace && o.scal !== 0 ? 0.0024 * Math.abs(Math.sin(u * N * PI)) * (1 - v) : 0), off + fl * (1 - v) + (o.belly || 0) * Math.sin(PI * v)); B.use(o.col); B.bent(f, nu, 2, t, { c: o.c, rim: 0.4 });
      if (o.edge) { B.use(o.edge); const e = []; for (let i = 0; i <= nu; i++) e.push(i); for (const v of o.edges || [0.02]) { const g = (u) => at(lerp(a0, a1, u), lerp(yb, yt, v), off + fl * (1 - v) + t * 0.9), P = e.map(i => g(i / nu)); cord(B, P, (p, i) => { const q = at(lerp(a0, a1, i / nu), lerp(yb, yt, v), off + 0.02); return [q[0] - p[0], q[1] - p[1], q[2] - p[2]]; }, 0.0042, 0.0016); } }
      const nr = (a, y) => { const p = at(a, y, 0), q = at(a, y, 0.02); return [q[0] - p[0], q[1] - p[1], q[2] - p[2]]; };
      if (o.lace) { B.use(m.cord(o.lace)); for (let i = 0; i < N; i++) { const a = lerp(a0, a1, (i + 0.5) / N), y = v => lerp(yb, yt, v), lift = v => off + fl * (1 - v) + t * 1.15; cord(B, [at(a, y(1.12), off + t * 0.4), at(a, y(0.72), lift(0.72) + 0.0007), at(a, y(0.24), lift(0.24))], nr(a, y(0.5)), Math.min(0.0112, (o.gap || 0.0115) * 0.8), 0.0019, 1);
          if (o.knots && j === rows.length - 1) { const da = (a1 - a0) / N * 0.3; for (const s of [-1, 1]) cord(B, [at(a - s * da, y(0.03), lift(0) + 0.0003), at(a + s * da, y(0.2), lift(0.2) + 0.0009)], nr(a, y(0.1)), 0.0034, 0.0014, 1); } } }
      else if (o.rivets !== 0) { B.use(o.rivet || m.gold('#a9793a', 0.35)); const nR = Math.max(2, Math.round(len / 0.042)); for (let i = 0; i < nR; i++) { const a = lerp(a0, a1, (i + 0.5) / nR), p = at(a, lerp(yb, yt, 0.8), off + t * 0.7), q = at(a, lerp(yb, yt, 0.8), off + 0.03); B.rivet(p, q, 0.0036); } }
    });
    return B;
  };
  // cloth folds running down a limb round (cx, cz): deep where it gathers (amp(y))
  const folds = (cx, cz, amp, seed, n = 1) => (x, y, z) => { const A = amp(y); if (A < 1e-5) return 0; const a = Math.atan2(x - cx, z - cz), q = H.noise(Math.cos(a) * 3.1 * n + seed + 20, y * 4.2 + 9, Math.sin(a) * 3.1 * n + seed + 20), q2 = H.noise(Math.cos(a) * 7 * n + 40, y * 9 + a, Math.sin(a) * 7 * n + seed); const rg = 1 - Math.abs(q * 2 - 1); return -A * (rg * rg * 1.6 - 0.55 + (q2 - 0.5) * 0.45); };
  // a strap or a collar lying on a solid, in the A-pose: pts are pulled onto its surface
  const lay = H.lay = (S, f, pts, w, h, mat, weigh, o = {}) => {
    const c = new THREE.CatmullRomCurve3(pts.map(p => V(...p))), n = o.n || Math.max(6, Math.round(c.getLength() / 0.014)), P = [], N = [], F = [], pr = [[-0.5, -0.6], [-0.49, 0.55], [-0.4, 1], [0, 1.12], [0.4, 1], [0.49, 0.55], [0.5, -0.6]], M = pr.length, X = []; let g0 = null;
    for (let i = 0; i <= n; i++) { let p = c.getPoint(i / n).toArray(); if (f) for (let q = 0; q < 4; q++) { const g = f.grad(...p, 0.003), d = clamp(f.at(...p) - (o.off || 0), -0.03, 0.03); p = p.map((v, k) => v - g[k] * d); g0 = g; } else g0 = o.nrm(p, i / n); X.push([p, g0]); }
    for (let i = 0; i <= n; i++) { const [p, g] = X[i], t = V(...X[Math.min(n, i + 1)][0]).sub(V(...X[Math.max(0, i - 1)][0])).normalize(), G = V(...g), s = V().crossVectors(t, G).normalize(); G.crossVectors(s, t).normalize(); const ww = typeof w === 'function' ? w(i / n) : w; pr.forEach(([a, b]) => { P.push([0, 1, 2].map(k => p[k] + s.getComponent(k) * a * ww + G.getComponent(k) * b * h)); const nn = s.clone().multiplyScalar(a * 1.6).addScaledVector(G, Math.max(0, b)).normalize(); N.push(nn.toArray()); }); }
    for (let i = 0; i < n; i++) for (let j = 0; j < M - 1; j++) { const a = i * M + j, b = a + M; F.push([a, a + 1, b + 1], [a, b + 1, b]); }
    for (const e of [0, n]) for (let j = 1; j < M - 1; j++) F.push(e ? [e * M, e * M + j, e * M + j + 1] : [0, j + 1, j]);
    const A = V(...P[F[0][0]]), nn = V().crossVectors(V(...P[F[0][1]]).sub(A), V(...P[F[0][2]]).sub(A)); if (nn.dot(V(...N[F[0][0]]).add(V(...N[F[0][1]]))) < 0) for (const t of F) t.reverse();
    S.sculpt({ P, N, F }, weigh, typeof mat[0] === 'function' ? mat[0] : () => mat, { hide: false }); return X;
  };
  const vary = (mt, amt = 0.1, sc = 14) => { const c = H.hex(mt[0]); return (p) => { const q = 1 + (H.noise(p[0] * sc, p[1] * sc * 0.6, p[2] * sc) - 0.5) * 2 * amt; return [[c[0] * q, c[1] * q, c[2] * q], ...mt.slice(1)]; }; };
  // an open or closed ring of cloth round him: fine for sashes. R(y, a)
  const ringB = (B, R, cz, y0, y1, off, o = {}) => { const n = o.n || 56, rows = [], prof = o.prof || [[0, -0.6], [0.02, 0.6], [0.15, 1], [0.5, 1.1], [0.85, 1], [0.98, 0.6], [1, -0.6]], h = o.h || 0.004; for (const [v, k] of prof) { const y = lerp(y0, y1, v), r = []; for (let i = 0; i < n; i++) { const a = i / n * TAU, rr = R(y, a) + off + k * h + (o.w ? o.w(a, v) : 0); r.push([Math.sin(a) * rr, y + (o.tilt ? o.tilt(a) : 0), cz + Math.cos(a) * rr]); } rows.push(r); } B.surf(rows, { close: true, open: true, angle: 70, wear: 0, flip: 0 }); };
  const torsoW = (o) => (p) => { const s = ss(-0.09, 0.13, p[1] - o.y0); return [['spine', s], ['hips', 1 - s]]; };

  // ------------------------------------------------------------------------------------------------ cloth
  // the jacket: a shell over chest and arms, open at the front in a V, its collar laid along the edge
  const jacket = (S, o, w, c) => {
    const { M, y0 } = o, g = c.g ?? 0.012, u0 = H.under(o, 0, 'ta'), real = H.solid(o, 'ta'), base = { at: (x, y, z) => { const a = u0.at(x, y, z); return a < -0.06 || a > 0.08 ? a : Math.min(a + 0.02 * ss(o.S[0] - 0.06, o.S[0] - 0.01, x) * ss(Y0(0.2), Y0(0.3), y), real.at(x, y, z)); } }, Y0 = y => y0 + y, f = new H.Field(0.01), Y = y => y0 + y, inv = o.arm.clone().invert(), v = V(), open = (y) => c.open ? lerp(0.05, 0.03, ss(0.0, 0.42, y - y0)) + (c.wide || 0) * ss(0.1, 0.4, y - y0) + 0.012 * M : Math.max(-0.02, lerp(-0.06, 0.062 + 0.012 * M, ss(0.16, 0.47, y - y0)));
    const slv = c.sleeve ?? 0.0;   // how far down the arm it goes (m from the shoulder joint)
    const loose = (y) => c.loose || 0.004;
    f.add((x, y, z) => {
      let d = base.at(x, y, z) - g; v.set(x, y, z).applyMatrix4(inv); const l = -v.y, onArm = l > 0.02 && x > o.S[0] - 0.02;
      if (onArm) d -= (c.flare || 0) * ss(0.02, slv, l) + 0.5 * loose(y);
      const front = z > 0.0 ? open(y) - x : -0.2, neck = 0.0; let e = Math.max(front, y - (Y(0.475) + 0.012 * M) + 0.32 * Math.max(0, -z - 0.02) * -1 , Y(c.hem ?? -0.12) + (c.torn ? 0.018 * (H.noise(x * 70 + 5, z * 70, 3) * 2 - 1) + 0.02 * H.noise(x * 22, 7, z * 22) : 0) - y);
      const cutA = c.armhole != null ? l - c.armhole - (c.torn ? 0.02 * (H.noise(v.x * 60 + 9, 2, v.z * 60) - 0.5) : 0) : l - slv - (c.torn ? 0.02 * (H.noise(v.x * 60 + 9, 2, v.z * 60) - 0.5) : 0); if (x > o.S[0] - 0.045 && l > -0.06) e = Math.max(e, cutA);
      return Math.max(d, x > o.S[0] ? l - (c.armhole ?? slv) - 0.05 : -1);
    }, [0, Y(0.2), 0], 0.9, { k: 0 });
    f.disp = (x, y, z) => { const a = Math.atan2(x, z); v.set(Math.abs(x), y, z).applyMatrix4(inv); if (v.y < -0.03 && Math.abs(x) > o.S[0]) { const l = -v.y, q = H.noise(Math.atan2(v.x, v.z) * 1.6 + 30, l * 30 + 2, Math.sign(x) * 4 + 9); return -(q - 0.5) * 0.008; } const drape = H.noise(Math.abs(a) * 3.2 + 11, y * 6 + (x > 0 ? 4 : 0) + 20 + Math.abs(x) * 9, 4); const r = 1 - Math.abs(drape * 2 - 1); return -(r * r - 0.12) * (c.fold ?? 0.008) * ss(0.44, 0.3, y - y0); }; f.dispR = 0.012;
    const edge = (x, y, z) => { v.set(x, y, z).applyMatrix4(inv); const l = -v.y, tr = c.torn ? 0.018 * (H.noise(x * 70 + 5, z * 70, 3) * 2 - 1) + 0.02 * H.noise(x * 22, 7, z * 22) : 0, ta = c.torn ? 0.02 * (H.noise(v.x * 60 + 9, 2, v.z * 60) - 0.5) : 0; if (y < Y(c.hem ?? -0.12) + tr) return false; if (z > 0 && x < open(y) && y > Y(-0.02) || z > 0 && c.open && x < open(y)) return false; if (y > Y(0.475) + 0.012 * M + 0.32 * Math.max(0, -z - 0.02) + 0.12 * ss(o.NR + 0.028, o.NR + 0.075, x)) return false; if (x > o.S[0] - 0.045 && y > Y(0.1) && l > (c.armhole ?? slv) + ta && (l > 0.2 || Math.hypot(v.x, v.z) < 0.098 + 0.04 * M)) return false; return true; };
    S.sculpt(f.mesh(c.cell || 0.0078, [-0.66, Y((c.hem ?? -0.12) - 0.03), -0.24 - 0.03 * M], [0.66, Y(0.56), 0.24 + 0.04 * M], (x, y, z) => edge(Math.abs(x), y, z)), w, vary(c.mat, 0.12));
    // the collar, both sides, crossing over the belly unless he wears it open
    const on = H.under(o, g + (c.collarOff ?? 0.002), 't'), neckZ = -0.06 - 0.016 * M;
    for (const s of c.open ? [-1, 1] : [1, -1]) {
      const pts = [[0, Y(0.515 + 0.008 * M), neckZ - 0.004], [s * (o.NR + 0.012), Y(0.51 + 0.01 * M), -0.028], [s * (o.NR + 0.022), Y(0.478 + 0.008 * M), 0.025]];
      for (let i = 0; i <= 6; i++) { const y = lerp(0.43, c.open ? (c.hem ?? -0.1) + 0.015 : 0.05, i / 6), x = c.open ? open(Y(y)) + 0.004 : lerp(open(Y(0.43)), -0.075 - 0.02 * M, Math.pow(i / 6, 0.9)); pts.push([s * x, Y(y), 0.11 + 0.06 * M]); }
      lay(S, on, pts, 0.034 + 0.004 * M, 0.0055, c.collar, w, { off: c.open ? 0 : (s > 0 ? 0.003 : 0), n: 46 });
    }
  };
  // trousers: full over the thigh, folds falling from the sash, gathered under the knee or at the ankle, or cut off ragged at the calf
  const trousers = (S, o, w) => {
    const L = o.L, { M, LX } = o, tk = !!L.shin && L.len === 'ankle', f = new H.Field(0.03), calf = L.len === 'calf', short = L.len === 'short', r = 0.074 + 0.026 * M + 0.03, end = calf ? 0.27 : short ? 0.4 : tk ? 0.345 : 0.1;
    f.ell([0, 0.95, 0.004], [0.152 + 0.02 * M, 0.1, 0.108 + 0.014 * M]).ell([0, 0.86, 0.004], [0.13 + 0.024 * M, 0.08, 0.1 + 0.012 * M]).ell([0.074, 0.85, -0.036 - 0.004 * M], [0.088 + 0.01 * M, 0.098, 0.08 + 0.01 * M]);
    f.cap([LX, 0.88, 0], [LX + 0.004, 0.62, 0.002], r * 0.94, r * (tk ? 1.03 : 0.98));
    if (tk) f.cap([LX + 0.004, 0.62, 0.002], [LX, 0.47, 0.004], r * 1.03, r * 0.95).cap([LX, 0.47, 0.004], [LX, 0.395, -0.002], r * 0.95, 0.066 + 0.016 * M).cap([LX, 0.395, -0.002], [LX, 0.3, -0.004], 0.066 + 0.016 * M, 0.05 + 0.016 * M);
    else if (short) f.cap([LX + 0.004, 0.62, 0.002], [LX + 0.004, 0.36, 0], r, r * 0.94); else if (calf) f.cap([LX + 0.004, 0.62, 0.002], [LX, 0.24, -0.004], r, r * 0.8); else f.cap([LX + 0.004, 0.62, 0.002], [LX, 0.36, -0.002], r, r * 0.84).cap([LX, 0.36, -0.002], [LX, 0.12, -0.004], r * 0.84, 0.048 + 0.01 * M);
    const g = folds(LX, 0, y => (tk ? 0.011 : 0.0085) * ss(0.96, 0.72, y) * (1 + (tk ? 0.35 * ss(0.5, 0.42, y) : 0.4 * ss(0.32, 0.2, y))), 3, 1.15), rag = calf || short;
    f.disp = (x, y, z) => { const ax = Math.abs(x); let d = g(ax, y + (x > 0 ? 0.31 : 0), z) * ss(0.0, 0.05, ax); if (rag) { const e = end + 0.02 * (H.noise(x * 60, 3, z * 60 + 8) - 0.5) + 0.016 * H.noise(x * 17, 1, z * 17); d += Math.max(0, e - y) * 1.2; } return d; }; f.dispR = 0.03; f.add((x, y, z) => y > 0.85 ? 0.05 + (y - 0.85) : Math.max(Math.abs(x) - 0.0045 - 0.03 * ss(0.8, 0.45, y), y - 0.82), [0, 0.5, 0], 0.4, { k: 0.012, cut: true });
    const hem = (x, y, z) => y > end + (rag ? 0.02 * (H.noise(x * 60, 3, z * 60 + 8) - 0.5) + 0.016 * H.noise(x * 17, 1, z * 17) : 0);
    S.sculpt(f.mesh(0.0088, [-0.36, end - 0.03, -0.24], [0.36, 1.06, 0.24], hem), w, vary(m.cloth(ind(L.pants)), 0.14, 9));
    if (rag) { const B = H.mb(); B.use(m.cloth(shade(ind(L.pants), 0.5))); for (const s of [-1, 1]) for (let q = 0; q < 1; q++) { const n = 30, rows = [0, 1].map(k => Array.from({ length: n }, (_, i) => { const a = i / n * TAU, x = s * LX + Math.sin(a) * 0.3, z = Math.cos(a) * 0.3; let lo = 0; const y = end + 0.035 + k * 0.1; while (lo < 0.2 && f.at(s * LX + Math.sin(a) * lo, y, Math.cos(a) * lo) < 0) lo += 0.004; return [s * LX + Math.sin(a) * (lo - 0.005), y - k * 0 - (k ? 0 : 0.03), Math.cos(a) * (lo - 0.005)]; })); B.surf(rows, { close: true, two: true, wear: 0 }); } S.kit(B, 'hips', { at: [0, 0, 0], weigh: w }); }
    return f;
  };
  // wrapped cloth or straw cord round a limb: a slow spiral band. rad(y): the limb's radius; c: its centre
  const wraps = (B, c, rad, y0, y1, turns, wd, h, sq = 1) => { const n = Math.round(turns * 26), P = [], N = []; for (let i = 0; i <= n; i++) { const t = i / n, a = t * turns * TAU, y = lerp(y0, y1, t) + 0.004 * Math.sin(a * 1.3 + 1), r = rad(y) + h * 0.3 * (1 + Math.sin(a * 2.3)); P.push([c[0] + Math.sin(a) * r, y, c[2] + Math.cos(a) * r * sq]); N.push([Math.sin(a), 0.12, Math.cos(a)]); } cord(B, P, (p, i) => N[i], wd, h); };

  // ------------------------------------------------------------------------------------------------ sash, straps, swords
  const sash = (S, o, w) => {
    const L = o.L, { M } = o, rope = L.belt === '#b59a6a', B = H.mb(), f = new H.Field(0.04); f.ell([0, 0.98, 0.002], [0.152 + 0.024 * M, 0.2, 0.108 + 0.018 * M]); const R = H.reach(f, 0.86, 1.1); o.sashR = R;
    const c = rope ? m.straw(L.belt) : L.sash || o.tier >= 5 ? m.silk(ind(tone(L.belt))) : m.cloth(ind(L.belt)); B.use(c);
    if (rope) { for (let q = 0; q < 2; q++) for (const ph of [0, PI]) { const P = [], n = 150; for (let i = 0; i <= n; i++) { const a = i / n * TAU, tw = a * 22 + ph, r = R(1.0, a) + 0.011 + 0.0055 * Math.cos(tw); P.push([Math.sin(a) * r, 0.985 + q * 0.024 + 0.006 * Math.sin(a + 1) + 0.0055 * Math.sin(tw), Math.cos(a) * r]); } B.sweep(P, 0.0062, { n: 6, sub: 1, caps: 'none', wear: 0 }); } }
    else { const n = 4; for (let k = 0; k < n; k++) { const y = 0.968 + k * 0.021, a0 = k * 1.9; ringB(B, R, 0, y, y + 0.027, 0.006 + 0.0016 * (k % 2), { h: 0.0035, tilt: a => 0.007 * Math.sin(a + a0) + 0.003 * Math.sin(a * 3 + a0), w: (a, v) => 0.0014 * Math.sin(a * 11 + v * 5 + k) }); } }
    // the knot, and its ends on their own hinge where the look has one
    const z = R(1.0, 0) + 0.012, kf = new H.Field(0.01), cn = rope ? m.straw(shade(L.belt, 0.9)) : c; kf.ell([0, 1.0, z + 0.008], [0.02, 0.024, 0.016]).ell([0.03, 1.012, z + 0.003], [0.024, 0.014, 0.011], [0, 0.2, 0.35]).cap([0.012, 0.99, z + 0.004], [0.035, 0.972, z], 0.012, 0.009); S.sculpt(kf.mesh(0.005, [-0.07, 0.94, z - 0.03], [0.07, 1.05, z + 0.04]), w, () => cn, { hide: false });
    const tail = Object.keys(o.b).filter(n => /^skirt\.\d+\.piv$/.test(n)).find(n => Math.abs(o.b[n][0]) < 0.005 && o.b[n][2] > 0.1), T = H.mb(); T.use(rope ? c : cn); const ln = rope ? 0.13 : 0.2;
    for (const s of [-1, 1]) if (rope) T.sweep([[s * 0.012, 0.99, z + 0.004], [s * 0.026, 0.95, z + 0.014], [s * 0.03, 0.9, z + 0.012], [s * 0.034, 0.99 - ln, z + 0.01]], [0.008, 0.007, 0.007, 0.011], { n: 7 });
    else T.sheet(4, 9, (u, v) => [s * (0.014 + 0.034 * v + (u - 0.5) * 0.04 * (0.8 + 0.35 * v)), 0.992 - v * ln * (s > 0 ? 1 : 0.82), z + 0.008 + 0.012 * Math.sin(v * 2.4) + 0.005 * Math.sin(u * PI * 2 + v * 4) - 0.02 * v * v], { angle: 80 });
    S.kit(T, tail || 'hips', { at: [0, 0, 0] }); S.kit(B, 'hips', { at: [0, 0, 0] });
  };
  const swords = (S, o) => {
    const L = o.L, { M } = o; if (!(L.sheath || L.swords) || !o.b['hangs.scab']) return; const B = new window.__ksx.MB(), PW = 1 + 0.13 * M, cp = L.cape || L.haori; B.setPart(0);
    B.push().s(PW, 1, 1 + 0.035 * M);
    if (L.sheath) { B.push().t(0.178, 0.03, 0.06).ry(cp ? -0.65 : -0.2).rx(cp ? 0.95 : 1.2).t(0, -0.3, 0); if (/^#16110f$/i.test(L.sheath)) MELEE_ART.saya(B, 0.38, 0.82, 0.027, '#1c1513', { gold: '#e3bb55', slot: 1 }); else MELEE_ART.saya(B, 0.38, 0.8, 0.026, L.sheath, { gold: '#b98c40', cord: '#232940', slot: 1 }); B.pop(); }
    if (L.swords) for (let k = 0; k < L.swords; k++) { const ln = k ? 0.5 : 0.7; B.push().t(0.162 - k * 0.03, 0.06 + k * 0.035, 0.08).ry(cp ? -0.7 - k * 0.1 : -0.3).rx(cp ? 0.95 + k * 0.1 : 1.4 + k * 0.1); MELEE_ART.saya(B, ln * 0.45, ln * 1.04, 0.0235, k ? '#1c1513' : '#4a1012', { low: k ? '#1c1513' : '#6a1714', cord: k ? '#a3241b' : '#232940' }); MELEE_ART.sheathed(B, ln * 0.45, { hilt: k ? '#232940' : '#7a1c14', wrap: '#e3bb55', tsuba: '#e3bb55', guard: k ? '' : 'cloud', w: 0.022 }); B.pop(); }
    B.pop(); for (let i = 0; i < B.PT.length; i++) { const r = B.F[i * 3], mt = B.F[i * 3 + 1]; B.PT[i] = mt > 0.5 ? K.gold : r < 0.4 ? K.lacquer : r > 0.8 ? K.cord : K.leather; } S.kit(B, 'hangs.scab', { at: [0, o.b.hips[1], 0] });
  };

  // ------------------------------------------------------------------------------------------------ the armour
  const cuirass = (S, o, w) => {
    const L = o.L, C = L.do; if (!C || L.bare) return; const { M, y0 } = o, Y = y => y0 + y, B = H.mb(), R = H.reach(H.under(o, 0, 't'), Y(-0.06), Y(0.42), 0, 0, 4), g = 0.024, lc = LACE[o.tier], at = (a, y, off) => { const r = R(Math.min(y, Y(0.33)), a) + g + off; return [Math.sin(a) * r, y, Math.cos(a) * r]; }, W = torsoW(o), c = [0, Y(0.12), 0], col = plate(C.col), rim = trim(C.trim), tier = o.tier, per = TAU * R(Y(0.2), 0.8);
    const fr = !!C.front, a0 = fr ? -2.0 : -PI + 0.62, a1 = fr ? 2.0 : PI + 0.6, len = per * (a1 - a0) / TAU, yT = fr ? 0.3 : 0.285, yB = -0.045, n = tier <= 3 ? 4 : tier <= 5 ? 5 : 7, h = (yT - yB) / n, rows = []; for (let k = 0; k < n; k++) rows.push([Y(yT - k * h + 0.012), Y(yT - (k + 1) * h - 0.002), 0.0015 * (n - 1 - k) * 0.6, 0.003]);
    // a leather lining seen at the edges
    B.use(m.leather('#2a1c14')); { const rw = []; for (let j = 0; j <= 6; j++) { const y = Y(lerp(yB - 0.006, yT + 0.012, j / 6)), q = []; for (let i = 0; i <= 40; i++) q.push(at(lerp(a0, a1, i / 40), y, -0.006)); rw.push(q); } B.surf(rw, { open: true, two: true, wear: 0, angle: 80 }); }
    if (tier === 3) lames(B, at, a0, a1, len, rows, { col: m.leather('#573a24'), edge: m.leather('#2c1b11'), c, t: 0.005, rivet: m.iron('#4a443d') });
    else if (tier <= 5) lames(B, at, a0, a1, len, rows, { col: tier === 4 ? m.iron('#6d6a66', 0.44) : m.iron('#59524d', 0.38), edge: tier === 5 ? m.gold('#a9793a', 0.33) : m.iron('#3d3a37', 0.4), c, t: 0.0045, rivet: tier === 5 ? m.gold() : m.iron('#8d8880', 0.3) });
    else rows.forEach((r, k) => lames(B, at, a0, a1, len, [r], { col: C.two && k >= n - 2 ? plate(C.two) : col, edge: rim, lace: k >= n - 2 && C.two ? tone('#a3241b') : lc, c, knots: k === n - 1, gap: tier >= 9 ? 0.0105 : 0.0118 }));
    // the chest plate (muna-ita) with its rim, and the shoulder straps (watagami)
    const cap = tier >= 6, zc = (x, y) => { const a = Math.atan2(x, 0.12); return 0; };
    { const top = 0.392 + 0.006 * M, bt = 0.283, aw = 0.86, f = (u, v) => { const a = lerp(-aw, aw, u) * (1 - 0.3 * v), y = Y(lerp(bt, top - 0.024 * Math.pow(Math.abs(Math.cos(u * PI)), 3) * -1 - 0.03 * (1 - Math.pow(Math.abs(2 * u - 1), 2.2)), v)); const r = R(Math.min(y, Y(0.39)), a) + g + 0.008 - 0.004 * v; return [Math.sin(a) * r, y, Math.cos(a) * r]; };
      B.use(tier === 3 ? m.leather('#4c3120') : tier <= 5 ? m.iron('#5d5853', 0.42) : plate(C.top || C.col)); B.bent(f, 22, 6, 0.0055, { c, rim: 0.6 }); B.use(tier <= 4 ? m.iron('#8d8880', 0.32) : m.gold());
      const eg = (pts) => cord(B, pts, (p) => [p[0], 0, p[2] + 0.02], 0.0075, 0.0032), lift = (p, k) => { const l = Math.hypot(p[0], p[2]); return [p[0] * (1 + k / l), p[1], p[2] * (1 + k / l)]; }; eg(Array.from({ length: 23 }, (_, i) => lift(f(i / 22, 0.95), 0.0062))); if (cap) { eg(Array.from({ length: 23 }, (_, i) => lift(f(i / 22, 0.06), 0.0062))); for (const u of [0.02, 0.98]) eg(Array.from({ length: 8 }, (_, i) => lift(f(u, lerp(0.05, 0.95, i / 7)), 0.0062))); }
      for (const s of [0.1, 0.9]) for (const v of cap ? [0.25, 0.75] : [0.5]) { const p = f(s, v), q = f(s, v); B.rivet(lift(p, 0.005), lift(q, 0.03), 0.0065); }
      // straps over the shoulders
      const u = H.under(o, g * 0.55, 't'); for (const s of [-1, 1]) { lay(S, u, [[s * (0.078 + 0.03 * M), Y(0.36), 0.12 + 0.05 * M], [s * (0.086 + 0.034 * M), Y(0.42), 0.07 + 0.03 * M], [s * (0.09 + 0.034 * M), Y(0.49), 0.0], [s * (0.086 + 0.034 * M), Y(0.43), -0.09 - 0.02 * M], [s * (0.076 + 0.03 * M), Y(0.33), -0.13 - 0.04 * M]], 0.046 + 0.006 * M, 0.006, tier <= 5 ? m.leather('#3b281b') : plate(C.top || C.col), w, { n: 30 }); if (tier >= 5) for (const e of [-1, 1]) lay(S, u, [[s * (0.078 + 0.03 * M) + e * 0.022, Y(0.36), 0.12 + 0.05 * M], [s * (0.086 + 0.034 * M) + e * 0.022, Y(0.42), 0.07 + 0.03 * M], [s * (0.09 + 0.034 * M) + e * 0.022, Y(0.49), 0.0], [s * (0.086 + 0.034 * M) + e * 0.022, Y(0.43), -0.09 - 0.02 * M], [s * (0.076 + 0.03 * M) + e * 0.022, Y(0.33), -0.13 - 0.04 * M]], 0.005, 0.0042, m.gold(), w, { n: 26, off: 0.005 }); }
      // the back plate's top edge under the straps
      if (!fr) { const fb = (uu, v) => { const a = PI + lerp(-0.8, 0.8, uu) * (1 - 0.25 * v), y = Y(lerp(0.28, 0.385, v)); const r = R(y, a) + g + 0.006; return [Math.sin(a) * r, y, Math.cos(a) * r]; }; B.use(tier <= 5 ? m.iron('#5d5853', 0.42) : plate(C.top || C.col)); B.bent(fb, 18, 4, 0.005, { c }); }
      // cords and toggles: silk bows holding chest plate to straps
      if (cap) for (const s of [-1, 1]) { const p = [s * (0.077 + 0.03 * M), Y(0.374), 0]; let z = 0; for (let q = 0.3; q > 0; q -= 0.002) if (u.at(p[0], p[1], q) < 0.02) { z = q; break; } B.use(m.cord(tone(tier === 7 || tier === 9 ? '#e8dcc0' : '#a3241b'))); for (const e of [-1, 1]) B.sweep([[p[0], p[1], z], [p[0] + e * 0.02, p[1] + 0.012, z + 0.006], [p[0] + e * 0.026, p[1] - 0.006, z + 0.008], [p[0], p[1], z + 0.003]], 0.0032, { n: 6, sub: 4 }); for (const e of [-1, 1]) B.sweep([[p[0], p[1], z + 0.002], [p[0] + e * 0.008, p[1] - 0.03, z + 0.009], [p[0] + e * 0.012, p[1] - 0.062, z + 0.01]], [0.003, 0.003, 0.0045], { n: 6 }); B.use(m.gold()); B.push().t(p[0], p[1], z + 0.004).s(1, 1, 0.8); B.sphere(0.0072, 1); B.pop(); }
    }
    // the device on his chest: a turning gear for the clockwork houses, a mon for the lacquered one
    const zF = (y) => R(Y(y), 0) + g + 0.012; if (C.gear) { const z = zF(0.16), hub = 'spin.0'; o.addBone(hub, 'spine', [0, Y(0.16), z]); S.b[hub] = o.b[hub]; S.order.push(hub); S.idx[hub] = S.order.length - 1; S.mA[hub] = new THREE.Matrix4(); o.meta.spins = [{ bone: hub, rate: 0.9 }];
      const G = H.mb(); G.push().rx(PI / 2); G.use(m.gold('#c98f34')); G.gear(0.056, 0.046, 14, 0.012, 0.02); G.pop(); G.use(m.gold('#e3b052', 0.2)); G.push().rx(PI / 2).torus(0.032, 0.0026, 30, 8).pop(); for (let i = 0; i < 6; i++) { const a = i / 6 * TAU; G.push().t(Math.cos(a) * 0.024, Math.sin(a) * 0.024, 0.006); G.sphere(0.0036, 1); G.pop(); } G.use(m.lacq('#7d130e')); G.push().t(0, 0, 0.008).s(1, 1, 0.5); G.sphere(0.012, 2); G.pop(); S.kit(G, hub);
      B.use(m.iron('#2b2623', 0.4)); B.push().t(0, Y(0.16), z - 0.007).rx(PI / 2).tube(0.066, 0.058, 0.012).pop(); B.use(m.gold()); B.push().t(0, Y(0.16), z - 0.002).rx(PI / 2).torus(0.0655, 0.0022, 40, 6).pop(); B.use(m.lacq('#14100e')); B.push().t(0, Y(0.16), z - 0.011).rx(PI / 2).cyl(0.058, 0.058, 0.006, 24).pop(); }
    else if (C.emblem || tier === 9) { const z = zF(0.17); B.use(m.gold()); B.push().t(0, Y(0.17), z + 0.001).rx(PI / 2).torus(0.046, 0.0036, 40, 8).pop(); B.use(m.lacq('#14100e')); B.push().t(0, Y(0.17), z - 0.003).rx(PI / 2).cyl(0.045, 0.045, 0.006, 28).pop(); B.use(m.gold()); for (let q = 0; q < 3; q++) B.push().t(0, Y(0.17), z + 0.002).extrude(window.__ksx.tomoePts(0.04, q * TAU / 3 + 0.3), 0.006).pop(); }
    S.kit(B, 'spine', { at: [0, 0, 0], weigh: W });
  };
  const shoulders = (S, o) => {
    const L = o.L, C = L.sode; if (!C) return; const lc = LACE[o.tier] || null, sz = C.size * (1 + 0.1 * o.M);
    ['sodes.0', 'sodes.1'].forEach((bn) => { const p = o.b[bn]; if (!p) return; const s = p[0] < 0 ? -1 : 1, B = H.mb(), wd = 0.165 * sz, n = clamp(C.n, 3, 7), H0 = (0.075 + 0.026 * n) * Math.min(1.15, sz + 0.12), h = H0 / n, R0 = 0.105 * sz + 0.012, off0 = 0.022 + 0.012 * o.M, ph = wd * 0.5 / R0;
      const at = (a, y, off) => { const t = -y / H0, r = R0 + off, lean = 0.1 + 0.16 * t; return [s * (off0 + Math.cos(a) * r - R0 + lean * -y * 0.55), y * 0.985 + 0.02, Math.sin(a) * r * (1 + 0.1 * t) * (s > 0 ? 1 : 1)]; }, rows = []; for (let k = 0; k < n; k++) rows.push([-k * h + 0.008, -(k + 1) * h - 0.002, 0.0012 * k, 0.003]);
      const col = plate(C.col); lames(B, at, -ph, ph, wd, rows, { col: o.tier <= 5 ? m.iron(o.tier === 4 ? '#6d6a66' : '#59524d', 0.42) : col, edge: trim(C.trim), lace: lc, c: [-s * 0.2, -H0 / 2, 0], knots: true, gap: 0.0112, rivet: m.gold('#a9793a', 0.33) });
      // the crown plate, gold-rimmed, with its fittings; tassels at the corners of the great ones
      B.use(o.tier <= 5 ? m.iron('#4a4541', 0.4) : plate(L.do && L.do.top || '#16110f')); B.bent((u, v) => at(lerp(-ph, ph, u) * 1.03, lerp(0.0, 0.03, v), 0.004 - 0.012 * v), 14, 3, 0.005, { c: [-s * 0.2, 0, 0], rim: 0.7 }); B.use(m.gold()); for (const y of [0.002, 0.029]) cord(B, Array.from({ length: 15 }, (_, i) => at(lerp(-ph, ph, i / 14) * 1.03, y, 0.0095 - 0.4 * y)), [s, 0, 0], 0.005, 0.003); for (const a of [-0.7, 0, 0.7]) { const q = at(a * ph, 0.015, 0.004); B.rivet(q, [q[0] + s * 0.02, q[1], q[2]], a ? 0.006 : 0.009); }
      if (o.tier >= 9) { B.use(m.cord(tone('#a3241b'))); for (const e of [-1, 1]) { const q = at(e * ph * 0.92, 0.0, 0.006); B.sweep([q, [q[0] + s * 0.008, q[1] - 0.03, q[2] + e * 0.004], [q[0] + s * 0.006, q[1] - 0.06, q[2] + e * 0.005]], 0.003, { n: 6 }); B.push().t(q[0] + s * 0.006, q[1] - 0.085, q[2] + e * 0.005); B.revolve([[0, 0.028], [0.006, 0.026], [0.0085, 0.012], [0.0095, -0.026], [0, -0.028]], 9); B.pop(); } }
      B.use(m.leather('#2a1a14')); B.surf([0, 1, 2, 3, 4].map(j => Array.from({ length: 13 }, (_, i) => at(lerp(-ph, ph, i / 12), lerp(0.02, -H0 + 0.004, j / 4), -0.0035))), { open: true, two: true, wear: 0, angle: 80 });
      S.kit(B, bn); });
  };
  // the arms: skin, or a quilted sleeve with mail and splints (kote), a leather or cloth cuff on the poor ones
  const sleeves = (S, o, w) => {
    const L = o.L, { M } = o, inv = o.arm.clone().invert(), v = V(), full = !!L.kote && !L.bare, u = H.under(o, 0, 'a');
    if (full) { const f = new H.Field(0.01); f.add((x, y, z) => { const d = u.at(x, y, z) - 0.007; v.set(x, y, z).applyMatrix4(inv); return Math.max(d, -v.y - 0.515, v.y - 0.06); }, [o.S[0] + 0.2, o.S[1] - 0.2, 0], 0.45, { k: 0 });
      f.disp = (x, y, z) => { v.set(Math.abs(x), y, z).applyMatrix4(inv); const l = -v.y, a = Math.atan2(v.x, v.z), q = H.noise(a * 1.5 + 9, l * 46 + a, 4 + Math.sign(x)); return -(q - 0.45) * 0.0085 * (0.3 + Math.exp(-(((l - 0.28) / 0.07) ** 2)) + 0.5 * Math.exp(-(((l - 0.1) / 0.06) ** 2))); }; f.dispR = 0.01;
      S.sculpt(f.mesh(0.0066, [-0.72, o.S[1] - 0.5, -0.13], [0.72, o.S[1] + 0.13, 0.13], (x) => Math.abs(x) > o.S[0] - 0.05), w, vary(m.silk(ind(L.gi)), 0.1)); }
    const k = L.kote, base = full ? 0.012 : 0.006;
    for (const s of [-1, 1]) {
      const A = s > 0 ? 'armL' : 'armR', B = H.mb(), S0 = o.b[A + '.up'], ax = new THREE.Matrix4(), r = (y, a) => { const q = V(s * Math.sin(a) * 0 , y, 0); return 0; };   // rest space: straight down from the shoulder
      const un = H.under(Object.assign({}, o, { arm: new THREE.Matrix4() }), 0, 'a'), Ra = H.reach(un, -0.54, 0.0, 0, 0, 1), at = (y0) => (a, y, off) => { const q = Ra(y, a) + base + off; return [s * Math.sin(a) * q, y, Math.cos(a) * q]; }, P = at(), W = (p) => { const l = p[1] - S0[1], e = 1 - ss(-0.055, 0.055, l + 0.28), h = 0.6 * (1 - ss(-0.02, 0.02, l + 0.535)); return [[A + '.up', 1 - e], [A + '.fore', e * (1 - h)], [A + '.hand', e * h]]; }, C = k ? (o.tier <= 5 ? m.iron(o.tier === 4 ? '#7d7f80' : '#4f4a46', 0.4) : plate(k.col)) : null, G = m.gold();
      if (k) {
        const OUT = PI / 2 + 0.25;   // the outside of the arm is a = 90 deg
        // splints down the forearm, a gutter of mail between them
        B.use(m.iron('#37332f', 0.45)); { const rr = []; for (let j = 0; j <= 9; j++) { const y = lerp(-0.318, -0.512, j / 9), q = []; for (let i = 0; i <= 20; i++) q.push(P(OUT + lerp(-1.75, 1.75, i / 20), y, 0.001)); rr.push(q); } B.surf(rr, { open: true, two: true, wear: 0 }); }
        for (let ring = 0; ring < 11; ring++) for (let i = 0; i < 17; i++) { const y = -0.324 - ring * 0.0175, a = OUT + lerp(-1.66, 1.66, (i + (ring % 2) * 0.5) / 17), q = P(a, y, 0.0022); B.push().t(...q).ry(s * a).rx(PI / 2 + (i % 2 ? 0.5 : -0.5)); B.surf([0, 1, 2, 3, 4, 5].map(e => [0, 1, 2, 3].map(z => { const t = e / 6 * TAU, d = z / 4 * TAU, R = 0.0058 + 0.0012 * Math.cos(d); return [Math.cos(t) * R, Math.sin(d) * 0.0012, Math.sin(t) * R]; })), { close: true, loop: true, wear: 0, angle: 90 }); B.pop(); }
        const n = o.tier >= 9 ? 5 : 4; for (let i = 0; i < n; i++) { const a = OUT + lerp(-1.15, 1.15, i / (n - 1)), hw = 0.17 * (1 + 0.1 * (n === 4)); B.use(C); B.bent((x, y) => { const Yy = lerp(-0.505, -0.33 + 0.02 * Math.cos((i / (n - 1) - 0.5) * PI), y), wv = hw * (1 - 0.2 * Math.abs(2 * y - 1) ** 3) * lerp(1.12, 0.92, y); return P(a + lerp(-wv, wv, x), Yy, 0.0045 + 0.0045 * Math.sin(x * PI)); }, 6, 10, 0.0034, { c: [0, -0.42, 0], rim: 0.5 }); B.use(G); for (const y of [-0.345, -0.49]) { const q = P(a, y, 0.0115), z = P(a, y, 0.04); B.rivet(q, z, 0.0042); } }
        // cuffs: gold bands at the wrist and under the elbow
        for (const y of [-0.322, -0.512]) { B.use(o.tier <= 4 ? m.leather('#3b281b') : m.leather('#23170f')); cord(B, Array.from({ length: 33 }, (_, i) => P(i / 32 * TAU, y, 0.004)), (p) => [p[0], 0, p[2]], 0.015, 0.005); if (o.tier >= 5) { B.use(G); for (const d of [-0.0085, 0.0085]) cord(B, Array.from({ length: 33 }, (_, i) => P(i / 32 * TAU, y + d, 0.0045)), (p) => [p[0], 0, p[2]], 0.003, 0.005); } }
        // the elbow's round plate, and one on the upper arm
        if (full) { B.use(C); B.push().t(...P(OUT + 0.75, -0.275, 0.006)).ry(s * (OUT + 0.75)).rx(PI / 2); B.revolve([[0, 0.017], [0.012, 0.015], [0.023, 0.008], [0.029, 0], [0.026, -0.003]], 20, { open: true }); B.use(G); B.torus(0.0275, 0.0022, 24, 6); B.sphere(0.001, 1); B.pop(); { const q = P(OUT + 0.75, -0.275, 0.021); B.rivet(q, P(OUT + 0.75, -0.275, 0.05), 0.0066); } }
        if (full && o.tier >= 5) for (let j = 0; j < 3; j++) { const y = -0.15 - j * 0.034; B.use(C); B.bent((x, yy) => P(OUT - 0.1 + lerp(-0.62, 0.62, x), lerp(y - 0.036, y, yy), 0.004 + 0.003 * (1 - yy)), 10, 2, 0.003, { c: [0, y, 0], rim: 0.5 }); B.use(G); for (const e of [-0.48, 0.48]) B.rivet(P(OUT - 0.1 + e, y - 0.012, 0.008), P(OUT - 0.1 + e, y - 0.012, 0.04), 0.0033); }
        if (o.tier === 10) { B.use(m.glow('#ff7a1e', 1.5)); for (let i = 0; i < n - 1; i++) { const a = OUT + lerp(-1.15, 1.15, (i + 0.5) / (n - 1)); cord(B, [-0.34, -0.4, -0.45, -0.5].map(y => P(a, y, 0.003)), (p) => [p[0], 0, p[2]], 0.004, 0.0015); } }
      } else if (L.bracer) { B.use(m.leather('#5a3a24')); B.bent((x, y) => P(lerp(-PI + 0.12, PI - 0.12, x) + PI / 2, lerp(-0.5, -0.36, y), 0.002 + 0.002 * Math.sin(x * 9)), 30, 6, 0.004, { c: [0, -0.43, 0], rim: 0.6 }); B.use(m.leather('#2c1c12')); for (const y of [-0.385, -0.43, -0.475]) { cord(B, Array.from({ length: 33 }, (_, i) => P(i / 32 * TAU, y, 0.0065)), (p) => [p[0], 0, p[2]], 0.011, 0.0035); B.use(m.iron('#7d776e', 0.35)); B.rivet(P(PI / 2, y, 0.008), P(PI / 2, y, 0.03), 0.004); B.use(m.leather('#2c1c12')); } }
      else if (L.wraps) { B.use(m.cloth(shade(L.wraps, 0.8))); wraps(B, [0, 0, 0], y => Ra(y, 1) + 0.001, -0.4, -0.525, 6, 0.027, 0.0035, 1); }
      S.kit(B, A + '.fore', { at: S0, weigh: W });
      // plates over the back of the hand
      if (k && o.tier >= 4) { const T = H.mb(), hk = 1 + 0.17 * M, pl = (x0, x1, y0, y1, lift) => { T.use(C); T.bent((x, y) => { const X = lerp(x0, x1, x), Y = lerp(y0, y1, y), tt = clamp((-0.004 - Y) / 0.055, 0, 1); return [X * hk, -0.05 + (Y + 0.05) * hk, (-0.0265 - 0.0165 * tt - lift + (X / 0.045) ** 2 * 0.012) * hk]; }, 10, 4, 0.0032, { c: [0, -0.03, 0.05], rim: 0.6 }); }; pl(-0.036, 0.036, -0.03, 0.006, 0.0015); pl(-0.039, 0.039, -0.05, -0.022, 0.0045); pl(-0.04, 0.04, -0.066, -0.043, 0.0075); T.use(G); for (const x of [-0.024, 0, 0.024]) { const q = [x * hk, -0.05 + (-0.055 + 0.05) * hk, (-0.0535 + (x / 0.045) ** 2 * 0.012) * hk]; T.rivet(q, [q[0], q[1] - 0.004, q[2] - 0.03], 0.0036); } S.kit(T, A + '.hand'); }
    }
  };
  // hip plates (each on its own hinge) and the scaled thigh apron
  const tassets = (S, o, tr) => {
    const L = o.L, C = L.kusazuri; if (!C) return; const { M } = o, lc = LACE[o.tier], pv = Object.keys(o.b).filter(n => /^skirt\.\d+\.piv$/.test(n)).slice(0, 6), rx = 0.168 + 0.03 * M, rz = 0.128 + 0.02 * M, Rt = H.reach(tr, 0.7, 1.0, 0, 0, 5), yh = o.b.hips[1], RG = []; for (let j = 0; j <= 20; j++) RG.push(Array.from({ length: 73 }, (_, i) => { const q = i / 72 * TAU, y = 1.0 - j / 20 * 0.3; let r = Math.hypot(Math.sin(q) * rx, Math.cos(q) * rz); for (const d of [-0.12, 0, 0.12]) r = Math.max(r, Rt(y, q + d) + 0.006); return Math.max(r, j ? RG[j - 1][i] : 0); })); const rad = (q, y) => { const u = ((q / TAU % 1 + 1) % 1) * 72, v = clamp((1.0 - y) / 0.3, 0, 1) * 20, i = Math.floor(u) % 72, j = Math.min(19, Math.floor(v)); return lerp(lerp(RG[j][i], RG[j][i + 1], u - i), lerp(RG[j + 1][i], RG[j + 1][i + 1], u - i), v - j); }; o.tasR = rad;
    pv.forEach((bn, i) => { const p = o.b[bn], a = (i + 0.5) / 6 * TAU, hw = 0.485, B = H.mb(), n = 5, ln = 0.265 + 0.015 * M, h = ln / n, out = (i % 2) * 0.006, yy = o.b.hips[1], at = (q, y, off) => { const t = -y / ln, f = 0.012 + out + off + 0.03 * Math.pow(Math.max(0, t), 1.25); const R = rad(q, y + yh) + f; return [Math.sin(q) * R, y, Math.cos(q) * R]; }, rows = []; for (let k = 0; k < n; k++) rows.push([0.012 - k * h + 0.01, 0.012 - (k + 1) * h, 0, 0.0035]);
      const col = o.tier === 5 ? m.iron('#59524d', 0.38) : plate(C.col); lames(B, at, a - hw, a + hw, 0.17 + 0.02 * M, rows, { col, edge: trim(C.trim), lace: lc, c: [0, -0.1, 0], knots: true, gap: 0.0116 });
      B.use(m.leather('#2a1a14')); B.surf([0, 1, 2, 3].map(j => Array.from({ length: 9 }, (_, q) => at(lerp(a - hw, a + hw, q / 8), lerp(0.02, 0.012 - ln + 0.01, j / 3), -0.005))), { open: true, two: true, wear: 0 });
      if (o.tier >= 7) { B.use(m.gold()); for (const e of [-0.62, 0, 0.62]) { const q = at(a + e * hw, 0.012 - ln + h * 0.18, 0.009); B.rivet(q, at(a + e * hw, 0.012 - ln + h * 0.18, 0.05), 0.0055); } }
      S.kit(B, bn, { at: [0, yy, 0] }); });
  };
  const legs = (S, o, w, tr) => {
    const L = o.L, { M, LX } = o, SH = L.shin, FT = L.feet || 'bare', kind = SH ? SH.kind || (SH.wrap ? 'wrap' : 'greave') : '';
    const solid = H.solid(o, 'l'); const Rs = H.reach(solid, 0.03, 0.56, 0, LX, 2);
    for (const s of [-1, 1]) {
      const G = s > 0 ? 'legL' : 'legR', B = H.mb(), c = [s * LX, 0, 0], P = (a, y, off) => { const q = Rs(y, a) + off; return [s * (LX + Math.sin(a) * q), y, Math.cos(a) * q]; }, W = (p) => { const k = 1 - ss(-0.05, 0.05, p[1] - 0.47), q = 0.6 * (1 - ss(-0.01, 0.045, p[1] - 0.055)); return [[G + '.thigh', 1 - k], [G + '.shin', k * (1 - q)], [G + '.foot', k * q]]; }, rad = (off) => (y) => (Rs(y, 0) + Rs(y, PI) + Rs(y, 1.57) + Rs(y, 4.7)) / 4 + off, T = SH && SH.trim ? trim(SH.trim) : m.gold(), G0 = m.gold();
      if (o.L.haidate) {   // scales over the front of the thigh, on silk
        const C = L.haidate, col = plate(C.col), Rt = H.reach(tr, 0.5, 0.92, 0, LX, 3), Q = (a, y, off) => { const q = Rt(y, a) + off; return [s * (LX + Math.sin(a) * q), y, Math.cos(a) * q]; }, n = 6, rows = []; for (let k = 0; k < n; k++) rows.push([0.79 - k * 0.044, 0.79 - (k + 1) * 0.044 - 0.004, 0.006, 0.003]);
        const Bh = H.mb(); lames(Bh, Q, -1.15, 1.5, 0.27 + 0.05 * M, rows, { col, edge: T, lace: LACE[o.tier], c: [s * LX, 0.65, 0], gap: 0.0125, knots: true }); S.kit(Bh, G + '.thigh', { at: [0, 0, 0], weigh: (p) => { const k = 0.35 * (1 - ss(-0.06, 0.08, p[1] - 0.5)); return [[G + '.thigh', 1 - k], [G + '.shin', k]]; } });
      }
      if (kind === 'wrap') { B.use(m.cloth(shade(SH.wrap, 0.85))); wraps(B, c, rad(0.006), 0.4, 0.085, 11, 0.042, 0.0036); B.use(m.cloth('#3a2a1c')); for (const y of [0.385, 0.1]) { wraps(B, c, rad(0.011), y, y - 0.012, 2, 0.011, 0.003); } B.sweep([P(0.6, 0.38, 0.013), P(0.75, 0.355, 0.024), P(0.7, 0.32, 0.018)], 0.004, { n: 6 }); }
      else if (kind === 'splint') { const n = SH.n + 2; B.use(m.cloth('#2a2622')); B.surf([0, 1, 2, 3, 4, 5, 6].map(j => Array.from({ length: 33 }, (_, i) => P(i / 32 * TAU, lerp(0.405, 0.075, j / 6), 0.005))), { open: true, two: true, wear: 0 });
        for (let q = 0; q < n; q++) { const a = lerp(-1.45, 1.45, q / (n - 1)); B.use(m.iron(o.tier === 4 ? '#7d7f80' : '#59524d', 0.38)); B.bent((x, y) => P(a + lerp(-1, 1, x) * 0.2 * (6 / n) * lerp(1.15, 0.9, y), lerp(0.085, 0.39, y), 0.009 + 0.005 * Math.sin(x * PI)), 6, 8, 0.004, { c: [s * LX, 0.24, 0], rim: 0.6 }); B.use(o.tier === 4 ? m.iron('#a09a90', 0.3) : G0); for (const y of [0.1, 0.24, 0.375]) B.rivet(P(a, y, 0.0165), P(a, y, 0.05), 0.0042); }
        B.use(m.leather('#2c1c12')); for (const y of [0.35, 0.14]) cord(B, Array.from({ length: 33 }, (_, i) => P(i / 32 * TAU, y, Math.cos(i / 32 * TAU) > -0.1 ? 0.0165 : 0.008)), (p) => [p[0] - s * LX, 0, p[2]], 0.013, 0.004); }
      else if (kind === 'greave') { const C = plate(SH.col), of = 0.013 + 0.003 * M;   // three hinged plates with a ridge, gold-edged, over a leather lining
        B.use(m.leather('#241811')); B.surf([0, 1, 2, 3, 4, 5, 6].map(j => Array.from({ length: 33 }, (_, i) => P(i / 32 * TAU, lerp(0.405, 0.072, j / 6), 0.006))), { open: true, two: true, wear: 0 });
        for (const [a0, a1, rg] of [[-1.95, -0.66, 0], [0.66, 1.95, 0], [-0.76, 0.76, 1]]) { const f = (x, y) => P(lerp(a0, a1, x), lerp(0.078 + 0.012 * Math.cos((x - 0.5) * PI) * rg, 0.402 + (rg ? 0.018 * Math.sin(x * PI) : -0.006), y), of + (rg ? 0.004 + 0.011 * Math.exp(-(((x - 0.5) / 0.1) ** 2)) : 0)); B.use(C); B.bent(f, rg ? 16 : 10, 12, 0.0042, { c: [s * LX, 0.24, 0], rim: 0.5 }); B.use(T === C ? G0 : T); const e = (g) => cord(B, g, (p) => [p[0] - s * LX, 0, p[2]], 0.0058, 0.0032), off = (p, d) => { const x = p[0] - s * LX, l = Math.hypot(x, p[2]); return [s * LX + x * (1 + d / l), p[1], p[2] * (1 + d / l)]; }; for (const y of [0.02, 0.98]) e(Array.from({ length: 13 }, (_, i) => off(f(i / 12, y), 0.0052))); for (const x of [0.03, 0.97]) e(Array.from({ length: 11 }, (_, i) => off(f(x, 0.02 + i * 0.096), 0.0052)));
          if (rg && SH.gold) { B.use(G0); for (const y of [0.3, 0.7]) { const q = f(0.5, y); B.push().t(...off(q, 0.005)).rx(PI / 2).s(1, 0.5, 1.25); B.gear(0.017, 0.0125, 8, 0.01); B.pop(); } for (const e2 of [-1, 1]) B.sweep([0.12, 0.25, 0.4, 0.5, 0.62, 0.78, 0.9].map((y, i) => off(f(0.5 + e2 * (0.2 + 0.07 * (i % 2 ? 1 : -1)), y), 0.0045)), 0.0017, { n: 5 }); }
          if (!rg) { B.use(G0); for (const y of [0.15, 0.5, 0.85]) B.rivet(off(f(0.5, y), 0.0035), off(f(0.5, y), 0.03), 0.0044); } }
        if (SH.glow) { B.use(m.glow(SH.glow, 1.5)); for (const a of [-0.69, 0.69]) cord(B, Array.from({ length: 9 }, (_, i) => P(a, lerp(0.09, 0.395, i / 8), of + 0.001)), (p) => [p[0] - s * LX, 0, p[2]], 0.005, 0.0035); }
        if (SH.spikes) { B.use(m.iron('#5c554d', 0.3)); for (const y of [0.33, 0.25, 0.17]) { const p = P(0, y, of + 0.016); B.push().t(p[0], p[1], p[2] + 0.018).rx(PI / 2 - 0.2); B.thorn(0.0095, 0.046); B.pop(); } }
        B.use(m.cord(tone(o.tier === 8 ? '#a3241b' : '#5a5140'))); for (const y of [0.34, 0.13]) cord(B, Array.from({ length: 17 }, (_, i) => P(PI + lerp(-1.25, 1.25, i / 16), y, 0.009)), (p) => [p[0] - s * LX, 0, p[2]], 0.009, 0.004); }
      if (SH && SH.knee) { const C = o.tier === 5 ? m.iron('#59524d', 0.38) : plate(SH.col), Kb = H.mb(), Rt = H.reach(tr, 0.4, 0.6, 0, LX, 2), f = (x, y) => { const a = lerp(-1.02, 1.02, x), Yy = lerp(0.408, 0.555 - 0.05 * Math.pow(Math.abs(2 * x - 1), 2), y), q = Math.max(Rt(clamp(Yy, 0.42, 0.58), a), 0) + 0.009 + 0.012 * Math.sin(y * PI) * Math.sin(x * PI) + 0.014 * y * y; return [s * (LX + Math.sin(a) * q), Yy, Math.cos(a) * q]; }; Kb.use(C); Kb.bent(f, 18, 10, 0.0048, { c: [s * LX, 0.47, 0], rim: 0.7 }); Kb.use(T === C ? G0 : T);
        const off = (p, d) => { const x = p[0] - s * LX, l = Math.hypot(x, p[2]); return [s * LX + x * (1 + d / l), p[1], p[2] * (1 + d / l)]; }, e = (g) => cord(Kb, g, (p) => [p[0] - s * LX, 0, p[2]], 0.0062, 0.0035); e(Array.from({ length: 19 }, (_, i) => off(f(i / 18, 0.98), 0.006))); e(Array.from({ length: 19 }, (_, i) => off(f(i / 18, 0.02), 0.006))); for (const x of [0.02, 0.98]) e(Array.from({ length: 9 }, (_, i) => off(f(x, 0.02 + i * 0.12), 0.006)));
        const q = off(f(0.5, 0.55), 0.005); Kb.push().t(...q).rx(PI / 2); Kb.use(G0); if (SH.crest) { Kb.gear(0.026, 0.02, 12, 0.009, 0.01); Kb.use(m.glow(SH.glow || '#ffc860', 1.4)); Kb.push().t(0, 0.006, 0).s(1, 0.5, 1); Kb.sphere(0.009, 1); Kb.pop(); } else { Kb.revolve([[0, 0.012], [0.008, 0.01], [0.011, 0.004], [0.018, 0.003], [0.019, 0], [0.016, -0.003]], 18, { open: true }); } Kb.pop(); S.kit(Kb, G + '.shin', { at: [0, 0, 0], weigh: () => [[G + '.shin', 0.6], [G + '.thigh', 0.4]] }); }
      S.kit(B, G + '.shin', { at: [0, 0, 0], weigh: W });
    }
    feet(S, o, w);
  };
  const feet = (S, o, w) => {
    const L = o.L, FT = L.feet || 'bare', { LX, M } = o, x0 = LX, W1 = 1.05 + 0.1 * clamp(M / 1.55, 0, 1), arm = FT === 'sabaton', boot = FT === 'boot' || arm, sole = (g, y) => [[-0.022, -0.074], [0.0, -0.08], [0.024, -0.07], [0.032, -0.03], [0.034, 0.03], [0.047, 0.085], [0.044, 0.118], [0.024, 0.14], [-0.012, 0.15], [-0.036, 0.142], [-0.044, 0.112], [-0.036, 0.06], [-0.03, 0.0], [-0.03, -0.05]].map(([x, z]) => [x * W1 + Math.sign(x) * g, z + Math.sign(z - 0.03) * g]);
    const foot = (p) => { const s = p[0] < 0 ? 'legR' : 'legL', k = ss(0.05, 0.12, p[1]); return [[s + '.foot', 1 - k], [s + '.shin', k]]; };
    if (FT === 'tabi' || boot) {   // a sewn split-toe sock, or a leather boot, sculpted over the foot
      const g = boot ? 0.009 : 0.0045, f = H.foot(new H.Field(0.014), o, g), tp = boot ? 0.3 : 0.19; f.cap([x0, 0.07, -0.01], [x0, tp, -0.012], 0.035 + 0.005 * M + g, 0.036 + 0.009 * M + g, { k: 0.03 }); f.cap([x0 - 0.03 * W1, 0.021, 0.08], [x0 - 0.031 * W1, 0.017, 0.132], 0.017 + g, 0.0145 + g, { k: 0.008 }); f.cap([x0 + 0.012, 0.021, 0.07], [x0 + 0.01, 0.015, 0.128], 0.026 + g, 0.018 + g, { k: 0.012 }); if (!boot) f.cap([x0 - 0.0135, 0.06, 0.112], [x0 - 0.0135, 0.0, 0.17], 0.003, 0.004, { k: 0.006, cut: true });
      f.disp = (x, y, z) => -(H.noise(x * 40 + 4, y * 60, z * 46) - 0.5) * 0.0045 * ss(0.03, 0.08, y); f.dispR = 0.006; const col = boot ? m.leather(L.boot || '#3a2a20') : m.cloth(ind(L.tabi || '#2e3448'));
      S.sculpt(f.mesh(0.0062, [-0.24, -0.004, -0.1], [0.24, tp + 0.02, 0.2], (x, y) => y < tp), w && foot, vary(col, 0.12));
    }
    for (const s of [-1, 1]) {
      const G = s > 0 ? 'legL' : 'legR', B = H.mb(), F = [s * LX, 0, 0]; B.push().t(LX, 0, 0);
      const slab = (g, y, h, mt) => { B.use(mt); B.push().t(0, y, 0).rx(PI / 2); B.extrude(sole(g, 0).map(([x, z]) => [x, z]), h); B.pop(); };
      if (FT === 'sandal' || FT === 'tabi') {   // waraji: a woven straw sole, cords over the foot and round the ankle
        slab(0.006, 0.004, 0.012, m.straw('#a98d55')); B.use(m.straw('#8f7442')); { const P = sole(0.007, 0).map(([x, z]) => [x, 0.006, z]); B.sweep(P, 0.0055, { loop: true, n: 6, sub: 3 }); }
        const ff = new H.Field(0.014); H.foot(ff, o, 0.004); const on = (x, y, z) => { let p = [LX + x, y, z]; for (let q = 0; q < 5; q++) { const g = ff.grad(...p), d = ff.at(...p); p = p.map((v, i) => v - g[i] * d); } return [p[0] - LX, Math.max(0.008, p[1]), p[2]]; }; B.use(m.straw(FT === 'tabi' ? '#7c6a45' : '#b89a5e'));
        const rope = (P, r = 0.0042) => B.sweep(P, r, { n: 6, sub: 3 }); rope([[-0.014, 0.01, 0.125], [-0.0135, 0.034, 0.108], on(-0.005, 0.06, 0.07), on(0.0, 0.08, 0.035)]); for (const e of [-1, 1]) { rope([[e * 0.036, 0.008, 0.055], on(e * 0.034, 0.03, 0.05), on(e * 0.016, 0.06, 0.043), on(0, 0.08, 0.035)]); rope([[e * 0.031, 0.008, -0.03], on(e * 0.034, 0.03, -0.012), on(e * 0.022, 0.064, 0.022), on(0, 0.08, 0.035)]); rope([[e * 0.027, 0.01, -0.055], on(e * 0.03, 0.04, -0.05), on(e * 0.02, 0.07, -0.05), on(0, 0.075, -0.06)]); }
        const Rk = H.reach(H.solid(o, 'l'), 0.06, 0.16, 0, LX, 1), an = FT === 'tabi' ? 0.013 : 0.004; for (const y of [0.088, 0.1]) rope(Array.from({ length: 17 }, (_, i) => { const a = i / 16 * TAU, r = Rk(y, a) + an + 0.002; return [Math.sin(a) * r, y + 0.006 * Math.cos(a), Math.cos(a) * r]; }), 0.0038);
        if (FT === 'tabi') { B.use(m.gold()); for (let k = 0; k < 4; k++) { const y = 0.115 + k * 0.018, r = Rk(Math.min(0.16, y), -1.57) + 0.012; B.push().t(-r, y, -0.012).box(0.003, 0.009, 0.012).pop(); } }
      } else if (boot) {
        slab(0.0125, 0.004, 0.013, m.leather('#1c130e')); slab(0.0105, 0.0125, 0.006, m.leather(shade(L.boot || '#3a2a20', 0.6))); B.use(m.leather('#1c130e')); B.push().t(0, 0.012, -0.05).box(0.062 * W1, 0.02, 0.055).pop();
        const Rk = H.reach(H.solid(o, 'l'), 0.06, 0.31, 0, LX, 1), at = (a, y, off) => { const r = Rk(y, a) + off; return [Math.sin(a) * r, y, Math.cos(a) * r]; };
        B.use(m.leather('#1f140d')); for (const y of FT === 'boot' ? [0.09, 0.15] : [0.088]) { cord(B, Array.from({ length: 25 }, (_, i) => at(i / 24 * TAU, y, 0.013)), (p) => [p[0], 0, p[2]], 0.014, 0.004); B.use(arm ? m.gold() : m.iron('#8d8880', 0.33)); const q = at(-1.1, y, 0.018); B.push().t(...q).ry(-1.1); B.box(0.017, 0.019, 0.004); B.pop(); B.use(m.leather('#1f140d')); }
        if (arm) { const SH = L.shin, C = plate(SH.col), T = m.gold(), ff = new H.Field(0.014); H.foot(ff, o, 0.012); ff.cap([LX, 0.07, -0.01], [LX, 0.12, -0.012], 0.05 + 0.005 * M, 0.05 + 0.006 * M, { k: 0.03 }); ff.cap([LX - 0.008, 0.024, 0.07], [LX - 0.008, 0.02, 0.13], 0.04, 0.034, { k: 0.014 });
          const cross = (z, a, off) => { const cy = 0.018, d = [Math.sin(a), Math.cos(a)]; let lo = 0, hi = 0.2; for (let q = 0; q < 13; q++) { const t = (lo + hi) / 2; if (ff.at(LX - 0.004 + d[0] * t, cy + d[1] * t, z) < 0) lo = t; else hi = t; } return [-0.004 + d[0] * (lo + off), cy + d[1] * (lo + off), z]; }, n = 6;
          for (let k = 0; k < n; k++) { const z1 = 0.132 - k * 0.0275, z0 = z1 - 0.033; const f = (x, y) => { const a = lerp(-1.42, 1.42, x), z = lerp(z0, z1, y); return cross(z, a, 0.0012 + 0.0045 * y + 0.0008 * k); }; B.use(C); B.bent(f, 16, 2, 0.0034, { c: [0, 0, (z0 + z1) / 2], rim: 0.6 }); B.use(T); cord(B, Array.from({ length: 17 }, (_, i) => { const p = f(i / 16, 0.96); return [p[0] * 1.02, p[1] + 0.0036, p[2]]; }), [0, 1, 0.3], 0.0036, 0.002); }
          B.use(C); B.push(); B.bent((x, y) => { const a = lerp(-1.42, 1.42, x), z = lerp(0.128, 0.162, y), k = Math.sqrt(Math.max(0.02, 1 - Math.pow(y, 2) * 0.93)), p = cross(0.126, a, 0.006); return [-0.004 + (p[0] + 0.004) * k, 0.008 + (p[1] - 0.008) * k, z]; }, 16, 5, 0.0036, { c: [0, 0, 0.12], rim: 0.5 }); B.pop();
          if (SH.claws) { B.use(m.gold()); for (const x of [-0.03, -0.01, 0.01, 0.028]) B.sweep([[x, 0.03, 0.142], [x * 1.05, 0.03, 0.166], [x * 1.1, 0.012, 0.186]], [0.0085, 0.0062, 0.0008], { n: 8 }); }
        }
      }
      B.pop(); if (B.P.length) S.kit(B, G + '.foot', { at: [0, 0, 0], weigh: foot, mirror: s < 0 });
    }
  };

  H.wearBase = { lames, cord, lay, vary, ringB, plate, trim, LACE, isGold, isIron, jacket, trousers, wraps, torsoW };
  // ------------------------------------------------------------------------------------------------ one look, from the skin out
  H.dress = (S, o, w) => {
    const L = o.L, t = o.tier, bareArm = !L.kote || L.bare; const show = { torso: L.bare || t <= 3, arms: bareArm, helm: L.head === 'kabuto', legs: L.len === 'calf' || L.len === 'short', feet: L.feet === 'bare' || L.feet === 'sandal' };
    if (show.feet) show.legs = 1; H.addBody(S, o, show, w); H.addFace(S, o); H.addHands(S, o, L.kote ? m.leather('#241912') : null);
    if (!L.bare) { const gi = m.cloth(ind(L.gi)), col = m.cloth(shade(L.gi, 0.55)); if (t === 0) jacket(S, o, w, { mat: m.cloth('#6b6350'), collar: m.cloth('#4a4436'), open: 1, wide: 0.03, torn: 1, armhole: 0.035, hem: -0.13, g: 0.012, fold: 0.011 });
      else if (t === 1) jacket(S, o, w, { mat: m.cloth('#5d563f'), collar: m.cloth('#3b3526'), sleeve: 0.24, flare: 0.022, hem: -0.11, g: 0.012 }); else if (t === 2) jacket(S, o, w, { mat: gi, collar: m.cloth('#1f3440'), armhole: 0.04, torn: 1, hem: -0.11 });
      else jacket(S, o, w, { mat: gi, collar: t >= 7 ? m.silk('#a89a7c') : m.cloth('#a2977c'), armhole: L.kote ? 0.03 : 0.045, sleeve: 0.05, torn: t === 3, hem: -0.1, g: 0.009, fold: 0.005 }); }
    let n0 = 0; const cnt = {}, T = (k, f) => { const r = f(); cnt[k] = S.F.length - n0; n0 = S.F.length; return r; }; T('body', () => 0); const tr = T('trousers', () => trousers(S, o, w)); T('legs', () => legs(S, o, w, tr)); T('sash', () => sash(S, o, w)); T('cuirass', () => cuirass(S, o, w)); T('sode', () => shoulders(S, o)); T('sleeves', () => sleeves(S, o, w)); T('tassets', () => tassets(S, o, tr)); T('swords', () => swords(S, o)); T('head', () => H.headgear(S, o, w)); T('drape', () => H.drape(S, o, w)); console.log('HERO t' + t + ' ' + JSON.stringify(cnt));
  };
})();
