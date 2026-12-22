// Matchlock Battery: three long eight-sided matchlock barrels strapped in brass on one stock, a powder drum with a crank, serpentine locks holding
// smouldering match; behind it an iron housing with its turning gear.
(c, TW) => {
  const { M, head: B, gun: G, out } = c, X = window.__ks.B16, K = X.towerKit(B, M), L = X.towerKit(G, M), T = TW.shapes(B), Q = TW.shapes(G), H2 = Math.PI / 2;
  T.turntable(0.92, 0.2, K.dark, K.brass);
  // the housing: a low armoured box with sloped shoulders, open at the front for the barrels
  B.mat(K.iron); { const W = (w, y, z0, z1) => [[w, y, z1], [w, y, z0], [-w, y, z0], [-w, y, z1]]; B.surf([W(0.62, 0.18, -0.56, 0.44), W(0.62, 0.34, -0.56, 0.44), W(0.5, 0.44, -0.5, 0.3), W(0, 0.44, -0.1, -0.1)].map(r => r.reverse()), { close: true, open: true, angle: 30 }); }
  for (const s of [-1, 1]) { B.mat(K.plate); B.push().t(s * 0.655, 0.27, -0.06).ry(H2); T.slab(0.8, 0.2, 0.05, 0.02); B.pop(); B.mat(K.brass); for (const z of [-0.4, -0.06, 0.28]) B.rivet([s * 0.68, 0.27, z], [s * 2, 0.27, z], 0.03); }
  B.mat(K.dark); T.box(0, 0.27, 0.46, 0.9, 0.17, 0.05, 0.02); B.mat(K.ember); for (let i = 0; i < 5; i++) T.box((i - 2) * 0.16, 0.27, 0.485, 0.06, 0.1, 0.012, 0.003);
  K.tgear(0.36, 0.32, -0.59, 0.19, 'z', 0.8, K.brass, 0.06); K.tgear(0.05, 0.34, -0.59, 0.12, 'z', -1.27, K.rust, 0.06);
  for (const s of [-1, 1]) { B.mat(K.dark); B.sweep([[s * 0.42, 0.2, 0.52], [s * 0.6, 0.24, 0.6], [s * 0.78, 0.2, 0.42]], 0.035, { sub: 3, n: 7 }); }
  // the stock: one plank of dark wood under all three, scooped at the fore
  G.mat(L.wood); { const S = [[-0.5, 0.36, -0.14, 0.02], [-0.42, 0.44, -0.17, 0.05], [0.3, 0.45, -0.13, 0.05], [0.75, 0.42, -0.07, 0.05], [0.82, 0.38, -0.02, 0.04]], ring = ([z, w, a, b]) => [[w * 0.9, a], [w, a + 0.04], [w, b - 0.02], [w * 0.96, b], [-w * 0.96, b], [-w, b - 0.02], [-w, a + 0.04], [-w * 0.9, a]].map(([x, y]) => [x, y, z]), cp = (s) => ring(s).map(() => [0, (s[2] + s[3]) / 2, s[0]]); G.surf([cp(S[0]), ...S.map(ring), cp(S[4])], { close: true, angle: 36 }); }
  for (const x of [-0.28, 0, 0.28]) { G.push().t(x, 0.1, 0); Q.barrel(0.066, -0.12, 2.0, { mat: L.dark, band: L.brass, oct: true, flare: 1.42, bore: 0.55, bands: [0.88], bw: 0.05, knob: false });
    // the lock: a brass plate, the serpentine arm with its glowing match, the pan
    G.mat(L.brass); Q.box(0.075, 0.02, 0.0, 0.022, 0.11, 0.34, 0.008); G.sweep([[0.095, 0.03, -0.1], [0.1, 0.13, -0.14], [0.1, 0.19, -0.06], [0.085, 0.16, 0.02]], [0.016, 0.015, 0.013, 0.01], { sub: 3, n: 6 }); G.mat(L.eye); G.push().t(0.083, 0.145, 0.03).sphere(0.019).pop(); G.mat(L.brass); G.push().t(0.075, 0.095, 0.06).s(1, 0.5, 1.3).sphere(0.03).pop();
    G.mat(L.steel); Q.box(0, 0.075, 1.86, 0.014, 0.045, 0.05, 0.004); G.pop(); }
  for (const z of [0.55, 1.2]) { G.mat(L.brass); Q.box(0, 0.1, z, 0.8, 0.035, 0.09, 0.01); for (const x of [-0.28, 0, 0.28]) { G.push().t(x, 0.1, z).rx(H2); G.revolve(HD.fillet([[0.07, -0.055], [0.098, -0.055], [0.098, 0.055], [0.07, 0.055]], 0.012, 2, true), 14, { open: true, angle: 40 }); G.pop(); } G.mat(L.dark); for (const x of [-0.14, 0.14]) G.rivet([x, 0.118, z], [x, 2, z], 0.022); }
  // the powder drum across the breech with its brass ends and little crank
  G.push().t(0, 0.27, -0.27).rz(H2); G.mat(L.iron); G.revolve(HD.fillet([[0, -0.32], [0.18, -0.32], [0.2, -0.2], [0.2, 0.2], [0.18, 0.32], [0, 0.32]], 0.03), 22, { angle: 40 }); G.mat(L.brass); for (const y of [-0.2, 0.2]) G.push().t(0, y, 0).torus(0.2, 0.02).pop(); for (const s of [-1, 1]) { G.push().t(0, s * 0.325, 0).cyl(0.11, 0.11, 0.03, 16).pop(); for (let i = 0; i < 6; i++) { const a = i / 6 * 6.283; G.rivet([Math.cos(a) * 0.145, s * 0.318, Math.sin(a) * 0.145], [Math.cos(a) * 0.145, s * 3, Math.sin(a) * 0.145], 0.018); } } G.pop();
  G.spin(0.36, 0.27, -0.27, 1, 0, 0, 0, 2.2); G.mat(L.steel); G.sweep([[0.33, 0.27, -0.27], [0.4, 0.27, -0.27], [0.4, 0.27, -0.27], [0.41, 0.41, -0.27]], 0.017, { sub: 1, n: 6 }); G.mat(L.wood); G.push().t(0.45, 0.41, -0.27).rz(H2).cyl(0.025, 0.028, 0.09, 10).pop(); G.nospin();
  // hoppers down to each pan, the slow match looped along the stock
  G.mat(L.rust); for (const x of [-0.2, 0, 0.2]) G.sweep([[x, 0.2, -0.13], [x * 1.25, 0.16, -0.06], [x * 1.4 + 0.02, 0.13, 0.03]], [0.034, 0.028, 0.02], { sub: 3, n: 7 });
  G.mat(TW.H.rope); G.sweep([[0.46, 0.0, -0.3], [0.5, -0.08, 0.0], [0.49, -0.02, 0.28], [0.46, 0.06, 0.45]], 0.016, { sub: 4, n: 6 }); G.mat(L.fire); G.push().t(0.455, 0.075, 0.47).sphere(0.028).pop();
  out.gunY = 0.84; out.muzzles = [[-0.28, 0.1, 2.0], [0, 0.1, 2.0], [0.28, 0.1, 2.0]]; out.eye = [0, 1.3, -1.6];
}
