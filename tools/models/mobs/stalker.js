// Shadow Stalker: a Noh mask with a smile and nothing behind it, floating over a tall thin iron body in a torn black robe. A fan of blades
// stands behind its head and its fingers are knives.
(B, K, HD) => {
  const u = K.u, hipY = u * 1.4, chY = u * 2.1, om = K.om(u * 1.7), { swingD, swingT, mulberry32, TAU } = window.__ksx, r = mulberry32(141);
  for (const sx of [-1, 1]) K.leg([sx * u * 0.15, hipY, 0], [sx * u * 0.2, hipY * 0.5, u * 0.18], [sx * u * 0.18, u * 0.05, -u * 0.02], u * 0.07, om, sx > 0, 0.5);
  // the body: a narrow ribbed cuirass over a wasp waist
  B.mat(K.dark); B.sculpt([
    { b: [[0, chY - u * 0.02, u * 0.06], [u * 0.3, u * 0.3, u * 0.21]] },
    { s: [[0, chY - u * 0.25, u * 0.05], [0, hipY + u * 0.16, 0], u * 0.17, u * 0.095], k: u * 0.12 },
    { b: [[0, hipY + u * 0.03, 0], [u * 0.2, u * 0.13, u * 0.15]], k: u * 0.1 },
    { b: [[u * 0.29, chY + u * 0.13, u * 0.04], [u * 0.12, u * 0.11, u * 0.12]], mir: true, k: u * 0.09 },
    { s: [[0, chY + u * 0.2, u * 0.05], [0, chY + u * 0.42, u * 0.07], u * 0.11, u * 0.075], k: u * 0.09 },
  ], { cell: u * 0.05 });
  for (let k = 0; k < 4; k++) { const w = 0.31 - k * 0.032, y = chY + u * (0.08 - k * 0.135); B.mat(k % 2 ? K.iron : K.plate); B.push().t(0, y, u * 0.06 - k * u * 0.006); B.shell([0, 0, 0], [u * w, u * 0.15, u * (0.225 - k * 0.018)], -74, 74, -46, 40, u * 0.022, { axis: 'y', out: u * 0.014, rim: 0.7, rivets: [5, 1], riv: K.brass, rr: u * 0.013 }); B.pop(); }
  K.gear(u * 0.15, chY - u * 0.12, u * 0.295, u * 0.09, 'z', 8, null, K.brass, 0);
  // the robe: a long torn skirt that opens over the legs, and sleeves of rag at the shoulders
  for (let i = 0; i < 9; i++) { const a = i / 9 * TAU + 0.2, L = u * (0.72 + r() * 0.36), w = u * 0.115, ph = r() * 6, X = Math.cos(a) * u * 0.15, Z = Math.sin(a) * u * 0.115, t = Array.from({ length: 5 }, () => r());
    swingT(B, X, hipY, Z, 1, 0, 0, 0.2, 2.1 + i * 0.3, i % 2);
    B.mat(i % 4 === 2 ? ['#3a1214', 0.95, 0, 0] : K.clothD); B.sheet(4, 7, (f, v) => { const s = (f - 0.5) * 2 * w * (1 + v * 0.35), l = v * L * (v > 0.95 ? 0.74 + 0.4 * t[Math.round(f * 4)] : 1), o = u * (0.03 + v * 0.2 + 0.03 * Math.sin(v * 4.5 + ph + f * 3)); return [X - Math.sin(a) * s + Math.cos(a) * o, hipY + u * 0.1 - l, Z + Math.cos(a) * s + Math.sin(a) * o]; }); B.nospin(); }
  K.ropeBand(0, hipY + u * 0.1, 0, u * 0.185, u * 0.14, 0, 'y').ropeBand(0, hipY + u * 0.14, 0, u * 0.17, u * 0.13, 0, 'y');
  // the collar of blades: a fan of curved swords in a bronze yoke
  B.mat(K.brass); B.sweep([[-u * 0.34, chY + u * 0.24, -u * 0.02], [-u * 0.17, chY + u * 0.31, -u * 0.15], [0, chY + u * 0.33, -u * 0.18], [u * 0.17, chY + u * 0.31, -u * 0.15], [u * 0.34, chY + u * 0.24, -u * 0.02]], u * 0.038, { sub: 3 });
  for (let i = 0; i < 7; i++) { const a = -1.2 + i * 0.4, s = Math.sin(a), c = Math.cos(a), p0 = [s * u * 0.29, chY + u * 0.29, -u * 0.07 - c * u * 0.1], p2 = [s * u * 0.62, chY + u * 1.0 + c * u * 0.32, -u * 0.32]; const mid = [(p0[0] + p2[0]) / 2 + s * u * 0.07, (p0[1] + p2[1]) / 2 - u * 0.02, -u * 0.27];
    B.mat(K.steel); B.sweep([p0, mid, p2], [u * 0.05, u * 0.062, u * 0.004], { sub: 5, n: 8, flat: [1, 0.2], up: [s * 0.3, 0, 1], wear: 1 }); B.mat(K.dark); K.ball(...p0, u * 0.055); }
  // arms: thin rods of iron, long hands of knives
  for (const sx of [-1, 1]) {
    swingD(B, sx * u * 0.3, chY + u * 0.1, u * 0.05, 1, 0, 0, 0.45, om, sx < 0);
    const sh = [sx * u * 0.32, chY + u * 0.13, u * 0.05], el = [sx * u * 0.47, chY - u * 0.5, u * 0.1], wr = [sx * u * 0.5, chY - u * 1.07, u * 0.25];
    B.mat(K.iron); B.sweep([sh, [sx * u * 0.43, chY - u * 0.18, u * 0.05], el], [u * 0.07, u * 0.068, u * 0.045], { sub: 3 });
    B.mat(K.dark); B.sweep([el, [sx * u * 0.505, chY - u * 0.76, u * 0.14], wr], [u * 0.048, u * 0.062, u * 0.036], { sub: 3 });
    B.mat(K.brass); B.push().t(...el).rz(Math.PI / 2).cyl(u * 0.066, u * 0.066, u * 0.13).pop();
    B.mat(K.plate); B.push().t(sx * u * 0.34, chY + u * 0.13, u * 0.05).rz(-sx * 0.7); for (const k of [1, 0]) { B.mat(k ? K.iron : K.plate); B.push().t(sx * k * u * 0.055, -k * u * 0.03, 0); B.shell([0, 0, 0], [u * 0.145, u * 0.13, u * 0.16], -78, 78, -60, 60, u * 0.022, { out: -k * u * 0.012, rim: 0.7, rivets: [4, 2], riv: K.brass, rr: u * 0.014 }); B.pop(); } B.pop();
    B.mat(K.clothD); { const t = [r(), r(), r(), r(), r()]; B.sheet(4, 4, (f, v) => { const a = (f - 0.5) * 2.6 + (sx > 0 ? 0 : Math.PI), q = u * (0.1 + v * 0.05); return [sx * u * (0.37 + v * 0.07) + Math.cos(a) * q, chY + u * 0.05 - v * u * 0.36 * (v > 0.95 ? 0.7 + 0.5 * t[Math.round(f * 4)] : 1), u * 0.05 + Math.sin(a) * q]; }); }
    B.mat(K.iron); B.push().t(wr[0], wr[1] - u * 0.04, wr[2] + u * 0.01).s(1.15, 1.2, 0.7).sphere(u * 0.062).pop();
    B.mat(K.steel); for (let f = -1.5; f <= 1.5; f++) { const b = [wr[0] + f * u * 0.036, wr[1] - u * 0.09, wr[2] + u * 0.02]; B.sweep([b, [b[0] + f * u * 0.03, b[1] - u * 0.16, b[2] + u * 0.09], [b[0] + f * u * 0.05, b[1] - u * 0.5 + Math.abs(f) * u * 0.05, b[2] + u * 0.07]], [u * 0.022, u * 0.03, u * 0.002], { sub: 4, n: 7, flat: [0.5, 1], wear: 1 }); }
    B.sweep([[wr[0] - sx * u * 0.05, wr[1] - u * 0.04, wr[2] + u * 0.03], [wr[0] - sx * u * 0.13, wr[1] - u * 0.13, wr[2] + u * 0.09], [wr[0] - sx * u * 0.12, wr[1] - u * 0.32, wr[2] + u * 0.1]], [u * 0.02, u * 0.026, u * 0.002], { sub: 3, n: 7, flat: [0.5, 1] });
    B.nospin();
  }
  // the mask
  swingD(B, 0, chY + u * 0.3, u * 0.1, 1, 0, 0, 0.06, om * 2, 0);
  const my = chY + u * 0.56, wh = ['#d9d3c6', 0.34, 0, 0.05], ink = ['#0a0606', 0.6, 0, 0], hair = ['#14100f', 0.55, 0, 0], lip = ['#6e1210', 0.4, 0, 0.15];
  B.mat(hair); B.sculpt([{ b: [[0, my + u * 0.05, u * 0.03], [u * 0.235, u * 0.29, u * 0.22]] }, { b: [[0, my + u * 0.32, -u * 0.03], [u * 0.1, u * 0.09, u * 0.1]], k: u * 0.07 }], { cell: u * 0.05 });
  B.mat(wh); B.sculpt([
    { b: [[0, my + u * 0.02, u * 0.17], [u * 0.215, u * 0.285, u * 0.125]], m: wh },
    { b: [[0, my - u * 0.17, u * 0.21], [u * 0.105, u * 0.095, u * 0.1]], k: u * 0.08, m: wh },
    { s: [[0, my + u * 0.1, u * 0.27], [0, my - u * 0.035, u * 0.315], u * 0.022, u * 0.034], k: u * 0.045, m: wh },
    { b: [[u * 0.11, my - u * 0.04, u * 0.235], [u * 0.07, u * 0.065, u * 0.055]], mir: true, k: u * 0.06, m: wh },
    { b: [[u * 0.09, my + u * 0.125, u * 0.265], [u * 0.08, u * 0.028, u * 0.035], [0, 0, 0.12]], mir: true, k: u * 0.045, m: wh },
    { b: [[u * 0.09, my + u * 0.065, u * 0.3], [u * 0.066, u * 0.02, u * 0.05], [0, 0, -0.18]], cut: true, mir: true, k: u * 0.02, m: wh },
    { b: [[0, my - u * 0.13, u * 0.325], [u * 0.075, u * 0.012, u * 0.04]], cut: true, k: u * 0.03, m: wh },
  ], { cell: u * 0.028, wear: 0 });
  B.mat(ink); for (const s of [-1, 1]) B.sweep([[s * u * 0.028, my + u * 0.058, u * 0.277], [s * u * 0.085, my + u * 0.077, u * 0.283], [s * u * 0.152, my + u * 0.066, u * 0.243]], [u * 0.006, u * 0.024, u * 0.006], { sub: 3, n: 8, flat: [0.8, 1] });
  B.mat(K.eye); for (const s of [-1, 1]) B.push().t(s * u * 0.088, my + u * 0.073, u * 0.297).s(1.35, 0.75, 0.6).sphere(u * 0.017).pop();
  B.mat(ink); for (const s of [-1, 1]) { B.push().t(s * u * 0.09, my + u * 0.205, u * 0.262).rz(-s * 0.1).s(1.7, 0.75, 0.4).sphere(u * 0.028).pop(); }
  { const q = [[-0.112, -0.095, 0.238], [-0.062, -0.13, 0.288], [0, -0.142, 0.31], [0.062, -0.13, 0.288], [0.112, -0.095, 0.238]].map(p => [p[0] * u, my + p[1] * u, p[2] * u]); B.mat(lip); B.sweep(q, [u * 0.004, u * 0.021, u * 0.026, u * 0.021, u * 0.004], { sub: 3, n: 8 }); B.mat(ink); B.sweep(q.map(p => [p[0] * 0.92, p[1] + u * 0.005, p[2] + u * 0.018]), [u * 0.003, u * 0.008, u * 0.01, u * 0.008, u * 0.003], { sub: 3, n: 6 }); }
  // straight black hair falling behind, tied with a red cord
  B.mat(hair); for (let i = 0; i < 9; i++) { const a = -1.5 + i * 0.375 + Math.PI, X = Math.sin(a), Z = Math.cos(a); B.sweep([[X * u * 0.12, my + u * 0.27, Z * u * 0.12], [X * u * 0.235, my + u * 0.08, u * 0.02 + Z * u * 0.21], [X * u * 0.25, my - u * 0.22, Z * u * 0.22], [X * u * 0.22, my - u * (0.46 + 0.1 * (i % 3)), Z * u * 0.24]], [u * 0.05, u * 0.062, u * 0.05, u * 0.006], { sub: 2, n: 6, flat: [1, 0.4], up: [X, 0, Z], wear: 0 }); }
  B.mat(['#8a1c18', 0.8, 0, 0.05]); B.sweep(Array.from({ length: 10 }, (_, i) => { const a = i / 10 * TAU; return [Math.sin(a) * u * 0.232, my + u * 0.14 - Math.cos(a) * u * 0.03, u * 0.05 + Math.cos(a) * u * 0.235]; }), u * 0.013, { loop: true, sub: 2, n: 6 });
  B.nospin();
  // the smoke pots on its back
  for (const sx of [-1, 1]) K.stack(sx * u * 0.15, chY - u * 0.08, -u * 0.17, u * 0.07, u * 0.42, false);
  return { key: [0, chY + u * 0.1, -u * 0.22], ks: u * 0.42, keyTilt: -0.7, center: chY - u * 0.5, smoke: 1, box: [0, chY - u * 0.4, u * 0.05, u * 0.3, u * 0.7, u * 0.25] };
}
