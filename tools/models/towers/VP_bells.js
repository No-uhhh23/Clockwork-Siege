// Shrine bells on red cords, each a cast suzu with a slot and a belt, swinging tassels. o: n, r, mat
(TW, B, M, o = {}) => {
  const n = o.n || 6, r = o.r || 1.8, cord = TW.own('#a3241a', 0.8, 0, 0, 'cloth'); for (let i = 0; i < n; i++) { const a = i / n * Math.PI * 2; B.push().t(Math.cos(a) * r, 0, Math.sin(a) * r).ry(-a); B.mat(cord); B.sweep([[0, 0.2, 0], [0, -0.02, 0]], 0.02, { n: 5 }); B.mat(o.mat || M.metal); B.push().t(0, -0.04, 0).rx(Math.PI / 2).torus(0.035, 0.012).pop(); B.push().t(0, -0.2, 0); B.revolve([[0, 0.145], [0.06, 0.135], [0.12, 0.08], [0.145, 0.01], [0.165, 0], [0.145, -0.012], [0.12, -0.085], [0.05, -0.14], [0, -0.145]].reverse(), 14, { angle: 40 }); B.mat(TW.own('#0b0807', 0.9, 0, 0, 'plain')); B.push().t(0, -0.1, 0).s(1.02, 0.55, 0.16).sphere(0.13).pop(); B.pop();
    B.mat(cord); for (const q of [-1, 1]) B.sweep([[0, 0, 0], [0.02, -0.16, q * 0.17], [0.02, -0.4, q * 0.13]], [0.012, 0.012, 0.034], { sub: 2, n: 5 }); B.pop(); }
}
