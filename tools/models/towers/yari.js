// Spear Corps: a war-wheel of eight spears turning on a geared iron mast, a lashed rack of pikes behind it, a great cross-bladed spear on top.
(c, TW) => {
  const { M, head: B, out } = c, X = window.__ksx, { TAU } = X, K = window.__ks.B16.towerKit(B, M), T = TW.shapes(B), A = TW.files.lib_arms(B, TW), H = TW.H; HD.tol *= 1.4;
  T.turntable(1.06, 0.17, K.dark, K.brass, { studs: 16, sr: 0.032 });
  // the mast: a cast foot, a fluted shaft, collars, a pinion driving the wheel
  B.mat(K.iron); B.revolve(HD.fillet([[0, 0.16], [0.42, 0.16], [0.38, 0.26], [0.2, 0.36], [0.15, 0.6], [0.12, 1.44], [0.17, 1.52], [0.17, 1.58], [0, 1.58]], 0.03), 20, { angle: 44 });
  B.mat(K.dark); for (let i = 0; i < 6; i++) { const a = i / 6 * TAU, s = Math.sin(a), q = Math.cos(a); B.sweep([[s * 0.4, 0.2, q * 0.4], [s * 0.24, 0.42, q * 0.24], [s * 0.14, 0.86, q * 0.14], [s * 0.125, 1.4, q * 0.125]], [0.05, 0.045, 0.03, 0.02], { sub: 2, n: 6 }); }
  B.mat(K.brass); for (const [y, r] of [[0.62, 0.17], [1.12, 0.155], [1.4, 0.15]]) B.push().t(0, y, 0).torus(r, 0.03).pop();
  K.tgear(0.46, 1.5, 0.26, 0.2, 'y', -1.1, K.rust, 0.07); B.mat(K.dark); T.log([0.46, 0.15, 0.26], [0.46, 1.6, 0.26], 0.035, 0.03, { n: 8, rough: 0 }); B.mat(K.brass); B.push().t(0.46, 1.62, 0.26).sphere(0.05).pop();
  // the wheel
  B.spin(0, 0, 0, 0, 1, 0, 0, 0.45);
  B.mat(K.brass).push().t(0, 1.52, 0).gear(0.36, 0.28, 16, 0.08, 0).pop();
  B.mat(K.iron); B.push().t(0, 1.75, 0); B.revolve(HD.fillet([[0, -0.15], [0.2, -0.15], [0.3, -0.08], [0.33, 0], [0.3, 0.08], [0.2, 0.16], [0, 0.2]], 0.03), 24, { angle: 44 }); B.pop();
  B.mat(K.dark); B.push().t(0, 1.835, 0); { const n = 56, r = (k, y) => Array.from({ length: n }, (_, i) => { const a = i / n * TAU; return [Math.cos(a) * k, y, Math.sin(a) * k]; }); B.surf([r(0.9, -0.035), r(0.9, 0.035), r(1.0, 0.035), r(1.0, -0.035)].reverse(), { close: true, loop: true, angle: 30 }); } B.pop();
  for (let i = 0; i < 8; i++) { const a = i / 8 * TAU, s = Math.sin(a), q = Math.cos(a);
    A.spear([s * 0.22, 1.735, q * 0.22], [s, 0.115, q], 1.14, { r: 0.036, wood: H.woodD, l: 0.46, w: 0.17, tassel: M.cloth, tl: 0.24, bands: [0.12] });
    B.mat(K.brass); B.push().t(s * 0.95, 1.82, q * 0.95).ry(a); T.slab(0.12, 0.13, 0.14, 0.03); B.pop();
    const b = a + TAU / 16, u = Math.sin(b), v = Math.cos(b); B.mat(K.brass); B.rivet([u * 0.95, 1.868, v * 0.95], [u * 0.95, 3, v * 0.95], 0.03);
    B.mat(K.rust); B.sweep([[s * 0.28, 1.66, q * 0.28], [s * 0.5, 1.6, q * 0.5], [s * 0.86, 1.79, q * 0.86]], [0.03, 0.026, 0.02], { sub: 3, n: 6 }); }
  B.nospin();
  // the crowning spear
  B.mat(K.brass); B.push().t(0, 1.94, 0); B.revolve(HD.fillet([[0, -0.04], [0.15, -0.04], [0.17, 0.02], [0.08, 0.08], [0.06, 0.16], [0.11, 0.22], [0.06, 0.3], [0, 0.3]], 0.02), 16, { angle: 50 }); B.pop(); B.mat(M.cloth); for (let i = 0; i < 9; i++) { const a = i / 9 * TAU, s = Math.sin(a), q = Math.cos(a); B.sweep([[s * 0.05, 2.3, q * 0.05], [s * 0.15, 2.26, q * 0.15], [s * 0.17, 2.08 - (i % 2) * 0.05, q * 0.17]], [0.03, 0.045, 0.008], { sub: 2, n: 5, wear: 0 }); } B.push().t(0, 2.32, 0); A.head(0.7, 0.24, { kind: 'cross' }); B.pop();
  // the rack: two uprights with a lashed rail, pikes of three patterns
  for (const s of [-1, 1]) { B.mat(H.woodD); T.log([s * 0.98, 0, -0.84], [s * 1.0, 1.72, -0.9], 0.065, 0.055, { end: H.end, n: 9 }); T.log([s * 0.98, 0.05, -0.5], [s * 0.99, 0.95, -0.86], 0.04, 0.036, { n: 7 }); A.lash([s * 1.0, 1.48, -0.89], [0, 1, 0], 0.075, 3, 0.02, H.rope); }
  B.mat(H.wood); T.log([-1.16, 1.46, -0.8], [1.16, 1.5, -0.8], 0.05, 0.046, { end: H.end, n: 9 }); T.log([-1.1, 0.5, -0.76], [1.1, 0.52, -0.76], 0.045, 0.04, { end: H.end, n: 8 });
  for (let i = 0; i < 7; i++) { const x = -0.78 + i * 0.26, t = (i - 3) * 0.035; A.spear([x, 0.1, -0.86], [t, 1, -0.035], 2.12 + (i % 2) * 0.16, { r: 0.028, wood: i % 2 ? H.woodL : H.woodD, l: 0.42, w: 0.14, kind: ['leaf', 'cross', 'leaf', 'hook'][i % 4], tassel: i % 2 ? null : M.cloth, tl: 0.2, bands: [0.86], n: 6 }); A.lash([x + t * 1.4, 1.48, -0.9], [0, 1, 0], 0.036, 2, 0.013, H.rope); }
  for (const s of [-1, 1]) K.banner(s * 1.08, 0.05, 0.62, 2.45, 0.55);
  out.static = true;
}
