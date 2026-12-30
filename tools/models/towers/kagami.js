// Abyssal Eye: no eye at all but what takes its place: a drill of five twisted black blades thrust out through an iris of nine shutter blades, violet fire pouring round their edges, held in
// a heavy ring with hooks standing off it; iron ribs clasp it from behind and trail their roots.
(c, TW) => {
  const { M, head: B, gun: G, out } = c, X = window.__ks.B16, K = X.towerKit(B, M, c.tier >= 4), L = X.towerKit(G, M, c.tier >= 4), S = TW.files.spirit(TW, B, K), F = TW.files.spirit(TW, G, L), Z = TW.files._war(TW, G, L), H2 = Math.PI / 2, TAU = Math.PI * 2, own = TW.own, glow = (k, d = 1) => TW.like(M.glow, { e: M.glow[3] * k, k: d });
  Z.iris(0.84, 9, glow(0.55), { hole: 0.3, w: 0.42 }); for (let i = 0; i < 5; i++) { const a = i / 5 * TAU, q = (r, d, z) => [Math.cos(a + d) * r, Math.sin(a + d) * r, z]; Z.blade([q(0.3, 0, -0.02), q(0.26, 0.5, 0.2), q(0.13, 1.1, 0.42), q(0.01, 1.7, 0.72)], 0.2, [0, 0, 1], { m: L.dark, th: 0.07, base: 1 }); }
  // a second, turning ring of teeth, and long hooks off the rim, longest at the top
  G.spin(0, 0, 0, 0, 0, 1, 0, 0.7); G.mat(L.dark); G.push().t(0, 0, -0.16).rx(H2).gearRing(1.08, 0.9, 24, 0.08, 0.1).pop(); G.nospin();
  for (let i = 0; i < 12; i++) { const a = i / 12 * TAU, up = 0.5 + 0.5 * Math.sin(a), l = 0.3 + 0.42 * up, q = (r, d, z) => [Math.cos(a + d) * r, Math.sin(a + d) * r, z]; Z.blade([q(0.94, 0, -0.02), q(0.94 + l * 0.45, 0.05, 0.02), q(0.94 + l * 0.85, 0.17, 0.12), q(0.94 + l, 0.32, 0.3)], 0.2, [0, 0, 1], { th: 0.06 }); }
  for (let i = 0; i < 5; i++) { const a = Math.PI * (0.18 + 0.64 * i / 4); TW.flame(G, [Math.cos(a) * 0.96, Math.sin(a) * 0.96, -0.12], [Math.cos(a) * 0.4, 1, -0.2], 0.85, 0.2, M.glow); }
  // the back: ribs over a dark shell, roots trailing with a little light in them
  G.mat(L.iron); G.push().t(0, 0, -0.1).s(1, 1, 0.62).rx(-H2); G.revolve([[0.86, 0], [0.8, 0.3], [0.58, 0.6], [0.3, 0.76], [0, 0.8]], 28, { open: true, angle: 50 }); G.pop(); for (let i = 0; i < 8; i++) { const a = i / 8 * TAU, q = (r, z) => [Math.cos(a) * r, Math.sin(a) * r, z]; G.mat(i % 2 ? L.rust : L.dark); G.sweep([q(0.92, -0.08), q(0.8, -0.34), q(0.5, -0.54), q(0.12, -0.63)], [0.06, 0.055, 0.05, 0.04], { sub: 3, n: 7 }); G.mat(L.brass); G.push().t(...q(0.72, -0.42)).sphere(0.05).pop(); }
  for (let i = 0; i < 6; i++) { const a = i / 6 * TAU + 0.3, x = Math.cos(a), y = Math.sin(a); window.__ksx.swingT(G, 0, 0, -0.5, y, -x, 0, 0.07, 1.2 + i * 0.09, i % 2 > 0); F.tongue([[x * 0.2, y * 0.15, -0.5], [x * 0.3, y * 0.24, -0.74], [x * 0.46, y * 0.3 - 0.05, -0.92], [x * 0.42, y * 0.32 - 0.12, -1.14], [x * 0.56, y * 0.4 - 0.12, -1.3]], [0.09, 0.075, 0.055, 0.035, 0], i % 2 ? L.dark : L.rust, { n: 7, wear: 0.4 }); } G.nospin();
  // the stem it stands on, forked round an axle
  B.mat(K.iron); B.revolve(HD.fillet([[0.32, 0.1], [0.22, 0.2], [0.13, 0.36], [0.11, 0.62], [0.16, 0.7], [0, 0.72]], 0.03), 18, { open: true, angle: 48 }); B.mat(K.brass); for (const y of [0.36, 0.62]) B.push().t(0, y, 0).torus(0.135, 0.022).pop(); void S;
  out.gunY = 1.5; out.muzzles = [[0, 0, 0.8]]; out.eye = [0, 1.0, -2.2];
}
