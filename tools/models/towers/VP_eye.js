// A watching eye: glowing iris with a slit pupil between heavy lids, lashes of bronze. o.r
(TW, B, M, o = {}) => {
  const r = o.r || 0.5, g = M.glow, C = Math.cos, S = Math.sin, lid = (s, h) => { const a = [], b = [], c = [], d = [], m = 12; for (let i = 0; i <= m; i++) { const u = i / m * 2 - 1, x = u * r * 1.62, e = Math.sqrt(Math.max(0, 1 - u * u)), y = s * e * r * h; a.push([x, y, r * (0.1 + 0.42 * e)]); b.push([x * 1.02, y + s * r * 0.12 * (0.3 + e), r * (0.12 + 0.46 * e)]); c.push([x * 1.05, y + s * r * 0.34 * (0.25 + e), r * (0.02 + 0.3 * e)]); d.push([x * 1.0, y + s * r * 0.36 * (0.25 + e), -r * 0.16 * e]); } B.surf([a, b, c, d], { two: true, angle: 50 }); };
  B.mat(TW.own('#e8dcc4', 0.25, 0, 0.12, 'plain')); B.push().s(1.52, 0.72, 0.42).sphere(r).pop();
  B.mat(TW.like(g, { e: g[3] * 0.7 })); B.push().t(0, 0, r * 0.18).s(1, 1, 0.52).sphere(r * 0.6).pop(); B.mat(TW.like(M.lac2, { k: 0.4 })); B.push().t(0, 0, r * 0.36).rx(Math.PI / 2).torus(r * 0.44, r * 0.03).pop();
  B.mat(TW.own('#050404', 0.15, 0, 0, 'plain')); B.push().t(0, 0, r * 0.34).s(0.17, 0.72, 0.36).sphere(r * 0.62).pop(); B.mat(TW.own('#ffffff', 0.3, 0, 3)); B.push().t(-r * 0.17, r * 0.2, r * 0.485).s(1, 1, 0.4).sphere(r * 0.07, 0).pop();
  B.mat(M.metal); lid(1, 0.66); lid(-1, 0.6); B.push().s(1.5, 0.8, 0.3).t(0, 0, -r * 0.4).sphere(r * 1.02).pop();
  for (let i = 0; i < 7; i++) { const u = (i - 3) / 3.6, e = Math.sqrt(1 - u * u), l = r * (0.62 - Math.abs(u) * 0.2); B.sweep([[u * r * 1.62, e * r * 0.95, r * 0.2], [u * r * 1.9, e * r * 0.95 + l * 0.6, r * 0.12], [u * r * 2.3, e * r * 0.95 + l, 0]], [r * 0.09, r * 0.06, r * 0.006], { sub: 2, n: 6 }); } void C; void S;
}
