// Shadow Clan: a black-lacquered hideout with two curled roofs. Red light glows through its slits, a great throwing star turns on its mast, kunai and
// grappling ropes hang on its walls.
(c, TW) => {
  const { M, head: B, out } = c, Q = TW.files.barracks_kit(TW, B, M), { K, T, H } = Q, H2 = Math.PI / 2, own = TW.own;
  const tile = own('#1d1c22', 0.62, 0.15, 0, 'tile'), lac = own('#1c1512', 0.6, 0, 0, 'wood'), beam = own('#0f0c0b', 0.55, 0, 0, 'wood'), red = own('#ff3a2a', 0.5, 0, 1.3, 'plain'), steel = own('#a9adb3', 0.3, 1, 0, 'metal');
  HD.tol *= 1.5;
  // the lower house: dark boards between heavy posts on a stone sill
  B.mat(H.stoneD); for (let q = 0; q < 4; q++) { B.push().ry(q * H2); for (let i = 0; i < 4; i++) { B.mat(TW.dim(H.stoneD, 0.8 + ((i * 3 + q) % 4) * 0.08)); T.stone([[-0.86 + i * 0.43, 0, 0.86], [-0.43 + i * 0.43, 0, 0.86], [-0.43 + i * 0.43, 0.16, 0.84], [-0.86 + i * 0.43, 0.16, 0.84]], [0, 0, 1], 0.05, { gap: 0.012 }); } B.pop(); } B.mat(beam); T.box(0, 0.62, 0, 1.5, 1.2, 1.5, 0.02);
  for (let q = 0; q < 4; q++) { B.push().ry(q * H2); B.push().t(0, 0.64, 0.765); T.boards(1.46, 0.98, 8, lac, { dir: 'v', d: 0.05, seed: 5 + q }); B.pop();
    B.mat(beam); T.box(0.78, 0.65, 0.78, 0.15, 1.16, 0.15, 0.03); T.box(0, 0.19, 0.8, 1.6, 0.1, 0.1, 0.02); T.box(0, 1.13, 0.8, 1.6, 0.12, 0.11, 0.02); B.mat(K.brass); for (const s of [-1, 1]) { B.push().t(s * 0.74, 1.13, 0.865).rx(H2).cyl(0.045, 0.05, 0.025, 10).pop(); }
    B.pop(); }
  // the front: a wide barred slit, red light between its iron bars
  B.mat(own('#060505', 0.9, 0, 0, 'plain')); T.box(0, 0.64, 0.79, 1.0, 0.36, 0.04, 0.005); B.mat(red); for (let i = 0; i < 7; i++) { const x = (i - 3) * 0.135, h = i % 2 ? 0.1 : 0.145; B.surf([[[x, 0.645 - h, 0.82], [x, 0.645, 0.82], [x, 0.645 + h, 0.82]], [[x + 0.026, 0.645 - h, 0.822], [x + 0.034, 0.645, 0.822], [x + 0.026, 0.645 + h, 0.822]]].map((q, k) => k ? q : q.map(p => [p[0] - (p[1] === 0.645 ? 0.034 : 0.026), p[1], p[2]])), { open: true, two: true, wear: 0 }); }
  B.mat(beam); for (const y of [0.44, 0.85]) T.box(0, y, 0.82, 1.16, 0.07, 0.1, 0.015); for (const s of [-1, 1]) T.box(s * 0.53, 0.645, 0.82, 0.07, 0.42, 0.1, 0.015); B.mat(K.dark); for (const s of [-2.5, -1.5, -0.5, 0.5, 1.5, 2.5]) T.box(s * 0.135, 0.645, 0.845, 0.022, 0.36, 0.02, 0.005); B.mat(K.brass); for (const s of [-1, 1]) for (const y of [0.44, 0.85]) B.rivet([s * 0.53, y, 0.87], [s * 0.53, y, 9], 0.028);
  B.mat(K.dark); T.box(0, 0.3, 0.8, 1.3, 0.05, 0.03, 0.008);
  // side walls: a round window with a star for its lattice, kunai hung in a row; the back carries coiled rope and a grappling hook
  for (const s of [-1, 1]) { B.push().ry(s * H2); B.mat(red); B.push().t(0, 0.74, 0.795).rx(H2).cyl(0.23, 0.23, 0.01, 20).pop(); B.mat(beam); B.push().t(0, 0.74, 0.805).rx(H2).torus(0.25, 0.038).pop(); B.mat(K.dark); B.push().t(0, 0.74, 0.815).rx(H2).ry(0.4); Q.star(0.25, 4, 0.018); B.pop();
    for (const x of [-0.55, -0.42, 0.42, 0.55]) { B.push().t(x, 0.92, 0.83); B.mat(H.rope); B.push().rx(H2).torus(0.022, 0.007).pop(); B.mat(K.woodD); B.push().t(0, -0.085, 0).cyl(0.014, 0.014, 0.12, 6).pop(); B.mat(steel); B.surf([[[0.012, -0.14, 0], [0, -0.14, 0.012], [-0.012, -0.14, 0], [0, -0.14, -0.012]], [[0.045, -0.2, 0], [0, -0.2, 0.014], [-0.045, -0.2, 0], [0, -0.2, -0.014]], [[0, -0.4, 0], [0, -0.4, 0], [0, -0.4, 0], [0, -0.4, 0]]], { close: true, open: true, angle: 20 }); B.pop(); } B.pop(); }
  B.push().ry(Math.PI); B.mat(H.rope); for (let i = 0; i < 3; i++) B.push().t(0.02 * i, 0.66 - i * 0.02, 0.83 + i * 0.022).rx(H2 + 0.08 * i).torus(0.19 + 0.012 * i, 0.02).pop(); B.sweep([[0.18, 0.62, 0.85], [0.3, 0.86, 0.86], [0.42, 0.9, 0.86], [0.46, 0.66, 0.86]], 0.018, { n: 6 }); B.mat(steel); for (let i = 0; i < 3; i++) { B.push().t(0.46, 0.66, 0.86).ry(i * 2.09); K.horn([0, -0.12, 0], [0, -1, 0.35], 0.17, 0.018, 0.9, [0, 1, 0.6]); B.pop(); } B.push().t(0.46, 0.6, 0.86).cyl(0.018, 0.022, 0.16, 8).pop(); B.pop();
  const R = { fin: tile, end: K.dark, ridge: own('#25232a', 0.5, 0.3, 0, 'tile'), trim: K.brass, fascia: beam, soffit: beam };
  T.roof({ ...R, ex: 1.12, tx: 0.56, y: 1.24, h: 0.38, lift: 0.26, wall: 0.8, rafter: beam, cols: 9, rows: 3 });
  // the upper storey: red light behind a lattice all round
  B.mat(red); T.box(0, 1.76, 0, 0.93, 0.2, 0.93, 0.01); B.mat(beam); T.box(0, 1.62, 0, 1.04, 0.1, 1.04, 0.02); T.box(0, 1.89, 0, 1.04, 0.09, 1.04, 0.02); for (let q = 0; q < 4; q++) { B.push().ry(q * H2); T.box(0.48, 1.75, 0.48, 0.11, 0.3, 0.11, 0.02); for (let i = -3; i <= 3; i++) T.box(i * 0.115, 1.75, 0.475, 0.035, 0.22, 0.03, 0.006); B.pop(); }
  T.roof({ ...R, ex: 0.88, tx: 0.13, y: 1.94, h: 0.56, lift: 0.26, wall: 0.5, cols: 7, rows: 3, pitch: 0.55 });
  // the mast and the turning star
  B.mat(K.dark); B.push().t(0, 2.5, 0); B.revolve(HD.fillet([[0, 0], [0.2, 0], [0.17, 0.1], [0.07, 0.15], [0.05, 0.3], [0.05, 0.62], [0.08, 0.68], [0, 0.74]], 0.02), 14, { angle: 50 }); B.pop(); B.mat(K.brass); for (const y of [2.62, 2.78, 3.0]) B.push().t(0, y, 0).torus(y < 2.7 ? 0.13 : 0.075, 0.02).pop();
  B.push().t(0, 2.89, 0); B.spin(0, 0, 0, 0, 1, 0, 0, 2.5); B.mat(steel); Q.star(0.66, 4, 0.04, { ring: K.brass }); B.nospin(); B.pop();
  // the clan's scarf caught on the mast
  T.cloth(-0.2, 2.72, -0.12, 0.3, 0.8, 0.5, TW.like(M.cloth, { k: 0.8 }), { torn: 0.35, out: 0.5 });
  out.static = true;
}
