// Phoenix Ray: a lance that burns like the sun: a gilt barrel of stacked lenses with four hooked prongs round its burning mouth, a white-hot furnace behind
// it, two great wings of blades thrown up on either side and a train of fire.
(c, TW) => {
  const { M, gun: G, out } = c, X = window.__ks.B16, L = X.towerKit(G, M, c.tier >= 4), F = TW.files.spirit(TW, G, L), own = TW.own, U = TW.files._guns(TW), Z = TW.files._war(TW, G, L), H2 = Math.PI / 2;
  const go = own('#a8742a', 0.28, 1, 0.02, 'metal'), goD = own('#6e4418', 0.36, 0.95, 0, 'metal'), rd = own('#a3241a', 0.38, 0.35, 0, 'plain'), rdD = own('#5e1210', 0.42, 0.3, 0, 'plain'), fi = F.FIRE;
  // the barrel: ribs and glowing gaps, narrowing to the mouth
  U.tube(G, goD, 0, 0, [[0, -0.86], [0.13, -0.84], [0.26, -0.7], [0.3, -0.5], [0.28, -0.28], [0.2, -0.12], [0.17, 0.3], [0.15, 0.78], [0, 0.78]], 26); for (let i = 0; i < 6; i++) { const z = -0.06 + i * 0.14; U.hoop(G, i % 2 ? L.brass : go, 0, 0, z, 0.15, 0.085 - i * 0.004, 0.05, 24); G.mat(fi[2]); G.push().t(0, 0, z + 0.07).rx(H2).torus(0.17, 0.026).pop(); }
  for (const z of [-0.62, -0.4]) U.hoop(G, L.dark, 0, 0, z, 0.26, 0.07, 0.07, 28); G.mat(fi[1]); G.push().t(0, 0, -0.51).rx(H2).torus(0.297, 0.035).pop();
  U.hoop(G, L.brass, 0, 0, 0.8, 0.12, 0.08, 0.1, 24); G.mat(fi[0]); G.push().t(0, 0, 0.8).s(1, 1, 0.5).sphere(0.13).pop(); Z.talons(4, 0.7, 0.2, 1.28, 0.14, 0.36, 0.17, { a0: 0.5, m: rdD, th: 0.05, pow: 0.6 });
  for (const x of [-1, 1]) Z.crest(3, [x * 0.12, 0.2, 0.45], [x * 0.2, 0.24, -0.35], 0.34, 0.15, { m: rdD, up: [1, -x * 0.5, 0], back: [x * 0.4, 0.3, -1], th: 0.04 });
  TW.flame(G, [0, 0.22, -0.5], [0, 1, -0.5], 1.15, 0.32, fi);
  // the wings: a gilt arm ranked with three rows of blades
  for (const x of [-1, 1]) { const arm = (u) => [x * (0.17 + u * 1.12), 0.12 + Math.sin(u * 2.3) * 0.52, -0.22 - u * 0.24]; window.__ksx.swingT(G, x * 0.17, 0.12, -0.22, 0, 0, 1, 0.09, 1.7, x > 0); G.mat(go); G.sweep([0, 0.25, 0.5, 0.75, 1].map(arm), [0.085, 0.075, 0.06, 0.045, 0.02], { sub: 3, n: 8 });
    for (const [n, len, w, dz, ms] of [[9, 1.0, 0.085, -0.03, [rdD, null]], [7, 0.55, 0.08, 0.03, [go, null]]]) for (let k = 0; k < n; k++) { const u = (k + 0.6) / n, p = arm(u); p[2] += dz; const a = 2.75 - u * 2.35, d = [x * Math.sin(a), Math.cos(a), -0.32]; const l = len * (0.72 + 0.5 * u), e = (k, z) => p.map((v, i) => v + d[i] * l * k + (i === 2 ? z : 0)); Z.blade([e(0, 0), e(0.4, 0.04), e(0.75, 0), e(1, -0.12)], w * 1.7, [0, 0.25, 1], { m: ms[0], edge: ms[1] || Z.edge, th: 0.03, st: 6, base: 0.7 }); } } G.nospin();
  // the train: five long quills of steel, fire streaming off between them
  for (let k = 0; k < 5; k++) { const s = (k - 2) * 0.2, q = (t, y) => [s * t * 1.25, y, -0.65 - t * 1.0]; Z.blade([q(0, -0.03), q(0.4, 0.08), q(0.8, 0.0), q(1.3 + (k % 2) * 0.15, -0.14)], 0.13, [0, 1, 0], { m: k % 2 ? rdD : go, th: 0.04, base: 0.5 }); if (k < 4) TW.flame(G, [s + 0.1, 0.02, -0.72], [s * 0.8 + 0.08, 0.1, -1], 1.35, 0.22, fi, { lift: 0.35 }); }
  for (const x of [-1, 1]) for (const u of [0.45, 0.8]) TW.flame(G, [x * (0.17 + u * 1.12), 0.16 + Math.sin(u * 2.3) * 0.52, -0.26 - u * 0.24], [x * 0.5, 1, -0.4], 0.95, 0.24, fi);
  // clasped round it: a gilt collar where the axle runs
  G.mat(L.brass); G.push().t(0, 0.0, 0.06).rx(H2 - 0.12).torus(0.215, 0.028).pop();
  out.gunY = 1.2; out.muzzles = [[0, 0.0, 1.15]]; out.eye = [0, 0.75, -1.7];
}
