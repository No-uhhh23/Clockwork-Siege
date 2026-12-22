// Fire baskets: three splayed legs bound by a ring, a ribbed iron bowl with a brass lip, coals and leaping flames. o: n, r, off
(TW, B, M, o = {}) => {
  const n = o.n || 2, r = o.r === undefined ? 1.6 : o.r || 0, T = TW.shapes(B), TAU = Math.PI * 2, C = Math.cos, S = Math.sin, g = M.glow, rr = r || (n === 1 ? 0 : 1.6);
  for (let i = 0; i < n; i++) { const a = i / n * TAU + (o.off || 0); B.push().t(C(a) * rr, 0, S(a) * rr);
    B.mat(M.iron); for (let k = 0; k < 3; k++) { const b = k / 3 * TAU + a; B.sweep([[C(b) * 0.36, 0, S(b) * 0.36], [C(b) * 0.24, 0.14, S(b) * 0.24], [C(b) * 0.1, 0.6, S(b) * 0.1], [C(b) * 0.3, 1.05, S(b) * 0.3]], [0.045, 0.036, 0.034, 0.03], { sub: 2, n: 6 }); }
    B.mat(M.metal); B.push().t(0, 0.55, 0).torus(0.13, 0.03).pop();
    B.mat(TW.like(M.iron, { k: 0.8 })); B.push().t(0, 1.1, 0); B.revolve([[0, -0.2], [0.16, -0.19], [0.32, -0.08], [0.43, 0.1], [0.38, 0.1], [0.28, 0.0], [0, -0.03]], 16, { angle: 40 }); B.mat(M.metal); B.push().t(0, 0.1, 0).torus(0.42, 0.028).pop(); for (let k = 0; k < 6; k++) { const b = k / 6 * TAU; B.sweep([[C(b) * 0.42, 0.08, S(b) * 0.42], [C(b) * 0.49, 0.2, S(b) * 0.49], [C(b) * 0.44, 0.3, S(b) * 0.44]], [0.024, 0.02, 0.004], { sub: 1, n: 4 }); } B.pop();
    B.mat(TW.like(g, { e: g[3] * 0.3, k: 0.6 })); for (let k = 0; k < 5; k++) { const b = k / 5 * TAU + i; B.push().t(C(b) * 0.22, 1.12, S(b) * 0.22).ry(b).s(1, 0.7, 0.8).sphere(0.11, 0).pop(); }
    T.fire(0, 1.12, 0, 0.72, TW.like(g, { e: g[3] * 0.8 }), TW.own('#ffe2a0', 0.5, 0, g[3] * 1.1)); B.pop(); }
}
