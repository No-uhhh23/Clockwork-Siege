// Storm Spire: a great coil of copper wound on an iron mast between glazed insulators, three horned struts with charged knobs, and over it a cluster of
// storm crystal in a gilt orbit, spitting lightning.
(c, TW) => {
  const { M, head: B, gun: G, out } = c, X = window.__ks.B16, K = X.towerKit(B, M), L = X.towerKit(G, M), T = TW.shapes(B), S = TW.files.spirit(TW, B, K), F = TW.files.spirit(TW, G, L), TAU = Math.PI * 2, own = TW.own, H2 = Math.PI / 2;
  const copper = own('#9a5230', 0.3, 1, 0, 'metal'), copperD = own('#6e3620', 0.4, 0.95, 0, 'metal'), glaze = own('#3a1c14', 0.16, 0.1, 0, 'plain');
  // a stepped foot with a gilt ring, then two glazed insulators like stacked saucers
  T.turntable(0.62, 0.2, K.dark, K.brass, { studs: 12, sr: 0.03 }); const sauc = (y, r) => { B.mat(glaze); B.push().t(0, y, 0); B.revolve(HD.fillet([[0.12, -0.05], [r * 0.7, -0.045], [r, -0.012], [r * 0.94, 0.012], [r * 0.55, 0.045], [0.12, 0.06]], 0.012), 26, { open: true, angle: 50 }); B.pop(); };
  sauc(0.26, 0.42); sauc(0.35, 0.36); B.mat(K.iron); B.revolve([[0.13, 0.2], [0.13, 1.5]], 14, { open: true });
  // the coil: one copper bar wound eleven times round, narrowing upward; a second thin winding between
  const coil = (y0, y1, r0, r1, n, w, m, ph) => { const P = [], k = n * 12; for (let i = 0; i <= k; i++) { const t = i / k, a = t * n * TAU + ph, r = r0 + (r1 - r0) * t; P.push([Math.cos(a) * r, y0 + (y1 - y0) * t, Math.sin(a) * r]); } B.mat(m); B.sweep(P, w, { sub: 1, n: 7, wear: 0.3 }); };
  coil(0.45, 1.27, 0.33, 0.2, 7, 0.046, copper, 0); coil(0.51, 1.21, 0.3, 0.2, 6, 0.017, copperD, 0.4); sauc(1.36, 0.27);
  // the corona ring on its four spokes
  B.mat(K.brass); B.push().t(0, 1.5, 0).torus(0.42, 0.066).pop(); for (let i = 0; i < 4; i++) { const a = i / 4 * TAU + 0.4; B.sweep([[Math.cos(a) * 0.1, 1.42, Math.sin(a) * 0.1], [Math.cos(a) * 0.26, 1.44, Math.sin(a) * 0.26], [Math.cos(a) * 0.4, 1.5, Math.sin(a) * 0.4]], 0.028, { sub: 3, n: 6 }); } B.push().t(0, 1.5, 0); B.revolve(HD.fillet([[0, -0.1], [0.13, -0.08], [0.13, 0.02], [0.05, 0.08], [0, 0.18]], 0.02), 14, { angle: 50 }); B.pop();
  // three struts, each ending in a charged knob in a brass cup, sparks jumping to the ring
  for (let i = 0; i < 3; i++) { const a = i / 3 * TAU + 0.9, s = Math.sin(a), q = Math.cos(a), at = (r, y) => [s * r, y, q * r]; B.mat(K.iron); B.sweep([at(0.5, 0.1), at(0.6, 0.5), at(0.52, 1.0), at(0.56, 1.36), at(0.68, 1.6)], [0.06, 0.05, 0.042, 0.036, 0.03], { sub: 4, n: 8, flat: [0.8, 1.2] }); B.mat(K.brass); for (const [r, y] of [[0.6, 0.5], [0.52, 1.0]]) B.push().t(...at(r, y)).sphere(0.062).pop(); B.push().t(...at(0.7, 1.63)).rz(-s * 0.5).rx(q * 0.5); B.revolve([[0.03, -0.06], [0.08, 0], [0.09, 0.05], [0.07, 0.04], [0, 0.0]], 12, { open: true, angle: 50 }); B.pop(); B.mat(TW.like(M.glow, { e: M.glow[3] * 0.55 })); B.push().t(...at(0.715, 1.69)).sphere(0.07).pop(); S.zigzag(at(0.68, 1.66), at(0.44, 1.52), 4, 0.035, 0.016, TW.like(M.glow, { e: M.glow[3] * 0.9 }), i + 1, false); }
  // the crystal cluster: one long double-pointed stone, five shorter ones grown out of its waist
  const cr = own('#3f8fd6', 0.12, 0.1, 0.16, 'plain'), hot = own('#a4dcff', 0.12, 0, 0.24, 'plain');
  G.mat(cr); F.crystal(0.17, 0.66, { base: cr, tip: hot, foot: 0 }); G.push().rx(Math.PI); F.crystal(0.17, 0.5, { base: cr, tip: hot, foot: 0 }); G.pop();
  for (let i = 0; i < 6; i++) { const a = i / 6 * TAU + 0.3; G.mat(cr); G.push().t(Math.cos(a) * 0.08, -0.02 + (i % 2) * 0.05, Math.sin(a) * 0.08).ry(-a).rz(-(0.75 + (i % 2) * 0.5)); F.crystal(0.075, 0.3 + (i % 3) * 0.05, { base: cr, tip: hot, n: 5 }); G.pop(); }
  // the orbit: a gilt ring with six charged beads in claws; an iron gimbal turning across it
  G.spin(0, 0, 0, 0, 1, 0, 0, 2.6); G.mat(L.brass); G.torus(0.58, 0.026); for (let i = 0; i < 6; i++) { G.push().ry(i / 6 * TAU).t(0.58, 0, 0); G.mat(L.brass); G.push().rz(H2).torus(0.052, 0.014).pop(); for (const y of [-1, 1]) G.sweep([[0.03, y * 0.03, 0], [0.09, y * 0.05, 0], [0.14, y * 0.012, 0]], [0.017, 0.013, 0.002], { sub: 2, n: 5 }); G.mat(TW.like(M.glow, { e: M.glow[3] * 0.6 })); G.push().t(0.05, 0, 0).sphere(0.045).pop(); G.pop(); }
  G.spin(0, 0, 0, 1, 0, 0.3, 0, -1.8); G.mat(L.iron); G.push().rx(H2).torus(0.44, 0.022).pop(); G.mat(L.brass); for (let i = 0; i < 4; i++) { const a = i / 4 * TAU; G.push().t(Math.cos(a) * 0.44, Math.sin(a) * 0.44, 0).sphere(0.036).pop(); }
  G.spin(0, 0, 0, 0, 1, 0, 0, 0.7); for (let i = 0; i < 5; i++) { const a = i / 5 * TAU, y = (i % 3 - 1) * 0.2; F.zigzag([Math.cos(a) * 0.15, y * 0.5, Math.sin(a) * 0.15], [Math.cos(a + 0.3) * 0.86, y + 0.12, Math.sin(a + 0.3) * 0.86], 6, 0.07, 0.022, TW.like(M.glow, { e: M.glow[3] * 0.95 }), i + 5); } G.nospin();
  out.gunY = 2.05; out.float = true; out.muzzles = [[0, 0, 0.4]]; out.eye = [0, 0.7, -1.7];
}
