// Throwing blades circling, each with a thin trail of light. o: n, r, rate, mat (tints the steel)
(TW, B, M, o = {}) => {
  const n = o.n || 8, r = o.r || 1.8, g = M.glow, K = window.__ks.B16.towerKit(B, M), W = TW.files._war(TW, B, K), dir = (o.rate ?? 1.2) < 0 ? 1 : -1, m0 = o.mat, tint = m0 && !m0.slot ? TW.own('#' + new THREE.Color(m0[0]).lerp(new THREE.Color('#24262b'), 0.7).getHexString(), 0.3, 0.95, 0, 'metal') : K.dark, hot = TW.like(g, { e: g[3] * 0.6 });
  B.spin(0, 0, 0, 0, 1, 0, 0, o.rate ?? 1.2);
  for (let i = 0; i < n; i++) { const a = i / n * Math.PI * 2, y = Math.sin(i * 2.3) * 0.3, k = i % 2 ? 1 : 0.8; B.push().t(Math.cos(a) * r, y, Math.sin(a) * r).ry(-a).rx(-dir * Math.PI / 2).rz(0.35 * (i % 3 - 1));
    // a double sickle: two hooked blades about a brass hub
    for (const s of [0, 1]) { B.push().rz(s * Math.PI); W.blade([[0.02, 0, 0], [0.2 * k, 0.16 * k, 0], [0.2 * k, 0.4 * k, 0], [0.02, 0.56 * k, 0]], 0.17 * k, [0, 0, 1], { m: i % 2 ? tint : K.iron, th: 0.05, st: 7 }); B.pop(); } B.mat(K.brass); B.push().sphere(0.07 * k).pop(); B.mat(hot); B.push().rx(Math.PI / 2).torus(0.105 * k, 0.016).pop(); B.pop();
    B.mat(M.glowSoft); const P = []; for (let j = 0; j <= 5; j++) { const b = a - dir * (-0.1 - j * 0.075); P.push([Math.cos(b) * r, y - j * 0.012, Math.sin(b) * r]); } B.sweep(P, (t) => 0.026 * (1 - t) + 0.003, { sub: 1, n: 4, wear: 0 }); }
  B.nospin();
}
