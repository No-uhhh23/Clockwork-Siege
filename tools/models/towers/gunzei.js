// Vow of the War Host: V6.2's blue standards and great fan, with a true conch trumpet (netted in red cord, brass mouthpiece) on the drum's beam.
(k, TW) => {
  const X = window.__ksx, { VP, VOW_VIS, VOW_PLUS, vAt, TAU } = X, B = k.head, A = TW.files.lib_arms(B, TW);
  vAt(k.base, 0, 0.9, 0, () => VP.bannerRing(k.base, k.M, { n: 8, r: 2.7, h: 4.6, color: ['#1e2a52', 0.9, 0, 0.05] })); vAt(B, 0, 2.6, -0.4, () => VP.warFan(B, k.M, { r: 1.2 })); if (VOW_PLUS.gunzei) VOW_PLUS.gunzei(k); void VOW_VIS;
  B.push().t(1.0, 2.86, 0.16).rz(-0.95).ry(0.5); const shell = TW.own('#a88a62', 0.45, 0, 0, 'plain'), dark = TW.own('#6e4c34', 0.5, 0, 0, 'plain'), n = 26, rows = [], N = 44, wh = 4.5;
  // the spire: one whorl winding down into the next, knobbed on its shoulder
  for (let j = 0; j <= N; j++) { const t = j / N, y = -0.34 + t * 0.86, r0 = 0.3 * Math.pow(1 - t, 0.85) * Math.min(1, 0.35 + t * 5) + 0.004; rows.push(Array.from({ length: n }, (_, i) => { const a = i / n * TAU, f = (t * wh * 1.25 + i / n) % 1, b = 0.84 + 0.2 * Math.sin(Math.PI * Math.pow(f, 0.7)) + 0.03 * Math.cos(a * 8) * Math.sin(Math.PI * f), r = r0 * b; return [Math.cos(a) * r, y, Math.sin(a) * r]; })); }
  B.mat(shell); B.surf([rows[0].map(() => [0, -0.35, 0]), ...rows, rows[N].map(() => [0, 0.53, 0])], { close: true, angle: 60, wear: 0.3, col: (i) => (Math.floor(i / n) % 9 === 4 ? dark : null) });
  // the flaring lip and its dark mouth
  B.sweep([[0.16, -0.36, 0.12], [0.3, -0.22, 0.2], [0.34, 0.0, 0.18], [0.24, 0.16, 0.14]], [0.03, 0.07, 0.06, 0.02], { sub: 4, n: 8 }); B.mat(TW.own('#8c4f42', 0.4, 0, 0, 'plain')); B.push().t(0.21, -0.1, 0.2).rz(-0.3).ry(0.6).s(0.6, 1.35, 0.35).sphere(0.14).pop();
  B.mat(A.gold); B.push().t(0, 0.55, 0); B.revolve([[0.02, -0.08], [0.045, -0.06], [0.03, 0.02], [0.05, 0.08], [0.02, 0.085]], 10, { open: true }); B.pop();
  B.mat(A.red); for (const [y, r] of [[-0.12, 0.3], [0.08, 0.235], [0.26, 0.165]]) A.band(y, r, 0.018); for (let i = 0; i < 6; i++) { const a = i / 6 * TAU; B.sweep([[0.31, -0.12], [0.245, 0.08], [0.175, 0.26]].map(([r, y], j) => [Math.cos(a + j * 0.5) * r, y, Math.sin(a + j * 0.5) * r]), 0.011, { sub: 2, n: 4, wear: 0 }); } B.pop();
  B.mat(A.red); B.push().t(1.0, 2.55, 0.2); A.tuft(0, 0.06, 0.34, A.red); B.pop();
}
