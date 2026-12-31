// War Hounds: the kennel of the iron hounds, a red-lacquered hall under curled tiles, three great claws of steel on either side of its gate, embers behind the bars.
(c, TW) => {
  HD.tol *= 1.5; const { M, head: B, out } = c, Q = TW.files.barracks_kit(TW, B, M), { K, T, H } = Q, H2 = Math.PI / 2, own = TW.own, eye = own('#ff9a3a', 0.4, 0, 1.6, 'plain'), dogI = own('#54565c', 0.42, 0.85, 0, 'metal'), dogD = own('#3a3b40', 0.45, 0.85, 0, 'metal'), beam = K.woodD, black = own('#080606', 0.95, 0, 0, 'plain');
  // the hall
  B.mat(H.stoneD); T.box(0, 0.06, 0, 2.1, 0.13, 1.72, 0.03); B.mat(black); T.box(0, 0.6, 0, 1.76, 0.96, 1.36, 0.01);
  for (const s of [-1, 1]) { B.push().ry(s * H2).t(0, 0.6, 0.9); T.boards(1.4, 0.94, 6, M.lac, { d: 0.05, seed: 3 + s }); B.mat(beam); T.beam([-0.62, -0.42, 0.045], [0.62, 0.42, 0.045], 0.07, 0.04, 0.012); T.beam([-0.62, 0.42, 0.045], [0.62, -0.42, 0.045], 0.07, 0.04, 0.012); B.mat(K.brass); B.push().t(0, 0, 0.07).rx(H2).cyl(0.075, 0.085, 0.04, 12).pop(); B.pop(); }
  B.push().t(0, 0.6, -0.7).ry(Math.PI); T.boards(1.8, 0.94, 6, M.lac, { d: 0.05, seed: 8 }); B.pop();
  for (const sx of [-1, 1]) { B.push().t(sx * 0.7, 0.6, 0.7); T.boards(0.42, 0.94, 3, M.lac, { d: 0.05, dir: 'v', seed: 2 + sx }); B.pop(); B.mat(beam); for (const z of [-0.72, 0.72]) { T.box(sx * 0.92, 0.6, z, 0.15, 1.0, 0.15, 0.03); } T.box(sx * 0.49, 0.6, 0.73, 0.11, 1.0, 0.13, 0.025); }
  B.mat(beam); for (const z of [-0.74, 0.74]) { T.box(0, 1.07, z, 2.04, 0.13, 0.14, 0.025); T.box(0, 0.17, z, 1.96, 0.09, 0.13, 0.02); } for (const s of [-1, 1]) T.box(s * 0.93, 1.07, 0, 0.13, 0.12, 1.6, 0.02); B.mat(K.brass); for (const z of [-0.74, 0.74]) for (const x of [-0.92, -0.49, 0.49, 0.92]) B.rivet([x, 1.07, z + Math.sign(z) * 0.07], [x, 1.07, z * 99], 0.038);
  // the gate: iron bars with spiked feet, embers behind it, a clawed bar across
  B.mat(K.ember); T.box(0, 0.24, 0.66, 0.8, 0.05, 0.04, 0.01);
  B.mat(K.steel); for (let i = -2; i <= 2; i++) { B.sweep([[i * 0.165, 1.0, 0.765], [i * 0.165, 0.3, 0.765]], 0.022, { n: 7 }); K.horn([i * 0.165, 0.3, 0.765], [0, -1, 0], 0.13, 0.034, 0); } B.mat(K.iron); for (const y of [0.42, 0.86]) T.box(0, y, 0.775, 0.92, 0.055, 0.035, 0.01); B.mat(K.brass); for (const y of [0.42, 0.86]) for (let i = -2; i <= 2; i++) B.rivet([i * 0.165, y, 0.79], [i * 0.165, y, 9], 0.022);
  // the roof, its broad cap a pedestal
  T.roof({ ex: 1.08, tx: 0.34, y: 1.14, h: 0.72, lift: 0.24, wall: 0.86, cols: 9, rows: 4, pitch: 0.5, fin: own('#2b2a30', 0.6, 0.15, 0, 'tile'), end: K.brass, ridge: own('#34333a', 0.5, 0.25, 0, 'tile'), trim: K.brass, fascia: beam, soffit: beam });
  B.mat(K.dark); T.box(0, 1.95, 0, 0.86, 0.16, 0.86, 0.035); B.mat(K.brass); T.box(0, 2.05, 0, 0.94, 0.05, 0.94, 0.015); B.mat(beam); T.box(0, 2.11, 0, 0.8, 0.08, 0.8, 0.02); for (let q = 0; q < 4; q++) { B.push().ry(q * H2); B.mat(K.brass); B.push().t(0, 1.95, 0.44).rx(H2).cyl(0.075, 0.08, 0.03, 14).pop(); B.mat(K.dark); for (let i = 0; i < 4; i++) { const a = (i - 1.5) * 0.5; B.push().t(Math.sin(a) * 0.048, 1.962 + Math.cos(a) * 0.036, 0.46).sphere(0.012).pop(); } B.push().t(0, 1.935, 0.458).s(1.2, 0.9, 0.5).sphere(0.024).pop(); B.pop(); }
  // the two guardians on their plinths, chained to the posts
  for (const s of [-1, 1]) { B.push().t(s * 1.12, 0, 1.1); B.mat(H.stone); B.revolve(HD.fillet([[0, 0], [0.36, 0], [0.36, 0.1], [0.3, 0.14], [0.28, 0.32], [0.34, 0.38], [0.34, 0.46], [0, 0.46]], 0.02), 4, { angle: 30, rot: Math.PI / 4 }); B.mat(K.brass); B.push().t(0, 0.235, 0.218).rx(H2).cyl(0.07, 0.075, 0.03, 12).pop();
    const W = TW.files._war(TW, B, K); void eye; for (const [x, h] of [[-0.14, 0.95], [0, 1.2], [0.14, 0.95]]) W.blade([[x, 0.42, -0.1], [x * 1.4, 0.42 + h * 0.45, -0.2], [x * 1.5, 0.42 + h * 0.85, 0.02], [x * 1.2, 0.42 + h, 0.34]], 0.2, [1, 0, 0], { m: x ? dogI : dogD, th: 0.08 }); B.pop(); B.mat(K.steel); K.chain([s * 1.06, 1.04, 1.06], [s * 0.96, 0.8, 0.78], 5, 0.02); }
  out.static = true;
}
