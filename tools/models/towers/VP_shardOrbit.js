// Polished crystals circling, each with a thin trail of light. o: n, r, rate, mat
(TW, B, M, o = {}) => {
  const n = o.n || 8, r = o.r || 1.8, g = M.glow, m0 = o.mat || M.lac, m = Object.assign(m0.slice(), { slot: m0.slot, cls: m0.cls ?? 'plain', k: m0.k }); m[3] = Math.min(m[3] || 0, 0.18); const dir = (o.rate ?? 1.2) < 0 ? 1 : -1;
  B.spin(0, 0, 0, 0, 1, 0, 0, o.rate ?? 1.2);
  for (let i = 0; i < n; i++) { const a = i / n * Math.PI * 2, y = Math.sin(i * 2.3) * 0.3, k = i % 2 ? 1 : 0.8; const c = i % 2 ? m : TW.like(g, { e: g[3] * 0.085, r: 0.12 }); B.push().t(Math.cos(a) * r, y, Math.sin(a) * r).ry(-a).rz(0.5).rx(0.25 * (i % 3 - 1)); TW.gem(B, [[0, -0.42 * k], [0.075 * k, -0.24 * k], [0.13 * k, -0.02], [0.115 * k, 0.16 * k], [0.05 * k, 0.36 * k], [0, 0.46 * k]], { n: 12, sub: 2, mats: [TW.dim(c, 0.45), c, c] }); B.pop();
    B.mat(M.glowSoft); const P = []; for (let j = 0; j <= 5; j++) { const b = a + dir * (-0.1 - j * 0.075) * -1; P.push([Math.cos(b) * r, y - j * 0.012, Math.sin(b) * r]); } B.sweep(P, (t) => 0.026 * (1 - t) + 0.003, { sub: 1, n: 4, wear: 0 }); }
  B.nospin();
}
