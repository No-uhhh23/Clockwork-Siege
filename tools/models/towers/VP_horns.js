// Horns: curved, ringed at the root, twisting to a fine point; o as V6.2: n, len, spread, mat, glowTip, back
(TW, B, M, o = {}) => {
  const n = o.n || 2, len = o.len || 1.2, sp = o.spread || 0.5, mat = o.mat || TW.own('#b5a37e', 0.5, 0, 0, 'plain');
  for (let i = 0; i < n; i++) { const sx = n === 1 ? 0 : -1 + 2 * i / (n - 1), P = [], m = 9; let x = sx * sp, y = -0.03 * len, z = 0, a = sx * 0.5, b = 0; for (let k = 0; k <= m; k++) { P.push([x, y, z]); const st = len * 1.12 / m; x += Math.sin(a) * st; y += Math.cos(a) * Math.cos(b) * st; z += Math.sin(b) * st; const f = k / m; a += sx * (f < 0.55 ? 0.17 : -0.2); b += o.back ? 0.08 : 0; }
    const r0 = len * 0.13; B.mat(mat); B.sweep(P, (t) => r0 * Math.pow(1 - t, 0.8) * (1 + 0.09 * Math.sin(t * 62) * Math.max(0, 1 - t * 1.9)) + 0.004, { sub: 3, flat: [1, 1.18], wear: 0.4 });
    if (o.glowTip) { B.mat(M.glow); const Q = P.slice(6); B.sweep(Q, (t) => r0 * Math.pow(1 - (6 + t * 3) / 9, 0.8) * 1.12 + 0.006, { sub: 2, flat: [1, 1.18], wear: 0 }); }
    B.mat(M.metal); const d = [P[1][0] - P[0][0], P[1][1] - P[0][1], P[1][2] - P[0][2]]; B.push().t(P[0][0] + d[0] * 0.3, P[0][1] + d[1] * 0.3, P[0][2] + d[2] * 0.3).rz(-sx * 0.5).torus(r0 * 1.12, r0 * 0.17).pop(); }
  // big horns with nothing under them stand on a gilt brow plate
  if (n === 2 && len > 1.4) { const q = len * 0.13; B.mat(M.metal); B.sweep([[-sp * 1.05, -q * 0.6, 0], [-sp * 0.5, -q * 1.1, q * 0.8], [0, -q * 0.7, q * 1.2], [sp * 0.5, -q * 1.1, q * 0.8], [sp * 1.05, -q * 0.6, 0]], [q * 0.7, q * 0.8, q * 1.25, q * 0.8, q * 0.7], { sub: 3, n: 10, flat: [0.55, 1] }); B.mat(TW.like(M.glow, { e: M.glow[3] * 0.6 })); B.push().t(0, -q * 0.6, q * 1.7).s(1, 1.3, 0.6).sphere(q * 0.5).pop(); }
}
