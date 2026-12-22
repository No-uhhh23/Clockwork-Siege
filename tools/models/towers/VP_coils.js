// Lightning rods: a stepped porcelain insulator, a real wound copper coil tapering up, a brass cage with a live ball. o: n, r, h, mat
(TW, B, M, o = {}) => {
  const n = o.n || 3, r = o.r || 1.6, h = o.h || 2.2, C = Math.cos, S = Math.sin, TAU = Math.PI * 2, cu = TW.own('#8a5230', 0.4, 1, 0, 'metal');
  for (let i = 0; i < n; i++) { const a = i / n * TAU + 0.5; B.push().t(C(a) * r, 0, S(a) * r); B.mat(M.iron); B.revolve(HD.fillet([[0, 0], [0.3, 0], [0.3, 0.09], [0.2, 0.16], [0.12, 0.2], [0.085, 0.4], [0.06, h], [0, h]], 0.03), 14, { angle: 40 });
    B.mat(TW.own('#b9b2a2', 0.3, 0, 0, 'plain')); B.revolve([[0.08, 0.18], [0.21, 0.2], [0.13, 0.26], [0.19, 0.28], [0.12, 0.34], [0.07, 0.36]], 14, { open: true, angle: 50 });
    B.mat(o.mat && o.mat[3] < 0.05 ? o.mat : cu); const turns = Math.max(5, Math.round(h * 2.6)), P = [], y0 = 0.42, y1 = h - 0.14; for (let k = 0; k <= turns * 8; k++) { const t = k / (turns * 8), b = t * turns * TAU, q = 0.23 - 0.1 * t; P.push([C(b) * q, y0 + (y1 - y0) * t, S(b) * q]); } B.sweep(P, 0.03, { sub: 1, n: 4, wear: 0 });
    B.mat(M.metal); B.push().t(0, h - 0.06, 0).torus(0.13, 0.03).pop(); for (let k = 0; k < 4; k++) { const b = k / 4 * TAU; B.sweep([[C(b) * 0.12, h - 0.06, S(b) * 0.12], [C(b) * 0.23, h + 0.12, S(b) * 0.23], [C(b) * 0.02, h + 0.36, S(b) * 0.02]], [0.02, 0.022, 0.016], { sub: 3, n: 5 }); } B.push().t(0, h + 0.42, 0).thorn(0.035, 0.2).pop(); B.mat(TW.like(M.glow, { e: M.glow[3] * 0.8 })); B.push().t(0, h + 0.12, 0).sphere(0.13).pop(); B.pop(); }
}
