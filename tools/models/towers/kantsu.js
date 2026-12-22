// The Through-Shot: rings of light hang along the line of fire, a lance blade under the muzzle.
(k, TW) => {
  const X = window.__ksx, VP = X.VP, { M, head: B } = k, Q = TW.files.barracks_kit(TW, B, M), { K, T, H } = Q, own = TW.own, TAU = Math.PI * 2, H2 = Math.PI / 2; HD.tol *= 1.4; void [VP, T, H, own, TAU, H2, K];
  B.push().t(0.2, 2.96, 0.12).rx(0.05).t(0, 0.045, 0); for (let i = 0; i < 4; i++) { const z = 1.86 + i * 0.27, r = 0.24 - i * 0.045; B.push().t(0, 0, z).rx(H2); B.mat(K.fire); B.push().torus(r, 0.016).pop(); B.mat(K.brass); B.push().torus(r + 0.035, 0.012).pop(); for (let j = 0; j < 3; j++) { const a = j / 3 * TAU + i * 0.5; B.push().t(Math.cos(a) * (r + 0.03), 0, Math.sin(a) * (r + 0.03)).s(0.7, 1.8, 0.7).sphere(0.03).pop(); } B.pop(); } B.mat(K.fire); B.sweep([[0, 0, 1.7], [0, 0, 2.2], [0, 0, 2.95]], [0.02, 0.022, 0.002], { sub: 1, n: 6, wear: 0 });
  B.mat(K.steel); B.surf([[[0.012, -0.08, 1.1], [0, -0.06, 1.1], [-0.012, -0.08, 1.1], [0, -0.14, 1.1]], [[0.016, -0.09, 1.5], [0, -0.06, 1.5], [-0.016, -0.09, 1.5], [0, -0.19, 1.5]], [[0, -0.08, 1.85], [0, -0.08, 1.85], [0, -0.08, 1.85], [0, -0.08, 1.85]]].reverse(), { close: true, angle: 15 }); B.pop();
}
