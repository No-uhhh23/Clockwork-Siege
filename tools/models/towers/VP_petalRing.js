// Cherry petals drifting round: cupped, notched, some glowing. o: n, r, rate, mat
(TW, B, M, o = {}) => {
  const n = o.n || 10, r = o.r || 1.6, m = o.mat || TW.own('#e6a9bd', 0.55, 0, 0.14, 'plain'); B.spin(0, 0, 0, 0, 1, 0, 0, o.rate ?? 1.6);
  for (let i = 0; i < n * 2; i++) { const a = i / n / 2 * Math.PI * 2, big = i % 2 === 0, L = big ? 0.5 : 0.3, y = Math.sin(i * 1.9) * (big ? 0.12 : 0.34); B.mat(i % 4 === 0 ? TW.like(M.glow, { e: M.glow[3] * 0.4 }) : m); B.push().t(Math.cos(a) * r * (big ? 1 : 0.86 + 0.24 * (i % 3) / 2), y, Math.sin(a) * r * (big ? 1 : 0.86 + 0.24 * (i % 3) / 2)).ry(-a + 0.5 + i).rx(0.5 * Math.sin(i * 2.7)).rz(0.4 * Math.cos(i * 1.7));
    B.sheet(4, 5, (u, v) => { const w = L * 0.42 * Math.pow(Math.sin(Math.PI * (0.06 + v * 0.8)), 0.7), x = (u - 0.5) * 2, nt = v > 0.95 ? (1 - Math.abs(x)) * L * 0.14 : 0; return [(v - 0.5) * L - nt, L * (0.16 * x * x * v + 0.14 * v * v), x * w]; }); B.pop(); }
  B.nospin();
}
