// Tread-Beast: a bone-backed beast that rides its own spiked wheel. Its forelegs have become the fork of the wheel, bone scutes and horns run
// down its arched back, embers glow between its ribs, and its head is a furnace with teeth.
(B, K, HD) => {
  const u = K.u, by = u * 1.05, bl = u * 2.0, om = K.om(u * 1.1), wr = u * 0.75, TAU = Math.PI * 2, D = Math.PI / 180, { swingT } = window.__ksx;
  // the wheel: a crowned steel tyre, six spokes over a glowing drum, two staggered rows of thorns
  const wz = bl * 0.42, w = u * 0.5;
  B.spin(0, wr, wz, 1, 0, 0, 1 / wr, 0); B.push().t(0, wr, wz).rz(Math.PI / 2);
  B.mat(K.steel); B.revolve(HD.fillet([[wr * 0.74, -w * 0.3], [wr * 0.76, -w * 0.5], [wr * 0.92, -w * 0.52], [wr * 1.0, -w * 0.36], [wr * 1.0, w * 0.36], [wr * 0.92, w * 0.52], [wr * 0.76, w * 0.5], [wr * 0.74, w * 0.3]], u * 0.025, 1), HD.sides(wr, 24, 36), { open: true, angle: 42 });
  B.mat(K.dark); B.cyl(wr * 0.78, wr * 0.78, w * 0.5); B.mat(K.brass); B.revolve(HD.fillet([[0, -w * 0.62], [wr * 0.2, -w * 0.58], [wr * 0.25, -w * 0.4], [wr * 0.25, w * 0.4], [wr * 0.2, w * 0.58], [0, w * 0.62]], u * 0.02, 1), 16); B.pop();
  for (const s of [-1, 1]) { for (let i = 0; i < 6; i++) { const a = i / 6 * TAU, p = (r, x) => [s * w * x, wr + Math.cos(a) * wr * r, wz + Math.sin(a) * wr * r]; B.mat(K.rust); B.sweep([p(0.2, 0.42), p(0.8, 0.4)], [u * 0.075, u * 0.055], { flat: [1, 0.7], n: 8 }); } B.mat(K.fire); B.push().t(s * w * 0.262, wr, wz).rz(Math.PI / 2).torus(wr * 0.5, u * 0.024).pop(); }
  B.mat(K.spike); for (let i = 0; i < 10; i++) for (const s of [-1, 1]) { const a = (i + (s > 0 ? 0.5 : 0)) / 10 * TAU, d = [s * 0.15, Math.cos(a), Math.sin(a)]; K.horn([s * w * 0.27, wr + d[1] * wr * 0.96, wz + d[2] * wr * 0.96], d, wr * 0.3, wr * 0.09, 0); }
  B.nospin();
  for (const sx of [-1, 1]) K.leg([sx * u * 0.42, by - u * 0.05, -bl * 0.3], [sx * u * 0.48, by * 0.5, -bl * 0.42], [sx * u * 0.45, u * 0.05, -bl * 0.28], u * 0.13, om, sx > 0, 0.45);
  // one skin: haunches, tucked waist, ribcage, a neck rising into the head, shoulders running down into the fork
  B.mat(K.iron); B.sculpt([
    { b: [[0, by + u * 0.05, -bl * 0.28], [u * 0.42, u * 0.38, u * 0.42]], m: K.iron },
    { b: [[u * 0.28, by - u * 0.02, -bl * 0.3], [u * 0.22, u * 0.32, u * 0.32]], mir: true, k: u * 0.12, m: K.iron },
    { b: [[0, by + u * 0.12, u * 0.06], [u * 0.44, u * 0.42, u * 0.54]], k: u * 0.2, m: K.iron },
    { s: [[0, by + u * 0.25, u * 0.2], [0, by + u * 0.6, u * 0.42], u * 0.36, u * 0.3], k: u * 0.16, m: K.dark },
    { s: [[u * 0.32, by + u * 0.2, u * 0.2], [u * 0.42, by + u * 0.02, u * 0.52], u * 0.2, u * 0.13], mir: true, k: u * 0.12, m: K.iron },
    { s: [[u * 0.42, by + u * 0.02, u * 0.52], [u * 0.385, wr, wz], u * 0.13, u * 0.1], mir: true, k: u * 0.06, m: K.dark },
  ], { cell: u * 0.092 });
  for (const sx of [-1, 1]) {
    // fork: shoulder plate, axle nut, a piston behind
    B.mat(K.rust); B.shell([sx * u * 0.34, by + u * 0.18, u * 0.24], [u * 0.22, u * 0.27, u * 0.3], sx > 0 ? 10 : -160, sx > 0 ? 160 : -10, -56, 56, u * 0.04, { out: u * 0.01, rim: 0.7, rivets: [4, 2], riv: K.brass, rr: u * 0.028 });
    B.mat(K.brass); B.push().t(sx * u * 0.43, wr, wz).rz(Math.PI / 2).cyl(u * 0.13, u * 0.13, u * 0.12).pop(); B.mat(K.steel); B.rivet([sx * u * 0.48, wr, wz], [sx * u, wr, wz], u * 0.075);
    B.mat(K.steel); K.seg([sx * u * 0.42, by - u * 0.22, u * 0.05], [sx * u * 0.44, wr + u * 0.02, wz - u * 0.1], u * 0.035); B.mat(K.brass); K.seg([sx * u * 0.42, by - u * 0.22, u * 0.05], [sx * u * 0.43, by - u * 0.26, u * 0.4], u * 0.058);
    // ribs over the fire
    B.mat(K.fire); B.push().t(sx * u * 0.36, by + u * 0.0, -u * 0.1).s(0.36, 1, 1.35).sphere(u * 0.25).pop();
    B.mat(K.dark); for (let k = 0; k < 4; k++) { const z = u * (-0.4 + k * 0.17); B.sweep([[sx * u * 0.32, by + u * 0.34, z - u * 0.02], [sx * u * 0.475, by + u * 0.12, z + u * 0.02], [sx * u * 0.475, by - u * 0.12, z + u * 0.06], [sx * u * 0.24, by - u * 0.3, z + u * 0.1]], [u * 0.035, u * 0.045, u * 0.04, u * 0.022], { sub: 2, n: 6 }); }
    // boiler vents for the dash
    B.push().t(sx * u * 0.2, by + u * 0.12, -bl * 0.44).rx(-Math.PI / 2 - 0.25).rz(sx * 0.2); K.stack(0, 0, 0, u * 0.1, u * 0.32); B.pop();
  }
  // the bone back: lapped scutes, a double row of horns
  const c = [0, by + u * 0.1, -u * 0.24], R = [u * 0.46, u * 0.43, u * 0.8];
  for (const [e0, e1, o] of [[-66, -34, 0.0], [-38, -10, 0.025], [-14, 14, 0.05], [10, 40, 0.075]]) { B.mat(K.bone); B.shell(c, R, -58, 58, e0, e1, u * 0.055, { out: u * o, rim: 0.5, edge: v => 0.1 * (1 - v) }); }
  for (let i = 0; i < 4; i++) for (const sx of [-1, 1]) { const e = (-52 + i * 26) * D, a = sx * 24 * D; B.mat(K.bone); K.horn([c[0] + Math.sin(a) * Math.cos(e) * R[0] * 1.15, c[1] + Math.cos(a) * Math.cos(e) * (R[1] + u * (0.03 + i * 0.025)), c[2] + Math.sin(e) * R[2]], [sx * 0.45, 1, -0.35], u * (0.28 + (i % 3 ? 0.08 : 0)), u * 0.085, 0.3); }
  // the head: a furnace with a domed crown, heavy brow and cheeks, fire behind the teeth
  const hy = by + u * 0.62, hz = bl * 0.25;
  B.mat(K.iron); B.sculpt([
    { q: [[0, hy, hz], [u * 0.33, u * 0.32, u * 0.27], u * 0.14], m: K.iron },
    { s: [[0, hy + u * 0.22, hz - u * 0.16], [0, hy + u * 0.22, hz + u * 0.12], u * 0.32, u * 0.31], k: u * 0.08, m: K.iron },
    { q: [[0, hy - u * 0.06, hz + u * 0.3], [u * 0.19, u * 0.2, u * 0.2], u * 0.05], cut: true, k: u * 0.04, m: K.dark },
    { b: [[u * 0.17, hy + u * 0.3, hz + u * 0.24], [u * 0.17, u * 0.08, u * 0.13], [0.2, 0, 0.3]], mir: true, k: u * 0.06, m: K.iron },
    { b: [[0, hy - u * 0.31, hz + u * 0.16], [u * 0.28, u * 0.09, u * 0.22]], k: u * 0.06, m: K.dark },
  ], { cell: u * 0.072 });
  K.grille(0, hy - u * 0.05, hz + u * 0.17, u * 0.3, u * 0.3, 3, u * 0.05);
  B.mat(K.bone); for (const [x, L] of [[-0.17, 0.2], [-0.06, 0.12], [0.06, 0.12], [0.17, 0.2]]) { K.horn([x * u, hy + u * 0.15, hz + u * 0.29], [0, -1, 0.15], u * L, u * 0.04, 0.1); K.horn([x * u * 0.85, hy - u * 0.27, hz + u * 0.31], [0, 1, 0.1], u * L * 0.75, u * 0.036, 0.1); }
  K.lens(u * 0.175, hy + u * 0.255, hz + u * 0.375, u * 0.085, [0.3, 0.05, 1], { lid: -0.45 });
  B.mat(K.rust); B.shell([0, hy + u * 0.2, hz - u * 0.05], [u * 0.33, u * 0.33, u * 0.38], -80, 80, -46, 38, u * 0.045, { out: u * 0.02, rim: 0.7, rivets: [6, 2], riv: K.brass, rr: u * 0.026 });
  for (const sx of [-1, 1]) { B.mat(K.bone); B.sweep([[0.3, 0.12, 0.42], [0.5, 0.2, 0.44], [0.6, 0.38, 0.56], [0.55, 0.56, 0.74]].map(p => [sx * p[0] * u, hy + p[1] * u, p[2] * u]), [u * 0.09, u * 0.085, u * 0.055, u * 0.008], { sub: 4 }); B.mat(K.brass); K.ball(sx * u * 0.33, hy + u * 0.13, u * 0.425, u * 0.1); B.mat(K.spike); K.horn([sx * u * 0.3, hy - u * 0.3, hz + u * 0.16], [sx * 0.5, -0.1, 1], u * 0.28, u * 0.07, 0.3, [0, 1, 0]); }
  K.gear(u * 0.56, by - u * 0.06, -bl * 0.1, u * 0.2, 'x', 8, u * 0.07).gear(-u * 0.56, by - u * 0.06, -bl * 0.1, u * 0.2, 'x', 8, u * 0.07);
  swingT(B, 0, by + u * 0.2, -bl * 0.45, 0, 1, 0, 0.3, 2, 0); B.mat(K.dark); B.sweep([[0, by + u * 0.16, -bl * 0.42], [0, by + u * 0.2, -bl * 0.55], [0, by + u * 0.08, -bl * 0.7], [0, by + u * 0.18, -bl * 0.84]], [u * 0.1, u * 0.075, u * 0.05, u * 0.03], { sub: 4 }); B.mat(K.bone); for (const [y, z, d] of [[0.24, -0.55, 1], [0.13, -0.68, 1]]) K.horn([0, by + y * u, z * bl], [0, 1, -0.5], u * 0.15, u * 0.04, 0.3); K.horn([0, by + u * 0.17, -bl * 0.83], [0, 0.6, -1], u * 0.24, u * 0.055, 0.4, [0, 1, 0]); B.nospin();
  K.banner(-u * 0.3, by + u * 0.3, -bl * 0.3, u * 1.4, u * 0.42, K.clothD);
  return { key: [u * 0.15, by + u * 0.5, -bl * 0.05], ks: u * 0.42, center: by, burst: 1, box: [0, by, 0, u * 0.5, u * 0.45, bl * 0.5] };
}
