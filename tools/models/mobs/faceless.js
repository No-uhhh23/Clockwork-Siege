// Faceless Yokai (noppera-bo): a loping skeleton of iron and old bone under a sackcloth head tied shut, the ghost of a face pressing
// through the weave. Rags at the hips, a bell-lantern on its shoulder, two black banners.
(B, K, HD) => {
  const u = K.u, hipY = u * 1.15, chY = u * 1.75, om = K.om(u * 1.6), { swingD, swingT, mulberry32, TAU } = window.__ksx, cz = u * 0.25;
  for (const sx of [-1, 1]) K.leg([sx * u * 0.2, hipY, -u * 0.1], [sx * u * 0.28, hipY * 0.55, u * 0.25], [sx * u * 0.25, u * 0.05, -u * 0.15], u * 0.078, om, sx > 0, 0.55);
  // pelvis, spine and shoulder yoke: bones of iron
  B.mat(K.iron); B.sculpt([
    { b: [[0, hipY + u * 0.02, -u * 0.1], [u * 0.21, u * 0.12, u * 0.14]] },
    { s: [[0, hipY, -u * 0.13], [0, hipY + u * 0.3, -u * 0.05], u * 0.075, u * 0.065], k: u * 0.08 },
    { s: [[0, hipY + u * 0.3, -u * 0.05], [0, chY + u * 0.02, u * 0.13], u * 0.065, u * 0.085], k: u * 0.05 },
    { s: [[u * 0.08, chY + u * 0.06, cz - u * 0.06], [u * 0.37, chY + u * 0.02, cz], u * 0.105, u * 0.115], mir: true, k: u * 0.1 },
    { b: [[0, chY + u * 0.05, cz - u * 0.06], [u * 0.25, u * 0.14, u * 0.17]], k: u * 0.1 },
  ], { cell: u * 0.05 });
  B.mat(K.dark); for (let i = 0; i < 6; i++) { const t = i / 5, y = hipY + u * 0.12 + t * u * 0.42, z = -u * 0.17 + t * u * 0.16; B.mat(K.bone); B.push().t(0, y, z).rx(0.35).s(1.35, 0.62, 1).sphere(u * 0.075).pop(); K.horn([0, y, z - u * 0.05], [0, 0.35, -1], u * 0.12, u * 0.026, 0.2, [0, -1, 0]); }
  // the ribcage: open hoops of bone round a dull ember, joined at the breastbone
  B.mat(K.ember); K.ball(0, chY - u * 0.24, u * 0.13, u * 0.1, 0.9, 1.25, 0.9);
  B.mat(K.bone); for (let k = 0; k < 5; k++) { const w = u * (0.29 - 0.012 * k * k), y = chY - u * (0.05 + k * 0.095), z0 = u * (0.02 - k * 0.03); for (const sx of [-1, 1]) B.sweep([[sx * u * 0.03, y + u * 0.07, z0], [sx * w * 0.8, y + u * 0.06, z0 + u * 0.03], [sx * w * 1.04, y - u * 0.02, z0 + u * 0.18], [sx * w * 0.66, y - u * 0.07, z0 + u * 0.33], [sx * u * 0.035, y - u * 0.06, z0 + u * 0.38 - k * u * 0.012]], [u * 0.024, u * 0.033, u * 0.035, u * 0.028, u * 0.02], { sub: 3, n: 7, flat: [1.25, 0.8] }); }
  B.mat(K.dark); B.sweep([[0, chY - u * 0.06, cz + u * 0.18], [0, chY - u * 0.28, cz + u * 0.1], [0, chY - u * 0.5, cz - u * 0.02]], [u * 0.045, u * 0.04, u * 0.018], { sub: 3, flat: [1.2, 0.6] });
  // rags from the hips: long torn strips, overlapping
  const r = mulberry32(13);
  for (let i = 0; i < 9; i++) { const a = i / 9 * TAU, L = u * (0.5 + r() * 0.32), w = u * 0.115, ph = r() * 6, X = Math.cos(a) * u * 0.22, Z = Math.sin(a) * u * 0.16 - u * 0.1, t = [r(), r(), r(), r(), r()];
    swingT(B, X, hipY, Z, 1, 0, 0, 0.15, 2 + i * 0.3, i % 2);
    B.mat(i % 3 === 1 ? K.cloth : K.clothD); B.sheet(4, 6, (f, v) => { const s = (f - 0.5) * 2 * w * (1 - v * 0.25), l = v * L * (v > 0.95 ? 0.75 + 0.4 * t[Math.round(f * 4)] : 1), o = u * (0.04 + v * 0.13 + 0.025 * Math.sin(v * 5 + ph + f * 3)); return [X - Math.sin(a) * s + Math.cos(a) * o, hipY + u * 0.05 - l, Z + Math.cos(a) * s + Math.sin(a) * o]; }); B.nospin(); }
  K.ropeBand(0, hipY + u * 0.05, -u * 0.1, u * 0.235, u * 0.17, 0, 'y');
  // long arms reaching forward, each finger a claw
  for (const sx of [-1, 1]) {
    swingD(B, sx * u * 0.36, chY, cz, 1, 0, 0, 0.45, om, sx < 0);
    const sh = [sx * u * 0.39, chY, cz], el = [sx * u * 0.56, chY - u * 0.55, u * 0.55], wr = [sx * u * 0.45, chY - u * 0.88, u * 0.98];
    B.mat(K.iron); B.sweep([sh, [sx * u * 0.51, chY - u * 0.26, u * 0.36], el], [u * 0.085, u * 0.082, u * 0.052], { sub: 3 });
    B.mat(K.dark); B.sweep([el, [sx * u * 0.53, chY - u * 0.7, u * 0.77], wr], [u * 0.055, u * 0.066, u * 0.042], { sub: 3 });
    B.mat(K.brass); B.push().t(...el).rz(Math.PI / 2).cyl(u * 0.075, u * 0.075, u * 0.15).pop();
    B.mat(K.rust); B.push().t(sx * u * 0.4, chY + u * 0.02, cz).rz(-sx * 0.75); B.shell([0, 0, 0], [u * 0.15, u * 0.16, u * 0.17], -80, 80, -62, 62, u * 0.025, { rim: 0.6, rivets: [4, 2], riv: K.brass, rr: u * 0.017 }); B.pop();
    B.mat(K.iron); B.push().t(wr[0], wr[1] - u * 0.03, wr[2] + u * 0.05).rx(0.6).s(1.2, 0.6, 1.2).sphere(u * 0.068).pop();
    B.mat(K.bone); for (let f = -1.5; f <= 1.5; f++) { const b = [wr[0] + f * u * 0.036, wr[1] - u * 0.045, wr[2] + u * 0.09]; B.sweep([b, [b[0] + (f * 0.045 + sx * 0.02) * u, b[1] - u * 0.03, b[2] + u * 0.13], [b[0] + (f * 0.075 + sx * 0.04) * u, b[1] - u * 0.15, b[2] + u * 0.24], [b[0] + (f * 0.08 + sx * 0.03) * u, b[1] - u * 0.27, b[2] + u * 0.25]], [u * 0.026, u * 0.024, u * 0.018, u * 0.002], { sub: 2, n: 6 }); }
    B.nospin();
  }
  // the sack: pulled tight over a skull that is not there, folds gathered at the rope, a knotted tuft behind
  const sk = ['#9a8664', 0.95, 0, 0], skD = ['#77664a', 0.95, 0, 0], skS = ['#4e4230', 0.95, 0, 0], hy = chY + u * 0.4, hz = u * 0.52;
  swingD(B, 0, chY + u * 0.1, u * 0.35, 1, 0, 0, 0.08, om * 2, 0);
  B.mat(K.iron); B.sweep([[0, chY, cz], [0, chY + u * 0.14, u * 0.4], [0, chY + u * 0.24, u * 0.48]], [u * 0.1, u * 0.085, u * 0.09], { sub: 2 });
  B.mat(sk); B.sculpt([
    { b: [[0, hy + u * 0.03, hz], [u * 0.3, u * 0.33, u * 0.32]], m: sk },
    { b: [[0, hy - u * 0.14, hz + u * 0.12], [u * 0.2, u * 0.2, u * 0.2]], k: u * 0.12, m: sk },
    { b: [[0, hy + u * 0.12, hz + u * 0.27], [u * 0.2, u * 0.05, u * 0.06]], k: u * 0.08, m: sk },
    { b: [[0, hy + u * 0.0, hz + u * 0.31], [u * 0.045, u * 0.09, u * 0.06]], k: u * 0.07, m: sk },
    { b: [[u * 0.115, hy + u * 0.035, hz + u * 0.34], [u * 0.08, u * 0.055, u * 0.07]], cut: true, mir: true, k: u * 0.07, m: skD },
    { b: [[0, hy - u * 0.16, hz + u * 0.345], [u * 0.075, u * 0.03, u * 0.05]], cut: true, k: u * 0.06, m: sk },
    { b: [[0, hy + u * 0.33, hz - u * 0.12], [u * 0.11, u * 0.1, u * 0.12]], k: u * 0.1, m: skD },
  ], { cell: u * 0.043 });
  B.mat(skD); for (let i = 0; i < 5; i++) { const a = -0.9 + i * 0.45; B.sweep([[Math.sin(a) * u * 0.03, hy + u * 0.36, hz - u * 0.16], [Math.sin(a) * u * 0.13, hy + u * 0.48, hz - u * 0.24], [Math.sin(a) * u * 0.21, hy + u * 0.46 + Math.cos(a) * u * 0.07, hz - u * 0.36]], [u * 0.045, u * 0.06, u * 0.012], { sub: 2, flat: [1, 0.4], n: 8 }); }
  K.ropeBand(0, hy + u * 0.37, hz - u * 0.17, u * 0.095, u * 0.095, 0, 'y');
  // the frill below the neck rope
  B.mat(skD); B.push().t(0, chY + u * 0.2, hz - u * 0.03); B.sheet(28, 3, (f, v) => { const a = f * TAU, w = 0.2 + v * 0.13 + 0.03 * v * Math.cos(a * 9); return [Math.cos(a) * w * u, u * (0.05 - v * 0.14 - 0.03 * v * Math.sin(a * 5)), Math.sin(a) * w * u]; }); B.pop();
  K.ropeBand(0, chY + u * 0.21, hz - u * 0.02, u * 0.215, u * 0.215, 0, 'y');
  // stitches over the crown
  B.mat(skS); for (let i = 0; i < 7; i++) { const a = -0.55 + i * 0.2, y = hy + u * 0.03 + Math.cos(a) * u * 0.34, z = hz + Math.sin(a) * u * 0.33; K.seg([-u * 0.045, y - u * 0.006, z], [u * 0.045, y - u * 0.006, z + u * 0.02], u * 0.011); }
  B.nospin();
  // the bell-lantern on its chain
  swingT(B, u * 0.55, chY - u * 0.2, u * 0.4, 0, 0, 1, 0.3, 2.2, 0);
  B.mat(K.dark); K.chain([u * 0.5, chY - u * 0.02, u * 0.36], [u * 0.7, chY - u * 0.62, u * 0.4], 6, u * 0.02);
  B.push().t(u * 0.7, chY - u * 0.85, u * 0.4); B.mat(K.iron); B.revolve(HD.fillet([[0, 0.19], [0.06, 0.18], [0.115, 0.1], [0.135, -0.04], [0.19, -0.15], [0.165, -0.165], [0.115, -0.05], [0.09, 0.08], [0, 0.14]].map(p => [p[0] * u, p[1] * u]), u * 0.02), 20);
  B.mat(K.brass); for (const [y, q] of [[0.08, 0.125], [-0.12, 0.182]]) B.push().t(0, y * u, 0).torus(q * u, u * 0.014).pop(); B.push().t(0, u * 0.21, 0).rx(Math.PI / 2).torus(u * 0.04, u * 0.014).pop();
  B.mat(K.fire); K.ball(0, -u * 0.13, 0, u * 0.085, 1, 1.15, 1); B.pop(); B.nospin();
  K.banner(-u * 0.12, chY - u * 0.02, u * 0.08, u * 1.12, u * 0.36, K.clothD).banner(u * 0.15, chY - u * 0.02, u * 0.05, u * 0.92, u * 0.32, K.clothD);
  return { key: [0, chY + u * 0.1, -u * 0.05], ks: u * 0.45, keyTilt: -0.5, center: chY - u * 0.4, box: [0, chY - u * 0.3, u * 0.15, u * 0.35, u * 0.4, u * 0.4] };
}
