// Great Ballista: twin torsion drums of twisted rope in iron frames, laminated steel-tipped arms bent hard, geared winches, a finned iron bolt
// lying in a brass-lined groove.
(c, TW) => {
  const { M, head: B, gun: G, out } = c, X = window.__ks.B16, K = X.towerKit(B, M), L = X.towerKit(G, M), T = TW.shapes(B), Q = TW.shapes(G), H = TW.H, H2 = Math.PI / 2;
  T.turntable(0.92, 0.2, K.dark, K.brass);
  B.mat(K.iron); B.revolve(HD.fillet([[0, 0.18], [0.56, 0.18], [0.46, 0.32], [0.24, 0.4], [0, 0.4]], 0.04), 26, { angle: 44 }); K.rivets(0.24, 0.53, 10, 0.034); K.tgear(0.56, 0.36, -0.1, 0.24, 'x', 0.8, K.brass, 0.06);
  // spare bolts strapped on the deck
  for (const i of [0, 1, 2]) { const x = -0.6 - i * 0.09; B.mat(K.dark); T.log([x, 0.27, -0.6], [x, 0.27, 0.35], 0.03, 0.03, { n: 7, rough: 0 }); B.mat(K.steel); B.push().t(x, 0.27, 0.35).rx(H2); B.revolve([[0, 0], [0.055, 0.02], [0, 0.2]], 4, { angle: 20 }); B.pop(); } B.mat(K.brass); for (const z of [-0.35, 0.12]) T.box(-0.69, 0.29, z, 0.32, 0.07, 0.05, 0.014);
  // the stock
  G.mat(L.wood); { const S = [[-0.78, 0.1, -0.07, 0.06], [-0.72, 0.15, -0.12, 0.09], [0.2, 0.17, -0.14, 0.1], [1.0, 0.16, -0.13, 0.1], [1.3, 0.11, -0.07, 0.09], [1.36, 0.08, -0.03, 0.08]], ring = ([z, w, a, b]) => [[w * 0.7, a], [w, a + 0.05], [w, b - 0.02], [w * 0.9, b], [-w * 0.9, b], [-w, b - 0.02], [-w, a + 0.05], [-w * 0.7, a]].map(([x, y]) => [x, y, z]), cp = (s) => ring(s).map(() => [0, (s[2] + s[3]) / 2, s[0]]); G.surf([cp(S[0]), ...S.map(ring), cp(S[5])], { close: true, angle: 36 }); }
  G.mat(L.brass); for (const s of [-1, 1]) Q.box(s * 0.06, 0.115, 0.3, 0.03, 0.05, 2.0, 0.01); G.mat(L.iron); for (const z of [-0.45, 0.25, 0.7]) { Q.box(0, -0.03, z, 0.37, 0.25, 0.07, 0.02); G.mat(L.brass); for (const s of [-1, 1]) G.rivet([s * 0.186, 0, z], [s * 2, 0, z], 0.024); G.mat(L.iron); }
  // the torsion drums: skeins of rope between iron plates
  for (const s of [-1, 1]) { const x = s * 0.32, z = 1.02; G.mat(H.rope); for (let i = 0; i < 9; i++) { const a = i / 9 * 6.283; G.sweep([-0.17, -0.085, 0, 0.085, 0.17].map((y, j) => [x + Math.cos(a + j * 0.5) * 0.09, y + 0.02, z + Math.sin(a + j * 0.5) * 0.09]), 0.036, { sub: 1, n: 5 }); }
    for (const y of [-0.19, 0.23]) { G.mat(L.dark); Q.box(x, y, z, 0.34, 0.055, 0.36, 0.022); G.mat(L.brass); G.push().t(x, y + Math.sign(y) * 0.035, z).cyl(0.1, 0.11, 0.05, 16).pop(); G.push().t(x, y + Math.sign(y) * 0.065, z); Q.slab(0.17, 0.03, 0.04, 0.01); G.pop(); } G.mat(L.dark); for (const [dx, dz] of [[0.14, 0.15], [0.14, -0.15]]) G.push().t(x + s * dx, 0.02, z + dz).cyl(0.028, 0.028, 0.4, 10).pop();
    // the arm
    G.mat(L.wood); G.sweep([[s * 0.36, 0.03, 1.02], [s * 0.7, 0.03, 1.06], [s * 1.05, 0.04, 0.94], [s * 1.34, 0.05, 0.7]], [0.07, 0.068, 0.055, 0.04], { sub: 4, n: 8, flat: [0.8, 1.1] }); G.mat(L.steel); G.sweep([[s * 0.5, 0.03, 1.115], [s * 0.8, 0.034, 1.105], [s * 1.1, 0.042, 0.96], [s * 1.37, 0.052, 0.72]], [0.04, 0.038, 0.03, 0.02], { sub: 4, n: 6, flat: [0.5, 1.4] });
    G.mat(L.brass); for (const [px, pz, r] of [[0.72, 1.06, 0.075], [1.06, 0.935, 0.062]]) G.push().t(s * px, 0.036, pz).ry(s * (px > 1 ? 0.55 : 0.12)).rz(H2).cyl(r * 1.25, r * 1.25, 0.05, 14).pop(); G.mat(L.spike); G.sweep([[s * 1.3, 0.05, 0.74], [s * 1.45, 0.06, 0.58], [s * 1.55, 0.065, 0.62], [s * 1.62, 0.07, 0.74]], [0.045, 0.036, 0.024, 0.002], { sub: 4, n: 8 });
    // the winch and its gear
    G.mat(L.dark); G.push().t(s * 0.27, 0.03, -0.55).rz(H2); G.revolve(HD.fillet([[0, -0.1], [0.14, -0.1], [0.14, -0.07], [0.09, -0.05], [0.09, 0.05], [0.14, 0.07], [0.14, 0.1], [0, 0.1]], 0.012), 18, { angle: 40 }); G.pop(); G.mat(H.rope); for (const k of [-1, 0, 1]) G.push().t(s * 0.27 + k * 0.03, 0.03, -0.55).rz(H2).torus(0.095, 0.017).pop(); L.tgear(s * 0.42, 0.03, -0.55, 0.19, 'x', 0, L.brass, 0.05);
    G.mat(L.steel); G.sweep([[s * 0.46, 0.03, -0.55], [s * 0.52, 0.03, -0.55], [s * 0.53, 0.2, -0.5]], 0.02, { sub: 2, n: 6 }); G.mat(L.wood); G.push().t(s * 0.58, 0.2, -0.5).rz(H2).cyl(0.028, 0.032, 0.11, 10).pop();
    G.mat(H.skin); G.sweep([[s * 1.44, 0.06, 0.59], [s * 0.7, 0.12, 0.06], [0, 0.17, -0.43]], 0.015, { sub: 1, n: 5 }); }
  // the bolt
  G.mat(L.dark); Q.log([0, 0.18, -0.42], [0, 0.18, 1.32], 0.045, 0.045, { n: 12, rough: 0 }); G.mat(L.brass); for (const z of [0.1, 0.8]) G.push().t(0, 0.18, z).rx(H2).torus(0.048, 0.014).pop();
  G.mat(L.steel); G.push().t(0, 0.18, 1.28).rx(H2); G.revolve([[0, 0], [0.06, 0.005], [0.11, 0.07], [0.045, 0.2], [0, 0.32]], 4, { angle: 20 }); G.pop(); for (const s of [-1, 1]) G.sweep([[s * 0.05, 0.18, 1.42], [s * 0.13, 0.18, 1.3], [s * 0.17, 0.18, 1.16]], [0.02, 0.022, 0.002], { sub: 3, n: 6 });
  G.mat(L.cloth); for (let i = 0; i < 4; i++) { const a = i * H2 + 0.785, p = (r, z) => [Math.cos(a) * r, 0.18 + Math.sin(a) * r, z]; G.surf([[p(0.04, -0.42), p(0.04, -0.12)], [p(0.12, -0.46), p(0.1, -0.24)], [p(0.16, -0.5), p(0.15, -0.36)]], { two: true, wear: 0 }); }
  // a sight ring over the breech
  G.mat(L.brass); G.sweep([[0, 0.1, -0.7], [0, 0.3, -0.72]], 0.016, { n: 6 }); G.push().t(0, 0.36, -0.72).rx(H2).torus(0.06, 0.013).pop();
  out.gunY = 0.82; out.muzzles = [[0, 0.18, 1.55]]; out.eye = [0, 1.25, -1.7];
}
