// Mini-Tread Ram: a toy-sized battering ram. Two belts of links, an egg-shaped boiler hull under three riveted hoops of plate, a log ram with
// a thorned iron head, curled ram's horns on its brow and one smoking stack.
(B, K, HD) => {
  const u = K.u, L = u * 2.0, th = u * 0.55, hy = th + u * 0.45;
  for (const sx of [-1, 1]) K.tread(sx * u * 0.52, L, th, u * 0.34);
  // the chassis and a bent mudguard over each belt
  B.mat(K.iron); B.push().t(0, th * 0.86, 0).box(u * 0.74, u * 0.3, L * 0.8, u * 0.1).pop();
  for (const sx of [-1, 1]) {
    B.mat(K.rust); B.sweep([[sx * u * 0.52, th * 0.62, L * 0.57], [sx * u * 0.52, th * 1.12, L * 0.44], [sx * u * 0.52, th * 1.2, L * 0.1], [sx * u * 0.52, th * 1.2, -L * 0.2], [sx * u * 0.52, th * 1.12, -L * 0.44], [sx * u * 0.52, th * 0.7, -L * 0.57]], u * 0.2, { flat: [1, 0.17], n: 14, sub: 3, wear: 1 });
    B.mat(K.brass); for (const z of [-0.3, -0.1, 0.1, 0.3]) B.rivet([sx * u * 0.62, th * 1.25, z * L], [sx * u * 0.62, th * 2, z * L], u * 0.028);
    B.mat(K.dark); for (const z of [-0.32, 0.3]) B.sweep([[sx * u * 0.3, th * 1.05, z * L], [sx * u * 0.42, th * 1.32, z * L], [sx * u * 0.5, th * 1.22, z * L]], u * 0.045, { sub: 3 });
  }
  // the hull: a boiler with cheeks for the horns and a throat the ram runs through
  B.mat(K.iron); B.sculpt([
    { b: [[0, hy, -u * 0.12], [u * 0.54, u * 0.42, u * 0.74]] },
    { b: [[0, hy + u * 0.02, u * 0.34], [u * 0.44, u * 0.36, u * 0.36]], k: u * 0.16 },
    { s: [[0, hy - u * 0.08, u * 0.4], [0, hy - u * 0.1, u * 0.78], u * 0.3, u * 0.25], k: u * 0.12, m: K.dark },
    { s: [[0, hy - u * 0.08, u * 0.6], [0, hy - u * 0.1, u * 1.0], u * 0.18, u * 0.18], cut: true, k: u * 0.03, m: K.dark },
    { b: [[u * 0.25, hy + u * 0.2, u * 0.44], [u * 0.17, u * 0.12, u * 0.18]], mir: true, k: u * 0.1 },
  ], { cell: u * 0.062 });
  // three hoops of bent plate, lapped front over back, the furnace glowing in the gaps
  B.mat(K.fire); B.push().t(0, hy + u * 0.02, -u * 0.12).s(1, 0.79, 1.3).sphere(u * 0.545).pop();
  for (const [e0, e1, out, m] of [[-74, -28, 0.02, K.rust], [-25, 7, 0.035, K.iron], [10, 40, 0.05, K.rust]]) { B.mat(m); B.shell([0, hy, -u * 0.12], [u * 0.54, u * 0.43, u * 0.74], -104, 104, e0, e1, u * 0.05, { out: u * out, rim: 0.7, rivets: [8, 2], riv: K.brass, rr: u * 0.028 }); }
  // spine thorns
  B.mat(K.spike); for (const [x, z, s] of [[0, 0.3, 0.85], [0.2, 0.02, 1], [-0.2, 0.02, 1], [0, -0.3, 1.1], [0.27, -0.42, 0.9], [-0.27, -0.42, 0.9], [0.42, -0.12, 0.8], [-0.42, -0.12, 0.8], [0, -0.68, 0.9]]) { const X = x * u, Z = z * u + u * 0.12, k = Math.sqrt(Math.max(0.05, 1 - (X / (u * 0.58)) ** 2 - (Z / (u * 0.79)) ** 2)); K.horn([X, hy + u * 0.46 * k, z * u], [x * 1.6, 1, -0.25], u * 0.27 * s, u * 0.066, 0.3); }
  // the ram: a banded log with a thorned head
  B.mat(K.wood); B.sweep([[0, hy - u * 0.08, u * 0.1], [0, hy - u * 0.1, u * 0.8], [0, hy - u * 0.12, u * 1.36]], [u * 0.16, u * 0.17, u * 0.155], { sub: 2 });
  B.mat(K.woodD); for (let i = 0; i < 7; i++) { const a = i / 7 * Math.PI * 2; B.sweep([[Math.cos(a) * u * 0.16, hy - u * 0.095 + Math.sin(a) * u * 0.16, u * 0.62], [Math.cos(a + 0.12) * u * 0.166, hy - u * 0.115 + Math.sin(a + 0.12) * u * 0.166, u * 1.22]], u * 0.014, { n: 4 }); }
  for (const z of [0.86, 1.12]) { B.mat(K.iron); B.push().t(0, hy - u * 0.11, z * u).rx(Math.PI / 2).tube(u * 0.205, u * 0.15, u * 0.09).pop(); B.mat(K.brass); for (let i = 0; i < 6; i++) { const a = i / 6 * Math.PI * 2 + 0.3, c = [Math.cos(a), Math.sin(a)]; B.rivet([c[0] * u * 0.2, hy - u * 0.11 + c[1] * u * 0.2, z * u], [c[0] * u, hy - u * 0.11 + c[1] * u, z * u], u * 0.022); } }
  K.mace(0, hy - u * 0.13, u * 1.46, u * 0.24, 11);
  // brow: burning eyes under heavy lids, and a pair of curled horns
  K.lens(u * 0.235, hy + u * 0.17, u * 0.66, u * 0.105, [0.4, 0.3, 1], { lid: 0.3 });
  for (const sx of [-1, 1]) { const c = [sx * u * 0.5, hy + u * 0.16, u * 0.26], p = []; for (let i = 0; i <= 7; i++) { const a = 1.9 - i * 0.72, r = u * (0.25 - i * 0.021); p.push([c[0] - sx * u * 0.12 + sx * i * u * 0.035, c[1] + Math.sin(a) * r, c[2] + Math.cos(a) * r]); } B.mat(K.bone); B.sweep(p, [u * 0.085, u * 0.09, u * 0.075, u * 0.05, u * 0.012], { sub: 3, n: 9 }); B.mat(K.brass); K.ball(...p[0], u * 0.1); }
  // steam: a fat pipe from the boiler to the stack; the drive gear on its axle
  K.stack(-u * 0.25, hy + u * 0.25, -u * 0.55, u * 0.085, u * 0.5);
  B.mat(K.brass); B.sweep([[-u * 0.44, hy - u * 0.05, -u * 0.35], [-u * 0.6, hy + u * 0.12, -u * 0.48], [-u * 0.52, hy + u * 0.36, -u * 0.58], [-u * 0.32, hy + u * 0.4, -u * 0.58]], u * 0.042, { sub: 4 });
  K.gear(u * 0.585, hy - u * 0.08, -u * 0.3, u * 0.19, 'x', 9, u * 0.07);
  return { key: [u * 0.12, hy + u * 0.35, -u * 0.2], ks: u * 0.42, center: hy * 0.8, box: [0, hy - u * 0.1, 0, u * 0.6, u * 0.45, L * 0.48] };
}
