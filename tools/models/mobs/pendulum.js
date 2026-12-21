// Pendulum Ram: a scarecrow with a split fence post for a head, on stilts. Hoops and rope for a chest, straw bursting from its joints, sickles
// for hands, and a great iron-shod log swinging on chains before it.
(B, K, HD) => {
  const u = K.u, hipY = u * 1.5, chY = u * 2.3, om = K.om(u * 1.8), { swingD, swingT, mulberry32, TAU } = window.__ksx, r = mulberry32(131);
  const pale = ['#8a6a48', 0.85, 0, 0], paleD = ['#5e4328', 0.9, 0, 0], straws = [['#a08248', 0.95, 0, 0], ['#7c6236', 0.95, 0, 0], ['#8e7340', 0.95, 0, 0]];
  // a burst of straw at p: n stalks round the direction d
  const straw = (p, d, n, len, w, spread) => { for (let i = 0; i < n; i++) { const a = i / n * TAU + r(), q = spread * (0.5 + r() * 0.6), e = [d[0] + Math.cos(a) * q, d[1], d[2] + Math.sin(a) * q], L = len * (0.7 + r() * 0.5); B.mat(straws[i % 3]); B.sweep([p, [p[0] + e[0] * L * 0.5, p[1] + e[1] * L * 0.55, p[2] + e[2] * L * 0.5], [p[0] + e[0] * L * 1.15, p[1] + e[1] * L, p[2] + e[2] * L * 1.15]], [w, w * 0.95, w * 0.15], { sub: 1, n: 5, flat: [1, 0.5], wear: 0 }); } };
  // cut end of a log: ring on ring
  const rings = (w) => B.mat(pale).revolve([[1.0, -0.06], [0.95, 0.1], [0.72, 0.16], [0.69, 0.1], [0.46, 0.18], [0.43, 0.12], [0.18, 0.2], [0, 0.16]].map(p => [p[0] * w, p[1] * w]), 20, { open: true, wear: 0, angle: 30 });
  // stilts: crooked poles, bound at the knee, on iron-shod pegs
  for (const sx of [-1, 1]) {
    swingD(B, sx * u * 0.18, hipY, 0, 1, 0, 0, 0.5, om, sx > 0);
    const hip = [sx * u * 0.18, hipY, 0], kn = [sx * u * 0.24, hipY * 0.5, u * 0.2], ft = [sx * u * 0.22, u * 0.1, 0];
    B.mat(K.wood); B.sweep([hip, [sx * u * 0.24, hipY * 0.76, u * 0.13], kn], [u * 0.1, u * 0.085, u * 0.068], { sub: 3 }); B.mat(K.woodD); B.sweep([[kn[0], kn[1] + u * 0.12, kn[2] + u * 0.05], [sx * u * 0.245, hipY * 0.27, u * 0.09], ft], [u * 0.06, u * 0.062, u * 0.05], { sub: 3 });
    B.mat(K.rope); for (let i = 0; i < 4; i++) B.push().t(kn[0], kn[1] + (i - 1.2) * u * 0.05, kn[2] + (i - 1.5) * u * 0.012).rx(i % 2 ? 0.25 : -0.1).torus(u * 0.078, u * 0.024).pop();
    straw([kn[0], kn[1] - u * 0.04, kn[2]], [0, -1, 0], 6, u * 0.2, u * 0.022, 0.35);
    B.mat(K.iron); B.push().t(sx * u * 0.232, hipY * 0.3, u * 0.105).rx(0.3).tube(u * 0.078, u * 0.05, u * 0.07).pop();
    B.mat(K.wood); B.sculpt([{ q: [[sx * u * 0.22, u * 0.055, u * 0.08], [u * 0.085, u * 0.05, u * 0.2], u * 0.045] }, { b: [[sx * u * 0.22, u * 0.1, 0], [u * 0.075, u * 0.08, u * 0.08]], k: u * 0.05 }], { cell: u * 0.04 });
    B.mat(K.iron); B.sweep([[sx * u * 0.135, u * 0.03, u * 0.14], [sx * u * 0.15, u * 0.11, u * 0.14], [sx * u * 0.22, u * 0.122, u * 0.14], [sx * u * 0.29, u * 0.11, u * 0.14], [sx * u * 0.305, u * 0.03, u * 0.14]].sort((a, b) => a[0] - b[0]), u * 0.022, { sub: 2, n: 6 });
    B.nospin();
  }
  // the post it hangs on, a yoke across the shoulders, straw packed in the hoops
  B.mat(K.woodD); B.sweep([[0, hipY - u * 0.12, 0], [u * 0.015, hipY + u * 0.4, u * 0.015], [0, chY + u * 0.3, 0]], [u * 0.1, u * 0.09, u * 0.1], { sub: 3 });
  B.mat(K.wood); B.sweep([[-u * 0.36, chY + u * 0.09, 0], [0, chY + u * 0.15, u * 0.01], [u * 0.36, chY + u * 0.1, 0]], [u * 0.06, u * 0.085, u * 0.06], { sub: 3 });
  B.mat(straws[1]); B.sculpt([{ b: [[0, chY - u * 0.2, 0], [u * 0.215, u * 0.3, u * 0.165]] }, { b: [[0, hipY + u * 0.2, 0], [u * 0.16, u * 0.17, u * 0.13]], k: u * 0.1 }], { cell: u * 0.07 });
  straw([0, chY + u * 0.02, 0], [0, 1, 0], 11, u * 0.27, u * 0.028, 0.95); straw([0, hipY + u * 0.3, 0], [0, -1, 0], 9, u * 0.22, u * 0.026, 0.8);
  B.mat(K.rust); for (let k = 0; k < 5; k++) { const w = 0.285 - k * 0.022, y = chY - u * (0.04 + k * 0.125); B.sweep(Array.from({ length: 10 }, (_, i) => { const a = i / 10 * TAU; return [Math.sin(a) * w * u, y - Math.cos(a) * u * 0.035, Math.cos(a) * w * u * 0.8]; }), u * 0.028, { loop: true, sub: 2, n: 7, flat: [0.65, 1.3] }); }
  B.mat(K.woodD); for (const a of [-0.55, 0.55, 2.4, 3.9]) B.sweep([0, 0.25, 0.5].map((t, i) => [Math.sin(a) * u * (0.275 - t * 0.17), chY + u * (0.02 - t * 1.1), Math.cos(a) * u * (0.22 - t * 0.13)]), u * 0.026, { sub: 2, n: 6 });
  K.ropeBand(0, chY - u * 0.12, 0, u * 0.3, u * 0.24, 0, 'y').ropeBand(0, chY - u * 0.38, 0, u * 0.25, u * 0.2, 0, 'y').ropeBand(0, hipY + u * 0.17, 0, u * 0.21, u * 0.165, 0, 'y');
  // a skirt of sacking
  for (let i = 0; i < 9; i++) { const a = i / 9 * TAU, L = u * (0.5 + r() * 0.3), w = u * 0.115, ph = r() * 6, t = Array.from({ length: 5 }, () => r()); B.mat(i % 3 === 1 ? ['#6a5636', 0.95, 0, 0] : K.clothD); B.sheet(4, 6, (f, v) => { const s = (f - 0.5) * 2 * w * (1 + v * 0.25), l = v * L * (v > 0.95 ? 0.72 + 0.42 * t[Math.round(f * 4)] : 1), o = u * (0.19 + v * 0.11 + 0.025 * Math.sin(v * 5 + ph + f * 3)); return [-Math.sin(a) * s + Math.cos(a) * o, hipY + u * 0.17 - l, Math.cos(a) * s + Math.sin(a) * o * 0.8]; }); }
  // the head: a split post, bark down its sides, a carved scowl, iron band, nails, a straw collar
  const h0 = chY + u * 0.2, hb = (y, a, o = 0) => { const q = u * (0.2 + 0.012 * Math.sin(a * 3 + 1) + 0.008 * Math.sin(y * 9 / u)) + o; return [Math.sin(a) * q, h0 + y, Math.cos(a) * q + y * 0.06]; };
  B.mat(K.wood); B.sculpt([{ s: [[0, h0 + u * 0.06, 0], [0, h0 + u * 0.56, u * 0.035], u * 0.2, u * 0.195] }, { q: [[0, h0 + u * 0.7, u * 0.045], [u * 0.198, u * 0.13, u * 0.198], u * 0.11] , k: u * 0.03 }, { b: [[0, h0 + u * 0.55, u * 0.2], [u * 0.17, u * 0.045, u * 0.07]], k: u * 0.05 }, { b: [[u * 0.085, h0 + u * 0.47, u * 0.235], [u * 0.062, u * 0.05, u * 0.07], [0, 0, -0.3]], cut: true, mir: true, k: u * 0.03 }, { b: [[0, h0 + u * 0.33, u * 0.22], [u * 0.12, u * 0.03, u * 0.07]], cut: true, k: u * 0.025 }, { q: [[u * 0.03, h0 + u * 0.86, u * 0.05], [u * 0.012, u * 0.16, u * 0.3], u * 0.008, [0, 0.35, 0]], cut: true, k: u * 0.03 }], { cell: u * 0.042 });
  B.mat(K.woodD); for (let i = 0; i < 9; i++) { const a = 0.95 + i * 0.55; B.sweep([hb(u * 0.02, a), hb(u * 0.28, a + 0.07 * Math.sin(i * 2), u * 0.006), hb(u * 0.55, a - 0.06 * Math.sin(i), u * 0.004), hb(u * (0.72 + 0.06 * r()), a, -u * 0.01)], [u * 0.012, u * 0.032, u * 0.026, u * 0.008], { sub: 2, n: 6, flat: [1, 0.6], up: [Math.sin(a), 0, Math.cos(a)] }); }
  B.push().t(0, h0 + u * 0.82, u * 0.05).rx(0.06); rings(u * 0.165); B.pop();
  B.mat(K.iron); B.push().t(0, h0 + u * 0.18, u * 0.012).tube(u * 0.232, u * 0.18, u * 0.085).pop(); B.mat(K.brass); for (let i = 0; i < 9; i++) { const a = i / 9 * TAU; B.rivet([Math.sin(a) * u * 0.23, h0 + u * 0.18, Math.cos(a) * u * 0.23 + u * 0.012], [Math.sin(a) * u, h0 + u * 0.18, Math.cos(a) * u], u * 0.024); }
  B.mat(K.eye); for (const s of [-1, 1]) B.push().t(s * u * 0.085, h0 + u * 0.468, u * 0.19).s(1.2, 0.85, 0.7).sphere(u * 0.04).pop();
  B.mat(K.steel); for (const [x, y] of [[-0.1, 0.33], [-0.05, 0.325], [0, 0.322], [0.05, 0.325], [0.1, 0.33]]) K.seg([x * u, h0 + y * u + u * 0.045, u * (0.21 - x * x * 3)], [x * u, h0 + y * u - u * 0.045, u * (0.21 - x * x * 3)], u * 0.01);
  for (const [a, y, l] of [[1.1, 0.64, 0.16], [-0.9, 0.7, 0.2], [2.6, 0.5, 0.17], [-2.2, 0.36, 0.15]]) { const p = hb(y * u, a), q = hb(y * u + u * l * 0.25, a, u * l); B.mat(K.steel); K.seg(p, q, u * 0.016); B.push().t(...q).sphere(u * 0.03).pop(); }
  straw([0, chY + u * 0.2, 0], [0, -0.45, 0], 13, u * 0.26, u * 0.03, 1.1); K.ropeBand(0, chY + u * 0.24, 0, u * 0.2, u * 0.2, 0, 'y');
  // sickle arms
  for (const sx of [-1, 1]) {
    swingD(B, sx * u * 0.25, chY + u * 0.1, 0, 1, 0, 0, 0.5, om, sx < 0);
    const sh = [sx * u * 0.31, chY + u * 0.1, 0], el = [sx * u * 0.45, chY - u * 0.45, u * 0.1], wr = [sx * u * 0.48, chY - u * 0.92, u * 0.33];
    B.mat(K.wood); B.sweep([sh, [sx * u * 0.42, chY - u * 0.16, u * 0.03], el], [u * 0.07, u * 0.062, u * 0.052], { sub: 3 }); B.mat(K.woodD); B.sweep([el, [sx * u * 0.48, chY - u * 0.68, u * 0.19], wr], [u * 0.052, u * 0.058, u * 0.042], { sub: 3 });
    B.mat(K.rope); for (let i = 0; i < 3; i++) B.push().t(el[0], el[1] + (i - 1) * u * 0.045, el[2] - (i - 1) * u * 0.01).rz(i % 2 ? 0.25 : -0.2).torus(u * 0.06, u * 0.021).pop();
    B.mat(K.clothD); { const t = [r(), r(), r(), r(), r()]; B.sheet(4, 4, (f, v) => { const a = (f - 0.5) * 3 + (sx > 0 ? 0 : Math.PI), q = u * (0.09 + v * 0.05); return [sx * u * (0.33 + v * 0.09) + Math.cos(a) * q, chY + u * 0.17 - v * u * 0.34 * (v > 0.95 ? 0.7 + 0.5 * t[Math.round(f * 4)] : 1), Math.sin(a) * q]; }); }
    straw(wr, [0, -0.8, 0.3], 7, u * 0.17, u * 0.022, 0.75);
    B.mat(K.woodD); B.sweep([wr, [wr[0], wr[1] - u * 0.16, wr[2] + u * 0.07]], u * 0.036); B.mat(K.brass); B.push().t(wr[0], wr[1] - u * 0.14, wr[2] + u * 0.06).rx(-0.4).torus(u * 0.045, u * 0.018).pop();
    B.mat(K.steel); B.sweep([[wr[0], wr[1] - u * 0.13, wr[2] + u * 0.05], [wr[0] + sx * u * 0.01, wr[1] - u * 0.3, wr[2] - u * 0.0], [wr[0] + sx * u * 0.02, wr[1] - u * 0.48, wr[2] + u * 0.1], [wr[0] + sx * u * 0.02, wr[1] - u * 0.5, wr[2] + u * 0.32], [wr[0] + sx * u * 0.01, wr[1] - u * 0.38, wr[2] + u * 0.46]], [u * 0.034, u * 0.062, u * 0.068, u * 0.05, u * 0.003], { sub: 4, n: 8, flat: [0.24, 1], up: [0, 0, 1], wear: 1 });
    B.nospin();
  }
  // the ram: a banded log slung on chains, swinging
  swingT(B, 0, chY - u * 0.3, u * 0.25, 1, 0, 0, 0.35, 2.0, 0);
  const ly = chY - u * 1.1, lz = u * 0.38;
  B.mat(K.dark); for (const s of [-1, 1]) { K.ball(s * u * 0.25, chY - u * 0.3, u * 0.25, u * 0.05); K.chain([s * u * 0.25, chY - u * 0.32, u * 0.25], [s * u * 0.38, ly + u * 0.24, lz], 6, u * 0.03); }
  B.mat(K.wood); B.sweep([[-u * 0.62, ly, lz], [-u * 0.2, ly + u * 0.012, lz], [u * 0.2, ly - u * 0.01, lz], [u * 0.62, ly, lz]], [u * 0.2, u * 0.212, u * 0.2, u * 0.21], { sub: 2, n: 20, caps: 'none', flat: [-1, 1] });
  B.mat(K.woodD); for (let i = 0; i < 11; i++) { const a = i / 11 * TAU, w = (x, o) => [x * u, ly + Math.sin(a + o) * u * 0.206, lz + Math.cos(a + o) * u * 0.206]; B.sweep([w(-0.56, 0), w(-0.12, 0.1 * Math.sin(i * 3)), w(0.24, -0.08), w(0.56, 0)], [u * 0.01, u * 0.027, u * 0.022, u * 0.01], { sub: 1, n: 5 }); }
  for (const s of [-1, 1]) { B.push().t(s * u * 0.625, ly, lz).rz(-s * Math.PI / 2); rings(u * 0.205); B.pop();
    B.push().t(s * u * 0.38, ly, lz).rz(Math.PI / 2); B.mat(K.iron); B.tube(u * 0.24, u * 0.19, u * 0.12); B.mat(K.brass); for (let i = 0; i < 9; i++) { const a = i / 9 * TAU; B.rivet([Math.cos(a) * u * 0.237, 0, Math.sin(a) * u * 0.237], [Math.cos(a) * u, 0, Math.sin(a) * u], u * 0.026); } B.pop(); B.mat(K.dark); B.push().t(s * u * 0.38, ly + u * 0.26, lz).rx(Math.PI / 2).torus(u * 0.05, u * 0.02).pop();
    B.mat(K.iron); B.push().t(s * u * 0.575, ly, lz).rz(Math.PI / 2).tube(u * 0.226, u * 0.19, u * 0.05).pop(); }
  // the ward: twisted rope and paper streamers round the middle
  B.push().t(0, ly, lz).rz(Math.PI / 2); K.ropeBand(0, 0, 0, u * 0.225, u * 0.225, 0, 'y').ropeBand(0, u * 0.05, 0, u * 0.225, u * 0.225, 0, 'y'); B.pop();
  B.mat(K.paper); for (const s of [-1, 1]) B.sheet(1, 6, (f, v) => [s * u * 0.13 + (f - 0.5) * u * 0.09 + ((v * 6 | 0) % 2 ? u * 0.03 : -u * 0.03), ly + u * 0.03 - v * u * 0.36, lz + u * (0.225 + 0.02 * Math.sin(v * 5))]);
  B.nospin();
  return { key: [u * 0.05, chY + u * 0.25, -u * 0.15], ks: u * 0.42, keyTilt: -0.6, center: chY - u * 0.6, ward: 1, box: [0, chY - u * 0.5, 0, u * 0.35, u * 0.8, u * 0.3] };
}
