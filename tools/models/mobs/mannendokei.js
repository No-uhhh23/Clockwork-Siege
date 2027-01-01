// The Hour Bell: a boulder-shouldered iron golem with a furnace for a belly, holding a battering log, a belfry on its back. The great bell
// (part `pendulum`) swings from the crossbeam and tolls the hours.
(MB, kitFor, HD, X) => {
  const B = new MB(), F = new MB(), K = kitFor(B), P = kitFor(F), om = K.om(3.0), { swingD, mobKey } = X, TAU = Math.PI * 2, PI = Math.PI;
  const stone = ['#5e5852', 0.92, 0, 0], stoneD = ['#48433d', 0.94, 0, 0];
  const rock = (c, r, m = stone) => { B.mat(m); B.sculpt([{ b: [c, r] }, { b: [[c[0] + r[0] * 0.4, c[1] + r[1] * 0.35, c[2] + r[2] * 0.3], [r[0] * 0.62, r[1] * 0.62, r[2] * 0.6]], k: 0.16 }, { b: [[c[0] - r[0] * 0.4, c[1] - r[1] * 0.2, c[2] - r[2] * 0.25], [r[0] * 0.7, r[1] * 0.72, r[2] * 0.72]], k: 0.16 }, { b: [[c[0] + r[0] * 0.1, c[1] - r[1] * 0.4, c[2] + r[2] * 0.45], [r[0] * 0.55, r[1] * 0.5, r[2] * 0.5]], k: 0.14 }], { cell: 0.17, base: true }); };
  // ---- legs: short pillars, a bent knee plate, slab feet with iron toes; they step
  for (const s of [-1, 1]) {
    swingD(B, s * 1.4, 3.3, 0, 1, 0, 0, 0.25, om, s > 0);
    B.mat(K.iron); B.sweep([[s * 1.4, 3.5, 0], [s * 1.95, 2.5, 0.3], [s * 2.2, 1.5, 0.45], [s * 2.2, 0.5, 0.1]], [1.0, 1.08, 0.82, 0.92], { sub: 3 });
    B.mat(K.dark); for (const y of [1.05, 0.78]) B.push().t(s * 2.2, y, 0.24).torus(0.93, 0.1).pop();
    rock([s * 2.18, 1.95, 0.75], [0.85, 0.72, 0.62]);
    B.mat(K.rust); B.shell([s * 2.0, 2.4, 0.3], [1.12, 1.25, 1.05], s > 0 ? 25 : -135, s > 0 ? 135 : -25, -55, 40, 0.12, { rim: 0.8, rivets: [4, 3], riv: K.brass, rr: 0.075 });
    B.mat(K.dark); B.sculpt([{ q: [[s * 2.2, 0.3, 0.35], [0.95, 0.3, 1.25], 0.24] }, { b: [[s * 2.2, 0.55, 0.0], [0.85, 0.45, 0.85]], k: 0.25 }], { cell: 0.15, base: true });
    B.mat(K.spike); for (const f of [-1, 0, 1]) K.horn([s * 2.2 + f * 0.6, 0.3, 1.5], [f * 0.2, 0.1, 1], 0.65, 0.24, 0.4, [0, -1, 0]);
    B.nospin();
  }
  // ---- the trunk: one heavy casting, pelvis to shoulders, a jutting furnace belly
  B.mat(K.iron); B.sculpt([
    { b: [[0, 4.75, -0.1], [2.35, 1.85, 1.75]] },
    { b: [[0, 3.55, 0.0], [1.95, 1.0, 1.45]], k: 0.4 },
    { b: [[1.75, 5.6, -0.1], [1.15, 0.9, 1.15]], mir: true, k: 0.45 },
    { b: [[0, 4.3, 1.1], [1.65, 1.35, 1.0]], k: 0.35 },
    { b: [[0, 6.1, -0.5], [1.3, 0.8, 1.1]], k: 0.4 },
  ], { cell: 0.17, base: true });
  // the face: lidded eyes, a grated mouth behind iron lips, fangs
  const hole = ['#0a0807', 0.9, 0, 0], hot = ['#ff6a1a', 0.5, 0, 4.2], bn = ['#9d8d6c', 0.6, 0, 0];
  B.mat(K.iron); B.sculpt([{ s: [[0.15, 5.0, 2.62], [1.55, 5.75, 1.55], 0.34, 0.28], mir: true }, { b: [[0, 4.95, 2.3], [0.5, 0.5, 0.5]], k: 0.2 }, { s: [[1.5, 4.9, 1.6], [1.15, 3.1, 1.95], 0.36, 0.34], mir: true, k: 0.2, m: K.rust }, { q: [[0, 2.95, 2.1], [1.1, 0.26, 0.5], 0.2], k: 0.2, m: K.rust }, { b: [[0.72, 4.95, 2.35], [0.5, 0.17, 0.5], [0, 0.2, 0.42]], mir: true, cut: true, k: 0.05, m: hole }], { cell: 0.11, base: true });
  B.mat(hot); B.push().t(0, 3.95, 1.78).s(1.15, 0.72, 0.22).sphere(1).pop(); B.mat(['#ffd070', 0.3, 0, 7]); for (const s of [-1, 1]) B.push().t(s * 0.74, 4.97, 2.12).rz(s * 0.42).s(2.0, 0.6, 0.9).sphere(0.13).pop();
  B.mat(bn); for (let i = 0; i < 11; i++) { const f = (i - 5) / 5, x = f * 1.02, z = 2.42 - f * f * 0.38, L = 0.62 + ((i * 5) % 4) * 0.13 + (Math.abs(i - 5) === 3 ? 0.35 : 0); K.horn([x, 4.72 - f * f * 0.08, z], [f * 0.08, -1, 0.08], L, 0.1, 0.12); K.horn([x * 0.95, 3.1, z + 0.05], [f * 0.1, 1, 0.1], L * 0.85, 0.095, 0.12); } for (const s of [-1, 1]) K.horn([s * 1.15, 3.05, 2.2], [s * 0.6, 0.7, 0.5], 1.35, 0.17, 0.4, [0, 1, 0]);
  for (const s of [-1, 1]) { K.gash([[s * 1.45, 5.5, 1.75], [s * 1.75, 5.0, 1.6], [s * 1.6, 4.4, 1.85], [s * 1.85, 3.8, 1.55]], 0.055, hot, 3 + s); K.gash([[s * 2.5, 6.5, 0.95], [s * 2.85, 6.0, 1.18], [s * 2.6, 5.4, 1.22], [s * 2.9, 4.95, 1.0]], 0.055, hot, 7 + s); }
  B.mat(K.rust); for (const s of [-1, 1]) B.shell([0, 4.6, 0], [2.42, 1.95, 1.9], s > 0 ? 62 : -112, s > 0 ? 112 : -62, -32, 48, 0.1, { out: 0.02, rim: 0.8, rivets: [4, 4], riv: K.brass, rr: 0.075 });
  K.ropeBand(0, 5.75, -0.05, 2.3, 1.75, 0, 'y').ropeBand(0, 3.35, 0.05, 2.12, 1.62, 0, 'y');
  // boulder shoulders, each under a lapped iron cap of thorns
  for (const s of [-1, 1]) {
    rock([s * 2.75, 5.75, 0], [1.2, 1.12, 1.2]);
    for (let i = 0; i < 3; i++) { B.mat(i % 2 ? K.iron : K.rust); B.shell([s * 2.75, 5.8, 0], [1.3, 1.22, 1.32], s > 0 ? -32 + i * 32 : -62 + 30 - i * 32, s > 0 ? 6 + i * 32 : 32 - i * 32, -68, 68, 0.1, { out: 0.13 - i * 0.045, rim: 0.8, rivets: [2, 6], riv: K.brass, rr: 0.07 }); }
    B.mat(K.spike); for (const [a, z, L] of [[-0.15, 0.5, 0.95], [-0.15, -0.5, 0.95], [0.35, 0, 1.3], [0.8, 0.6, 0.9], [0.8, -0.6, 0.9], [1.25, 0, 0.8]]) { const d = [s * Math.sin(a), Math.cos(a), z * 0.6]; K.horn([s * 2.75 + d[0] * 1.32, 5.8 + d[1] * 1.26, z], d, L, 0.22, 0.25, [s * 0.4, 0, -1]); }
  }
  // ---- the lower arms hug the log to its chest; the thin upper pair reaches overhead with claws
  for (const s of [-1, 1]) {
    swingD(B, s * 2.6, 5.4, 0.3, 1, 0, 0, 0.12, om, s < 0);
    B.mat(K.iron); B.sweep([[s * 2.85, 5.3, 0.3], [s * 3.2, 4.4, 0.85], [s * 3.0, 3.55, 1.6]], [0.55, 0.6, 0.42], { sub: 4 });
    B.mat(K.brass); B.push().t(s * 3.0, 3.55, 1.6).rz(PI / 2).cyl(0.48, 0.48, 1.0).pop();
    B.mat(K.dark); B.sweep([[s * 3.0, 3.55, 1.6], [s * 2.65, 3.15, 2.2], [s * 2.1, 2.95, 2.5]], [0.4, 0.5, 0.42], { sub: 3 });
    B.mat(K.rust); B.sweep([[s * 2.98, 3.5, 1.72], [s * 2.62, 3.16, 2.25], [s * 2.3, 3.0, 2.42]], [0.5, 0.62, 0.55], { sub: 3, wear: 1 });
    B.mat(K.dark); for (let f = 0; f < 4; f++) { const x = s * (1.55 + f * 0.27); B.sweep([[x, 2.7, 2.15], [x, 3.5, 2.5], [x, 3.55, 3.2], [x, 2.85, 3.66]], [0.16, 0.17, 0.15, 0.1], { sub: 3 }); }
    B.nospin();
    B.mat(K.iron); B.sweep([[s * 1.5, 6.0, -0.7], [s * 2.6, 7.4, -0.7], [s * 3.2, 8.4, -0.2]], [0.3, 0.24, 0.19], { sub: 4 }); B.mat(K.dark); B.sweep([[s * 3.2, 8.4, -0.2], [s * 3.75, 8.2, 0.7], [s * 3.8, 7.4, 1.2]], [0.17, 0.19, 0.14], { sub: 4 });
    B.mat(K.brass); B.push().t(s * 3.2, 8.4, -0.2).rx(PI / 2).cyl(0.29, 0.29, 0.5).pop(); K.ball(s * 3.8, 7.4, 1.2, 0.2);
    B.mat(K.spike); for (const f of [-1, 0, 1]) K.horn([s * 3.8 + f * 0.1, 7.4, 1.2], [f * 0.55, -0.55, 0.75], 1.05, 0.14, 0.45, [0, -1, -0.2]);
  }
  // the battering log: bark ridges, bound in iron, a ram's cap on each end
  B.mat(K.wood); B.sweep([[-3.6, 2.8, 2.9], [-1.2, 2.78, 2.92], [1.2, 2.82, 2.88], [3.6, 2.8, 2.9]], [0.68, 0.71, 0.69, 0.72], { sub: 3 });
  B.mat(K.woodD); for (let i = 0; i < 9; i++) { const a = i / 9 * TAU; B.sweep([[-3.4, 2.8 + Math.sin(a) * 0.68, 2.9 + Math.cos(a) * 0.68], [-1, 2.8 + Math.sin(a + 0.12) * 0.7, 2.9 + Math.cos(a + 0.12) * 0.7], [1, 2.8 + Math.sin(a - 0.08) * 0.69, 2.9 + Math.cos(a - 0.08) * 0.69], [3.4, 2.8 + Math.sin(a) * 0.71, 2.9 + Math.cos(a) * 0.71]], 0.075, { sub: 2, n: 5 }); }
  for (const x of [-2.9, -0.8, 0.8, 2.9]) { B.mat(K.iron); B.push().t(x, 2.8, 2.9).rz(PI / 2).tube(0.84, 0.66, 0.34).pop(); B.mat(K.brass); for (let i = 0; i < 8; i++) { const a = i / 8 * TAU; B.rivet([x, 2.8 + Math.sin(a) * 0.83, 2.9 + Math.cos(a) * 0.83], [x, 2.8 + Math.sin(a) * 2, 2.9 + Math.cos(a) * 2], 0.075); } }
  for (const s of [-1, 1]) { B.mat(K.iron); B.push().t(s * 3.62, 2.8, 2.9).rz(-s * PI / 2); B.revolve(HD.fillet([[0.86, -0.3], [0.88, 0.08], [0.6, 0.34], [0, 0.42]], 0.08, 2), 26, { open: true, angle: 50 }); B.pop(); B.mat(K.spike); K.horn([s * 3.95, 2.8, 2.9], [s, 0, 0], 0.95, 0.27, 0); for (let i = 0; i < 6; i++) { const a = i / 6 * TAU; K.horn([s * 3.82, 2.8 + Math.sin(a) * 0.55, 2.9 + Math.cos(a) * 0.55], [s, Math.sin(a) * 0.6, Math.cos(a) * 0.6], 0.5, 0.14, 0.1); } }
  // ---- the belfry: turned posts, a bent beam, a curved two-pitch roof with upswept eaves and ridge ornaments
  for (const s of [-1, 1]) { B.mat(K.woodD); B.sweep([[s * 1.75, 5.7, -0.5], [s * 1.68, 8.4, -0.5], [s * 1.6, 11.3, -0.5]], [0.36, 0.28, 0.27], { sub: 2 }); B.mat(K.brass); for (const y of [6.8, 8.6, 10.2]) B.push().t(s * (1.75 - (y - 5.7) * 0.027), y, -0.5).torus(0.31, 0.07).pop(); B.mat(K.woodD); B.sweep([[s * 1.62, 9.9, -0.5], [s * 1.2, 10.55, -0.5], [s * 0.75, 10.8, -0.5]], 0.14, { sub: 3 }); }
  B.mat(K.woodD); B.sweep([[-2.6, 11.05, -0.5], [-1.3, 10.9, -0.5], [0, 10.86, -0.5], [1.3, 10.9, -0.5], [2.6, 11.05, -0.5]], 0.28, { flat: [1.1, 1], sub: 3 }); B.mat(K.iron); B.push().t(0, 10.8, -0.5).rz(PI / 2).tube(0.42, 0.3, 0.6).pop();
  const roof = (u, v, h) => { const x = (u - 0.5) * 2, z = (v - 0.5) * 2, e = Math.abs(z); return [x * (2.9 + e * 0.25), 12.45 - Math.pow(e, 0.72) * 1.15 + x * x * 0.28 + e * x * x * 0.22 + h, -0.5 + z * 1.45]; };
  B.mat(K.dark); { const rows = [], n = 16, m = 14; for (let j = 0; j <= m; j++) { const r = []; for (let i = 0; i <= n; i++) r.push(roof(i / n, j / m, 0.07)); for (let i = n; i >= 0; i--) r.push(roof(i / n, j / m, -0.09)); rows.push(r); } B.surf(rows, { close: true, angle: 50, two: false }); }
  B.mat(K.iron); for (let i = 0; i <= 10; i++) for (const s of [0, 1]) { const p = []; for (let q = 0; q <= 4; q++) p.push(roof(i / 10, s ? 0.5 + q / 8 : 0.5 - q / 8, 0.1)); B.sweep(p, 0.075, { sub: 2, n: 6 }); }
  B.mat(K.brass); B.sweep([0, 0.25, 0.5, 0.75, 1].map(u => roof(u, 0.5, 0.18)), 0.15, { sub: 3 }); for (const s of [0, 1]) { const p = roof(s, 0.5, 0.25), d = s * 2 - 1; K.horn(p, [d * 0.6, 1, 0], 0.7, 0.16, 0.5, [-d, 0, 0]); }
  K.banner(-2.3, 6.3, -1.7, 5.8, 1.6).banner(2.3, 6.3, -1.7, 5.3, 1.5, K.clothD);
  mobKey(B, 0, 6.4, -1.9, 1.5, -0.6);
  // ---- one cage for every hour it has struck, hung from its eaves; a row of heads along the beam
  for (const [x, z, L, r] of [[2.75, 0.9, 0.9, 0.5], [-2.75, 0.9, 1.5, 0.55], [2.6, -1.5, 1.6, 0.5], [-2.6, -1.5, 0.8, 0.48]]) K.gibbet([x, 12.1, z], L, r, { chain: K.iron, iron: K.dark, bone: bn, hole, ry: x * 0.3, eye: r > 0.5 ? hot : null });
  for (let i = 0; i < 7; i++) K.skullet([(i - 3) * 0.62, 11.35 - Math.abs(i - 3) * 0.03, 1.45], 0.33, (i - 3) * 0.14, 0.12, bn, { cell: 0.22, hole, eye: i === 3 ? hot : null });
  // ---- the great bell: a flared temple bell with bands, bosses, a glowing hour-ring and a clapper
  const bell = [[1.72, 0.12], [1.98, 0], [2.06, 0.12], [1.9, 0.34], [1.64, 0.8], [1.5, 1.6], [1.4, 2.5], [1.22, 3.0], [0.8, 3.36], [0, 3.5]];
  F.push().t(0, -4.3, 0); F.mat(P.iron); F.revolve(HD.fillet(bell, 0.12, 3), 44, { open: true, angle: 60 }); F.mat(P.dark); F.revolve([[0, 3.2], [1.1, 2.8], [1.34, 1.6], [1.5, 0.8], [1.74, 0.12]], 32, { open: true, angle: 70 });
  F.mat(P.brass); for (const [y, r] of [[0.42, 1.86], [1.05, 1.6], [2.62, 1.38]]) F.push().t(0, y, 0).torus(r, 0.07).pop();
  F.mat(['#ffd27a', 0.4, 0.8, 1.6]); F.push().t(0, 2.12, 0).torus(1.45, 0.085).pop();
  F.mat(P.brass); for (let i = 0; i < 12; i++) { const a = i / 12 * TAU; for (const [y, r] of [[2.12, 1.5], [2.38, 1.44], [1.86, 1.49]]) F.rivet([Math.cos(a) * r, y, Math.sin(a) * r], [Math.cos(a) * 3, y, Math.sin(a) * 3], y === 2.12 ? 0.13 : 0.075); }
  F.mat(P.rust); for (let i = 0; i < 4; i++) { const a = i / 4 * TAU + 0.4; F.sweep([[Math.cos(a) * 1.62, 0.95, Math.sin(a) * 1.62], [Math.cos(a) * 1.55, 1.3, Math.sin(a) * 1.55], [Math.cos(a) * 1.5, 1.75, Math.sin(a) * 1.5]], 0.09, { sub: 2 }); }
  F.pop();
  F.mat(P.dark); P.seg([0, -0.9, 0], [0, -4.3, 0], 0.13, 0.16); F.mat(P.iron); P.ball(0, -4.55, 0, 0.46); F.mat(P.brass); F.push().t(0, -4.55, 0).torus(0.46, 0.06).pop();
  F.mat(P.dark); F.sweep([[0, -0.85, 0.02], [0.42, -0.62, 0], [0.42, -0.1, 0], [0, 0.12, 0], [-0.42, -0.1, 0], [-0.42, -0.62, 0]], 0.13, { loop: true, sub: 3 });
  return { body: B, parts: { pendulum: [F, [0, 10.7, -0.5]] } };
}
