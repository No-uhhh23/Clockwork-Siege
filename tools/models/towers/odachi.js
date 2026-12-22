// Great Blades: two swords taller than a house, crossed and bound with chain over a split boulder girdled by a sacred rope, a gold crest at their
// crossing, smaller blades of the fallen driven into the rock around them.
(c, TW) => {
  const { M, head: B, out } = c, X = window.__ksx, { TAU, mulberry32, lerp } = X, K = window.__ks.B16.towerKit(B, M), T = TW.shapes(B), H = TW.H, H2 = Math.PI / 2, A = TW.files.lib_arms(B, TW), rn = mulberry32(12); HD.tol *= 1.2;
  // the rock: three pieces broken by the blow, moss in the seams
  B.mat(TW.dim(H.stoneD, 0.6)); B.revolve(HD.fillet([[0, 0], [1.1, 0], [1.06, 0.12], [0.92, 0.17], [0, 0.17]], 0.04), 26, { angle: 44 }); for (let i = 0; i < 9; i++) { const a = i / 9 * TAU + 0.2; B.mat(TW.dim(i % 2 ? H.stone : H.stoneD, 0.75 + rn() * 0.2)); T.boulder(Math.sin(a) * 0.93, 0.16, Math.cos(a) * 0.93, 0.13 + rn() * 0.09, 1.2, 0.8, 1, i + 40); }
  for (const [x, z, r, sx, sy, sz, sd] of [[-0.3, 0.02, 0.5, 1.05, 0.98, 1.2, 5], [0.34, 0.08, 0.46, 0.95, 1.05, 1.15, 9], [0.02, -0.36, 0.46, 1.25, 0.86, 0.9, 14]]) { B.mat(TW.dim(H.stoneD, 0.95)); T.boulder(x, 0.36, z, r, sx, sy, sz, sd); } B.mat(H.moss); for (const [x, y, z] of [[0.02, 0.6, 0.46], [-0.52, 0.66, -0.2], [0.55, 0.62, -0.24], [0.1, 0.6, -0.62]]) B.push().t(x, y, z).s(1.4, 0.4, 1).sphere(0.12).pop();
  { const P = []; for (let i = 0; i < 12; i++) { const a = i / 12 * TAU; P.push([Math.sin(a) * 0.86, 0.45 + 0.03 * Math.sin(a * 3), Math.cos(a) * 0.76]); } A.rope(P, 0.085, { loop: true, n: 44, twist: 16, papers: [[0.04, 0.3], [0.21, 0.28], [0.36, 0.28], [0.55, 0.28], [0.7, 0.28], [0.87, 0.3]] }); }
  // the two great swords
  for (const s of [-1, 1]) { B.push().t(-s * 0.13, 1.18, s * 0.075).rz(-s * 0.4); if (s > 0) B.ry(Math.PI); A.katana(2.85, 0.28, { grip: 0.7, curve: 0.11, th: 0.09, guard: 0.27, groove: TW.like(M.lac, { k: 0.6 }), wrap: s > 0 ? A.red : A.cord, turns: 6 }); B.pop(); }
  // bound where they cross: chain, a crest, a tassel
  { const P = Array.from({ length: 12 }, (_, i) => { const a = i / 12 * TAU; return [Math.sin(a) * 0.27, 1.5 + Math.sin(a) * 0.05, Math.cos(a) * 0.17]; }); A.rope(P, 0.075, { loop: true, n: 24, twist: 6, mat: TW.dim(A.red, 1.1) }); }
  B.mat(A.gold); B.push().t(0, 1.5, 0.25).rx(H2); B.revolve(HD.fillet([[0, -0.03], [0.2, -0.03], [0.22, 0.01], [0.18, 0.05], [0.15, 0.03], [0, 0.03]], 0.012), 24, { angle: 40 }); A.tomoe(0.14, TW.like(M.lac, { k: 0.8 }), 0.045); B.pop(); B.push().t(0, 1.27, 0.26); A.band(0, 0.03, 0.03); A.tuft(0, 0.075, 0.34, M.cloth); B.pop();
  // chains down to rings in the rock
  for (const [x, z] of [[-0.86, 0.5], [0.86, 0.5], [0, -0.95]]) { const p = [Math.sign(x) * 0.2, 1.42, Math.sign(z) * 0.12], q = [x, 0.22, z], m = [(p[0] + q[0]) / 2, 0.7, (p[2] + q[2]) / 2]; B.mat(K.dark); K.chain(p, m, 5, 0.026); K.chain(m, q, 4, 0.026); B.mat(K.rust); B.push().t(...q).rx(H2).torus(0.07, 0.022).pop(); }
  // the lesser blades, driven in point first
  for (const [x, z, a, b, l] of [[-0.95, 0.1, 0.22, 0.05, 0.85], [0.98, 0.2, -0.26, 0.1, 0.8], [0.45, 0.86, -0.1, 0.24, 0.75], [-0.5, -0.92, 0.12, -0.22, 0.9], [0.6, -0.85, -0.2, -0.18, 0.8]]) { B.push().t(x, 0.14 + l, z).rz(a).rx(b).rx(Math.PI).ry(rn() * 1.2); A.katana(l, 0.085, { grip: 0.32, curve: 0.05, guard: 0.09, blade: K.steel, wrap: rn() > 0.5 ? A.red : A.cord, turns: 4 }); B.pop(); }
  out.static = true;
}
