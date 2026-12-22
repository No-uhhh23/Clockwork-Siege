// Powder kegs: bulging staves, iron hoops, a lid with a bung and a burning fuse. o: n, r, off, fuse
(TW, B, M, o = {}) => {
  const n = o.n || 4, r = o.r || 1.9, C = Math.cos, S = Math.sin, TAU = Math.PI * 2, prof = (y) => 0.25 + 0.075 * (1 - (y / 0.35) * (y / 0.35)), ns = 12;
  for (let i = 0; i < n; i++) { const a = i / n * TAU + (o.off || 0.4); B.push().t(C(a) * r, 0.35, S(a) * r).ry(i * 1.3); B.mat(M.wood);
    const rows = [-0.35, -0.2, 0, 0.2, 0.35].map(y => { const R = []; for (let k = 0; k < ns; k++) for (const [f, d] of [[0.04, 0.985], [0.14, 1], [0.86, 1], [0.96, 0.985]]) { const b = (k + f) / ns * TAU, q = prof(y) * d; R.push([C(b) * q, y, S(b) * q]); } return R; }); B.surf(rows, { close: true, open: true, angle: 24, wear: 0.4 }); B.mat(TW.like(M.wood, { k: 0.75 })); for (const s of [1, -1]) B.push().t(0, s * 0.31, 0).cyl(0.255, 0.255, 0.03, 16).pop();
    B.mat(M.iron); for (const y of [-0.27, -0.12, 0.12, 0.27]) { const q = prof(y); B.revolve([[q - 0.01, y - 0.028], [q + 0.018, y - 0.024], [q + 0.018, y + 0.024], [q - 0.01, y + 0.028]], 20, { open: true, angle: 30 }); }
    if (o.fuse) { B.mat(TW.H.rope); B.sweep([[0, 0.32, 0], [0.03, 0.42, 0.02], [0.12, 0.46, 0.05], [0.15, 0.54, 0.03]], 0.016, { sub: 3, n: 5 }); B.mat(M.glow); B.push().t(0.15, 0.56, 0.03).sphere(0.045, 0).pop(); for (let k = 0; k < 4; k++) { const b = k * 1.6; B.sweep([[0.15, 0.56, 0.03], [0.15 + C(b) * 0.1, 0.6 + 0.05 * (k % 2), 0.03 + S(b) * 0.1]], [0.014, 0.002], { n: 4, wear: 0 }); } } B.pop(); }
}
