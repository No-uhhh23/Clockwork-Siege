// Magi: six standing stones cut with burning runes round a floating star of spell-light caught in toothed brass rings; a circle of light in the
// floor, a sacred rope from stone to stone.
(c, TW) => {
  const { M, head: B, out } = c, X = window.__ksx, { TAU, mulberry32, lerp } = X, K = window.__ks.B16.towerKit(B, M), T = TW.shapes(B), A = TW.files.lib_arms(B, TW), rn = mulberry32(77), H = TW.H;
  const G = TW.own('#24b487', 0.4, 0, 1.4, 'plain'), G2 = TW.own('#1a8a6c', 0.45, 0, 0.8, 'plain'), core = TW.own('#6fe8c0', 0.4, 0, 1.7, 'plain'), st = [H.stoneD, TW.dim(H.stoneD, 0.8), TW.dim(H.stone, 0.75)];
  // the dais: a ring of fitted slabs round a dark mirror with the circle in it
  B.mat(TW.dim(H.stoneD, 0.45)); B.revolve(HD.fillet([[0, 0], [1.24, 0], [1.22, 0.14], [1.14, 0.2], [0, 0.2]], 0.03), 36, { angle: 44 });
  for (let i = 0; i < 12; i++) { const a0 = i / 12 * TAU + 0.02, a1 = (i + 1) / 12 * TAU - 0.02, P = (a, r) => [Math.sin(a) * r, 0.2, Math.cos(a) * r]; B.mat(TW.dim(st[i % 3], 0.95 + rn() * 0.25)); T.stone([P(a0, 0.8), P(a0, 1.2), P(a1, 1.2), P(a1, 0.8)], [0, 1, 0], 0.07, { gap: 0.008, round: 0.1 }); }
  B.mat(G2); for (const r of [0.72, 0.52]) B.push().t(0, 0.205, 0).torus(r, 0.016).pop(); for (const k of [0, 1]) { const P = Array.from({ length: 3 }, (_, i) => { const a = (i / 3 + k / 6) * TAU; return [Math.sin(a) * 0.7, 0.21, Math.cos(a) * 0.7]; }); for (let i = 0; i < 3; i++) B.sweep([P[i], P[(i + 1) % 3]], 0.013, { n: 5, wear: 0 }); }
  // the stones: leaning, weathered, each with its own rune
  const runes = [[[[-1, 1], [0, 0.4], [1, 1]], [[0, 1.2], [0, -1.2]], [[-0.8, -0.4], [0.8, -0.4]]], [[[-0.8, 1.1], [0.8, 0.5], [-0.8, -0.1], [0.8, -1.1]]], [[[0, 1.2], [0.9, 0], [0, -1.2], [-0.9, 0], [0, 1.2]], [[0, 0.4], [0, -0.4]]], [[[-0.9, 1], [0.9, 1]], [[0, 1], [0, -1.1]], [[-0.9, -0.2], [0, -1.1], [0.9, -0.2]]], [[[-0.7, 1.2], [-0.7, -1.1], [0.8, -0.3], [-0.7, 0.5]]], [[[0.8, 1.1], [-0.7, 0.3], [0.7, -0.3], [-0.8, -1.1]], [[-0.9, 0.9], [-0.3, 0.9]]]];
  const tops = []; for (let i = 0; i < 6; i++) { const a = (i + 0.5) / 6 * TAU, h = 1.28 + (i % 2) * 0.42 + rn() * 0.08, ln = 0.1 + rn() * 0.05, tw = rn() * 0.3 - 0.15; B.push().ry(a).t(0, 0.2, 1.0).rx(-ln * 0.6).ry(tw); B.mat(st[i % 3]);
    const n = 14, sq = (t, w, d, y, k) => { const c = Math.cos(t), s = Math.sin(t), e = 0.42; return [Math.sign(c) * Math.pow(Math.abs(c), e) * w, y, Math.sign(s) * Math.pow(Math.abs(s), e) * d + k]; }, jig = Array.from({ length: 40 }, () => rn() - 0.5), S = [[0, 0.98], [0.02, 1.05], [0.25, 1], [0.55, 0.94], [0.8, 0.86], [0.92, 0.74], [0.98, 0.5]];
    const rows = S.map(([v, w], j) => Array.from({ length: n }, (_, q) => { const p = sq(q / n * TAU, w * 0.2, w * 0.13, v * h, 0), b = 1 + jig[(q * 5 + j * 3) % 40] * 0.1; return [p[0] * b, p[1] + (v > 0.85 ? p[0] * 0.35 * (i % 2 ? 1 : -1) : 0), p[2] * b]; })); B.surf([rows[0].map(() => [0, 0, 0]), ...rows, rows[6].map(() => [0, h * 1.0, 0])], { close: true, angle: 42 });
    for (const z of [0.128, -0.128]) { B.mat(G); for (const ln2 of runes[i]) B.sweep(ln2.map(([x, y]) => [x * 0.085, h * 0.62 + y * 0.14, z * (1 - 0.03 * y)]), 0.0165, { sub: 1, n: 5, wear: 0 }); }
    B.mat(H.moss); for (let q = 0; q < 2; q++) B.push().t((rn() - 0.5) * 0.26, 0.04 + rn() * 0.05, 0.1).s(1, 0.5, 0.7).sphere(0.075).pop(); B.pop(); tops.push([Math.sin(a) * 1.0, 0.2 + h * 0.86, Math.cos(a) * 1.0]); }
  // the sacred rope hung from stone to stone (open at the front)
  for (let i = 0; i < 5; i++) { const p = tops[i], q = tops[i + 1], k = 1.12, f = (t, d) => { const v = [0, 1, 2].map(c => lerp(p[c], q[c], t)), l = Math.hypot(v[0], v[2]); return [v[0] / l * k * (t % 1 ? 1.05 : 1.0), v[1] - d, v[2] / l * k * (t % 1 ? 1.05 : 1.0)]; }; A.rope([f(0, 0.02), f(0.25, 0.17), f(0.5, 0.23), f(0.75, 0.17), f(1, 0.02)], 0.034, { n: 16, twist: 9, papers: [[0.3, 0.2], [0.7, 0.2]] }); }
  // the star and its rings
  const y = 2.05; B.mat(core); B.push().t(0, y, 0).sphere(0.17).pop(); B.spin(0, y, 0, 0, 1, 0, 0, 0.9); B.mat(G); for (let i = 0; i < 6; i++) { const a = i / 6 * TAU, e = (i % 2 ? 0.5 : -0.5), d = [Math.cos(a) * Math.cos(e), Math.sin(e), Math.sin(a) * Math.cos(e)]; B.sweep([[0, 0, 0], [0.5, 0.12, 0.12], [1, 0, 0]].map(([t, u, v]) => [d[0] * t * 0.34 - d[2] * u * 0.5, y + d[1] * t * 0.34 + v * 0.3, d[2] * t * 0.34 + d[0] * u * 0.5]), [0.1, 0.06, 0.003], { sub: 3, n: 7, wear: 0 }); } B.nospin();
  B.spin(0, y, 0, 0, 1, 0, 0, -0.5); B.mat(K.brass); B.push().t(0, y, 0).gearRing(0.52, 0.45, 26, 0.05, 0.035).pop(); B.mat(G); for (let i = 0; i < 6; i++) { const a = i / 6 * TAU; B.push().t(Math.cos(a) * 0.485, y + 0.026, Math.sin(a) * 0.485).s(1, 0.4, 1).sphere(0.024).pop(); } B.nospin();
  B.spin(0, y, 0, 0.35, 0, 0.94, 0, 0.7); B.mat(K.brass); B.push().t(0, y, 0).rx(1.3); B.revolve(HD.fillet([[0.38, -0.025], [0.42, -0.025], [0.42, 0.025], [0.38, 0.025]], 0.008, 1, true).concat([[0.38, -0.025]]), 32, { open: true, angle: 40 }); B.pop(); B.nospin();
  // shards of the same stone, drifting
  B.spin(0, y, 0, 0, 1, 0, 0, 0.3); for (let i = 0; i < 5; i++) { const a = i / 5 * TAU, r = 0.74; B.mat(st[i % 3]); B.push().t(Math.cos(a) * r, y - 0.12 + 0.2 * Math.sin(i * 2.4), Math.sin(a) * r).ry(-a).rz(0.3 * (i % 2 ? 1 : -1)); B.push().s(0.6, 1.5, 0.45).sphere(0.075).pop(); B.mat(G); B.push().t(0.031, 0, 0); T.slab(0.012, 0.1, 0.018, 0.003); B.pop(); B.pop(); } B.nospin();
  // a thread of light rising to it
  B.mat(G2); B.sweep([[0, 0.2, 0], [0.03, 0.9, 0.02], [0, y - 0.2, 0]], [0.05, 0.02, 0.012], { sub: 3, n: 6, wear: 0 });
  for (const s of [-1, 1]) K.banner(s * 1.22, 0, -0.78, 2.6, 0.55);
  out.static = true;
}
