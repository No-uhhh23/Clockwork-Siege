// Long Gun: a long eight-sided matchlock in a sniper's cradle: a black breech with a raven's fan of steel blades swept back on either side, recoil
// springs, a slotted muzzle brake, a great spyglass; it stands on three curved legs with a counterweight swinging on a chain.
(c, TW) => {
  const { M, head: B, gun: G, out } = c, X = window.__ks.B16, U = TW.files._guns(TW), K = X.towerKit(B, M), L = X.towerKit(G, M), W = TW.files._war(TW, B, K), Z = TW.files._war(TW, G, L), Q = TW.shapes(G), H = TW.H, H2 = Math.PI / 2, TAU = Math.PI * 2; void [Q, H, H2, TAU, Z, W]; HD.tol *= 1.25;
  const y = U.deck(B, K, 0.86, 0.24, { ks: 0.4 }), top = 1.42;
  // ---- the stand: three iron legs bowed like scythes, a turned column, the counterweight
  B.mat(K.dark); B.revolve(HD.fillet([[0, y], [0.3, y], [0.24, y + 0.12], [0.13, y + 0.3], [0.11, top - 0.2], [0.24, top - 0.08], [0.24, top], [0, top]], 0.02), 20, { angle: 42 }); B.mat(K.brass); for (const h of [y + 0.34, y + 0.62, top - 0.04]) B.push().t(0, h, 0).torus(h > 1.3 ? 0.25 : 0.135, 0.026).pop();
  for (let i = 0; i < 3; i++) { const a = i / 3 * TAU + Math.PI / 3, q = (r, h) => [Math.sin(a) * r, h, Math.cos(a) * r]; W.blade([q(0.14, top - 0.14), q(0.62, top - 0.12), q(0.84, y + 0.45), q(0.74, y - 0.02)], 0.2, [Math.cos(a), 0, -Math.sin(a)], { base: 0.8, th: 0.07 }); B.mat(K.brass); B.push().t(...q(0.17, top - 0.13)).sphere(0.07).pop(); W.piston(q(0.55, y), q(0.16, y + 0.5), 0.045); }
  W.chain([0, top - 0.1, -0.24], [0, y + 0.42, -0.4], 0.04); B.mat(K.iron); B.push().t(0, y + 0.24, -0.42); B.revolve(HD.fillet([[0, -0.18], [0.1, -0.15], [0.17, 0], [0.13, 0.14], [0.04, 0.19], [0, 0.19]], 0.01), 14, { angle: 40 }); B.mat(K.brass); B.push().torus(0.17, 0.02).pop(); B.pop();
  // ---- the gun: an eight-sided matchlock barrel bound to a dark stock
  Q.barrel(0.082, -0.3, 3.55, { mat: L.dark, band: L.brass, oct: true, flare: 1.4, bore: 0.55, bands: [0.38, 0.55, 0.72, 0.88], bw: 0.05, knob: false, inlay: L.brass });
  G.mat(L.wood); { const S = [[0.45, 0.07, -0.13, -0.03], [1.0, 0.078, -0.15, -0.02], [2.2, 0.07, -0.12, -0.02], [2.75, 0.045, -0.085, -0.03]], ring = ([z, w, a, b]) => [[w * 0.6, a], [w, a + 0.035], [w, b], [-w, b], [-w, a + 0.035], [-w * 0.6, a]].map(([x, q]) => [x, q, z]), cp = (s) => ring(s).map(() => [0, (s[2] + s[3]) / 2, s[0]]); G.surf([cp(S[0]), ...S.map(ring), cp(S[3])], { close: true, angle: 36 }); }
  G.mat(L.steel); Q.box(0, 0.12, 3.42, 0.014, 0.07, 0.06, 0.004); G.mat(L.steel); L.seg([0, -0.14, 0.8], [0, -0.15, 2.9], 0.016);
  // the bipod, hanging folded
  for (const s of [-1, 1]) { G.mat(L.iron); G.sweep([[s * 0.05, -0.1, 2.35], [s * 0.16, -0.32, 2.42], [s * 0.27, -0.6, 2.52]], [0.034, 0.026, 0.022], { sub: 2, n: 7 }); G.mat(L.brass); G.push().t(s * 0.16, -0.32, 2.42).sphere(0.036).pop(); G.mat(L.spike); L.horn([s * 0.27, -0.59, 2.52], [s * 0.4, -1, 0.35], 0.14, 0.024, 0.2, [0, 0, 1]); } G.mat(L.brass); G.push().t(0, -0.06, 2.35).rx(H2).cyl(0.12, 0.12, 0.09, 12).pop();
  // ---- the breech: lapped plates over a glowing chamber, a bolt with its handle
  Z.lames(5, -0.52, 0.5, 0.2, 0.15); U.tube(G, L.dark, 0, 0, [[0, -0.74], [0.1, -0.73], [0.17, -0.64], [0.19, -0.5], [0, -0.5]], 18); G.mat(L.steel); G.sweep([[0.14, 0.05, -0.3], [0.32, 0.1, -0.32], [0.38, 0.02, -0.38]], 0.024, { sub: 2, n: 7 }); L.ball(0.39, -0.01, -0.39, 0.05);
  // the raven's fan: two ranks of long blades swept back from the breech, black, their edges ground
  for (const s of [-1, 1]) { for (const [n, z, len, w, m, r] of [[5, -0.12, 1.0, 0.17, Z.black, 0.15], [4, 0.12, 0.62, 0.14, L.iron, 0.17]]) for (let i = 0; i < n; i++) { const e = 0.95 - i * (n > 4 ? 0.36 : 0.42), x = Math.cos(e) * s, q = Math.sin(e), l = len * (1 - 0.1 * i); Z.blade([[x * r, q * r, z], [x * (r + l * 0.3), q * (r + l * 0.3), z - l * 0.16], [x * (r + l * 0.52), q * (r + l * 0.52) + 0.03, z - l * 0.62], [x * (r + l * 0.56), q * (r + l * 0.56) + 0.08, z - l * 1.1]], w, [-q, x, 0.35 * s], { m, th: 0.03, base: 0.55 }); }
    // recoil springs beside the barrel
    U.tube(G, L.steel, s * 0.15, -0.03, [[0.022, 0.4], [0.022, 1.35]], 8); { const P = []; for (let i = 0; i <= 54; i++) { const t = i / 54, a = t * TAU * 9; P.push([s * 0.15 + Math.cos(a) * 0.045, -0.03 + Math.sin(a) * 0.045, 0.46 + t * 0.8]); } G.mat(L.brass); G.sweep(P, 0.013, { sub: 1, n: 4 }); } }
  // the muzzle brake: three slotted rings
  for (const z of [3.2, 3.31, 3.42]) U.hoop(G, L.dark, 0, 0, z, 0.1, 0.05, 0.05, 16);
  // the spyglass on its brackets
  G.push().t(0, 0.6, 0.02).rx(H2); G.mat(L.brass); G.revolve(HD.fillet([[0, -0.18], [0.045, -0.18], [0.055, -0.1], [0.05, -0.08], [0.052, 0.3], [0.066, 0.31], [0.066, 0.62], [0.088, 0.68], [0.09, 0.8], [0.07, 0.8], [0.068, 0.74]], 0.008), 16, { open: true, angle: 42 }); G.mat(L.dark); for (const q of [-0.1, 0.31, 0.55]) G.push().t(0, q, 0).torus(q > 0.3 ? 0.068 : 0.056, 0.014).pop(); G.mat(L.eye); G.push().t(0, 0.75, 0); G.revolve([[0.07, 0], [0.04, 0.02], [0, 0.026]], 14, { open: true, wear: 0 }); G.pop(); G.pop(); G.mat(L.dark); for (const z of [0.05, 0.42]) G.sweep([[0, 0.55, z], [0, 0.42, z + 0.01], [0, 0.28, z]], 0.026, { sub: 2, n: 6 });
  out.gunY = 0.85; out.muzzles = [[0, 0, 3.55]]; out.eye = [0, 1.15, -1.3]; out.scope = true;
}
