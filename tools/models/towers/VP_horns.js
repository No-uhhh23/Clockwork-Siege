// Horns: curved, ringed at the root, twisting to a fine point; o as V6.2: n, len, spread, mat, glowTip, back
(TW, B, M, o = {}) => {
  const H2 = Math.PI / 2, n = o.n || 2, len = o.len || 1.2, sp = o.spread || 0.5, mat = o.mat || TW.own('#b5a37e', 0.5, 0, 0, 'plain');
  for (let i = 0; i < n; i++) { const sx = n === 1 ? 0 : -1 + 2 * i / (n - 1), P = [], m = 9; let x = sx * sp, y = -0.03 * len, z = 0, a = sx * 0.5, b = 0; for (let k = 0; k <= m; k++) { P.push([x, y, z]); const st = len * 1.12 / m; x += Math.sin(a) * st; y += Math.cos(a) * Math.cos(b) * st; z += Math.sin(b) * st; const f = k / m; a += sx * (f < 0.55 ? 0.17 : -0.2); b += o.back ? 0.08 : 0; }
    const r0 = len * 0.13; B.mat(mat); B.sweep(P, (t) => r0 * Math.pow(1 - t, 0.8) * (1 + 0.09 * Math.sin(t * 62) * Math.max(0, 1 - t * 1.9)) + 0.004, { sub: 3, flat: [1, 1.18], wear: 0.4 });
    if (o.glowTip) { B.mat(M.glow); const Q = P.slice(6); B.sweep(Q, (t) => r0 * Math.pow(1 - (6 + t * 3) / 9, 0.8) * 1.12 + 0.006, { sub: 2, flat: [1, 1.18], wear: 0 }); }
    B.mat(M.metal); const d = [P[1][0] - P[0][0], P[1][1] - P[0][1], P[1][2] - P[0][2]]; B.push().t(P[0][0] + d[0] * 0.3, P[0][1] + d[1] * 0.3, P[0][2] + d[2] * 0.3).rz(-sx * 0.5).torus(r0 * 1.12, r0 * 0.17).pop(); }
  // big horns with nothing under them stand on a hammered iron yoke with a crest of blades at its middle (no brow, no jewel: that made a skull of it)
  if (n === 2 && len > 1.4) { const q = len * 0.13, Z = TW.files._war(TW, B, window.__ks.B16.towerKit(B, M)), y0 = -q * 0.75; B.mat(TW.own('#2a2220', 0.4, 0.85, 0, 'metal')); B.sweep([[-sp * 1.1, y0, 0], [0, y0 - q * 0.15, 0], [sp * 1.1, y0, 0]], [q * 0.62, q * 0.5, q * 0.62], { sub: 4, n: 10, flat: [1, 0.8] }); B.mat(M.metal); for (const x of [-0.62, -0.3, 0.3, 0.62]) B.push().t(x * sp, y0 - q * 0.1, 0).rz(H2).torus(q * 0.56, q * 0.1).pop();
    for (const [x, h] of [[0, 1.5], [-0.2, 1.0], [0.2, 1.0], [-0.42, 0.62], [0.42, 0.62]]) Z.blade([[x * sp, y0, 0], [x * sp * 1.15, y0 + len * h * 0.25, 0.02], [x * sp * 1.35, y0 + len * h * 0.5, -0.04]], q * 0.75, [0, 0, 1], { two: true, th: q * 0.3, st: 6 }); }
}
