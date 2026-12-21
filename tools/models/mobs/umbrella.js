// Iron Umbrella Yokai (kasa-obake): a thatched straw umbrella in three ragged layers, its front hem lifted like a brow over one huge burning
// eye and a grin with a lolling tongue. It hops on a sprung iron leg that ends in the umbrella's hooked handle.
(B, K, HD) => {
  const u = K.u, ly = u * 1.05, cy = ly + u * 0.75, R = u, { swingD, swingT, mulberry32, TAU } = window.__ksx, rr = mulberry32(9);
  // the leg: a bent iron thigh, a brass knee, a shin inside its hopping spring, and the crook for a foot
  swingD(B, 0, ly, 0, 1, 0, 0, 0.18, K.om(u * 0.8), 0);
  B.mat(K.iron); B.sweep([[0, ly + u * 0.12, 0], [0, ly * 0.8, u * 0.07], [0, ly * 0.56, u * 0.08]], [u * 0.14, u * 0.15, u * 0.09], { sub: 3 });
  B.mat(K.rust); B.shell([0, ly * 0.79, u * 0.06], [u * 0.17, u * 0.24, u * 0.17], -75, 75, -55, 55, u * 0.03, { axis: 'y', rim: 0.6, rivets: [3, 2], riv: K.brass, rr: u * 0.022 });
  B.mat(K.brass); B.push().t(0, ly * 0.55, u * 0.08).rz(Math.PI / 2).cyl(u * 0.115, u * 0.115, u * 0.2).pop();
  B.mat(K.dark); B.sweep([[0, ly * 0.55, u * 0.08], [0, u * 0.38, u * 0.03], [0, u * 0.2, -u * 0.02]], [u * 0.075, u * 0.07, u * 0.062], { sub: 2 });
  B.mat(K.steel); K.spring([0, u * 0.24, -u * 0.01], [0, ly * 0.5, u * 0.07], u * 0.105, u * 0.02, 3.5);
  B.mat(K.wood); B.sweep([[0, u * 0.28, -u * 0.02], [0, u * 0.13, -u * 0.02], [0, u * 0.045, u * 0.08], [0, u * 0.06, u * 0.22], [0, u * 0.17, u * 0.28]], [u * 0.06, u * 0.058, u * 0.055, u * 0.052, u * 0.045], { sub: 4 });
  B.mat(K.brass); B.push().t(0, u * 0.25, -u * 0.02).torus(u * 0.066, u * 0.022).pop(); K.ball(0, u * 0.18, u * 0.283, u * 0.055);
  K.gear(u * 0.13, ly * 0.55, u * 0.08, u * 0.12, 'x', 8);
  B.nospin();
  // the face: a gourd of iron hanging under the straw, hollowed for the eye, split by the grin
  const ey = cy - u * 0.24, my = cy - u * 0.56;
  B.mat(K.iron); B.sculpt([
    { b: [[0, cy - u * 0.3, 0], [u * 0.43, u * 0.42, u * 0.38]], m: K.iron },
    { b: [[0, cy - u * 0.58, u * 0.06], [u * 0.36, u * 0.23, u * 0.33]], k: u * 0.12, m: K.iron },
    { b: [[0, ey + u * 0.02, u * 0.3], [u * 0.31, u * 0.27, u * 0.16]], k: u * 0.08, m: K.iron },
    { b: [[u * 0.29, my + u * 0.08, u * 0.24], [u * 0.12, u * 0.1, u * 0.12]], mir: true, k: u * 0.07, m: K.iron },
    { b: [[0, my + u * 0.0, u * 0.36], [u * 0.27, u * 0.105, u * 0.2]], cut: true, k: u * 0.04, m: K.gum },
    { b: [[u * 0.2, my + u * 0.065, u * 0.34], [u * 0.1, u * 0.07, u * 0.16], [0, 0, 0.6]], cut: true, mir: true, k: u * 0.03, m: K.gum },
  ], { cell: u * 0.05 });
  K.lens(0, ey, u * 0.44, u * 0.2, [0, 0.1, 1], { one: true });
  B.mat(['#160b06', 0.4, 0, 0]); B.push().t(0, ey + u * 0.01, u * 0.545).s(0.42, 1.25, 0.5).sphere(u * 0.062).pop();
  B.mat(K.rust); B.push().t(0, ey + u * 0.02, u * 0.34); B.shell([0, 0, 0], [u * 0.27, u * 0.26, u * 0.27], -78, 78, 8, 62, u * 0.035, { rim: 0.6, rivets: [4, 2], riv: K.brass, rr: u * 0.02 }); B.pop();
  for (let i = 0; i < 7; i++) { const f = i / 6 * 2 - 1, x = f * u * 0.25, z = u * (0.415 - 0.13 * f * f), y = my + u * 0.1 * f * f; B.mat(K.bone); K.horn([x, y + u * 0.1, z], [0, -1, 0.15], u * (i % 2 ? 0.14 : 0.11), u * 0.034, 0.1); if (i % 2 === 0 || i === 3) continue; K.horn([x * 0.92, y - u * 0.115, z], [0, 1, 0.1], u * 0.11, u * 0.032, 0.1); }
  swingT(B, 0, my - u * 0.03, u * 0.3, 1, 0, 0, 0.22, 3.1, 0);
  B.mat(['#8a1c1e', 0.32, 0, 0.12]); B.sweep([[0, my - u * 0.03, u * 0.24], [0, my - u * 0.05, u * 0.45], [u * 0.02, my - u * 0.2, u * 0.53], [u * 0.05, my - u * 0.42, u * 0.5], [u * 0.06, my - u * 0.55, u * 0.56]], [u * 0.09, u * 0.095, u * 0.1, u * 0.085, u * 0.02], { sub: 4, flat: [1, 0.3], n: 12 });
  B.nospin();
  // the canopy: three lapped skirts of straw, each strand its own shade, torn at the hem; ribs show as gentle folds
  const straw = [['#80633a', 0.95, 0, 0], ['#4e3a22', 0.95, 0, 0], ['#927244', 0.95, 0, 0], ['#66502f', 0.95, 0, 0]];
  const on = (a, V, lift) => { const f = a / TAU, fr = Math.exp(-Math.pow(((((f + 0.5) % 1) + 1) % 1 - 0.5) * 6.2, 2)), r = R * (0.05 + 0.97 * Math.pow(V, 0.86)) * (1 + 0.02 * Math.cos(a * 10) * V), y = cy + u * (0.5 - 0.42 * Math.pow(V, 0.8) - 0.25 * Math.pow(V, 5) + lift) + fr * V * V * V * u * 0.3; return [Math.sin(a) * r, y, Math.cos(a) * r]; };
  const lay = (v0, v1, lift, n, seed, tear) => {
    const q = mulberry32(seed), cut = Array.from({ length: n }, () => q()), tone = Array.from({ length: n }, () => straw[Math.floor(q() * 4)]);
    const at = (f, v) => on(f * TAU, v0 + (v1 - v0) * v + (v > 0.99 ? (cut[Math.round(f * n) % n] - 0.35) * tear : 0), lift);
    B.mat(straw[0]); B.sheet(n, 5, at, { col: (i) => tone[(i % (n + 1)) % n] });
  };
  lay(0, 1.0, 0, 72, 3, 0.2); lay(0, 0.72, 0.035, 60, 5, 0.14); lay(0, 0.42, 0.07, 44, 7, 0.1);
  // the bamboo ribs under the straw, their tips poking out capped with brass
  for (let i = 0; i < 10; i++) { const a = (i + 0.5) / 10 * TAU, p = [0.1, 0.55, 1.0, 1.05].map(v => on(a, v, -0.025)); B.mat(K.woodD); B.sweep(p, [u * 0.022, u * 0.024, u * 0.02], { sub: 2, n: 5 }); B.mat(K.brass); K.ball(...p[3], u * 0.036); }
  // iron patches riveted over the holes
  for (const [a, v, w, m, l] of [[1.0, 0.55, 0.2, K.rust, 0.075], [2.7, 0.66, 0.17, K.plate, 0.075], [4.4, 0.8, 0.15, K.rust, 0.045], [5.5, 0.45, 0.2, K.plate, 0.075]]) {
    const at = (x, y, h) => { const e = Math.max(Math.abs(x), Math.abs(y)) > 0.99 ? -0.02 : 0; return on(a + x * w, v - y * 0.12, l + h + e); };
    B.mat(m); B.sheet(6, 6, (f, t) => at([-1, -0.97, -0.6, 0, 0.6, 0.97, 1][Math.round(f * 6)], [-1, -0.97, -0.6, 0, 0.6, 0.97, 1][Math.round(t * 6)], 0.025), { angle: 40, wear: 1 });
    B.mat(K.brass); for (const x of [-0.8, 0, 0.8]) for (const y of [-0.8, 0.8]) B.rivet(at(x, y, 0.022), at(x, y, 0.3), u * 0.022);
  }
  // the finial: a brass collar, a rope knot and the thorn
  B.mat(K.brass); B.push().t(0, cy + u * 0.5, 0).revolve(HD.fillet([[0, 0.12], [0.07, 0.12], [0.09, 0.02], [0.15, -0.03], [0.17, -0.1], [0, -0.1]].map(p => [p[0] * u, p[1] * u]), u * 0.02), 14).pop();
  B.mat(K.rope); B.push().t(0, cy + u * 0.42, 0).torus(u * 0.17, u * 0.034).pop();
  B.mat(K.spike); K.horn([0, cy + u * 0.58, 0], [0, 1, 0], u * 0.42, u * 0.065, 0.12);
  // a chain slung round it, and paper charms
  B.mat(K.dark); K.chain([-R * 0.66, cy + u * 0.16, R * 0.5], [-R * 0.1, cy + u * 0.24, R * 0.6], 4, u * 0.026).chain([-R * 0.1, cy + u * 0.24, R * 0.6], [R * 0.52, cy + u * 0.16, R * 0.54], 4, u * 0.026);
  K.tags(R * 0.86, cy - u * 0.12, R * 0.12, 2, u * 0.2, u * 0.42).tags(-R * 0.86, cy - u * 0.14, -R * 0.2, 1, 0, u * 0.45);
  return { key: [-u * 0.3, cy + u * 0.32, -u * 0.25], ks: u * 0.42, keyTilt: -0.4, center: cy - u * 0.3, hop: 1, box: [0, cy - u * 0.3, 0, u * 0.45, u * 0.4, u * 0.42] };
}
