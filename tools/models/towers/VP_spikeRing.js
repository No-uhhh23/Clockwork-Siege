// A collar of forged spikes: each a curved, four-ridged fang in a socket. o: n, r, len, tilt (V6.2's), mat
(TW, B, M, o = {}) => {
  const n = o.n || 12, r = o.r || 2, len = o.len || 0.8, tilt = o.tilt ?? 0.9, w = len * 0.12;
  for (let i = 0; i < n; i++) { const a = i / n * Math.PI * 2, l = len * (i % 2 ? 0.86 : 1.06); B.push().t(Math.cos(a) * r, 0, Math.sin(a) * r).ry(-a).rz(-tilt);
    B.mat(o.mat || M.iron); B.sweep([[0, -len * 0.5, 0], [0.02 * len, -len * 0.5 + l * 0.4, 0], [-0.02 * len, -len * 0.5 + l * 0.75, 0], [-0.12 * len, -len * 0.5 + l, 0]], [w * 1.05, w * 0.9, w * 0.5, w * 0.04], { sub: 2, n: 6, angle: 40, flat: [1.15, 0.8], wear: 0.9 });
    B.mat(M.metal); B.push().t(0, -len * 0.42, 0); B.revolve([[w * 0.9, -w * 0.7], [w * 1.7, -w * 0.5], [w * 1.7, 0], [w * 1.25, w * 0.5], [w * 0.9, w * 0.5]], 8, { open: true, angle: 45 }); B.pop(); B.pop(); }
}
