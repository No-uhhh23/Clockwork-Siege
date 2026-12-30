// Iron Colossus: the workshop where the great automaton is forged: a ram press over a white-hot plate, a jointed arm with tongs, while the crane on the roof
// swings an armour plate over.
(c, TW) => {
  const { M, head: B, out } = c, Q = TW.files.barracks_kit(TW, B, M), { K, T, H } = Q, H2 = Math.PI / 2, own = TW.own, hot = TW.like(K.fire, { e: K.fire[3] * 0.32 });
  HD.tol *= 1.35; 
  // the shed: a timber frame filled with boards, open to the front
  B.mat(H.stoneD); T.box(0, 0.05, 0, 2.06, 0.1, 1.86, 0.03);
  for (const sx of [-1, 1]) { B.mat(K.woodD); for (const z of [-0.85, 0, 0.85]) T.box(sx * 0.95, 0.8, z, 0.15, 1.45, 0.15, 0.03); T.box(sx * 0.95, 1.5, 0, 0.16, 0.14, 1.95, 0.03); T.box(sx * 0.95, 0.16, 0, 0.16, 0.13, 1.85, 0.03); T.box(sx * 0.96, 0.82, 0, 0.1, 0.09, 1.7, 0.02); B.push().t(sx * 0.92, 0.82, 0).ry(H2); T.boards(1.68, 1.28, 7, M.wood, { d: 0.06, seed: sx + 4 }); B.pop(); }
  B.push().t(0, 0.82, -0.84).ry(Math.PI); T.boards(1.8, 1.3, 7, M.wood, { d: 0.06, seed: 9 }); B.mat(K.woodD); T.beam([-0.85, 0.22, 0.05], [0.85, 0.6, 0.05], 0.09, 0.06, 0.015); T.box(0, 1.5 - 0.82, 0.02, 1.95, 0.14, 0.16, 0.03); B.pop();
  B.mat(K.woodD); T.box(0, 1.5, 0.87, 2.0, 0.17, 0.17, 0.035); T.box(0, 0.17, 0.87, 1.9, 0.16, 0.16, 0.03); for (const s of [-1, 1]) T.beam([s * 0.88, 1.12, 0.87], [s * 0.6, 1.44, 0.87], 0.1, 0.1, 0.02);
  B.mat(K.iron); for (const sx of [-1, 1]) for (const [y, z] of [[1.5, 0.87], [0.17, 0.87], [1.5, -0.86], [0.17, -0.86]]) { B.push().t(sx * 0.96, y, z); T.slab(0.2, 0.21, 0.21, 0.025); B.pop(); B.mat(K.brass); B.rivet([sx * 0.96, y, z + Math.sign(z) * 0.105], [sx * 0.96, y, z * 9], 0.04); B.rivet([sx * 1.06, y, z], [sx * 9, y, z], 0.04); B.mat(K.iron); }
  // the dark at the back of the shed (a lit window behind the ram, between two round joints, looked back at you)
  B.mat(own('#0b0706', 0.95, 0, 0, 'plain')); T.box(0, 0.8, -0.74, 1.74, 1.3, 0.05, 0.01); void 0;
  // the forge press: a great ram coming down on a white-hot plate, a jointed iron arm holding it with its tongs, the gears that drive it on the other side (one arm: two made a face with the fire). A machine, no figure (Noah: no faces)
  { const W = TW.files._war(TW, B, K); B.mat(K.dark); T.box(0, 0.2, 0.28, 0.86, 0.22, 0.62, 0.04); B.mat(K.iron); T.box(0, 0.38, 0.28, 0.6, 0.16, 0.46, 0.04); B.mat(K.fire); T.box(0, 0.49, 0.28, 0.46, 0.06, 0.32, 0.02);
    B.mat(K.iron); T.box(0, 0.9, 0.28, 0.58, 0.2, 0.46, 0.05); B.mat(K.spike); T.box(0, 0.775, 0.28, 0.44, 0.07, 0.34, 0.015); B.mat(K.steel); T.log([0, 0.98, 0.28], [0, 1.5, 0.28], 0.11, 0.11, { n: 16, rough: 0 }); B.mat(K.dark); T.log([0, 1.22, 0.28], [0, 1.52, 0.28], 0.19, 0.19, { n: 18, rough: 0 }); B.mat(K.brass); B.push().t(0, 1.23, 0.28).torus(0.19, 0.026).pop();
    for (const s of [-1, 1]) { B.mat(K.iron); T.box(s * 0.4, 0.86, 0.1, 0.09, 1.2, 0.14, 0.02); W.piston([s * 0.52, 0.2, 0.1], [s * 0.3, 0.92, 0.2], 0.05);
      if (s < 0) { K.tgear(-0.7, 0.62, 0.3, 0.4, 'x', 1.4, K.brass, 0.1); K.tgear(-0.7, 1.12, 0.02, 0.2, 'x', -2.8, K.iron, 0.09); continue; }
      B.mat(K.dark); T.log([s * 0.74, 0.12, 0.42], [s * 0.74, 0.5, 0.42], 0.12, 0.1, { n: 14, rough: 0 }); B.mat(K.rust); B.sweep([[s * 0.74, 0.5, 0.42], [s * 0.78, 0.82, 0.5], [s * 0.66, 1.0, 0.62]], [0.085, 0.07, 0.06], { sub: 3, n: 9 }); B.sweep([[s * 0.66, 1.0, 0.62], [s * 0.5, 0.86, 0.72], [s * 0.4, 0.62, 0.6]], [0.06, 0.05, 0.04], { sub: 3, n: 9 }); B.mat(K.dark); for (const p of [[s * 0.74, 0.5, 0.42], [s * 0.66, 1.0, 0.62]]) B.push().t(...p).rx(H2).cyl(0.1, 0.1, 0.16, 14).pop();
      for (const e of [-1, 1]) W.blade([[s * 0.4, 0.62, 0.6 + e * 0.02], [s * 0.36, 0.56, 0.6 + e * 0.1], [s * 0.2, 0.52, 0.52 + e * 0.04]], 0.07, [0, 1, 0], { th: 0.03, st: 5 }); }
    T.fire && TW.flame(B, [0, 0.5, 0.3], [0, 1, 0.5], 0.42, 0.2, K.fire); }
  // a low roof of iron sheets, seamed and riveted
  { const W = 1.1, D = 1.02, y = 1.58; B.mat(K.dark); T.box(0, y + 0.02, 0, W * 2, 0.07, D * 2, 0.02); for (let i = 0; i < 6; i++) { const x0 = -W + i * W / 3, x1 = x0 + W / 3; B.mat(TW.dim(i % 3 === 1 ? K.rust : K.iron, 0.85 + (i * 5 % 3) * 0.12)); const pr = [[0.05, D + 0.03], [0.09, D + 0.03], [0.19, 0.7], [0.24, 0.4], [0.27, 0], [0.24, -0.4], [0.19, -0.7], [0.09, -D - 0.03], [0.05, -D - 0.03]], sec = (x) => pr.map(([h, z]) => [x, y + h, z]); B.surf([pr.map(() => [x0, y + 0.1, 0]), sec(x0), sec(x1 - 0.02), pr.map(() => [x1 - 0.02, y + 0.1, 0])], { close: true, angle: 30 }); }
    B.mat(K.dark); for (let i = 0; i <= 6; i++) { const x = -W + i * W / 3 - (i ? 0.01 : 0); B.sweep([[x, y + 0.08, D + 0.04], [x, y + 0.255, 0.4], [x, y + 0.285, 0], [x, y + 0.255, -0.4], [x, y + 0.08, -D - 0.04]], 0.028, { sub: 1, n: 6 }); }
    B.mat(K.brass); for (const s of [-1, 1]) for (let i = 0; i < 12; i++) { const x = -W + 0.09 + i * 0.184; B.rivet([x, y + 0.02, s * (D + 0.0)], [x, y + 0.02, s * 9], 0.026); } }
  // the chimney: a riveted boiler stack with a hat and heat in its throat
  B.push().t(-0.6, 1.72, -0.4); B.mat(K.iron); B.revolve(HD.fillet([[0, 0], [0.27, 0], [0.25, 0.12], [0.205, 0.18], [0.185, 0.66], [0.25, 0.74], [0.26, 0.86], [0.2, 0.88], [0.17, 0.8], [0, 0.78]], 0.02), 20, { angle: 45 }); B.mat(K.brass); for (const y of [0.2, 0.46, 0.7]) B.push().t(0, y, 0).torus(y > 0.6 ? 0.21 : 0.2, 0.018).pop(); B.mat(hot); B.push().t(0, 0.8, 0).cyl(0.16, 0.16, 0.02, 14).pop(); B.pop();
  // the crane: a timber mast in an iron shoe, a braced jib, its pulley, chain and hook, a winch with a handle at its foot
  B.mat(K.dark); B.push().t(0.6, 1.74, 0.1).cyl(0.2, 0.24, 0.22, 16).pop(); B.mat(K.woodD); T.beam([0.6, 1.76, 0.1], [0.72, 3.0, 0.28], 0.15, 0.15, 0.025); T.beam([0.38, 2.56, -0.36], [1.02, 3.1, 0.98], 0.12, 0.13, 0.02); T.beam([0.68, 2.3, 0.18], [0.92, 2.92, 0.72], 0.085, 0.085, 0.015); B.mat(K.iron); T.beam([0.68, 2.72, 0.17], [0.76, 2.98, 0.33], 0.2, 0.18, 0.03);
  B.mat(K.steel); B.sweep([[0.4, 2.63, -0.33], [0.6, 2.0, -0.1]], 0.014, { n: 5 }); B.mat(K.brass); B.push().t(1.02, 3.08, 0.98).rz(H2 + 0.42).ry(0).cyl(0.13, 0.13, 0.07, 16).pop(); B.mat(K.dark); B.push().t(1.02, 3.08, 0.98).rz(H2 + 0.42).cyl(0.05, 0.05, 0.16, 8).pop();
  B.mat(K.steel); K.chain([1.02, 2.98, 1.06], [1.02, 2.42, 1.06], 7, 0.024); Q.hook(1.02, 2.42, 1.06, 0.3);
  // what it lifts: the colossus' shoulder plate
  B.push().t(1.02, 1.93, 1.06).ry(0.5); B.mat(K.steel); for (const s of [-1, 1]) B.sweep([[0, 0.24, 0], [s * 0.17, 0.05, 0]], 0.012, { n: 5 }); B.mat(K.rust); B.shell([0, -0.22, 0], [0.27, 0.3, 0.24], -88, 88, -62, 62, 0.03, { rim: 0.8, rivets: [5, 3], riv: K.brass, rr: 0.02 }); B.pop();
  B.push().t(0.15, 1.98, -0.42); B.mat(K.woodD); for (const s of [-1, 1]) T.box(s * 0.26, -0.03, 0, 0.06, 0.28, 0.22, 0.015); B.mat(H.rope); B.push().rz(H2).cyl(0.095, 0.095, 0.44, 14).pop(); for (let i = 0; i < 6; i++) B.push().t(-0.19 + i * 0.076, 0, 0).rz(H2).torus(0.095, 0.02).pop(); B.mat(K.steel); B.sweep([[0.26, 0, 0], [0.38, 0, 0], [0.4, 0.15, 0.05]], 0.018, { sub: 1, n: 6 }); B.pop();
  // gears on both flanks, meshing
  K.tgear(-1.07, 0.9, 0.24, 0.5, 'x', 1.0, K.brass, 0.09); K.tgear(-1.07, 1.24, -0.45, 0.29, 'x', -1.72, K.rust, 0.09); K.tgear(1.07, 0.86, -0.36, 0.42, 'x', 1.2, K.brass, 0.09); K.tgear(1.07, 1.22, 0.1, 0.18, 'x', -2.8, K.iron, 0.08);
  out.static = true;
}
