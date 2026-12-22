// Fox tails fanned behind: slim at the root, full in the middle, lit tips. o: n, len, mat
(TW, B, M, o = {}) => {
  const n = o.n || 9, len = o.len || 2.4, m = o.mat || TW.own('#d2c6b2', 0.75, 0, 0.05, 'plain'), g = TW.like(M.glow, { e: M.glow[3] * 0.65 });
  for (let i = 0; i < n; i++) { const u = (i - (n - 1) / 2), a = Math.PI + u * (1.6 / Math.max(1, n - 1)), L = len * (1 - 0.018 * u * u); B.push().ry(a); const P = []; for (let k = 0; k <= 8; k++) { const t = k / 8; P.push([Math.sin(t * 4 + i) * 0.1 * t, 0.2 + Math.sin(t * 2.2) * L * 0.45, t * L * 0.75 + 0.05]); } const R = (t) => 0.06 + 0.27 * Math.pow(Math.sin(Math.PI * Math.pow(t, 0.8)), 1.1);
    B.mat(m); B.sweep(P.slice(0, 7), (t) => R(t * 0.75), { sub: 2, n: 10, caps: 'none', wear: 0.3 }); B.mat(g); B.sweep(P.slice(6), (t) => Math.max(0.006, R(0.75 + t * 0.25) * (1 - t) + 0.01), { sub: 3, n: 10, wear: 0 });
    B.mat(m); for (let k = 0; k < 4; k++) { const b = k / 4 * 6.283 + i, c = P[6], w = R(0.75), d = P[8]; B.sweep([[c[0] + Math.cos(b) * w * 0.9, c[1] + Math.sin(b) * w * 0.9, c[2] - 0.05], [c[0] * 0.7 + d[0] * 0.3 + Math.cos(b) * w * 0.95, c[1] * 0.7 + d[1] * 0.3 + Math.sin(b) * w * 0.95, c[2] * 0.7 + d[2] * 0.3]], [w * 0.4, 0.004], { sub: 1, n: 5, wear: 0 }); } B.pop(); }
}
