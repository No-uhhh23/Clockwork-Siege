// Smoke stacks: riveted flue with flared foot, brass collars, a spark crown with fire inside. o: n, r, h, off
(TW, B, M, o = {}) => {
  const n = o.n || 2, r = o.r || 1.2, h = o.h || 2.2, C = Math.cos, S = Math.sin, TAU = Math.PI * 2, g = M.glow;
  for (let i = 0; i < n; i++) { const a = i / n * TAU + (o.off || 0.8), y1 = h * (i % 2 ? 0.92 : 1); B.push().t(C(a) * r, 0, S(a) * r).rz(-C(a) * 0.05).rx(S(a) * 0.05); B.mat(M.iron); B.revolve(HD.fillet([[0.34, 0], [0.34, 0.12], [0.24, 0.3], [0.2, y1 * 0.8], [0.27, y1 - 0.12], [0.33, y1], [0.27, y1 + 0.02], [0.17, y1 - 0.2]], 0.04), 18, { open: true, angle: 38 }); B.mat(TW.like(g, { e: g[3] * 0.7 })); B.push().t(0, y1 - 0.13, 0).cyl(0.23, 0.23, 0.04, 14).pop();
    B.mat(M.metal); for (const f of [0.32, 0.72]) { B.push().t(0, y1 * f, 0); B.revolve([[0.19, -0.07], [0.27, -0.05], [0.27, 0.05], [0.19, 0.07]], 18, { open: true, angle: 30 }); B.pop(); for (let k = 0; k < 6; k++) { const b = k / 6 * TAU; B.push().t(C(b) * 0.27, y1 * f, S(b) * 0.27).sphere(0.024, 0).pop(); } } for (let k = 0; k < 6; k++) { const b = k / 6 * TAU; B.push().t(C(b) * 0.3, y1 + 0.1, S(b) * 0.3).thorn(0.035, 0.24).pop(); } B.pop(); }
}
