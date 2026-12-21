// Tinder-Pack: a walking bundle of firewood round a burning heart, roped and belted with iron, a furnace pot for a head with its lid blown
// off in flames, a burning timber in one fist and a claw for the other.
(B, K, HD) => {
  const u = K.u, hipY = u, chY = u * 1.6, om = K.om(u * 1.1), { swingD, mulberry32, TAU } = window.__ksx, r = mulberry32(81), hot = ['#ff5210', 0.5, 0, 2.6], core = ['#ffc45e', 0.5, 0, 3.6], cutW = ['#9a7448', 0.9, 0, 0], cutD = ['#6a4a2c', 0.9, 0, 0], barks = [K.wood, K.woodD, ['#6e4a2c', 0.85, 0, 0]];
  // a tongue of flame: a leaning, twisting teardrop with a paler heart
  const flame = (x, y, z, h, w, a, m = hot) => { const c = Math.cos(a), s = Math.sin(a); B.mat(m); B.sweep([[x, y, z], [x + c * h * 0.1, y + h * 0.3, z + s * h * 0.1], [x - c * h * 0.03, y + h * 0.66, z - s * h * 0.03], [x + c * h * 0.14, y + h, z + s * h * 0.14]], [w * 0.75, w, w * 0.55, w * 0.03], { sub: 3, n: 8, wear: 0 }); };
  // a split log from a to b with bark ridges and pale cut ends
  const log = (a, b, w, m, bend = 0) => { const d = [0, 1, 2].map(c => b[c] - a[c]), L = Math.hypot(...d), e = d.map(v => v / L); B.mat(m); B.sweep([a, [0, 1, 2].map(c => (a[c] + b[c]) / 2 + (c === 1 ? 0 : (a[c]) * bend)), b], [w * 0.96, w * 1.05, w * 0.94], { sub: 2, caps: 'none', flat: [-1, 1], n: 9 });
    for (const [p, s] of [[a, -1], [b, 1]]) { const q = new window.__ksx.THREE.Quaternion().setFromUnitVectors(HD.V(0, 1, 0), HD.V(e[0] * s, e[1] * s, e[2] * s)); B.push().t(...p); B.m.multiply(new window.__ksx.THREE.Matrix4().makeRotationFromQuaternion(q)); B.mat(cutW); B.revolve([[w * 0.97, 0], [w * 0.9, w * 0.12], [w * 0.62, w * 0.14]], 9, { open: true, wear: 0 }); B.mat(cutD); B.revolve([[w * 0.62, w * 0.14], [w * 0.5, w * 0.1]], 9, { open: true, wear: 0 }); B.mat(cutW); B.revolve([[w * 0.5, w * 0.1], [w * 0.22, w * 0.13], [0, w * 0.1]], 9, { open: true, wear: 0 }); B.pop(); } };
  // legs with round iron boots that walk with them
  for (const sx of [-1, 1]) {
    K.leg([sx * u * 0.27, hipY, 0], [sx * u * 0.34, hipY * 0.5, u * 0.12], [sx * u * 0.33, u * 0.1, 0], u * 0.13, om, sx > 0, 0.4, [1, 0, 0], false);
    swingD(B, sx * u * 0.27, hipY, 0, 1, 0, 0, 0.4, om, sx > 0);
    B.mat(K.dark); B.sculpt([{ q: [[sx * u * 0.33, u * 0.08, u * 0.08], [u * 0.15, u * 0.08, u * 0.23], u * 0.07] }, { b: [[sx * u * 0.33, u * 0.15, u * 0.0], [u * 0.12, u * 0.12, u * 0.13]], k: u * 0.08 }], { cell: u * 0.05 });
    B.mat(K.rust); B.shell([sx * u * 0.33, u * 0.05, u * 0.14], [u * 0.165, u * 0.13, u * 0.2], -80, 80, 5, 66, u * 0.024, { rim: 0.6, rivets: [3, 2], riv: K.brass, rr: u * 0.02 }); B.nospin();
  }
  // the heart of fire, then the staves round it: uneven, gappy, bowed out at the middle
  B.mat(hot); B.push().t(0, chY - u * 0.15, 0).s(1, 1.5, 0.85).sphere(u * 0.335).pop();
  for (let i = 0; i < 9; i++) { const a = i / 9 * TAU + 0.18, w = u * (0.078 + r() * 0.022), top = chY + u * (0.26 + r() * 0.16), c = Math.cos(a), s = Math.sin(a) * 0.86; log([c * u * 0.31, hipY - u * 0.02, s * u * 0.31], [c * u * 0.35 + (r() - 0.5) * u * 0.07, top, s * u * 0.35], w, barks[i % 3], 0.22); }
  B.mat(K.iron); B.sculpt([{ b: [[0, hipY + u * 0.02, 0], [u * 0.36, u * 0.15, u * 0.31]] }, { b: [[u * 0.26, hipY - u * 0.02, 0], [u * 0.17, u * 0.17, u * 0.18]], mir: true, k: u * 0.09 }], { cell: u * 0.07 });
  B.push().t(0, hipY + u * 0.1, 0).s(1, 1, 0.87); B.mat(K.rust); B.tube(u * 0.47, u * 0.39, u * 0.15); B.mat(K.brass); for (let i = 0; i < 12; i++) { const a = i / 12 * TAU; B.rivet([Math.cos(a) * u * 0.465, 0, Math.sin(a) * u * 0.465], [Math.cos(a) * u, 0, Math.sin(a) * u], u * 0.027); } B.pop();
  B.mat(K.brass); B.push().t(0, hipY + u * 0.1, u * 0.42).rx(Math.PI / 2).torus(u * 0.085, u * 0.024).pop(); B.mat(K.dark); K.ball(0, hipY + u * 0.1, u * 0.41, u * 0.06, 1, 1, 0.5);
  for (const [y, w] of [[-0.12, 0.5], [0.15, 0.5]]) K.ropeBand(0, chY + u * y, 0, u * w, u * w * 0.87, 0, 'y');
  // a scorched apron
  { const t = [0.4, 1, 0.2, 0.8, 0.5, 0.9, 0.3]; B.mat(K.clothD); B.sheet(6, 5, (f, v) => [(f - 0.5) * u * 0.42 * (1 - v * 0.15), hipY + u * 0.06 - v * u * 0.46 * (v > 0.95 ? 0.76 + 0.3 * t[Math.round(f * 6)] : 1), u * (0.42 - 0.35 * (f - 0.5) ** 2 + 0.03 * Math.sin(f * 9 + v * 3))]); }
  // spare logs across the shoulders
  for (let i = 0; i < 3; i++) log([-u * (0.6 - i * 0.05), chY + u * (0.1 + i * 0.13), -u * (0.36 - i * 0.02)], [u * (0.58 + i * 0.03), chY + u * (0.07 + i * 0.14), -u * (0.42 - i * 0.02)], u * 0.085, barks[(i + 1) % 3]);
  B.mat(K.rust); for (const x of [-0.42, 0.42]) B.sweep([[x * u, chY + u * 0.42, -u * 0.12], [x * u, chY + u * 0.49, -u * 0.36], [x * u, chY + u * 0.3, -u * 0.52], [x * u, chY + u * 0.04, -u * 0.47], [x * u, chY - u * 0.03, -u * 0.26]], u * 0.045, { sub: 3, n: 8, flat: [1, 0.45] });
  // the yoke and neck that carry the head
  B.mat(K.iron); B.sculpt([{ s: [[u * 0.1, chY + u * 0.36, 0], [u * 0.5, chY + u * 0.22, 0], u * 0.14, u * 0.12], mir: true }, { s: [[0, chY + u * 0.3, 0], [0, chY + u * 0.6, u * 0.03], u * 0.2, u * 0.15], k: u * 0.12 }], { cell: u * 0.066, k: u * 0.1 });
  // the head: a fat cast pot, bars for a face, eyes over them, its rim full of fire
  const y0 = chY + u * 0.5, hz = u * 0.05; B.push().t(0, y0, hz);
  B.mat(K.iron); B.revolve(HD.fillet([[0, 0], [0.2, 0.02], [0.35, 0.16], [0.385, 0.32], [0.34, 0.5], [0.27, 0.6], [0.33, 0.67], [0.31, 0.7], [0.23, 0.63], [0, 0.52]].map(p => [p[0] * u, p[1] * u]), u * 0.035), 30, { angle: 60 });
  B.mat(K.brass); for (const [y, q] of [[0.14, 0.34], [0.56, 0.3]]) B.push().t(0, y * u, 0).torus(q * u, u * 0.022).pop();
  B.mat(K.rust); B.shell([0, u * 0.32, 0], [u * 0.385, u * 0.33, u * 0.385], 62, 298, -42, 34, u * 0.03, { axis: 'y', out: u * 0.004, rim: 0.6, rivets: [5, 2], riv: K.brass, rr: u * 0.022 });
  for (const sx of [-1, 1]) { B.mat(K.dark); B.sweep([[sx * u * 0.36, u * 0.44, 0], [sx * u * 0.5, u * 0.42, 0], [sx * u * 0.52, u * 0.26, 0], [sx * u * 0.38, u * 0.22, 0]], u * 0.026, { sub: 3 }); }
  B.mat(hot); B.shell([0, u * 0.24, 0], [u * 0.375, u * 0.33, u * 0.375], -36, 36, -28, 6, u * 0.02, { axis: 'y', rim: 0 });
  B.mat(K.dark); for (let i = 0; i <= 5; i++) { const a = -0.66 + i * 0.264; B.sweep([[Math.sin(a) * u * 0.35, u * 0.07, Math.cos(a) * u * 0.35], [Math.sin(a) * u * 0.425, u * 0.19, Math.cos(a) * u * 0.425], [Math.sin(a) * u * 0.405, u * 0.31, Math.cos(a) * u * 0.405]], u * 0.02, { sub: 2, n: 6 }); }
  for (const y of [0.08, 0.3]) B.sweep([-0.78, -0.4, 0, 0.4, 0.78].map(a => [Math.sin(a) * u * 0.395, y * u, Math.cos(a) * u * 0.395]), u * 0.032, { sub: 3 });
  K.lens(u * 0.145, u * 0.42, u * 0.33, u * 0.075, [0.35, 0.12, 1], { lid: 0.45 });
  for (const [x, z, h, w, a] of [[0, 0, 0.62, 0.17, 0.4], [0.15, 0.04, 0.42, 0.1, 0.2], [-0.15, 0.03, 0.46, 0.1, 3.3], [0.03, -0.16, 0.42, 0.11, 4.6], [-0.02, 0.16, 0.36, 0.1, 1.4]]) flame(x * u, u * 0.52, z * u, h * u, w * u, a); flame(u * 0.01, u * 0.55, u * 0.13, u * 0.4, u * 0.07, 2.2, core);
  B.pop();
  // arms: the timber and the claw
  for (const sx of [-1, 1]) {
    swingD(B, sx * u * 0.5, chY + u * 0.2, 0, 1, 0, 0, 0.4, om, sx < 0);
    const sh = [sx * u * 0.52, chY + u * 0.22, 0], el = [sx * u * 0.69, chY - u * 0.25, u * 0.13], wr = [sx * u * 0.64, chY - u * 0.58, u * 0.35];
    B.mat(K.rust); B.push().t(sx * u * 0.54, chY + u * 0.2, 0).rz(-sx * 0.6); B.shell([0, 0, 0], [u * 0.2, u * 0.2, u * 0.21], -84, 84, -60, 60, u * 0.032, { rim: 0.6, rivets: [5, 2], riv: K.brass, rr: u * 0.024 }); B.pop();
    B.mat(K.iron); B.sweep([sh, [sx * u * 0.65, chY - u * 0.01, u * 0.03], el], [u * 0.12, u * 0.115, u * 0.085], { sub: 3 }); B.sweep([el, [sx * u * 0.69, chY - u * 0.42, u * 0.24], wr], [u * 0.085, u * 0.118, u * 0.085], { sub: 3 });
    B.mat(K.brass); B.push().t(...el).rz(Math.PI / 2).cyl(u * 0.105, u * 0.105, u * 0.21).pop();
    B.mat(K.dark); K.ball(wr[0], wr[1] - u * 0.05, wr[2] + u * 0.04, u * 0.115, 1, 0.95, 1.1);
    if (sx > 0) {
      const a = [u * 0.6, chY - u * 0.72, u * 0.12], b = [u * 0.74, chY - u * 0.34, u * 1.08]; log(a, b, u * 0.115, K.woodD);
      B.mat(K.dark); for (let f = -1; f <= 2; f++) B.sweep([[wr[0] - u * 0.12, wr[1] - u * 0.02 + f * u * 0.01, wr[2] + f * u * 0.055], [wr[0] - u * 0.04, wr[1] + u * 0.09 + f * u * 0.02, wr[2] + u * 0.02 + f * u * 0.055], [wr[0] + u * 0.12, wr[1] + u * 0.02 + f * u * 0.02, wr[2] + f * u * 0.055]], u * 0.032, { sub: 2, n: 6 });
      B.mat(K.iron); for (const f of [0.6, 0.76]) { const p = [0, 1, 2].map(c => a[c] + (b[c] - a[c]) * f); B.push().t(...p).ry(0.145).rx(Math.PI / 2 - 0.37).tube(u * 0.15, u * 0.11, u * 0.07).pop(); }
      B.mat(K.spike); K.horn([u * 0.78, chY - u * 0.41, u * 0.86], [1, 0.4, 0], u * 0.18, u * 0.045); K.horn([u * 0.66, chY - u * 0.36, u * 0.9], [-0.7, 0.9, 0], u * 0.16, u * 0.04);
      B.mat(hot); K.ball(u * 0.742, chY - u * 0.335, u * 1.07, u * 0.118); flame(u * 0.74, chY - u * 0.36, u * 1.05, u * 0.44, u * 0.11, 4.6); flame(u * 0.68, chY - u * 0.36, u * 0.95, u * 0.3, u * 0.07, 3.6); flame(u * 0.8, chY - u * 0.37, u * 0.98, u * 0.27, u * 0.07, 5.6); flame(u * 0.75, chY - u * 0.33, u * 1.12, u * 0.27, u * 0.055, 1.5, core);
    } else { B.mat(K.spike); for (let f = -1; f <= 1; f++) { const p = [wr[0] + f * u * 0.06, wr[1] - u * 0.1, wr[2] + u * 0.09]; B.sweep([p, [p[0] + f * u * 0.05, p[1] - u * 0.05, p[2] + u * 0.13], [p[0] + f * u * 0.05 + u * 0.02, p[1] - u * 0.22, p[2] + u * 0.17]], [u * 0.045, u * 0.036, u * 0.004], { sub: 3 }); } K.horn([wr[0] + u * 0.1, wr[1] - u * 0.03, wr[2] + u * 0.04], [0.6, -0.5, 0.6], u * 0.2, u * 0.038, 0.4, [-1, 0, 0]); }
    B.nospin();
  }
  // the back-blast pipes it lurches on
  for (const sx of [-1, 1]) { B.mat(K.brass); B.sweep([[sx * u * 0.18, hipY + u * 0.3, -u * 0.3], [sx * u * 0.24, hipY + u * 0.22, -u * 0.46], [sx * u * 0.25, hipY + u * 0.3, -u * 0.58]], [u * 0.06, u * 0.06, u * 0.085], { sub: 3, caps: 'none', flat: [-1, 1] }); B.mat(hot); K.ball(sx * u * 0.25, hipY + u * 0.29, -u * 0.555, u * 0.062); }
  return { key: [0, chY + u * 0.3, -u * 0.35], ks: u * 0.45, keyTilt: -0.8, center: chY - u * 0.2, burst: 1, box: [0, chY - u * 0.1, 0, u * 0.42, u * 0.6, u * 0.35] };
}
