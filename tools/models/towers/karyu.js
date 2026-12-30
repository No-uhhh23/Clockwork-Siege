// Vow of the Fire Dragon: a cowl of red iron over the rack, long blades thrust out above and below the tubes, a mane of living fire down the back.
(k, TW) => {
  HD.tol *= 1.35;
  const { M, gun: G, base: D } = k, U = TW.files._guns(TW), { at, VP } = U, L = U.kit(G, k);
  // a red iron cowl over the rack, three long blades thrust forward over it and two under it, a mane of fire down the back
  const Z = TW.files._war(TW, G, L), red = TW.own('#6a160f', 0.36, 0.45, 0, 'metal'); for (let i = 0; i < 4; i++) { const z = 1.25 - i * 0.36; G.mat(i % 2 ? L.dark : red); G.bent((u, v) => { const x = (u - 0.5) * (1.28 - i * 0.06); return [x, 0.78 - x * x * 0.5 + (1 - v) * 0.05, z - 0.44 * (1 - v)]; }, 10, 3, 0.04, { rim: 0.7, c: [0, -4, 0] }); G.mat(L.brass); for (const x of [-0.42, 0, 0.42]) G.rivet([x, 0.8 - x * x * 0.5, z - 0.08], [x, 9, z - 0.08], 0.035); }
  for (const [x, l] of [[-0.44, 0.85], [0, 1.15], [0.44, 0.85]]) Z.blade([[x, 0.72 - x * x * 0.4, 0.95], [x * 1.1, 0.95 - x * x * 0.4, 1.3], [x * 1.05, 0.88 - x * x * 0.4, 1.3 + l * 0.42], [x * 0.95, 0.62, 1.25 + l * 0.78]], 0.3, [1, 0, 0], { m: red, th: 0.1 }); for (const s of [-1, 1]) Z.blade([[s * 0.3, -0.6, 0.9], [s * 0.34, -0.82, 1.25], [s * 0.3, -0.72, 1.7], [s * 0.24, -0.46, 1.95]], 0.24, [1, 0, 0], { m: L.dark, th: 0.09 });
  for (const s of [-1, 1]) for (let i = 0; i < 3; i++) Z.blade([[s * 0.56, 0.5 - i * 0.26, 0.9], [s * 0.88, 0.56 - i * 0.32, 0.5], [s * 1.06, 0.72 - i * 0.4, -0.05]], 0.2, [0, 1, 0], { m: i % 2 ? red : L.brass, th: 0.06 });
  for (let i = 0; i < 5; i++) TW.flame(G, [0, 0.8, 0.95 - i * 0.28], [0, 1, -0.5], 0.85 - i * 0.07, 0.24, L.fire, { lift: 0.5 }); for (const s of [-1, 1]) Z.pipe([s * 0.4, 0.66, 0.2], [s * 0.35, 0.7, -0.75], 0.4, 0.075, 0.6);
  at(D, 0, 0.9, 0, () => VP.braziers(D, M, { n: 2, r: 2.6, off: 2 }));
}
