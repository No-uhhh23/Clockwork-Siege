// Pyromancers: a circle of standing stones round a ball of living fire held in turning brass rings; two bronze braziers feed it.
(c, TW) => {
  HD.tol *= 1.3; const { M, head: B, out } = c, Q = TW.files.barracks_kit(TW, B, M), { K, T } = Q, own = TW.own, TAU = Math.PI * 2;
  const deep = own('#e8420c', 0.5, 0, 0.8, 'plain'), mid = own('#ff7a1a', 0.5, 0, 1.3, 'plain'), hot = own('#ffb040', 0.5, 0, 2.2, 'plain'), bronze = own('#6e4524', 0.4, 0.95, 0, 'metal');
  Q.ritual({ glow: mid, stone: own('#6c6a70', 0.92, 0, 0, 'stone'), cut: own('#57504e', 0.92, 0, 0, 'stone'), seed: 3 });
  // the fireball: a white-hot heart wrapped in tongues that lick upward and round
  const y = 1.9; B.spin(0, y, 0, 0, 1, 0, 0, 0.9); B.mat(hot); B.push().t(0, y, 0).sphere(0.2).pop();
  for (let r = 0; r < 3; r++) { const n = [6, 6, 5][r]; for (let i = 0; i < n; i++) { const a = (i + r * 0.5) / n * TAU, q = (b, rr, yy) => [Math.sin(a + b) * rr, y + yy, Math.cos(a + b) * rr], h = [0.52, 0.72, 0.95][r] * (0.88 + 0.12 * ((i * 3) % 4) / 3); B.mat([deep, mid, hot][r]); const R = [0.29, 0.22, 0.13][r];
    B.sweep([q(0, 0.05, -0.32 + r * 0.02), q(0.25, R, -0.18), q(0.6, R * 1.06, 0.08), q(1.0, R * 0.62, h * 0.5), q(1.5, R * 0.52, h * 0.8), q(1.7, R * 0.2, h)], [0.04, 0.125, 0.135, 0.085, 0.04, 0.004], { sub: 3, n: 7, wear: 0, flat: [1.15, 0.7] }); } }
  for (let i = 0; i < 7; i++) { const a = i * 2.4; B.mat(i % 2 ? mid : hot); B.push().t(Math.sin(a) * (0.36 + 0.02 * i), y + 0.15 + i * 0.12, Math.cos(a) * (0.36 + 0.02 * i)).s(0.7, 1.4, 0.7).sphere(0.03).pop(); } B.nospin();
  Q.gimbal(y, 0.52, { m2: bronze });
  // the braziers: footed bronze bowls with clawed legs, coals and fire
  for (const s of [-1, 1]) { B.push().t(s * 0.55, 0.27, 0.55); B.mat(bronze); B.revolve(HD.fillet([[0, 0.24], [0.07, 0.24], [0.17, 0.33], [0.205, 0.46], [0.225, 0.48], [0.2, 0.5], [0.16, 0.42], [0, 0.4]], 0.012), 20, { angle: 50 }); B.mat(K.brass); B.push().t(0, 0.48, 0).torus(0.21, 0.017).pop(); for (let i = 0; i < 3; i++) { const a = i / 3 * TAU + 0.5, p = (r, h) => [Math.sin(a) * r, h, Math.cos(a) * r]; B.sweep([p(0.13, 0.36), p(0.21, 0.27), p(0.13, 0.12), p(0.2, 0.015)], [0.03, 0.034, 0.022, 0.034], { sub: 3, n: 7 }); }
    B.mat(own('#241410', 0.9, 0, 0, 'stone')); for (let i = 0; i < 6; i++) T.boulder(Math.sin(i * 2.4) * 0.09, 0.46, Math.cos(i * 2.4) * 0.09, 0.055, 1, 0.8, 1, i + 3); T.fire(0, 0.44, 0, 0.44, deep, hot); B.pop(); }
  for (const s of [-1, 1]) Q.banner(s * 1.2, -0.85, 2.7, 0.48);
  out.static = true;
}
