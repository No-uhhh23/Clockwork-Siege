// Abyssal Eye: a great wet eye in a socket of ridged iron, heavy lids lashed with thorns, an iris of violet fire round a slit, veins creeping in from
// the corners; the back of the socket trails its roots.
(c, TW) => {
  const { M, head: B, gun: G, out } = c, X = window.__ks.B16, K = X.towerKit(B, M, c.tier >= 4), L = X.towerKit(G, M, c.tier >= 4), S = TW.files.spirit(TW, B, K), F = TW.files.spirit(TW, G, L), TAU = Math.PI * 2, own = TW.own, glow = (k, d = 1) => TW.like(M.glow, { e: M.glow[3] * k, k: d });
  // socket and lids in one casting: the lids stand proud of the eye and meet at the corners
  G.mat(L.iron); G.sculpt([{ b: [[0, 0, -0.08], [1.02, 0.7, 0.52]] }, { b: [[0, 0, 0.6], [0.86, 0.4, 0.42]], cut: true, k: 0.05 }, { b: [[0, 0, 0.12], [0.7, 0.46, 0.5]], cut: true, k: 0.02 },
    { s: [[0, 0.47, 0.44], [0.58, 0.31, 0.3], 0.13, 0.11], mir: true, k: 0.07, m: L.dark }, { s: [[0.58, 0.31, 0.3], [0.98, 0.0, 0.06], 0.11, 0.07], mir: true, k: 0.07, m: L.dark }, { s: [[0, -0.45, 0.42], [0.58, -0.3, 0.3], 0.1, 0.09], mir: true, k: 0.07, m: L.dark }, { s: [[0.58, -0.3, 0.3], [0.98, 0.0, 0.06], 0.09, 0.07], mir: true, k: 0.07, m: L.dark },
    { s: [[0.1, 0.62, 0.3], [0.78, 0.5, 0.05], 0.085, 0.05], mir: true, k: 0.05 }], { cell: 0.056, base: true });
  // gilt lines along both lids
  G.mat(L.brass); for (const y of [1, -1]) { const h = y > 0 ? 0.475 : 0.45; G.sweep([[-0.94, 0.02 * y, 0.15], [-0.6, (h - 0.15) * y, 0.42], [0, h * y, 0.565 - (y < 0 ? 0.045 : 0)], [0.6, (h - 0.15) * y, 0.42], [0.94, 0.02 * y, 0.15]], 0.026, { sub: 5, n: 6 }); }
  // the eye itself: ball, iris in rings with fibres, slit, a wet glint
  const ez = 0.02, er = 0.62; G.mat(own('#9d8f98', 0.1, 0, 0, 'plain')); G.push().t(0, 0, ez).s(1.22, 0.78, 1).sphere(er).pop(); const onEye = (x, y, h = 0.004) => [x, y, ez + er * Math.sqrt(Math.max(0, 1 - (x / 1.22 / er) ** 2 - (y / 0.78 / er) ** 2)) + h];
  const N = 40, ring = (r, h, k = 0) => Array.from({ length: N }, (_, i) => { const a = i / N * TAU, q = r * (1 + (i % 2) * k); return onEye(Math.cos(a) * q, Math.sin(a) * q, h); });
  G.mat(own('#1a0a26', 0.15, 0, 0, 'plain')); G.surf([ring(0.345, 0.0), ring(0.33, 0.03), ring(0.3, 0.03)].reverse(), { close: true, open: true, wear: 0 }); const hue = [glow(0.22, 0.55), glow(0.4, 0.85), glow(0.62, 1), glow(0.9, 1)]; for (const [a, b, m, h] of [[0.31, 0.22, 0, 0.032], [0.27, 0.13, 1, 0.034], [0.19, 0.07, 2, 0.037], [0.12, 0.0, 3, 0.04]]) { G.mat(hue[m]); G.surf([ring(b, h, -0.12), ring(a, h, 0.16)], { close: true, open: true, wear: 0 }); }
  G.mat(own('#040206', 0.06, 0, 0, 'plain')); { const w = (y) => 0.052 * Math.sqrt(Math.max(0, 1 - (y / 0.27) ** 2)), R = [-0.27, -0.2, -0.1, 0, 0.1, 0.2, 0.27].map(y => [-1, 0, 1].map(s => onEye(s * w(y), y, 0.046 + (s ? 0 : 0.012)))); G.surf(R, { open: true, wear: 0 }); G.surf(R.map(r => r.slice().reverse()), { open: true, wear: 0 }); }
  G.mat(own('#ffffff', 0.1, 0, 0.9, 'plain')); G.push().t(...onEye(-0.13, 0.15, 0.05)).s(1.3, 1, 0.3).sphere(0.034).pop();
  for (const x of [-1, 1]) for (let i = 0; i < 6; i++) { const y = (i - 2.5) * 0.085, P = [onEye(x * 0.72, y * 0.75), onEye(x * 0.6, y * 1.1 + 0.02), onEye(x * 0.5, y * 1.0 - 0.02), onEye(x * (0.4 + (i % 2) * 0.03), y * 1.25)]; F.tongue(P, [0.013, 0.011, 0.008, 0], own('#8a1a4a', 0.2, 0, 0, 'plain'), { n: 5, sub: 2, flat: [1, 0.5] }); }
  // lashes of thorn fanning from the lids, longest over the middle
  for (let i = 0; i < 9; i++) { const u = i / 8 * 2 - 1, x = u * 0.86, y = 0.58 * Math.sqrt(1 - u * u * 0.8), z = 0.4 - u * u * 0.26, l = 0.36 - Math.abs(u) * 0.1; G.mat(L.spike); G.sweep([[x, y - 0.06, z], [x * 1.12, y + l * 0.45, z + 0.12], [x * 1.28, y + l, z + 0.06]], [0.055, 0.036, 0.002], { sub: 3, n: 6 }); if (i % 2) G.sweep([[x, -y + 0.09, z - 0.02], [x * 1.1, -y - l * 0.3, z + 0.08], [x * 1.2, -y - l * 0.62, z + 0.03]], [0.045, 0.03, 0.002], { sub: 3, n: 6 }); }
  // ribs over the back, roots trailing behind with a little light in them
  for (let i = 0; i < 5; i++) { const x = (i - 2) * 0.36, w = Math.sqrt(1 - (x / 1.02) ** 2), P = []; for (let k = 0; k <= 8; k++) { const a = 0.35 + k / 8 * (Math.PI - 0.7); P.push([x, Math.cos(a) * 0.71 * w, -0.08 - Math.sin(a) * 0.53 * w]); } G.mat(L.rust); G.sweep(P, 0.045, { sub: 1, n: 7 }); G.mat(L.brass); G.push().t(...P[4]).sphere(0.052).pop(); }
  for (let i = 0; i < 6; i++) { const a = i / 6 * TAU + 0.3, x = Math.cos(a), y = Math.sin(a); window.__ksx.swingT(G, 0, 0, -0.5, y, -x, 0, 0.07, 1.2 + i * 0.09, i % 2 > 0); F.tongue([[x * 0.2, y * 0.15, -0.5], [x * 0.3, y * 0.24, -0.74], [x * 0.46, y * 0.3 - 0.05, -0.92], [x * 0.42, y * 0.32 - 0.12, -1.14], [x * 0.56, y * 0.4 - 0.12, -1.3]], [0.09, 0.075, 0.055, 0.035, 0], i % 2 ? L.dark : L.rust, { n: 7, wear: 0.4 }); } G.nospin();
  // the stem it stands on, forked round an axle
  B.mat(K.iron); B.revolve(HD.fillet([[0.32, 0.1], [0.22, 0.2], [0.13, 0.36], [0.11, 0.62], [0.16, 0.7], [0, 0.72]], 0.03), 18, { open: true, angle: 48 }); B.mat(K.brass); for (const y of [0.36, 0.62]) B.push().t(0, y, 0).torus(0.135, 0.022).pop(); void S;
  out.gunY = 1.5; out.muzzles = [[0, 0, 0.8]]; out.eye = [0, 1.0, -2.2];
}
