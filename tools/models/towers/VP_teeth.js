// A ring of steel hooks with ground edges, bolted on at the root. o: n, r
(TW, B, M, o = {}) => {
  const n = o.n || 10, r = o.r || 2, K = window.__ks.B16.towerKit(B, M), W = TW.files._war(TW, B, K);
  for (let i = 0; i < n; i++) { const a = i / n * Math.PI * 2, k = i % 2 ? 0.8 : 1.15; B.push().t(Math.cos(a) * r, 0, Math.sin(a) * r).ry(-a); W.blade([[-0.05, -0.28, 0], [0.16 * k, -0.02, 0], [0.2 * k, 0.26 * k, 0], [0.02, 0.56 * k, 0]], 0.24 * k, [0, 0, 1], { m: i % 2 ? K.iron : K.dark, th: 0.09 }); B.mat(K.brass); B.push().t(0.02, -0.18, 0).sphere(0.075 * k).pop(); B.pop(); }
}
