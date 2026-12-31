// What the shrine tops are made of: S = TW.files.spirit(TW, B, K). Curling fire, crystals, bolts, lotus basins, ridged horns and the carved masks.
// Fire and masks carry their own colours; anything a vow should repaint takes a kit colour (M.glow, K.brass...).
(TW, B, K) => {
  const S = {}, own = TW.own, { lerp, clamp, TAU, mulberry32, mixHex } = window.__ksx, V = HD.V, H2 = Math.PI / 2;
  const cat = (a, b, c, d, t) => 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t);
  // fire, hottest first: at the root pale gold, orange, red, at the tips dark red. Low glow on purpose: brighter burns to one flat yellow
  S.FIRE = [own('#ffd76a', 0.5, 0, 1.35, 'plain'), own('#ff9a24', 0.5, 0, 1.05, 'plain'), own('#f4560e', 0.5, 0, 0.85, 'plain'), own('#b3200a', 0.55, 0, 0.6, 'plain')];
  // the same steps in the tower's own light (repaintable), k: how bright
  S.light = (g, k = 1) => [[0.62, 1], [0.46, 0.95], [0.33, 0.75], [0.26, 0.5]].map(([e, d]) => TW.like(g, { e: g[3] * e * k, k: d }));
  // a colour between two of the same kind
  const mix = (a, b, t) => t <= 0 ? a : t >= 1 ? b : a.slot ? TW.like(a, { e: lerp(a[3] || 0, b[3] || 0, t), r: lerp(a[1], b[1], t), k: lerp(1, (b.k ?? 1) / (a.k ?? 1), t) }) : own(mixHex(a[0], b[0], t), lerp(a[1], b[1], t), lerp(a[2], b[2], t), lerp(a[3], b[3], t), a.cls);
  // one tongue of flame / tail / lock of hair: through pts, thick by R (list), painted along its length with mats. o: n sides, sub, flat [across, deep], up, end (0..1: how far along the last colour starts)
  S.tongue = (pts, R, mats, o = {}) => {
    const sub = o.sub ?? 3, n = o.n || 7, [kx, ky] = o.flat || [1, 1], N = pts.length, g = (i) => i < 0 ? pts[0].map((v, c) => 2 * v - pts[1][c]) : i >= N ? pts[N - 1].map((v, c) => 2 * v - pts[N - 2][c]) : pts[i], path = [], ts = [];
    for (let k = 0; k < N - 1; k++) for (let q = 0; q < sub; q++) { path.push(V(...[0, 1, 2].map(c => cat(g(k - 1)[c], g(k)[c], g(k + 1)[c], g(k + 2)[c], q / sub)))); ts.push((k + q / sub) / (N - 1)); } path.push(V(...pts[N - 1])); ts.push(1);
    let up = V(...(o.up || [0, 0, 1])); const rows = [], L = path.length, rad = (t) => { const x = t * (R.length - 1), i = Math.min(R.length - 2, Math.floor(x)); return cat(R[Math.max(0, i - 1)], R[i], R[i + 1], R[Math.min(R.length - 1, i + 2)], x - i); };
    path.forEach((p, i) => { const d = V().subVectors(path[Math.min(L - 1, i + 1)], path[Math.max(0, i - 1)]).normalize(), x = V().crossVectors(up, d).normalize(), y = V().crossVectors(d, x).normalize(), r = i === L - 1 ? 0 : Math.max(0, rad(ts[i])); up = y.clone(); const row = []; for (let j = 0; j < n; j++) { const a = j / n * TAU, c = Math.cos(a) * r * kx, s = Math.sin(a) * r * ky; row.push([p.x + x.x * c + y.x * s, p.y + x.y * c + y.y * s, p.z + x.z * c + y.z * s]); } rows.push(row); });
    rows.unshift(rows[0].map(() => path[0].toArray())); if (!Array.isArray(mats[0])) mats = [mats]; const m = mats.length, shades = path.map((_, i) => { const x = clamp(i / (L - 1) / (o.end ?? 1), 0, 1) * (m - 1), k = Math.min(m - 2, Math.floor(x)); return m > 1 ? mix(mats[k], mats[k + 1], x - k) : mats[0]; }); B.mat(mats[0]);
    return B.surf(rows, { close: true, angle: 80, wear: o.wear ?? 0, col: m > 1 ? (i) => shades[Math.max(0, Math.floor(i / n) - 1)] : null });
  };
  // a fire standing at the current origin: h high, r wide, as n sculpted tongues once made it. Live flames now (TW.flame): one, or a few side by side in a wide bowl
  S.blaze = (h, r, n, mats = S.FIRE, o = {}) => { const rn = mulberry32(o.seed || 3), k = n > 5 ? 3 : 1; TW.flame(B, [0, -0.05 * h, 0], [0, 1, 0], h * 1.35, r * 1.25, mats, o); for (let i = 1; i < k; i++) { const a = i * 2.4 + rn() * 2; TW.flame(B, [Math.cos(a) * r * 0.5, -0.05 * h, Math.sin(a) * r * 0.5], [Math.cos(a) * 0.12, 1, Math.sin(a) * 0.12], h * (0.75 + rn() * 0.25), r * 0.8, mats, o); } return S; };
  // a tongue of fire from the first to the last of pts, thickest R: what S.tongue is to hair
  S.flame = (pts, R, mats = S.FIRE, o = {}) => { const a = pts[0], b = pts[pts.length - 1], d = b.map((v, i) => v - a[i]); TW.flame(B, a, d, Math.hypot(...d) * 1.25, Math.max(...R) * 1.9, mats, o); return S; };
  // a polished crystal along +Y from the origin: round-edged, a long point, a short foot; o.base, o.tip: its colour, and the one it turns to at the tip
  S.crystal = (r, h, o = {}) => { const f = o.foot ?? 0.12, P = f ? [[0, -f * h], [0.8 * r, 0]] : [[0.86 * r, 0]]; return TW.gem(B, [...P, [r, h * 0.3], [0.82 * r, h * 0.66], [0.38 * r, h * 0.92], [0, h]], { n: 12, sub: h < 0.5 ? 2 : 3, lobe: 0.07, mats: o.tip ? [TW.dim(o.base, 0.6), o.base, o.base, o.tip] : null }); };
  // a bolt of lightning through pts, thin and sharp-cornered
  S.bolt = (pts, w, m) => { if (m) B.mat(m); return B.sweep(pts, (t) => w * (1 - t * 0.85), { sub: 1, n: 4, wear: 0, angle: 20 }); };
  S.zigzag = (a, b, n, amp, w, m, seed = 1, fork = true) => { const rn = mulberry32(seed * 97), P = []; for (let i = 0; i <= n; i++) { const t = i / n, k = i && i < n ? amp : 0; P.push(a.map((v, c) => lerp(v, b[c], t) + (rn() - 0.5) * 2 * k)); } S.bolt(P, w, m); if (fork) { const p = P[Math.floor(n * 0.5)], q = P[Math.floor(n * 0.5) + 1], d = q.map((v, c) => v - p[c]); S.bolt([p, p.map((v, c) => v + d[c] * 0.6 + (rn() - 0.5) * amp * 2.4), p.map((v, c) => v + d[c] * 0.9 + (rn() - 0.5) * amp * 5)], w * 0.6); } return S; };
  // a ridged horn: from p along dir, curling toward `to`
  S.horn = (p, d, len, r, m, o = {}) => { const l = Math.hypot(...d), to = o.to || [0, 1, 0], c = o.curl ?? 0.45, q = (t) => [0, 1, 2].map(i => p[i] + d[i] / l * len * t * (1 - c * 0.35 * t) + to[i] * len * c * t * t), rg = o.ridges ?? 7; B.mat(m); B.sweep([q(-0.06), q(0.16), q(0.36), q(0.58), q(0.8), q(1)], (t) => r * Math.pow(1 - t, 0.72) * (1 + (t < 0.7 ? 0.09 * Math.sin(t * rg * TAU) : 0)) + 0.002, { sub: o.sub ?? 4, n: o.n || 9, wear: 0.5 }); if (o.band) { B.mat(o.band); const a = q(0.03), b = q(0.1); B.sweep([a, b], r * 1.18, { n: 10, sub: 1 }); } return S; };
  // a tooth: from p along d, curved toward `to`
  S.tooth = (p, d, len, r, to = [0, 0, 0.2]) => { const q = (t) => [0, 1, 2].map(i => p[i] + d[i] * len * t + to[i] * len * t * t); B.sweep([q(-0.1), q(0.45), q(1)], [r, r * 0.72, r * 0.05], { sub: 2, n: 6, wear: 0 }); return S; };
  // pointed lotus petals round a bowl. rad(y): its radius; from y0 to y1; o: a0, w (width of one, 1 = touching), out, flare (how far the tip leans out), m, rim
  S.lotus = (n, rad, y0, y1, o) => { const nu = 6, nv = 7; for (let i = 0; i < n; i++) { const a = (i + (o.a0 || 0)) / n * TAU, hw = Math.PI / n * (o.w ?? 1.12), at = (u, v) => { const s = u * 2 - 1, wv = Math.pow(1 - Math.pow(v, 2.6), 0.62) * (0.8 + 0.2 * Math.sin(v * 3)), y = lerp(y0, y1, v), r = rad(y) + (o.out ?? 0.03) * (1 - s * s * 0.7) + (o.flare ?? 0.08) * v * v * v, t = a + s * hw * wv; return [Math.sin(t) * r, y, Math.cos(t) * r]; };
      B.mat(o.m); B.sheet(nu, nv, at, { angle: 70, wear: 0.5 }); if (o.rim) { B.mat(o.rim); const P = []; for (let k = 0; k <= 7; k++) P.push(at(0, k / 7)); for (let k = 6; k >= 0; k--) P.push(at(1, k / 7)); B.sweep(P, o.rr || 0.016, { sub: 1, n: 5 }); } } return S; };

  // ================================================================================================ masks: carved wood, facing +z at c, s = their width
  // lay a line on the front of the shape just sculpted: S.onto(x, y, h) -> a point h in front of it
  let front = []; const watch = (f) => { const n0 = B.P.length; f(); const inv = B.m.clone().invert(), v = V(), nm = V(); front = []; for (let i = n0; i < B.P.length; i += 3) { nm.set(B.N[i], B.N[i + 1], B.N[i + 2]).transformDirection(inv); if (nm.z < 0.15) continue; v.set(B.P[i], B.P[i + 1], B.P[i + 2]).applyMatrix4(inv); front.push([v.x, v.y, v.z]); } };
  S.watch = watch; S.onto = (x, y, h = 0.01) => { let w = 0, z = 0; for (const p of front) { const d = (p[0] - x) ** 2 + (p[1] - y) ** 2; if (d > 0.006) continue; const k = 1 / (d * d + 1e-8); w += k; z += p[2] * k; } return [x, y, (w ? z / w : 0) + h]; };
  S.line = (P, r, m, o = {}) => { B.mat(m); return S.tongue(P.map(([x, y]) => S.onto(x, y, o.h ?? 0.004)), r, [m], { sub: 3, n: 6, flat: [1, 0.45], up: [0, 0, 1], wear: 0 }); };
  const dark = own('#140a08', 0.6, 0, 0, 'plain'), hair = own('#15110f', 0.55, 0, 0, 'plain'), gold = own('#a5742a', 0.3, 1, 0.03, 'metal'), bone = own('#a8966e', 0.42, 0, 0, 'plain'), red = own('#b3201a', 0.5, 0, 0.02, 'plain');
  S.C = { dark, hair, gold, bone, red };
  S.mask = (kind, c, s, o = {}) => {
    B.push().t(...c).s(s, s, s); if (kind === 'kitsune') { fox(o); B.pop(); return S; }
    const han = kind === 'hannya', face = o.face, lip = o.lip || TW.dim(face, 0.5), eye = o.eye, shade = o.shade || TW.dim(face, 0.72);
    B.mat(face); watch(() => B.sculpt([
      { b: [[0, 0.08, -0.03], [han ? 0.41 : 0.46, 0.5, 0.28]] }, { b: [[0, -0.3, 0.04], [han ? 0.27 : 0.33, 0.25, 0.21]], k: 0.12 },
      { b: [[0.17, 0.4, 0.12], [0.13, 0.11, 0.1]], mir: true, k: 0.1 },                                                                                  // forehead bosses under the horns
      { s: [[0.055, 0.15, 0.3], [0.36, 0.33, 0.14], 0.066, 0.045], mir: true, k: 0.035, m: shade }, { s: [[0.03, 0.26, 0.24], [0.2, 0.38, 0.19], 0.026, 0.02], mir: true, k: 0.05 },   // scowling brows, a furrow over them
      { s: [[0, 0.17, 0.25], [0, 0.05, 0.33], 0.05, 0.06], k: 0.04 }, { b: [[0, 0.0, 0.345], [0.075, 0.07, 0.075]], k: 0.045 }, { b: [[0.075, -0.01, 0.3], [0.055, 0.05, 0.065]], mir: true, k: 0.025 },   // nose
      { b: [[0.28, -0.03, 0.17], [0.12, 0.09, 0.1]], mir: true, k: 0.06 }, { s: [[0.1, -0.01, 0.28], [0.3, -0.2, 0.14], 0.03, 0.035], mir: true, k: 0.045 },     // cheekbones, folds
      { s: [[0, -0.13, 0.27], [0.24, han ? -0.14 : -0.2, 0.17], 0.045, 0.034], mir: true, k: 0.03, m: lip }, { s: [[0, -0.37, 0.22], [0.23, han ? -0.24 : -0.29, 0.15], 0.045, 0.034], mir: true, k: 0.03, m: lip },    // lips
      { b: [[0, -0.465, 0.15], [0.15, 0.085, 0.11]], k: 0.05 }, { b: [[0.13, -0.38, 0.12], [0.1, 0.08, 0.09]], mir: true, k: 0.05 }, { b: [[0.46, 0.02, -0.06], [0.045, 0.15, 0.08]], mir: true, k: 0.04 },
      { b: [[0.185, 0.115, 0.29], [0.115, 0.058, 0.12], [0, 0, 0.42]], mir: true, cut: true, k: 0.03, m: dark }, { b: [[0, -0.245, 0.3], [0.2, han ? 0.07 : 0.085, 0.24]], cut: true, k: 0.02, m: dark },
      { b: [[0, 0.0, -0.38], [0.4, 0.46, 0.3]], cut: true, k: 0.03, m: dark }], { cell: o.cell || 0.038, base: true, k: 0.06, wear: 0.8 })); 
    // eyes: a burning almond with a slit, set under the lid
    for (const x of [-1, 1]) { B.mat(eye); B.push().t(x * 0.185, 0.108, 0.2).rz(x * 0.42).s(1.75, 0.86, 0.8).sphere(0.05).pop(); B.mat(dark); B.push().t(x * 0.18, 0.106, 0.234).s(0.62, 1.4, 0.7).sphere(0.02).pop(); S.line([[x * 0.08, 0.07], [x * 0.17, 0.05], [x * 0.29, 0.12]], [0.012, 0.018, 0.004], shade, { h: 0.004 }); }
    // teeth: a row above and below, long fangs at the corners
    const tm = o.teeth || (han ? gold : bone), my = han ? 0.02 : 0; B.mat(tm);
    for (const x of [-0.13, -0.08, -0.028, 0.028, 0.08, 0.13]) { const z = 0.265 - x * x * 2.6; S.tooth([x, -0.165 + my, z], [0, -1, 0], 0.055, 0.024); S.tooth([x, -0.325 + my * 1.4, z - 0.02], [0, 1, 0], 0.045, 0.022); }
    for (const x of [-1, 1]) { S.tooth([x * 0.178, -0.165 + my, 0.225], [x * 0.12, -1, 0.1], 0.15, 0.032, [0, 0, 0.35]); if (!han) S.tooth([x * 0.165, -0.31, 0.2], [x * 0.25, 1, 0.25], 0.19, 0.036, [x * 0.1, 0.1, 0.1]); }
    if (o.tongue !== false && !han) { B.mat(red); B.sweep([[0, -0.29, 0.16], [0, -0.285, 0.26], [0, -0.32, 0.31]], [0.07, 0.066, 0.02], { sub: 3, n: 8, flat: [1, 0.35] }); }
    // horns, sweeping up and back with a gilt collar
    if (kind !== 'fujin') for (const x of [-1, 1]) S.horn([x * 0.2, 0.42, 0.1], [x * (han ? 0.85 : 0.62), 0.8, 0.05], han ? 0.66 : 0.66, han ? 0.06 : 0.078, o.horn || (han ? gold : bone), { to: han ? [x * -0.75, 0.35, -0.75] : [x * -0.25, 0.9, -0.35], curl: han ? 0.6 : 0.5, band: han ? null : gold, ridges: 8 });
    if (kind === 'hannya') { // parted black hair, loose strands down the cheeks, gilt eyelids, smudged brows high on the forehead
      for (const x of [-1, 1]) { for (let i = 0; i < 5; i++) { const t = i / 4; S.tongue([[x * 0.015, 0.56 - t * 0.03, 0.12 - t * 0.12], [x * (0.2 + t * 0.03), 0.56 - t * 0.05, 0.1 - t * 0.14], [x * (0.44 + t * 0.04), 0.28, 0.06 - t * 0.12], [x * (0.47 + t * 0.05), -0.12 - t * 0.1, 0.03 - t * 0.12], [x * (0.38 + t * 0.12), -0.5 - (i % 2) * 0.12, 0.06 - t * 0.1]], [0.03, 0.05, 0.052, 0.04, 0], hair, { n: 6, flat: [1, 0.7] }); } S.line([[x * 0.1, 0.32], [x * 0.17, 0.355], [x * 0.24, 0.35]], [0.012, 0.034, 0.008], dark, { h: 0.002 }); } }
    if (kind === 'oni') { // a mane of curling hair and beard
      for (const x of [-1, 1]) { for (let i = 0; i < 6; i++) { const t = i / 5, a = 0.5 + t * 2.1, X = Math.sin(a) * 0.44 * x, Y = Math.cos(a) * 0.5 + 0.04; S.tongue([[X * 0.86, Y * 0.88, -0.02], [X * 1.14, Y * 1.06, -0.04], [X * 1.36, Y * 1.1 + 0.06, -0.1], [X * 1.42, Y * 1.1 + 0.24, -0.16]], [0.07, 0.085, 0.05, 0], o.mane || hair, { n: 6, flat: [1, 0.6] }); } for (let i = 0; i < 3; i++) S.tongue([[x * (0.05 + i * 0.08), -0.47 + i * 0.03, 0.14 - i * 0.03], [x * (0.07 + i * 0.1), -0.6 + i * 0.04, 0.16 - i * 0.03], [x * (0.04 + i * 0.12), -0.76 + i * 0.09, 0.2 - i * 0.04]], [0.05, 0.05, 0], o.mane || hair, { n: 6 }); S.tongue([[x * 0.03, -0.1, 0.33], [x * 0.16, -0.12, 0.31], [x * 0.3, -0.14, 0.24], [x * 0.42, -0.06, 0.2]], [0.02, 0.032, 0.022, 0], o.mane || hair, { n: 6 }); } }
    if (kind === 'raijin') { // hair standing up as jagged bolts, a gilt brow band
      for (let i = 0; i < 9; i++) { const a = -1.5 + i * 3.0 / 8, l = 0.3 + (i % 2 ? 0 : 0.16), q = (r, w) => [Math.sin(a) * r + Math.cos(a) * w, Math.cos(a) * r * 1.06 + 0.05 - Math.sin(a) * w, -0.1 - (r - 0.4) * 0.2]; B.mat(i % 2 ? gold : (o.mane || hair)); S.bolt([q(0.38, 0), q(0.44 + l * 0.3, 0.05), q(0.44 + l * 0.42, -0.045), q(0.44 + l, 0.02)], 0.07); }
      for (const x of [-1, 1]) for (let i = 0; i < 3; i++) S.tongue([[x * (0.06 + i * 0.09), -0.46 + i * 0.05, 0.14 - i * 0.03], [x * (0.1 + i * 0.12), -0.6 + i * 0.07, 0.15 - i * 0.03], [x * (0.05 + i * 0.15), -0.72 + i * 0.11, 0.2 - i * 0.03]], [0.045, 0.045, 0], hair, { n: 6 }); }
    if (kind === 'fujin') { // hair and beard blown sideways in long curling locks, two small horns
      for (const x of [-1, 1]) S.horn([x * 0.19, 0.44, 0.12], [x * 0.4, 0.9, 0.25], 0.26, 0.06, bone, { curl: 0.3, band: gold, ridges: 5 });
      const m = o.mane; for (let i = 0; i < 13; i++) { const a = -1.75 + i * 3.5 / 12, X = Math.sin(a) * 0.45, Y = Math.cos(a) * 0.5 + 0.05, l = 0.42 + ((i * 5) % 4) * 0.07, w = Math.sin(i * 2.4) * 0.08; S.tongue([[X * 0.82, Y * 0.86, 0], [X * 1.2, Y * 1.14, -0.05], [X * 1.35 + l * 0.35, Y * 1.26 + w, -0.12], [X * 1.4 + l * 0.8, Y * 1.3 + 0.1 - w, -0.16], [X * 1.4 + l * 1.05, Y * 1.3 + 0.26, -0.12]], [0.06, 0.08, 0.062, 0.036, 0], m, { n: 6, flat: [1, 0.65] }); }
      for (let i = -2; i <= 2; i++) S.tongue([[i * 0.07, -0.47, 0.13], [i * 0.09 + 0.03, -0.62, 0.15], [i * 0.09 + 0.14, -0.74, 0.12], [i * 0.09 + 0.28, -0.76, 0.1]], [0.045, 0.05, 0.03, 0], m, { n: 6 }); }
    for (const x of [-1, 1]) { B.mat(gold); B.push().t(x * 0.47, -0.17, -0.02).torus(0.035, 0.012).pop(); S.C && B.push().t(x * 0.47, -0.17, -0.02).rx(H2).torus(0.045, 0.013).pop(); }
    B.pop(); return S; };
  // the fox: a long smooth muzzle, tall ears, narrow burning eyes, red flame-marks painted on
  const fox = (o) => { const face = o.face, eye = o.eye; B.mat(face); watch(() => B.sculpt([
      { b: [[0, 0.06, -0.04], [0.42, 0.4, 0.26]] }, { b: [[0, -0.2, 0.06], [0.24, 0.22, 0.2]], k: 0.12 }, { s: [[0, 0.02, 0.16], [0, -0.15, 0.5], 0.15, 0.062], k: 0.1 }, { s: [[0, -0.19, 0.18], [0, -0.215, 0.44], 0.1, 0.045], k: 0.03 },
      { b: [[0.27, -0.08, 0.06], [0.14, 0.12, 0.13]], mir: true, k: 0.08 }, { s: [[0.36, -0.1, 0.0], [0.52, -0.2, -0.08], 0.07, 0.008], mir: true, k: 0.05 }, { s: [[0.34, 0.0, 0.0], [0.53, -0.04, -0.1], 0.06, 0.008], mir: true, k: 0.05 },   // cheek ruffs
      { s: [[0.05, 0.16, 0.22], [0.27, 0.26, 0.1], 0.04, 0.03], mir: true, k: 0.05 },
      { b: [[0.27, 0.5, -0.05], [0.13, 0.3, 0.075], [0, 0, -0.22]], mir: true, k: 0.05 }, { b: [[0.275, 0.52, 0.02], [0.075, 0.2, 0.05], [0, 0, -0.22]], mir: true, cut: true, k: 0.02, m: red },
      { b: [[0.165, 0.095, 0.26], [0.11, 0.032, 0.12], [0, 0, 0.42]], mir: true, cut: true, k: 0.03, m: dark }, { b: [[0, 0, -0.36], [0.36, 0.38, 0.26]], cut: true, k: 0.03, m: dark }], { cell: o.cell || 0.031, base: true, k: 0.06, wear: 0.5 }));
    B.mat(dark); B.push().t(0, -0.135, 0.565).s(1.25, 0.85, 0.8).sphere(0.042).pop(); S.line([[0, -0.17], [0.001, -0.2]], [0.01, 0.008], dark);
    for (const x of [-1, 1]) { B.mat(eye); B.push().t(x * 0.175, 0.095, 0.178).rz(x * 0.42).s(2.0, 0.62, 0.8).sphere(0.043).pop(); B.mat(dark); B.push().t(x * 0.165, 0.09, 0.205).s(0.6, 1.2, 0.7).sphere(0.016).pop();
      S.line([[x * 0.06, 0.05], [x * 0.17, 0.045], [x * 0.3, 0.13], [x * 0.35, 0.2]], [0.01, 0.017, 0.013, 0], red); S.line([[x * 0.07, 0.19], [x * 0.17, 0.225], [x * 0.27, 0.32], [x * 0.25, 0.38]], [0.012, 0.036, 0.024, 0], red); for (let i = 0; i < 3; i++) S.line([[x * (0.17 + i * 0.02), -0.05 - i * 0.055], [x * (0.27 + i * 0.01), -0.04 - i * 0.06], [x * 0.35, 0.0 - i * 0.065]], [0.006, 0.015, 0], red);
      B.mat(dark); B.sweep([[x * 0.02, -0.185, 0.5], [x * 0.07, -0.19, 0.4], [x * 0.13, -0.17, 0.27], [x * 0.19, -0.13, 0.2]], [0.006, 0.01, 0.01, 0.003], { sub: 3, n: 5, wear: 0 });
      B.mat(o.cord || red); B.sweep([[x * 0.4, 0.0, -0.05], [x * 0.5, -0.2, -0.06], [x * 0.47, -0.42, -0.02]], 0.014, { sub: 3, n: 6 }); B.mat(gold); B.push().t(x * 0.47, -0.45, -0.02).sphere(0.045).pop(); B.mat(red); B.push().t(x * 0.47, -0.58, -0.02); B.revolve([[0.018, 0.1], [0.03, 0.07], [0.05, -0.09], [0, -0.09]].reverse(), 8, { angle: 50 }); B.pop(); }
    S.line([[0, 0.43], [0.001, 0.33], [0, 0.2]], [0, 0.034, 0], red); B.mat(gold); B.push().t(...S.onto(0, 0.3, 0.012)).sphere(0.026).pop(); };
  return S;
}
