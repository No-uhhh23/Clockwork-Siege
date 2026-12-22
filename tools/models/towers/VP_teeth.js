// A ring of fangs: curved, ivory, dark gums at the root. o: n, r, mat
(TW, B, M, o = {}) => {
  const n = o.n || 10, r = o.r || 2, m = o.mat || TW.own('#c9bb9c', 0.42, 0, 0, 'plain');
  for (let i = 0; i < n; i++) { const a = i / n * Math.PI * 2, k = i % 2 ? 0.8 : 1.12; B.push().t(Math.cos(a) * r, 0, Math.sin(a) * r).ry(-a).rz(-0.3); B.mat(m); B.sweep([[0, -0.28, 0], [0.05, 0, 0], [0.02, 0.22 * k, 0], [-0.09, 0.4 * k, 0]], [0.13 * k, 0.12 * k, 0.07 * k, 0.005], { sub: 2, n: 8, flat: [1, 0.8] }); B.mat(TW.like(M.lac, { k: 0.5, r: 0.5 })); B.push().t(0, -0.24, 0).s(1.1, 0.6, 1.2).sphere(0.15 * k).pop(); B.pop(); }
}
