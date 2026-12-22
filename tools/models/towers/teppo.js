// Volley Line: a loopholed gun-house: iron-shod timber and lacquered boards, matchlocks levelled from every loophole under propped shutters, a
// deep tiled roof with gilded fish on its ridge, a powder flue, black field banners.
(c, TW) => {
  const { M, head: B, out } = c, X = window.__ksx, { TAU } = X, K = window.__ks.B16.towerKit(B, M), T = TW.shapes(B), H = TW.H, H2 = Math.PI / 2, A = TW.files.lib_arms(B, TW), lac = TW.like(M.lac, { k: 0.75, r: 0.42, cls: 'wood' }), tile = TW.like(M.iron, { cls: 'tile', m: 0.2, r: 0.5 }), soot = TW.own('#17120f', 0.9, 0, 0, 'cloth'), hole = TW.own('#080605', 0.95, 0, 0, 'plain'); HD.tol *= 1.3;
  const W = 1.04; B.mat(K.dark); T.box(0, 0.09, 0, 2.3, 0.18, 2.3, 0.04); B.mat(hole); T.box(0, 0.66, 0, W * 2 - 0.14, 1.0, W * 2 - 0.14, 0.02);
  for (let q = 0; q < 4; q++) { B.push().ry(q * H2);
    B.push().t(0, 0.35, W - 0.02); T.boards(W * 2, 0.36, 3, lac, { d: 0.07, seed: 20 + q }); B.pop(); B.push().t(0, 0.99, W - 0.02); T.boards(W * 2, 0.3, 2, lac, { d: 0.07, seed: 30 + q }); B.pop();
    B.mat(H.woodD); T.box(0, 0.54, W + 0.01, W * 2 + 0.08, 0.075, 0.13, 0.015).box(0, 0.83, W + 0.01, W * 2 + 0.08, 0.06, 0.13, 0.015).box(0, 1.16, W, W * 2 + 0.16, 0.12, 0.15, 0.02).box(W, 0.66, W, 0.17, 1.04, 0.17, 0.025);
    const xs = q % 2 ? [-0.5, 0.5] : [-0.68, 0, 0.68]; const ps = q % 2 ? [0] : [-0.34, 0.34]; for (const x of ps) T.box(x, 0.66, W + 0.005, 0.1, 1.0, 0.12, 0.015);
    B.mat(K.iron); for (const y of [0.22, 1.1]) T.box(W, y, W, 0.2, 0.1, 0.2, 0.02); B.mat(K.brass); for (const x of [...ps, -0.9, 0.9]) for (const y of [0.3, 1.03]) B.rivet([x, y, W + (Math.abs(x) > 0.8 ? 0.015 : 0.065)], [x, y, 9], 0.024);
    for (const x of xs) {
      // the shutter propped open over its loophole, then the gun
      B.push().t(x, 0.86, W + 0.08).rx(-1.02).t(0, -0.14, 0); T.boards(0.42, 0.27, 2, H.wood, { d: 0.035, seed: 7 + q }); B.mat(K.dark); for (const s of [-1, 1]) T.box(s * 0.14, 0, 0.022, 0.04, 0.27, 0.02, 0.005); B.pop();
      const dy = 0.02 * Math.sin(x * 9 + q); B.push().t(x + 0.02, 0.665, W - 0.1).rx(-0.03 + dy).ry(dy * 2); B.mat(H.wood); T.box(0, -0.03, 0.12, 0.075, 0.07, 0.62, 0.02); T.barrel(0.036, 0, 0.68, { mat: K.dark, band: A.gold, oct: true, flare: 1.4, bore: 0.55, bands: [0.55], bw: 0.03, knob: false }); B.mat(K.steel); T.box(0, 0.045, 0.6, 0.012, 0.03, 0.03, 0.003); B.mat(K.eye); B.push().t(0.045, 0.035, 0.2).sphere(0.014).pop(); B.pop(); }
    B.pop(); }
  // the roof, twice stepped like a keep's, gilded fish facing each other on the ridge
  T.roof({ ex: 1.36, tx: 0.5, y: 1.2, h: 0.46, lift: 0.17, pitch: 0.4, cols: 11, rows: 3, fin: tile, ridge: TW.dim(tile, 0.8), end: A.gold, trim: A.gold, fascia: H.woodD, soffit: H.woodD, wall: 1.05, th: 0.042 });
  B.mat(lac); T.box(0, 1.72, 0, 0.98, 0.14, 0.72, 0.02); T.gable({ lx: 0.64, hz: 0.56, y: 1.74, h: 0.33, fin: tile, ridge: TW.dim(tile, 0.8), fascia: A.gold, soffit: H.woodD, rows: 3, cols: 9, th: 0.034, lift: 0.05, trim: A.gold });
  for (const s of [-1, 1]) { B.mat(lac); B.push().t(s * 0.5, 1.87, 0).ry(s * H2).extrude([[-0.44, -0.13], [0.44, -0.13], [0, 0.2]], 0.04).pop(); B.mat(A.gold); B.push().t(s * 0.535, 1.86, 0).rz(-s * H2); B.revolve(HD.fillet([[0.1, 0], [0.095, 0.03], [0.06, 0.04], [0, 0.03]], 0.01), 14, { open: true }); B.pop();
    // the fish: head down on the ridge, tail thrown up
    B.sweep([[s * 0.46, 2.12, 0], [s * 0.6, 2.17, 0], [s * 0.66, 2.3, 0], [s * 0.58, 2.45, 0], [s * 0.5, 2.56, 0]], [0.055, 0.085, 0.075, 0.045, 0.02], { sub: 4, n: 9, flat: [0.8, 1.1], up: [0, 0, 1] }); for (const [d, l] of [[[s * -0.55, 1, 0.12], 0.2], [[s * 0.25, 1, -0.1], 0.22], [[s * 0.9, 0.7, 0.05], 0.16]]) K.leaf([s * 0.52, 2.53, 0], d, [0, 0, 1], l, 0.09, 0.02, 0, { n: 6, st: 5 }); for (let i = 0; i < 4; i++) K.leaf([s * (0.66 + 0.04 * Math.sin(i)), 2.2 + i * 0.07, 0], [s * 0.9, 0.5 + i * 0.12, 0], [0, 0, 1], 0.11, 0.06, 0.018, 0, { n: 6, st: 4 }); for (const z of [-1, 1]) K.leaf([s * 0.6, 2.22, z * 0.06], [s * 0.1, 0.5, z], [s, 0, 0], 0.13, 0.08, 0.016, 0, { n: 6, st: 4 }); B.mat(K.eye); for (const z of [-1, 1]) B.push().t(s * 0.51, 2.17, z * 0.06).sphere(0.015).pop(); }
  // the flue, with a cap and stays
  K.stack(0.74, 1.28, -0.66, 0.15, 1.02); B.mat(K.dark); for (const [x, z] of [[0.5, -0.78], [0.95, -0.45]]) B.sweep([[0.74, 1.95, -0.66], [x, 1.52, z]], 0.014, { n: 5 });
  for (const s of [-1, 1]) K.banner(s * 1.24, 0, 1.24, 2.6, 0.5, soot);
  out.static = true;
}
