// Siege Beetle: an iron stag beetle. Long polished wing cases, a wide battering collar, and two great curved horns with teeth on the inside.
(B, K, HD) => {
  const u = K.u, by = u * 0.85, om = K.om(u * 0.9), { at: on } = HD, v = (x, y, z) => [x * u, by + y * u, z * u], R = (...a) => a.map(x => x * u);
  for (const sx of [-1, 1]) for (let k = 0; k < 3; k++) K.bugLeg(sx, [sx * u * 0.42, by - u * 0.1, u * (0.3 - k * 0.42)], u * 1.05, u * 0.35, u * (0.25 - k * 0.3), u * 0.09, om, (k + (sx > 0)) % 2, 0.4);
  B.mat(K.dark); B.sculpt([
    { b: [v(0, -0.02, -0.38), R(0.53, 0.35, 0.78)] },
    { b: [v(0, 0, 0.26), R(0.47, 0.31, 0.32)], k: u * 0.12 },
    { q: [v(0, 0.04, 0.64), R(0.44, 0.2, 0.22), u * 0.18], k: u * 0.07, m: K.iron },
    { b: [v(0.3, 0.1, 0.76), R(0.17, 0.17, 0.17)], mir: true, k: u * 0.08, m: K.iron },
  ], { cell: u * 0.065 });
  // wing cases: long, ribbed, thorned, over a slit of fire
  const c = v(0, 0.02, -0.38), r = R(0.59, 0.49, 0.84);
  B.mat(K.fire); B.sweep([-60, -30, 0, 30, 46].map(e => on(c, r, 0, e, -u * 0.005)), u * 0.036, { sub: 2, flat: [1, 0.5] });
  for (const sx of [-1, 1]) {
    B.mat(K.rust); B.shell(c, r, sx > 0 ? 3.5 : -104, sx > 0 ? 104 : -3.5, -88, 50, u * 0.055, { rim: 0.8, edge: (t) => 0.03 * (1 - t) * (1 - t) });
    B.mat(K.iron); for (const a of [24, 48, 72]) B.sweep([-66, -40, -10, 20, 42].map(e => on(c, r, sx * a, e, u * 0.055)), [u * 0.012, u * 0.03, u * 0.03, u * 0.014], { sub: 2, n: 7, wear: 1 });
    B.mat(K.brass); B.sweep([-60, -35, -5, 25, 44].map(e => on(c, r, sx * 100, e, u * 0.05)), u * 0.028, { sub: 2, n: 7 });
    B.mat(K.spike); for (const [a, e, l] of [[36, 28, 0.27], [36, 2, 0.3], [36, -24, 0.28], [36, -48, 0.22], [62, 14, 0.24], [62, -12, 0.25], [62, -38, 0.21]]) K.horn(on(c, r, sx * a, e, u * 0.03), [sx * a / 80, 1, -0.35], u * l, u * 0.062, 0.35);
  }
  B.mat(K.dark); K.ball(...v(0, 0.02, -1.22), u * 0.1, 1.3, 1, 0.8); B.mat(K.spike); K.horn(v(0, 0.03, -1.26), [0, 0.35, -1], u * 0.2, u * 0.06, 0.3, [0, 1, 0]);
  // the battering collar: two lapped plates
  const pc = v(0, 0.02, 0.24), pr = R(0.55, 0.45, 0.42);
  B.mat(K.iron); B.shell(pc, pr, -106, 106, -40, 14, u * 0.055, { rim: 0.8, rivets: [9, 2], riv: K.brass, rr: u * 0.028 });
  B.mat(K.plate); B.shell(pc, pr, -100, 100, 6, 54, u * 0.06, { out: u * 0.03, rim: 0.9, rivets: [9, 2], riv: K.brass, rr: u * 0.028 });
  B.mat(K.spike); for (const sx of [-1, 1]) K.horn(on(pc, pr, sx * 78, 26, u * 0.04), [sx, 0.3, 0.55], u * 0.3, u * 0.075, 0.4, [0, 0, 1]);
  // head: a flat riveted crown over deep hot eyes
  B.mat(K.rust); B.shell(v(0, 0.04, 0.62), R(0.5, 0.26, 0.3), -58, 58, -30, 52, u * 0.05, { out: u * 0.01, rim: 0.9, rivets: [6, 2], riv: K.brass, rr: u * 0.028 });
  K.lens(u * 0.4, by + u * 0.0, u * 0.87, u * 0.1, [0.6, 0.2, 1], { lid: 0.35 });
  // the horns: root collar, long curve out and in, teeth on the inside
  for (const sx of [-1, 1]) {
    const P = [v(sx * 0.24, 0.1, 0.74), v(sx * 0.5, 0.24, 1.04), v(sx * 0.6, 0.46, 1.38), v(sx * 0.42, 0.68, 1.74), v(sx * 0.06, 0.76, 1.95)];
    B.mat(K.iron); B.sweep(P, [u * 0.17, u * 0.165, u * 0.135, u * 0.09, u * 0.012], { sub: 5, flat: [0.8, 1], wear: 1 });
    B.mat(K.brass); B.sweep([v(sx * 0.31, 0.135, 0.82), v(sx * 0.36, 0.16, 0.88)], u * 0.195, { flat: [0.85, 1], sub: 1 });
    B.mat(K.steel); B.sweep([v(sx * 0.54, 0.62, 1.55), v(sx * 0.42, 0.7, 1.75), v(sx * 0.26, 0.755, 1.88), v(sx * 0.03, 0.775, 1.98)], [u * 0.09, u * 0.092, u * 0.06, u * 0.008], { sub: 3, flat: [0.8, 1] });
    B.mat(K.spike); K.horn(v(sx * 0.5, 0.42, 1.3), [-sx, 0.15, 0.25], u * 0.3, u * 0.075, 0.2, [0, 0, 1]); K.horn(v(sx * 0.44, 0.28, 1.08), [-sx, 0.1, 0.3], u * 0.17, u * 0.055, 0.2, [0, 0, 1]); K.horn(v(sx * 0.46, 0.6, 1.58), [-sx, 0, 0.2], u * 0.2, u * 0.055, 0.2, [0, 0, 1]);
    // the small jaws below, and elbowed feelers
    B.sweep([v(sx * 0.14, -0.06, 0.78), v(sx * 0.22, -0.1, 0.96), v(sx * 0.14, -0.13, 1.1), v(sx * 0.03, -0.13, 1.14)], [u * 0.065, u * 0.06, u * 0.036, u * 0.006], { sub: 3 });
    B.mat(K.dark); B.sweep([v(sx * 0.42, -0.02, 0.76), v(sx * 0.66, 0.02, 0.92), v(sx * 0.72, 0.0, 1.18)], u * 0.02, { sub: 3, n: 6 }); B.mat(K.brass); for (const q of [-1, 0, 1]) K.ball(sx * u * 0.725, by + u * (q * 0.045), u * 1.2, u * 0.065, 0.7, 0.28, 1.3);
  }
  return { key: [0, by + u * 0.55, -u * 0.6], ks: u * 0.42, center: by, box: [0, by, -u * 0.2, u * 0.6, u * 0.42, u * 0.9] };
}
