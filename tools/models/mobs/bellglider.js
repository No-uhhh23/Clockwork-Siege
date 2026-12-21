// Iron Bell-Glider: a great temple bell with a scowling face cast into it, studs and lotus round its shoulders, bat wings, iron fists on
// hanging arms and a log mallet swinging underneath. Its armour plates (parts 0..3) lie bent on the bell and chip off.
(B, K, HD) => {
  const u = K.u * 0.95, TAU = Math.PI * 2, { swingT } = window.__ksx, bell = K.iron;
  // the bell: a thick lip, a waist, a round crown; open below with a fire inside
  B.mat(bell); B.push().t(0, -u * 0.75, 0); B.revolve(HD.fillet([[u * 0.6, u * 0.3], [u * 0.64, u * 0.04], [u * 0.7, -u * 0.02], [u * 0.79, u * 0.0], [u * 0.8, u * 0.09], [u * 0.71, u * 0.17], [u * 0.645, u * 0.34], [u * 0.605, u * 0.62], [u * 0.585, u * 0.95], [u * 0.545, u * 1.17], [u * 0.44, u * 1.35], [u * 0.26, u * 1.45], [0, u * 1.48]], u * 0.08, 3), 40, { open: true, angle: 60 }); B.pop();
  B.mat(K.dark); B.push().t(0, -u * 0.46, 0); B.revolve([[u * 0.62, 0], [0, u * 0.001]], 24, { open: true, wear: 0 }); B.pop(); B.mat(K.fire); B.push().t(0, -u * 0.55, 0).s(1, 0.45, 1).sphere(u * 0.32).pop();
  B.mat(K.dark); for (const [y, r, t] of [[-0.52, 0.688, 0.035], [-0.44, 0.665, 0.022], [0.3, 0.578, 0.026], [0.47, 0.535, 0.022]]) B.push().t(0, y * u, 0).torus(u * r, u * t).pop();
  // studs in three rows round the back and sides, lotus petals over the crown
  B.mat(K.brass); for (let j = 0; j < 2; j++) for (let i = 0; i < 18; i++) { const a = (i + (j % 2) * 0.5) / 18 * TAU, y = 0.41 - j * 0.045 * 0, yy = j ? 0.36 : 0.42, r = j ? 0.562 : 0.548; if (Math.cos(a) > 0.72) continue; B.rivet([Math.sin(a) * u * r, yy * u, Math.cos(a) * u * r], [Math.sin(a) * u, (yy + 0.1) * u, Math.cos(a) * u], u * 0.026); }
  // the ring it hangs by: two iron serpents biting one bar
  B.mat(K.dark); B.sweep([[-u * 0.24, u * 0.66, 0], [-u * 0.23, u * 0.8, 0], [-u * 0.12, u * 0.9, 0], [0, u * 0.915, 0], [u * 0.12, u * 0.9, 0], [u * 0.23, u * 0.8, 0], [u * 0.24, u * 0.66, 0]], [u * 0.085, u * 0.06, u * 0.055, u * 0.06, u * 0.055, u * 0.06, u * 0.085], { sub: 3 }); B.mat(K.spike); for (const sx of [-1, 1]) { K.horn([sx * u * 0.23, u * 0.82, 0], [sx, 0.7, 0], u * 0.17, u * 0.035, 0.4, [0, 1, 0]); K.horn([sx * u * 0.25, u * 0.7, u * 0.04], [sx * 0.6, 0.2, 1], u * 0.12, u * 0.028, 0.4, [0, 1, 0]); }
  // the face: brows, a broad nose, cheeks and a barred, burning mouth
  B.mat(K.rust); B.sculpt([
    { b: [[u * 0.19, u * 0.265, u * 0.55], [u * 0.2, u * 0.06, u * 0.1], [0, 0.35, 0.38]], mir: true, m: K.rust },
    { b: [[0, u * 0.09, u * 0.6], [u * 0.075, u * 0.14, u * 0.12], [-0.25, 0, 0]], k: u * 0.06, m: K.rust },
    { b: [[u * 0.065, u * 0.01, u * 0.62], [u * 0.05, u * 0.045, u * 0.06]], mir: true, k: u * 0.04, m: K.rust },
    { b: [[u * 0.28, -u * 0.03, u * 0.51], [u * 0.12, u * 0.085, u * 0.11], [0, 0.45, 0.4]], mir: true, k: u * 0.06, m: K.rust },
    { b: [[0, -u * 0.44, u * 0.63], [u * 0.22, u * 0.07, u * 0.1]], k: u * 0.05, m: K.rust },
    { s: [[u * 0.27, -u * 0.12, u * 0.55], [u * 0.2, -u * 0.4, u * 0.6], u * 0.05, u * 0.055], mir: true, k: u * 0.05, m: K.rust },
  ], { cell: u * 0.052 });
  B.mat(K.fire); B.push().t(0, -u * 0.24, u * 0.575).s(1, 0.72, 0.35).sphere(u * 0.215).pop();
  K.fangs(-u * 0.17, u * 0.17, -u * 0.12, u * 0.645, 6, u * 0.12, -1).fangs(-u * 0.14, u * 0.14, -u * 0.385, u * 0.675, 5, u * 0.1, 1);
  K.lens(u * 0.165, u * 0.17, u * 0.565, u * 0.066, [0.25, -0.02, 1], { lid: 0.42 });
  // the sacred rope with its paper tags
  K.ropeBand(0, -u * 0.53, 0, u * 0.725, u * 0.725, 0, 'y');
  // plates
  const shell = (p, az0, az1, e0, e1, o) => { B.setPart(p); B.mat(p % 2 ? K.rust : K.plate); B.shell([0, -u * 0.12, 0], [u * 0.605, u * 1.06, u * 0.605], az0, az1, e0, e1, u * 0.04, Object.assign({ axis: 'y', out: u * 0.03, rim: 0.7, rivets: [3, 4], riv: K.brass, rr: u * 0.027 }, o || {})); };
  for (const s of [1, -1]) { const f = (a, b) => s > 0 ? [a, b] : [-b, -a]; shell(0, ...f(44, 96), -6, 21); shell(1, ...f(104, 172), -6, 22); }
  B.setPart(2); B.mat(K.plate); for (let i = 0; i < 6; i++) { const a = i * 60 + 30; B.shell([0, -u * 0.12, 0], [u * 0.6, u * 0.855, u * 0.6], a - 27, a + 27, 43, 71, u * 0.035, { axis: 'y', out: u * 0.03, rim: 0.7, rivets: [2, 2], riv: K.brass, rr: u * 0.024, edge: (v) => 0.02 + 0.1 * v }); }
  B.setPart(3); B.mat(K.plate); B.shell([0, -u * 0.12, 0], [u * 0.6, u * 1.06, u * 0.6], -34, 34, 22, 33.5, u * 0.045, { axis: 'y', out: u * 0.035, rim: 0.8, rivets: [5, 2], riv: K.brass, rr: u * 0.024 }); B.mat(K.spike); for (const sx of [-1, 1]) K.horn([sx * u * 0.22, u * 0.4, u * 0.52], [sx * 0.7, 0.8, 0.6], u * 0.34, u * 0.05, 0.4, [0, 1, 0]);
  B.setPart(-1);
  // pauldrons with raked horns, wings behind them
  for (const sx of [-1, 1]) { B.mat(K.rust); B.push().t(sx * u * 0.64, u * 0.22, 0).rz(-sx * 0.55); for (let i = 0; i < 3; i++) { B.mat(i % 2 ? K.plate : K.rust); B.shell([0, -u * 0.05 * i, 0], [u * (0.26 + 0.02 * i), u * 0.24, u * (0.28 + 0.02 * i)], 0, 359.9, 62 - i * 26, 89 - i * 22, u * 0.035, { axis: 'y', rim: 0.6 }); } B.mat(K.dark); B.sphere(u * 0.2); B.pop(); for (const [a, b, c] of [[0.5, 1, 0.45], [0.8, 0.9, -0.1], [0.45, 1, -0.6]]) { const l = Math.hypot(a, b, c); K.horn([sx * u * (0.64 + a / l * 0.2), u * (0.22 + b / l * 0.2), c / l * u * 0.22], [sx * a, b, c], u * 0.24, u * 0.048, 0.35, [0, 1, 0]); } }
  for (const sx of [-1, 1]) K.batWing(sx, [sx * u * 0.55, u * 0.45, -u * 0.1], u * 1.9, u * 1.2, 0.45, 5.5, K.clothD, 5, { tear: 0.8, m2: K.cloth });
  // arms and fists
  for (const sx of [-1, 1]) {
    swingT(B, sx * u * 0.65, u * 0.1, 0, 1, 0, 0, 0.25, 2.0, sx > 0); const X = sx * u;
    B.mat(K.dark); B.sweep([[X * 0.68, u * 0.14, 0], [X * 0.82, -u * 0.06, u * 0.02], [X * 0.88, -u * 0.22, u * 0.07]], [u * 0.12, u * 0.125, u * 0.085], { sub: 3 }); B.mat(K.brass); B.push().t(X * 0.88, -u * 0.23, u * 0.075).rz(Math.PI / 2).cyl(u * 0.105, u * 0.105, u * 0.2).pop();
    B.mat(K.iron); B.sweep([[X * 0.88, -u * 0.24, u * 0.08], [X * 0.88, -u * 0.36, u * 0.16], [X * 0.86, -u * 0.5, u * 0.25]], [u * 0.105, u * 0.15, u * 0.125], { sub: 3 }); B.mat(K.brass); B.push().t(X * 0.862, -u * 0.47, u * 0.235).rx(0.6).torus(u * 0.135, u * 0.025).pop();
    B.mat(K.dark); B.sculpt([{ q: [[X * 0.85, -u * 0.6, u * 0.31], [u * 0.17, u * 0.14, u * 0.15], u * 0.08, [0.2, 0, 0]], k: u * 0.05 }, ...[-1.5, -0.5, 0.5, 1.5].map(f => ({ s: [[X * 0.85 + f * u * 0.085, -u * 0.54, u * 0.45], [X * 0.85 + f * u * 0.08, -u * 0.68, u * 0.44], u * 0.056, u * 0.05], k: u * 0.022 })), { s: [[X * 0.7, -u * 0.56, u * 0.34], [X * 0.76, -u * 0.66, u * 0.5], u * 0.055, u * 0.045], k: u * 0.03 }], { cell: u * 0.043 });
    B.mat(K.spike); for (let k = -1.5; k <= 1.5; k++) K.horn([X * 0.85 + k * u * 0.085, -u * 0.54, u * 0.49], [k * 0.08, 0.15, 1], u * 0.13, u * 0.034, 0.1); B.nospin();
  }
  // the mallet
  swingT(B, 0, -u * 0.8, 0, 1, 0, 0.4, 0.35, 1.6, 0);
  B.mat(K.dark); K.chain([0, -u * 0.6, 0], [0, -u * 1.46, 0], 6, u * 0.034);
  B.push().t(0, -u * 1.65, 0).rz(Math.PI / 2); B.mat(K.wood); B.revolve(HD.fillet([[0, -u * 0.31], [u * 0.1, -u * 0.315], [u * 0.105, -u * 0.3], [u * 0.155, -u * 0.3], [u * 0.165, 0], [u * 0.155, u * 0.3], [u * 0.105, u * 0.3], [u * 0.1, u * 0.315], [0, u * 0.31]], u * 0.015, 1), 22, {}); B.mat(K.iron); for (const y of [-0.2, 0.2]) B.push().t(0, y * u, 0).tube(u * 0.185, u * 0.15, u * 0.075).pop(); B.mat(K.brass); for (const y of [-0.2, 0.2]) for (let i = 0; i < 6; i++) { const a = i / 6 * TAU; B.rivet([Math.cos(a) * u * 0.183, y * u, Math.sin(a) * u * 0.183], [Math.cos(a) * u, y * u, Math.sin(a) * u], u * 0.02); } B.pop(); B.mat(K.iron); B.push().t(0, -u * 1.48, 0).rx(Math.PI / 2).torus(u * 0.05, u * 0.02).pop();
  B.nospin();
  return { key: [0, u * 0.9, -u * 0.05], ks: u * 0.4, center: 0, plates: true, box: [0, 0, 0, u * 0.6, u * 0.6, u * 0.55] };
}
