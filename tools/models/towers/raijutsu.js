// Stormcallers: a circle of iron-crowned stones round a captured storm. Raijin's drums ride its ring, a lightning rod drinks from the sky, bolts
// leap from stone to stone.
(c, TW) => {
  HD.tol *= 1.3; const { M, head: B, out } = c, Q = TW.files.barracks_kit(TW, B, M), { K, T, H } = Q, own = TW.own, TAU = Math.PI * 2, H2 = Math.PI / 2;
  const blue = own('#3f8fe6', 0.45, 0, 0.9, 'plain'), pale = own('#8ac8ff', 0.4, 0, 1.6, 'plain'), white = own('#cfeaff', 0.4, 0, 2.4, 'plain'), copper = own('#8a4a28', 0.36, 1, 0, 'metal');
  // each stone wears a copper coil and a spike
  Q.ritual({ glow: pale, stone: own('#666a74', 0.92, 0, 0, 'stone'), cut: own('#4c5260', 0.9, 0, 0, 'stone'), kind: 'spire', seed: 6, stoneTop: (i, h) => { B.mat(copper); for (let k = 0; k < 4; k++) B.push().t(0, h * 0.9 + k * 0.032, 0).torus(0.135 - k * 0.012, 0.018).pop(); B.mat(K.brass); B.push().t(0, h + 0.03, 0).cyl(0.05, 0.075, 0.08, 10).pop(); B.push().t(0, h + 0.11, 0).sphere(0.05).pop(); B.mat(K.steel); K.horn([0, h + 0.12, 0], [0, 1, 0], 0.17, 0.02, 0); } });
  const bolt = (a, b, r, seed, m, k = 0.1) => { const n = 6, P = []; for (let i = 0; i <= n; i++) { const t = i / n, j = (q) => (((Math.sin((i + 1) * 12.99 + q * 78.2 + seed * 37.7) * 43758.5) % 1) * (i % n ? 1 : 0)) * k; P.push([0, 1, 2].map(c => a[c] + (b[c] - a[c]) * t + j(c))); } B.mat(m); B.sweep(P, (t) => r * (1 - t * 0.75), { sub: 1, n: 5, wear: 0, angle: 30 }); return P; };
  // the orb: a dark storm core with arcs crawling over it
  const y = 1.9; B.mat(blue); B.push().t(0, y, 0).sphere(0.27).pop(); B.spin(0, y, 0, 0, 1, 0, 0, 1.6); B.mat(white); for (let i = 0; i < 6; i++) { const a0 = i / 6 * TAU, P = []; for (let k = 0; k <= 8; k++) { const e = -1.3 + k * 0.32, a = a0 + Math.sin(k * 2.1 + i) * 0.35 + k * 0.1, r = 0.285 + (k % 2) * 0.02; P.push([Math.sin(a) * Math.cos(e) * r, y + Math.sin(e) * r, Math.cos(a) * Math.cos(e) * r]); } B.sweep(P, 0.021, { sub: 1, n: 5, wear: 0, angle: 30 }); }
  for (let i = 0; i < 3; i++) { const a = i / 3 * TAU + 0.4; const p = bolt([Math.sin(a) * 0.25, y + 0.05, Math.cos(a) * 0.25], [Math.sin(a + 0.3) * 0.6, y + 0.5 - i * 0.35, Math.cos(a + 0.3) * 0.6], 0.028, i, pale, 0.14); bolt(p[3], [p[3][0] * 1.7, p[3][1] + 0.12, p[3][2] * 1.5], 0.016, i + 9, pale, 0.08); } B.nospin();
  Q.gimbal(y, 0.52, { m2: copper });
  // the drums of the thunder god on a slow outer hoop
  B.spin(0, y, 0, 0, 1, 0, 0, -0.35); B.mat(K.dark); B.push().t(0, y, 0).torus(0.78, 0.022).pop(); for (let i = 0; i < 6; i++) { const a = i / 6 * TAU; B.push().ry(a).t(0, y, 0.78).rx(H2); B.mat(own('#7a2218', 0.45, 0.1, 0, 'wood')); B.revolve([[0.095, -0.085], [0.125, 0], [0.095, 0.085]], 16, { open: true }); B.mat(H.skin); for (const s of [-1, 1]) { B.push(); if (s < 0) B.rx(Math.PI); B.revolve([[0.1, 0.06], [0.1, 0.088], [0.085, 0.096], [0, 0.098]], 16, { open: true, wear: 0 }); B.pop(); } B.mat(K.brass); for (const s of [-1, 1]) B.push().t(0, s * 0.066, 0).torus(0.106, 0.011).pop(); B.mat(own('#1c1412', 0.7, 0, 0, 'plain')); B.push().t(0, 0.099, 0).torus(0.045, 0.007).pop(); B.pop(); } B.nospin();
  // the rod: ribbed insulators, a spear of brass, the sky's bolt running down it
  B.mat(K.dark); B.push().t(0, 2.18, 0); B.revolve(HD.fillet([[0, 0], [0.12, 0], [0.1, 0.07], [0.035, 0.12], [0.03, 0.8], [0, 0.8]], 0.01), 12, { angle: 50 }); B.pop(); B.mat(own('#d8d2c4', 0.35, 0, 0, 'plain')); for (let i = 0; i < 3; i++) B.push().t(0, 2.4 + i * 0.13, 0).s(1, 0.42, 1).sphere(0.1 - i * 0.014).pop(); B.mat(K.brass); B.push().t(0, 2.86, 0).sphere(0.09).pop(); B.push().t(0, 2.9, 0); B.revolve([[0.03, 0], [0.03, 0.2], [0.075, 0.27], [0.03, 0.42], [0, 0.72]], 8, { angle: 50 }); B.pop(); for (const s of [-1, 1]) B.sweep([[0, 2.95, 0], [s * 0.17, 3.0, 0], [s * 0.2, 3.22, 0]], [0.025, 0.028, 0.004], { sub: 3, n: 7 });
  // two bolts down to the tallest stones
  for (const i of [1, 3, 5]) { const a = H2 - i / 6 * TAU; bolt([Math.sin(a) * 0.3, y - 0.1, Math.cos(a) * 0.3], [Math.sin(a) * 0.92, 1.72, Math.cos(a) * 0.92], 0.022, i + 20, pale, 0.09); }
  for (const s of [-1, 1]) Q.banner(s * 1.2, -0.85, 2.7, 0.48);
  out.static = true;
}
