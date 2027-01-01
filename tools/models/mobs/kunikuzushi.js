// Tesso-Breaker: the iron-rat siege engine. Two great treads, a boiler of a body, a snouted rat's head with a furnace in its jaws, a curved
// thorned plow between spiked rollers, two cranes swinging maces, three stacks. The furnace cannon (part `gun`) turns to aim.
(MB, kitFor, HD, X) => {
  const B = new MB(), G = new MB(), K = kitFor(B), C = kitFor(G), { swingT, mobKey } = X, TAU = Math.PI * 2, PI = Math.PI;
  for (const s of [-1, 1]) {
    K.tread(s * 2.4, 9.5, 2.0, 1.4, -0.6);
    // a bent mudguard over each belt, on brackets, studded along its edge
    B.mat(K.rust); B.sweep([[s * 2.45, 1.0, 4.5], [s * 2.45, 1.95, 4.05], [s * 2.45, 2.28, 2.9], [s * 2.45, 2.3, 0], [s * 2.45, 2.3, -3.6], [s * 2.45, 2.05, -5.0], [s * 2.45, 1.2, -5.65]], 0.8, { flat: [1.05, 0.13], sub: 3, n: 16, up: [0, 1, 0.01] });
    B.mat(K.brass); for (let i = 0; i < 11; i++) B.rivet([s * 3.0, 2.34, 2.8 - i * 0.62], [s * 3.0, 4, 2.8 - i * 0.62], 0.085);
    B.mat(K.spike); for (let i = 0; i < 4; i++) K.horn([s * 3.2, 2.32, 2.2 - i * 1.6], [s, 0.5, 0], 0.75, 0.19, 0.3, [0, 0.6, -0.6]);
  }
  // ---- the chassis and the boiler
  B.mat(K.iron); B.sculpt([
    { q: [[0, 2.1, -0.8], [1.75, 0.65, 4.3], 0.35] },
    { b: [[0, 3.2, -1.6], [1.85, 1.35, 3.3]], k: 0.45 },
    { b: [[0, 3.0, 2.0], [1.75, 1.35, 1.5]], k: 0.5 },
    { q: [[0, 3.3, -4.5], [1.35, 0.95, 0.5], 0.4], k: 0.35, m: K.dark },
  ], { cell: 0.28, base: true });
  for (const [z, r, m] of [[0.6, 1.0, K.rust], [-0.9, 1.05, K.iron], [-2.4, 1.02, K.rust], [-3.7, 0.86, K.iron]]) { B.mat(m); B.shell([0, 3.15, z], [1.95 * r, 1.5 * r, 1.0], -104, 104, -40, 40, 0.11, { rim: 0.9, rivets: [9, 2], riv: K.brass, rr: 0.08 }); }
  for (const s of [-1, 1]) { B.mat(K.brass); B.sweep([[s * 1.75, 2.6, 1.2], [s * 2.05, 3.1, 0.4], [s * 2.02, 3.1, -2.2], [s * 1.6, 3.9, -3.2]], 0.13, { sub: 4 }); B.mat(K.dark); B.sweep([[s * 1.8, 2.3, 0.8], [s * 2.0, 2.65, 0], [s * 1.98, 2.65, -3.2], [s * 1.2, 3.4, -4.4]], 0.17, { sub: 4 }); }
  // ---- the rat: a long wedge of a skull over a furnace jaw; round ears, lidded eyes, chisel teeth, iron whiskers
  B.push().t(0, 3.9, 3.1).s(1.3, 1.32, 1.22).t(0, -3.45, -2.9);
  const hole = ['#0a0706', 0.9, 0, 0], bn = ['#a49572', 0.55, 0, 0], hot = ['#ff6a1a', 0.5, 0, 4.2];
  B.mat(K.plate); B.sculpt([
    { b: [[0, 3.8, 2.9], [1.55, 1.1, 1.4]] }, { s: [[0, 3.8, 3.5], [0, 3.45, 5.1], 0.95, 0.42], k: 0.35 }, { b: [[0, 3.48, 5.35], [0.28, 0.22, 0.22]], k: 0.08, m: K.dark }, { s: [[0.14, 4.25, 4.75], [1.35, 4.95, 3.1], 0.26, 0.27], mir: true, k: 0.1, m: K.iron }, { b: [[1.12, 3.5, 3.4], [0.42, 0.38, 0.95], [0, 0.2, 0]], mir: true, k: 0.22 }, { s: [[0, 4.2, 4.9], [0, 4.85, 2.6], 0.14, 0.24], k: 0.14, m: K.iron },
    { b: [[0.82, 4.12, 4.15], [0.5, 0.24, 0.62], [0.1, 0.25, 0.5]], mir: true, cut: true, k: 0.05, m: hole }, { q: [[0, 2.85, 4.2], [0.95, 0.42, 1.25], 0.2], cut: true, k: 0.08, m: hole }, { s: [[1.0, 3.25, 4.3], [1.55, 3.45, 3.1], 0.2, 0.08], mir: true, cut: true, k: 0.05, m: hole },
    { s: [[0.25, 3.72, 5.15], [0.75, 3.9, 4.75], 0.05, 0.05], mir: true, cut: true, k: 0.03, m: hole }, { s: [[0.3, 3.95, 4.95], [0.8, 4.05, 4.6], 0.045, 0.045], mir: true, cut: true, k: 0.03, m: hole },
  ], { cell: 0.11, base: true });
  B.mat(K.rust); B.sculpt([{ s: [[1.15, 2.9, 2.9], [0.55, 1.55, 4.55], 0.34, 0.26], mir: true }, { b: [[0, 1.5, 4.75], [0.62, 0.24, 0.4]], k: 0.2 }, { b: [[0, 1.75, 3.7], [0.85, 0.2, 1.0]], k: 0.2, m: K.dark }], { cell: 0.14, base: true });
  B.mat(hot); B.push().t(0, 2.5, 3.5).s(0.85, 0.6, 0.5).sphere(1).pop(); K.flame([0.25, 2.2, 3.9], [0.15, 0.7, 1], 1.0, 0.16, hot, ['#ffd070', 0.4, 0, 6], 1).flame([-0.3, 2.15, 3.8], [-0.15, 0.6, 1], 0.85, 0.15, hot, ['#ffd070', 0.4, 0, 6], -1);
  B.mat(bn); for (const s of [-1, 1]) { B.sweep([[s * 0.2, 3.25, 5.15], [s * 0.21, 2.55, 5.42], [s * 0.15, 1.75, 5.3]], [0.19, 0.17, 0.03], { sub: 3, flat: [1, 0.6] }); B.sweep([[s * 0.17, 1.6, 4.95], [s * 0.18, 2.2, 5.1], [s * 0.15, 2.75, 5.0]], [0.16, 0.14, 0.03], { sub: 3, flat: [1, 0.6] }); for (let i = 0; i < 6; i++) { const L = 0.5 + (i * 3 % 4) * 0.12; K.horn([s * (0.48 + i * 0.12), 3.2 + i * 0.03, 4.95 - i * 0.32], [s * 0.1, -1, 0.1], L, 0.095, 0.12); K.horn([s * (0.48 + i * 0.1), 1.72 + i * 0.2, 4.7 - i * 0.28], [s * 0.1, 1, 0.1], L, 0.09, 0.12); } }
  B.mat(['#ffd070', 0.3, 0, 7]); for (const s of [-1, 1]) B.push().t(s * 0.84, 4.1, 3.98).ry(s * 0.35).rz(s * 0.5).s(1.9, 0.6, 0.9).sphere(0.13).pop();
  for (const s of [-1, 1]) {
    // ears: rags of iron, bitten through
    B.mat(K.rust); for (let i = 0; i < 4; i++) { const a = -0.5 + i * 0.38; B.sweep([[s * 1.15, 4.6, 2.5 - i * 0.08], [s * (1.45 + Math.sin(a) * 0.5), 5.1 + Math.cos(a) * 0.35, 2.2 - i * 0.12], [s * (1.5 + Math.sin(a) * 1.15), 5.0 + Math.cos(a) * (1.25 - (i % 2) * 0.4), 1.8 - i * 0.15]], [0.3, 0.34, 0.02], { sub: 3, flat: [1, 0.3], n: 8 }); }
    K.gash([[s * 1.3, 4.5, 3.4], [s * 1.55, 4.0, 3.35], [s * 1.48, 3.6, 3.7]], 0.045, hot, 4 + s);
    B.mat(K.steel); for (let i = 0; i < 4; i++) B.sweep([[s * 0.36, 3.5 - i * 0.1, 5.1], [s * (1.1 + i * 0.1), 3.75 - i * 0.3, 5.35], [s * (1.95 + i * 0.05), 3.4 - i * 0.45, 5.15]], [0.05, 0.04, 0.01], { sub: 4, n: 5 });
  }
  B.pop();
  for (const s of [-1, 1]) for (let i = 0; i < 4; i++) K.skullet([s * 3.0, 3.1 + (i % 2) * 0.12, 1.2 - i * 1.15], 0.44, s * 1.35, 0.05, bn, { cell: 0.2, hole, eye: i % 3 === 0 ? hot : null });
  for (let i = 0; i < 6; i++) K.skullet([(i - 2.5) * 1.05, 1.78, 6.5 - Math.abs(i - 2.5) * 0.06], 0.4, (i - 2.5) * -0.08, -0.1, bn, { cell: 0.22, hole });
  for (const [x, y, z, d, L] of [[1.0, 5.4, 0.4, [0.5, 1, 0.1], 2.6], [-1.2, 5.3, -0.8, [-0.7, 1, -0.2], 3.0], [0.4, 5.6, -1.4, [0.2, 1, -0.5], 2.4]]) K.stuck([x, y, z], d, L, 0.07);
  B.mat(K.spike); for (let i = 0; i < 5; i++) K.horn([0, 4.86 - i * 0.03 - (i > 3 ? 0.1 : 0), 3.7 - i * 0.55], [0, 1, -0.35], 0.7 + i * 0.12, 0.17, 0.3);
  // ---- the plow: a dished blade with a cutting lip and two rows of thorns, on two rams
  const pl = (u, v, h) => { const x = (u - 0.5) * 2, a = 0.95 - v * 1.35; return [x * 2.7, 1.25 - Math.sin(a) * 1.15, 5.0 - Math.abs(x) * Math.abs(x) * 0.5 + (1 - Math.cos(a)) * 1.5 + h * 0.13]; };
  B.mat(K.steel); { const rows = []; for (let j = 0; j <= 10; j++) { const r = []; for (let i = 0; i <= 14; i++) r.push(pl(i / 14, j / 10, 1)); for (let i = 14; i >= 0; i--) r.push(pl(i / 14, j / 10, -1)); rows.push(r); } B.surf(rows, { close: true, angle: 50 }); }
  B.mat(K.dark); for (const v of [0.02, 0.98]) B.sweep([0, 0.25, 0.5, 0.75, 1].map(u => pl(u, v, 0)), 0.17, { sub: 4 }); for (const u of [0.01, 0.99]) B.sweep([0, 0.33, 0.66, 1].map(v => pl(u, v, 0)), 0.15, { sub: 3 });
  for (let j = 0; j < 2; j++) for (let i = 0; i < 7 - j; i++) { const u = (i + 0.5 + j * 0.5) / 7, p = pl(u, 0.32 + j * 0.36, 1); K.horn(p, [(u - 0.5) * 0.9, 0.25, 1], 0.78, 0.19, 0.3, [0, 0.6, 0]); }
  for (const s of [-1, 1]) { B.mat(K.steel); K.seg([s * 1.3, 1.6, 3.2], [s * 1.5, 1.2, 4.9], 0.15); B.mat(K.brass); K.seg([s * 1.28, 1.65, 2.9], [s * 1.4, 1.42, 4.1], 0.25); }
  // the spiked rollers either side of the jaw
  for (const s of [-1, 1]) K.wheelSpk(s * 3.45, 1.6, 2.9, 1.6, 0.6, 14); B.mat(K.iron); K.seg([-3.7, 1.6, 2.9], [3.7, 1.6, 2.9], 0.3, 0.3);
  // ---- the rear ram, banded and capped
  B.mat(K.wood); B.sweep([[0, 3.2, -4.8], [0, 3.08, -6.6], [0, 3.0, -8.1]], [0.62, 0.66, 0.63], { sub: 3 }); B.mat(K.woodD); for (let i = 0; i < 8; i++) { const a = i / 8 * TAU; B.sweep([[Math.cos(a) * 0.62, 3.18 + Math.sin(a) * 0.62, -5.0], [Math.cos(a + 0.15) * 0.66, 3.08 + Math.sin(a + 0.15) * 0.66, -6.5], [Math.cos(a) * 0.64, 3.0 + Math.sin(a) * 0.64, -7.9]], 0.07, { sub: 3, n: 5 }); }
  for (const z of [-5.5, -7.0]) { B.mat(K.iron); B.push().t(0, 3.13 + (z + 5.5) * 0.07, z).rx(PI / 2).tube(0.8, 0.6, 0.34).pop(); B.mat(K.brass); for (let i = 0; i < 8; i++) { const a = i / 8 * TAU, y = 3.13 + (z + 5.5) * 0.07; B.rivet([Math.cos(a) * 0.79, y + Math.sin(a) * 0.79, z], [Math.cos(a) * 2, y + Math.sin(a) * 2, z], 0.075); } }
  B.mat(K.iron); B.push().t(0, 3.0, -8.1).rx(-PI / 2); B.revolve(HD.fillet([[0.78, -0.4], [0.8, 0.05], [0.5, 0.35], [0, 0.42]], 0.08, 2), 26, { open: true, angle: 50 }); B.pop(); B.mat(K.spike); K.horn([0, 3.0, -8.45], [0, 0, -1], 1.0, 0.27, 0); for (let i = 0; i < 6; i++) { const a = i / 6 * TAU; K.horn([Math.cos(a) * 0.5, 3.0 + Math.sin(a) * 0.5, -8.32], [Math.cos(a) * 0.7, Math.sin(a) * 0.7, -1], 0.5, 0.14, 0.1, [0, 0, -1]); }
  // ---- the cranes: bowed timber jibs with a strut and a sheave; maces swing from their chains
  for (const s of [-1, 1]) {
    B.mat(K.woodD); B.sweep([[s * 1.5, 3.8, -2.6], [s * 1.95, 6.2, -1.9], [s * 2.6, 7.9, -0.6], [s * 3.2, 7.35, 1.6]], [0.3, 0.27, 0.24, 0.17], { sub: 5 }); B.mat(K.iron); B.sweep([[s * 1.6, 4.2, -0.6], [s * 1.95, 5.8, -0.6], [s * 2.5, 7.55, -0.55]], 0.11, { sub: 3 });
    B.mat(K.brass); for (const [x, y, z] of [[1.72, 5.0, -2.33], [2.15, 6.8, -1.6]]) B.push().t(s * x, y, z).rx(0.35).rz(-s * 0.25).torus(0.3, 0.08).pop(); B.push().t(s * 3.2, 7.3, 1.55).rz(PI / 2).cyl(0.36, 0.36, 0.26).pop(); B.push().t(s * 2.6, 7.9, -0.6).rz(PI / 2).cyl(0.34, 0.34, 0.62).pop();
    swingT(B, s * 3.2, 7.2, 1.6, 1, 0, 0.2, 0.25, 1.3, s > 0); B.mat(K.dark); K.chain([s * 3.2, 7.2, 1.6], [s * 3.2, 4.5, 1.6], 8, 0.1); K.mace(s * 3.2, 3.8, 1.6, 0.7, 14); B.nospin();
  }
  K.stack(-1.0, 3.9, -3.3, 0.42, 3.1).stack(1.0, 3.9, -3.5, 0.37, 2.5).stack(0, 3.8, -4.2, 0.48, 3.7);
  K.gear(2.12, 3.2, -1.65, 0.85, 'x', 12, 0.26).gear(-2.12, 3.2, -0.1, 0.72, 'x', 10, 0.26);
  K.banner(-1.75, 3.7, -4.6, 6.7, 2.0).banner(1.75, 3.7, -4.6, 6.2, 1.8, K.clothD);
  mobKey(B, 0, 4.4, -1.9, 1.4, -0.3);
  // ---- the furnace cannon: a riveted dome on a ring, a swelling banded barrel with a dragon's lip
  G.mat(C.dark); G.push().t(0, 0.15, -0.4); G.revolve(HD.fillet([[0, -0.25], [1.95, -0.25], [2.02, 0.05], [1.75, 0.28], [0, 0.3]], 0.08, 2), 34); G.pop(); G.mat(C.brass); for (let i = 0; i < 18; i++) { const a = i / 18 * TAU; G.rivet([Math.cos(a) * 1.86, 0.32, -0.4 + Math.sin(a) * 1.86], [Math.cos(a) * 1.86, 2, -0.4 + Math.sin(a) * 1.86], 0.075); }
  G.mat(C.iron); G.sculpt([{ b: [[0, 0.6, -0.4], [1.55, 1.05, 1.55]] }, { s: [[0, 0.8, 0.4], [0, 0.88, 1.6], 0.95, 0.72], k: 0.3 }, { b: [[1.0, 0.7, 0.35], [0.4, 0.55, 0.6]], mir: true, k: 0.2 }], { cell: 0.2, base: true });
  for (const s of [-1, 1]) { G.mat(C.rust); G.shell([0, 0.6, -0.4], [1.62, 1.12, 1.62], s > 0 ? 12 : -84, s > 0 ? 84 : -12, -58, 34, 0.1, { rim: 0.9, rivets: [4, 4], riv: C.brass, rr: 0.075 }); G.mat(C.brass); G.push().t(s * 1.32, 0.75, 0.5).rz(PI / 2).cyl(0.36, 0.36, 0.3).pop(); }
  G.push().t(0, 0.8, 0.6).rx(PI / 2 - 0.055); G.mat(C.rust); G.revolve(HD.fillet([[0.72, 0], [0.74, 0.8], [0.6, 1.5], [0.54, 2.7], [0.6, 3.1], [0.84, 3.5], [0.84, 3.68], [0.5, 3.62], [0.42, 3.0], [0, 2.95]], 0.09, 2), 30, { open: true, angle: 45 });
  for (const [y, r] of [[0.85, 0.77], [1.55, 0.66], [2.4, 0.61]]) { G.mat(C.dark); G.push().t(0, y, 0).torus(r, 0.13).pop(); } G.mat(C.fire); G.push().t(0, 3.25, 0).cyl(0.46, 0.46, 0.05).pop(); G.mat(C.spike); for (let i = 0; i < 8; i++) { const a = i / 8 * TAU; C.horn([Math.cos(a) * 0.76, 3.58, Math.sin(a) * 0.76], [Math.cos(a) * 0.6, 1, Math.sin(a) * 0.6], 0.42, 0.12, 0.2, [0, 1, 0]); } G.pop();
  C.stack(-0.85, 1.25, -1.2, 0.27, 1.5);
  return { body: B, parts: { gun: [G, [0, 3.9, 0.3]] } };
}
