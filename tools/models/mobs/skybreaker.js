// Tesso-Skybreaker: a flying furnace. A fat riveted boiler with a burning maw, a spiked roller held out in front on bent arms, twin rotors on
// outriggers, bat wings, three stacks and maces hanging from its keel. Armour plates are parts 0..3.
(B, K, HD) => {
  const u = K.u * 0.8, TAU = Math.PI * 2, { swingT } = window.__ksx;
  // hull and boiler, one casting
  B.mat(K.iron); B.sculpt([
    { q: [[0, -u * 0.06, 0], [u * 0.56, u * 0.36, u * 0.76], u * 0.27], m: K.iron },
    { b: [[0, u * 0.4, -u * 0.06], [u * 0.58, u * 0.57, u * 0.92]], k: u * 0.16, m: K.rust },
    { s: [[0, -u * 0.36, -u * 0.55], [0, -u * 0.38, u * 0.5], u * 0.17, u * 0.17], k: u * 0.16, m: K.dark },
    { s: [[0, u * 0.18, -u * 0.7], [0, u * 0.3, -u * 1.08], u * 0.4, u * 0.24], k: u * 0.3, m: K.iron },
    { q: [[0, u * 0.24, u * 0.74], [u * 0.4, u * 0.3, u * 0.2], u * 0.14], k: u * 0.12, m: K.iron },
    { b: [[u * 0.25, u * 0.66, u * 0.74], [u * 0.24, u * 0.075, u * 0.17], [0, 0.35, 0.3]], mir: true, k: u * 0.07, m: K.dark },
    { q: [[0, u * 0.24, u * 1.0], [u * 0.3, u * 0.2, u * 0.2], u * 0.12], cut: true, k: u * 0.05, m: K.dark },
  ], { cell: u * 0.074 });
  B.mat(K.fire); B.push().t(0, u * 0.24, u * 0.8).box(u * 0.58, u * 0.36, u * 0.08, u * 0.03).pop();
  B.mat(K.dark); for (let i = -2; i <= 2; i++) B.sweep([[i * u * 0.115, u * 0.03, u * 0.92], [i * u * 0.12, u * 0.24, u * 0.985], [i * u * 0.115, u * 0.45, u * 0.92]], u * 0.022, { sub: 3, n: 7 });
  K.fangs(-u * 0.26, u * 0.26, u * 0.47, u * 0.97, 6, u * 0.11, -1).fangs(-u * 0.22, u * 0.22, u * 0.0, u * 0.96, 5, u * 0.1, 1);
  K.lens(u * 0.27, u * 0.575, u * 0.83, u * 0.095, [0.4, 0.05, 1], { lid: 0.3 });
  B.mat(K.spike); for (const sx of [-1, 1]) K.horn([sx * u * 0.4, u * 0.7, u * 0.66], [sx * 0.9, 0.7, 0.35], u * 0.5, u * 0.075, 0.5, [0, 0.7, 0.7]);
  // boiler hoops with rivets, a seam of light between hull and boiler
  for (const [z, k] of [[-0.62, 0.8], [-0.2, 0.99], [0.24, 0.96]]) { B.mat(K.dark); const p = []; for (let i = 0; i <= 10; i++) { const a = (-105 + i * 21) * Math.PI / 180; p.push([Math.sin(a) * u * 0.6 * k, u * 0.4 + Math.cos(a) * u * 0.59 * k, z * u]); } B.sweep(p, u * 0.042, { sub: 2, flat: [1, 0.55], n: 8, up: [0, 0, 1] }); B.mat(K.brass); for (let i = 1; i < 10; i++) { const q = p[i]; B.rivet([q[0], q[1], q[2] + u * 0.0], [q[0] * 3, (q[1] - u * 0.4) * 3 + u * 0.4, q[2]], u * 0.036); } }
  for (const sx of [-1, 1]) { B.mat(K.fire); for (let i = 0; i < 5; i++) { const z = u * (-0.52 + i * 0.13); B.sweep([[sx * u * 0.53, -u * 0.02, z], [sx * u * 0.575, u * 0.06, z], [sx * u * 0.57, u * 0.15, z]], u * 0.024, { sub: 2, n: 6 }); }
    B.mat(K.brass); B.sweep([[sx * u * 0.5, u * 0.05, u * 0.7], [sx * u * 0.66, u * 0.2, u * 0.45], [sx * u * 0.67, u * 0.25, -u * 0.2], [sx * u * 0.55, u * 0.42, -u * 0.66], [sx * u * 0.32, u * 0.86, -u * 0.6]], u * 0.045, { sub: 4 }); }
  // the roller: a ribbed iron drum in three rows of hooked thorns, on two bent arms
  { const y = -u * 0.25, z = u * 1.2, r = u * 0.45, w = u * 0.9; B.spin(0, y, z, 1, 0, 0, 1 / r, 0); B.push().t(0, y, z).rz(Math.PI / 2);
    B.mat(K.iron); B.revolve(HD.fillet([[0, -w * 0.42], [r * 0.34, -w * 0.43], [r * 0.4, -w * 0.4], [r * 0.78, -w * 0.4], [r * 0.86, -w * 0.5], [r, -w * 0.47], [r, w * 0.47], [r * 0.86, w * 0.5], [r * 0.78, w * 0.4], [r * 0.4, w * 0.4], [r * 0.34, w * 0.43], [0, w * 0.42]], r * 0.05, 2), 32, {}); B.mat(K.steel); for (const h of [-0.46, -0.155, 0.155, 0.46]) B.push().t(0, h * w, 0).torus(r * 1.0, r * 0.055).pop();
    B.mat(K.dark); B.cyl(r * 0.26, r * 0.26, w * 1.12); B.mat(K.brass); for (const s of [-1, 1]) for (let i = 0; i < 6; i++) { const a = i / 6 * TAU; B.rivet([Math.cos(a) * r * 0.59, s * w * 0.4, Math.sin(a) * r * 0.59], [Math.cos(a) * r * 0.59, s * w, Math.sin(a) * r * 0.59], r * 0.075); } B.pop();
    B.mat(K.spike); for (let j = 0; j < 3; j++) for (let i = 0; i < 9; i++) { const a = (i + j / 3) / 9 * TAU, d = [0, Math.cos(a), Math.sin(a)]; K.horn([(j - 1) * w * 0.31, y + d[1] * r * 0.97, z + d[2] * r * 0.97], d, r * 0.42, r * 0.1, 0.3, [0, -d[2], d[1]]); } B.nospin();
    for (const sx of [-1, 1]) { B.mat(K.iron); B.sweep([[sx * u * 0.46, -u * 0.12, u * 0.45], [sx * u * 0.6, -u * 0.08, u * 0.8], [sx * u * 0.57, -u * 0.14, u * 1.05], [sx * u * 0.54, -u * 0.25, u * 1.2]], [u * 0.12, u * 0.1, u * 0.085, u * 0.09], { sub: 4 }); B.mat(K.brass); B.push().t(sx * u * 0.55, y, z).rz(Math.PI / 2).cyl(u * 0.13, u * 0.13, u * 0.1).pop(); B.mat(K.steel); K.seg([sx * u * 0.52, -u * 0.36, u * 0.5], [sx * u * 0.57, -u * 0.28, u * 1.06], u * 0.032); } }
  K.stack(-u * 0.3, u * 0.82, -u * 0.5, u * 0.12, u * 0.68).stack(0, u * 0.9, -u * 0.6, u * 0.135, u * 0.8).stack(u * 0.3, u * 0.82, -u * 0.5, u * 0.12, u * 0.63);
  // outriggers and rotors
  for (const sx of [-1, 1]) { B.mat(K.dark); B.sweep([[sx * u * 0.42, u * 0.55, -u * 0.1], [sx * u * 0.75, u * 0.6, -u * 0.1], [sx * u * 1.1, u * 0.72, -u * 0.1], [sx * u * 1.3, u * 0.98, -u * 0.1]], [u * 0.12, u * 0.09, u * 0.08, u * 0.09], { sub: 4 }); B.mat(K.steel); K.seg([sx * u * 0.55, u * 0.25, -u * 0.1], [sx * u * 1.12, u * 0.68, -u * 0.1], u * 0.03); B.mat(K.brass); B.push().t(sx * u * 1.3, u * 0.98, -u * 0.1); B.revolve(HD.fillet([[0, -u * 0.12], [u * 0.12, -u * 0.09], [u * 0.14, u * 0.04], [u * 0.08, u * 0.12], [0, u * 0.13]], u * 0.02, 1), 16, {}); B.pop(); K.prop(sx * u * 1.3, u * 1.2, -u * 0.1, u * 1.0, 3, sx * 26, { mast: 0.2, w: 0.19 }); }
  for (const sx of [-1, 1]) K.batWing(sx, [sx * u * 0.55, u * 0.2, -u * 0.4], u * 1.85, u * 1.1, 0.35, 4.5, K.clothD, 5, { tear: 0.8, m2: K.cloth });
  // tail fins
  B.mat(K.rust); K.leaf([0, u * 0.32, -u * 1.05], [0, 0.6, -1], [1, 0, 0], u * 0.62, u * 0.36, u * 0.05, 0, { k: 0.5 }); for (const sx of [-1, 1]) K.leaf([sx * u * 0.06, u * 0.28, -u * 1.08], [sx * 0.8, 0.05, -1], [0, 1, 0], u * 0.6, u * 0.28, u * 0.045, 0.1, { k: 0.5 });
  // maces under the keel, claws at the front
  for (const [x, z] of [[-0.35, -0.4], [0.35, 0.2], [0, -0.1]]) { swingT(B, x * u, -u * 0.45, z * u, 1, 0, 0.3, 0.3, 1.5 + x, x > 0); B.mat(K.dark); K.chain([x * u, -u * 0.36, z * u], [x * u, -u * 1.2, z * u], 6, u * 0.04); K.mace(x * u, -u * 1.38, z * u, u * 0.21, 12); B.nospin(); }
  for (const sx of [-1, 1]) K.talon([sx * u * 0.4, -u * 0.34, u * 0.42], [sx * u * 0.5, -u * 0.9, u * 0.72], u * 0.075, u * 0.26);
  // plates: front flanks, rear flanks, saddle, brow
  const pl = { rim: 0.7, rivets: [4, 3], riv: K.brass, rr: u * 0.034, out: u * 0.03 };
  for (const [p, z] of [[0, 0.32], [1, -0.36]]) { B.setPart(p); for (const s of [1, -1]) for (let j = 0; j < 2; j++) { B.mat(j ? K.rust : K.plate); const f = j ? [96, 138] : [58, 102]; B.shell([0, u * 0.12, z * u], [u * (j ? 0.63 : 0.66), u * 0.6, u * 0.5], s > 0 ? f[0] : -f[1], s > 0 ? f[1] : -f[0], -42, 42, u * 0.045, pl); } }
  B.setPart(2); for (let i = 0; i < 3; i++) { B.mat(i % 2 ? K.rust : K.plate); B.push().t(0, u * 0.4, u * (0.36 - i * 0.24)).rx(0.1); B.shell([0, 0, 0], [u * 0.6, u * 0.6, u * 0.36], -44, 44, -44, 26, u * 0.045, pl); B.pop(); }
  B.setPart(3); B.mat(K.plate); B.shell([0, u * 0.4, u * 0.1], [u * 0.55, u * 0.52, u * 0.74], -46, 46, 40, 58, u * 0.045, { ...pl, out: u * 0.05 }); B.mat(K.spike); K.horn([0, u * 0.9, u * 0.62], [0, 0.8, 0.8], u * 0.42, u * 0.065, 0.4, [0, 1, 0]); B.setPart(-1);
  K.banner(-u * 0.5, u * 0.5, -u * 0.75, u * 1.0, u * 0.35);
  // the key's saddle
  B.mat(K.brass); B.push().t(0, u * 0.95, u * 0.25).cyl(u * 0.16, u * 0.12, u * 0.12).pop();
  return { key: [0, u * 1.0, u * 0.25], ks: u * 0.4, center: 0, plates: true, box: [0, 0, 0, u * 0.62, u * 0.5, u * 0.82] };
}
