// Heavy forged chains hanging from rings, a weight at the foot. o: n, r, len, off, mat
(TW, B, M, o = {}) => {
  const n = o.n || 4, r = o.r || 1.8, len = o.len || 1.6, m = o.mat || M.iron, p = 0.2, k = Math.max(2, Math.round(len / p));
  for (let i = 0; i < n; i++) { const a = i / n * Math.PI * 2 + (o.off || 0.3), w = 0.062, h = p * 0.36; B.push().t(Math.cos(a) * r, 0, Math.sin(a) * r).ry(-a); B.mat(M.metal); B.push().t(0, 0.05, 0).rz(Math.PI / 2).torus(0.1, 0.028).pop(); B.mat(m);
    for (let j = 0; j < k; j++) B.push().t(0, -0.1 - j * p, 0).ry((j % 2) * Math.PI / 2 + 0.2).sweep([[w, -h, 0], [w, h, 0], [0, h + w * 0.95, 0], [-w, h, 0], [-w, -h, 0], [0, -h - w * 0.95, 0]], 0.026, { loop: true, sub: 1, n: 5, wear: 0.3 }).pop();
    B.push().t(0, -0.1 - k * p - 0.06, 0); B.revolve([[0, 0.12], [0.05, 0.1], [0.05, 0.05], [0.115, -0.02], [0.1, -0.1], [0, -0.26]], 8, { angle: 30, wear: 0.8 }); B.pop(); B.pop(); }
}
