// Railgunners: a humming generator with a coiled spine, and on it two long rails bound in brass and blue fire, a bolt of light hanging between them.
(c, TW) => {
  HD.tol *= 1.7; const { M, head: B, out } = c, Q = TW.files.barracks_kit(TW, B, M), { K, T, H } = Q, own = TW.own, TAU = Math.PI * 2, H2 = Math.PI / 2;
  const gm = own('#33302e', 0.38, 0.9, 0, 'metal'), gd = own('#1d1a19', 0.42, 0.9, 0, 'metal'), copper = own('#8a4a28', 0.34, 1, 0, 'metal'), blue = own('#2f9fe0', 0.4, 0, 0.9, 'plain'), pale = own('#5ad8ff', 0.4, 0, 1.6, 'plain'), white = own('#c8f4ff', 0.4, 0, 2.4, 'plain');
  Q.deck(2.0, 0.0, 9); Q.bags({ r: 0.95, n: 11, y: 0.14, seed: 21 });
  B.push().t(0, 0.15, 0); T.turntable(0.52, 0.15, gd, K.brass, { studs: 12, sr: 0.026 }); B.pop();
  // the generator: a rounded iron case, a window on the charge inside it, brass corners, bolted lid
  B.mat(gm); B.push().t(0, 0.66, 0); B.box(0.68, 0.74, 0.62, 0.09); B.pop(); B.mat(K.brass); for (const y of [0.36, 0.95]) for (const [x, z, w, d] of [[0, 0.315, 0.6, 0.025], [0, -0.315, 0.6, 0.025], [0.345, 0, 0.025, 0.54], [-0.345, 0, 0.025, 0.54]]) T.box(x, y, z, w, 0.05, d, 0.008);
  B.mat(gd); B.push().t(0, 0.66, 0.31).rx(H2); B.revolve(HD.fillet([[0.15, 0], [0.21, 0], [0.21, 0.05], [0.15, 0.06], [0.15, 0]], 0.012, 1), 24, { open: true, angle: 40 }); B.pop(); B.mat(blue); B.push().t(0, 0.66, 0.318).rx(H2).cyl(0.155, 0.155, 0.012, 22).pop(); B.mat(white); B.sweep([[-0.1, 0.74, 0.335], [-0.02, 0.69, 0.335], [-0.05, 0.64, 0.335], [0.09, 0.57, 0.335]], 0.013, { sub: 1, n: 5, wear: 0 }); B.mat(K.brass); for (let i = 0; i < 8; i++) { const a = i / 8 * TAU; B.rivet([Math.cos(a) * 0.182, 0.66 + Math.sin(a) * 0.182, 0.366], [Math.cos(a) * 0.182, 0.66 + Math.sin(a) * 0.182, 9], 0.018); }
  // copper-wound jars on both flanks with glass tops
  for (const s of [-1, 1]) for (const z of [-0.17, 0.17]) { B.push().t(s * 0.47, 0.3, z); B.mat(gd); B.revolve(HD.fillet([[0, 0], [0.115, 0], [0.115, 0.08], [0.08, 0.1], [0.08, 0.5], [0.105, 0.52], [0.105, 0.58], [0, 0.58]], 0.012, 1), 16, { angle: 40 }); B.mat(copper); for (let i = 0; i < 8; i++) B.push().t(0, 0.13 + i * 0.047, 0).torus(0.092, 0.023, 12, 5).pop(); B.mat(pale); B.push().t(0, 0.62, 0).s(1, 1.2, 1).sphere(0.062).pop(); B.mat(K.brass); B.push().t(0, 0.7, 0).cyl(0.03, 0.045, 0.04, 8).pop(); B.sweep([[0, 0.7, 0], [-s * 0.08, 0.84, 0], [-s * 0.25, 0.86, -z * 0.4]], 0.016, { sub: 3, n: 6 }); B.pop(); }
  // a dynamo wheel at the back
  K.tgear(0, 0.68, -0.4, 0.25, 'z', 2.2, K.brass, 0.07); B.mat(copper); B.push().t(0, 0.68, -0.34).rx(H2).torus(0.27, 0.035).pop();
  // the cradle and the rails, tilted up over the wall
  B.mat(gm); for (const s of [-1, 1]) { B.sweep([[s * 0.22, 1.0, -0.05], [s * 0.3, 1.18, -0.02], [s * 0.29, 1.4, 0.06]], [0.09, 0.07, 0.07], { sub: 3, n: 9, flat: [0.8, 1.3] }); B.mat(K.brass); B.push().t(s * 0.3, 1.38, 0.05).rz(H2).cyl(0.1, 0.1, 0.1, 16).pop(); B.mat(gm); }
  B.push().t(0, 1.38, 0.05).rx(-0.78);
  for (const s of [-1, 1]) { B.mat(gd); { const sec = [[-0.52, 0.05, 0.1], [-0.42, 0.065, 0.13], [0.5, 0.055, 0.11], [1.25, 0.045, 0.08], [1.5, 0.036, 0.055], [1.62, 0.012, 0.02]], ring = ([z, w, h]) => [[-w, -h * 0.6], [-w * 0.5, -h], [w * 0.5, -h], [w, -h * 0.6], [w, h * 0.6], [w * 0.5, h], [-w * 0.5, h], [-w, h * 0.6]].map(([x, y]) => [s * 0.15 + x, y, z]), cp = (q) => ring(q).map(() => [s * 0.15, 0, q[0]]); B.surf([cp(sec[0]), ...sec.map(ring), cp(sec[5])], { close: true, angle: 28 }); }
    B.mat(copper); T.box(s * 0.098, 0, 0.42, 0.018, 0.09, 1.7, 0.005); B.mat(pale); T.box(s * 0.088, 0, 0.45, 0.01, 0.03, 1.7, 0.003); B.mat(K.brass); for (let i = 0; i < 4; i++) B.rivet([s * 0.212 - s * i * 0.006, 0, -0.3 + i * 0.36 + 0.09], [s * 9, 0, -0.3 + i * 0.36], 0.03); }
  // five field coils: a dark iron hoop, copper windings, a burning ring inside; shrinking toward the muzzle
  for (let k = 0; k < 5; k++) { const z = -0.22 + k * 0.33, r = 0.285 - k * 0.018; B.push().t(0, 0, z).rx(H2); B.mat(gm); B.revolve(HD.fillet([[r, -0.045], [r + 0.045, -0.045], [r + 0.045, 0.045], [r, 0.045], [r, -0.045]], 0.012, 1), 28, { open: true, angle: 40 }); B.mat(pale); B.push().torus(r - 0.006, 0.02).pop(); B.mat(K.brass); for (let i = 0; i < 4; i++) { const a = i * H2 + H2 / 2; B.push().ry(a).t(r + 0.04, 0, 0); T.slab(0.055, 0.12, 0.1, 0.012); B.pop(); } B.pop(); }
  // the breech block, its cables, the slug of light floating between the rails
  B.mat(gm); T.box(0, 0, -0.56, 0.44, 0.32, 0.22, 0.04); B.mat(K.brass); B.push().t(0, 0, -0.7).rx(H2).cyl(0.1, 0.12, 0.08, 16).pop(); B.mat(blue); B.push().t(0, 0, -0.745).rx(H2).cyl(0.065, 0.065, 0.012, 12).pop(); B.mat(white); B.sweep([[0, 0, 0.1], [0, 0, 0.35], [0, 0, 0.75]], [0.012, 0.045, 0.004], { sub: 3, n: 8, wear: 0 });
  for (let i = 0; i < 3; i++) { const P = []; for (let q = 0; q <= 5; q++) P.push([(q % 2 ? 1 : -1) * 0.075 * (q > 0 && q < 5 ? 0.6 : 1), Math.sin(q * 3 + i) * 0.03, 0.62 + i * 0.32 + q * 0.03]); B.sweep(P, 0.011, { sub: 1, n: 5, wear: 0 }); } B.pop();
  B.mat(gd); for (const s of [-1, 1]) for (const k of [0, 1]) B.sweep([[s * (0.12 + k * 0.1), 0.95, -0.3], [s * (0.2 + k * 0.14), 0.92, -0.56 - k * 0.06], [s * (0.18 + k * 0.1), 0.86, -0.62], [s * (0.1 + k * 0.05), 0.98, -0.42]], 0.028, { sub: 4, n: 7 });
  for (const s of [-1, 1]) Q.banner(s * 1.1, -1.0, 2.6, 0.48);
  out.static = true;
}
