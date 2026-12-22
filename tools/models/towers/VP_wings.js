// A pair of raised wings: three rows of overlapping quilled feathers on a curved arm. o: span, n, mat, mat2, glowEdge
(TW, B, M, o = {}) => {
  const span = o.span || 2.4, n = (o.n || 6) + 2, m1 = o.mat || M.metal, m2 = o.mat2 || M.lac;
  const arm = (t) => [0.22 + t * span * 0.42, 0.2 + Math.sin(t * 2.3) * span * 0.2 + t * 0.35, -t * 0.3];
  const feather = (p, a, L, w, m) => { const D = [Math.sin(a), Math.cos(a)], rows = []; for (const [v, k, c] of [[0, 0.3, 0], [0.18, 0.75, 0.01], [0.55, 1, 0.03], [0.85, 0.72, 0.04], [1, 0.05, 0.03]]) { const x = p[0] + D[0] * L * v, y = p[1] + D[1] * L * v, q = w * k; rows.push([[-q, 0], [0, 0.02], [q, 0], [0, -0.012]].map(([h, z]) => [x + D[1] * h, y - D[0] * h, p[2] - c * L + z])); } B.mat(m); B.surf(rows, { close: true, angle: 30, wear: 0.5 }); };
  for (const sx of [-1, 1]) { B.push(); if (sx < 0) B.s(-1, 1, 1); for (const [row, f, wd, dz] of [[0, 1, 0.105, 0], [1, 0.62, 0.1, 0.045], [2, 0.36, 0.085, 0.085]]) for (let k = 0; k < n - row; k++) { const t = (k + 0.3 * row) / (n - 1), p = arm(t); feather([p[0], p[1], p[2] + dz], 0.35 + t * 0.95 + (row * 0.06), span * (0.6 - 0.1 * Math.pow(1 - t, 2) - t * 0.16) * f, wd * span * 0.42, row === 0 ? (o.glowEdge && k > n - 4 ? TW.like(M.glow, { e: M.glow[3] * 0.45 }) : m1) : row === 1 ? m2 : m1); }
    B.mat(m1); B.sweep([0, 0.25, 0.5, 0.75, 1].map(t => { const p = arm(t); return [p[0], p[1], p[2] + 0.1]; }), [0.09, 0.085, 0.07, 0.055, 0.02], { sub: 2, n: 8 }); B.pop(); }
}
