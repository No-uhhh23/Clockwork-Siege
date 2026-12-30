// Great Cannon: a cast bronze gun. Eight hooked blades grip its muzzle, scales run back along the barrel, ringed and gilded, fire vents at its flanks; it rides a studded
// turntable with a powder chest and shot in the rack.
(c, TW) => {
  const { M, head: B, gun: G, out } = c, X = window.__ks.B16, K = X.towerKit(B, M), L = X.towerKit(G, M), T = TW.shapes(B), Q = TW.shapes(G), H2 = Math.PI / 2, TAU = Math.PI * 2, bronze = TW.own('#8a5a30', 0.38, 0.95, 0), bronzeD = TW.own('#5c3a20', 0.44, 0.9, 0);
  T.turntable(1.0, 0.24, K.dark, K.brass, { studs: 18, sr: 0.04 }); B.mat(K.iron); B.revolve(HD.fillet([[0, 0.2], [0.8, 0.2], [0.72, 0.36], [0.5, 0.42], [0, 0.42]], 0.04), 32, { angle: 44 });
  for (const s of [-1, 1]) { B.mat(K.plate); T.box(s * 0.34, 0.42, -0.1, 0.12, 0.12, 0.9, 0.03); }
  // round shot in a rack at the back, a ramrod across
  for (const [x, y] of [[-0.22, 0.32], [0, 0.32], [0.22, 0.32], [-0.11, 0.5], [0.11, 0.5]]) { B.mat(K.dark); B.push().t(x, y, -0.86).sphere(0.115, 1).pop(); } B.mat(K.wood); T.box(0, 0.22, -0.86, 0.74, 0.07, 0.3, 0.02); for (const s of [-1, 1]) T.box(s * 0.36, 0.3, -0.86, 0.05, 0.2, 0.3, 0.015);
  // the barrel
  const z0 = -0.92, z1 = 1.68; G.push().rx(H2); G.mat(bronze); G.revolve(HD.fillet([[0, z0], [0.26, z0 + 0.02], [0.36, z0 + 0.12], [0.37, z0 + 0.3], [0.33, z0 + 0.38], [0.31, 0.25], [0.27, 0.6], [0.235, 1.15], [0.27, 1.3], [0.33, 1.45], [0.35, z1 - 0.04], [0.3, z1], [0.2, z1], [0.185, z1 - 0.1], [0.175, 1.1]], 0.035, 2), 34, { open: true, angle: 44 }); G.mat(TW.own('#0c0806', 0.95, 0, 0)); G.push().t(0, 1.12, 0); G.revolve([[0.18, 0], [0, 0.0001]], 20, { open: true, wear: 0 }); G.pop(); G.mat(TW.like(L.fire, { e: L.fire[3] * 0.5 })); G.push().t(0, 1.15, 0).torus(0.15, 0.016).pop();
  G.mat(L.brass); for (const [y, r] of [[-0.42, 0.355], [0.02, 0.33], [0.58, 0.29], [1.17, 0.25]]) { G.push().t(0, y, 0); G.revolve([[r * 0.95, -0.05], [r + 0.02, -0.045], [r + 0.02, -0.018], [r + 0.042, 0], [r + 0.02, 0.018], [r + 0.02, 0.045], [r * 0.95, 0.05]], 30, { open: true, angle: 40 }); G.pop(); }
  G.revolve(HD.fillet([[0, z0 - 0.24], [0.07, z0 - 0.21], [0.095, z0 - 0.13], [0.06, z0 - 0.06], [0.14, z0 - 0.02], [0.14, z0 + 0.02], [0, z0 + 0.02]], 0.02), 18, { angle: 60 }); G.pop();
  // scales lapped along its back between the rings
  for (const [a, b, n] of [[0.08, 0.52, 3], [0.64, 1.1, 3]]) for (let j = 0; j < n; j++) { const z = b - (j + 0.5) / n * (b - a), r = z < 0.6 ? 0.315 - (z - 0.25) * 0.1 : 0.275 - (z - 0.6) * 0.06; for (let i = -2; i <= 2; i++) { const t = (i + (j % 2) * 0.5) * 0.42; if (Math.abs(t) > 1.0) continue; G.mat(j % 2 ? bronzeD : L.brass); G.push().rz(-t).t(0, r + 0.004, z).rx(0.12).s(0.085, 0.022, 0.11).sphere(1).pop(); } }
  // the muzzle: a riveted iron collar, eight hooked blades gripping it, a ridge of swept fins behind, two short burning vents
  { const Z = TW.files._war(TW, G, L); G.push().rx(H2); G.mat(L.dark); G.revolve(HD.fillet([[0.25, 1.12], [0.35, 1.14], [0.41, 1.3], [0.41, 1.46], [0.36, 1.52], [0.3, 1.5]], 0.02), 34, { open: true, angle: 42 }); G.pop(); G.mat(L.brass); for (let i = 0; i < 8; i++) { const a = i / 8 * TAU, x = Math.sin(a), y = Math.cos(a); G.rivet([x * 0.41, y * 0.41, 1.38], [x * 9, y * 9, 1.38], 0.04); }
    Z.talons(8, 1.26, 0.38, 2.12, 0.27, 0.54, 0.19, { m: bronzeD }); Z.crest(5, [0, 0.33, 1.2], [0, 0.36, 0.1], 0.42, 0.2, { m: bronzeD }); for (const s of [-1, 1]) Z.pipe([s * 0.36, 0.12, 0.72], [s * 0.7, 0.35, -0.7], 0.42, 0.075, 0.55); }
  // lifting loops, the touch-hole and its match
  G.mat(L.brass); for (const s of [-1, 1]) G.sweep([[s * 0.1, 0.3, 0.0], [s * 0.1, 0.42, -0.03], [s * 0.1, 0.42, -0.2], [s * 0.1, 0.33, -0.25]], 0.024, { sub: 4, n: 7 }); G.push().t(0, 0.365, -0.62).cyl(0.045, 0.05, 0.05, 12).pop(); G.mat(L.fire); G.push().t(0, 0.4, -0.62).sphere(0.03).pop();
  void Q; void TAU; out.gunY = 0.88; out.muzzles = [[0, 0, 1.75]]; out.eye = [0, 1.45, -1.9];
}
