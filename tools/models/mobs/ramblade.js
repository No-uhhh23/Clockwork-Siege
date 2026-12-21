// Piston Ram-Blade: an iron boar with six piston barrels for a snout and a cleaver as long as a door under them. A round barrel of a body,
// a mane of raked thorns, tusks, three stacks. Its plates (parts 0-3) chip off as V6.2's did.
(B, K, HD) => {
  const u = K.u, lg = u * 0.85, by = lg + u * 0.4, bl = u * 2.2, om = K.om(lg * 1.2), TAU = Math.PI * 2, D = Math.PI / 180;
  for (const [sx, z, ph] of [[1, bl * 0.25, 0], [-1, bl * 0.25, 1], [1, -bl * 0.3, 1], [-1, -bl * 0.3, 0]]) { K.bigLeg([sx * u * 0.55, by - u * 0.1, z], [sx * u * 0.62, by * 0.5, z - u * 0.12], [sx * u * 0.61, 0, z + u * 0.05], u * 0.17, om, ph); }
  const c = [0, by + u * 0.1, -u * 0.15], R = [u * 0.74, u * 0.64, u * 1.0];
  B.mat(K.iron); B.sculpt([
    { b: [c, R], m: K.iron },
    { b: [[0, by + u * 0.42, u * 0.05], [u * 0.46, u * 0.4, u * 0.62]], k: u * 0.22, m: K.iron },
    { b: [[0, by + u * 0.32, bl * 0.28], [u * 0.45, u * 0.42, u * 0.42]], k: u * 0.12, m: K.dark },
    { s: [[0, by + u * 0.1, bl * 0.3], [0, by - u * 0.02, bl * 0.46], u * 0.4, u * 0.36], k: u * 0.12, m: K.dark },
    { b: [[u * 0.2, by + u * 0.58, bl * 0.4], [u * 0.24, u * 0.09, u * 0.17], [0.35, 0, -0.35]], mir: true, k: u * 0.08, m: K.iron },
    { b: [[u * 0.36, by + u * 0.06, bl * 0.34], [u * 0.17, u * 0.22, u * 0.24]], mir: true, k: u * 0.1, m: K.iron },
  ], { cell: u * 0.088 });
  const on = (az, el, h) => { const n = [Math.sin(az * D) * Math.cos(el * D), Math.cos(az * D) * Math.cos(el * D), Math.sin(el * D)]; return n.map((v, i) => c[i] + v * (R[i] + h)); };
  B.mat(K.fire); for (const sx of [-1, 1]) { B.sweep([-48, -24, 0, 26].map(e => on(sx * 46, e, u * 0.012)), u * 0.034, { sub: 2, n: 5, wear: 0 }); B.sweep([50, 66, 84, 100].map(a => on(sx * a, 0, u * 0.012)), u * 0.032, { sub: 2, n: 5, wear: 0 }); }
  const pl = (az0, az1, e0, e1, o, riv) => { B.mat(K.plate); B.shell(c, R, Math.min(az0, az1), Math.max(az0, az1), e0, e1, u * 0.055, { out: u * o, rim: 0.8, rivets: riv, riv: K.brass, rr: u * 0.034 }); };
  B.setPart(0); for (const sx of [-1, 1]) { pl(sx * 50, sx * 106, 3, 42, 0.03, [4, 3]); B.mat(K.spike); K.horn(on(sx * 64, 24, u * 0.08), [sx, 0.5, -0.2], u * 0.3, u * 0.075, 0.3); }
  B.setPart(1); for (const sx of [-1, 1]) { pl(sx * 50, sx * 106, -54, -3, 0.03, [4, 3]); B.mat(K.spike); K.horn(on(sx * 64, -30, u * 0.08), [sx, 0.5, -0.4], u * 0.3, u * 0.075, 0.3); }
  B.setPart(2); for (const [e0, e1, o] of [[-62, -34, 0.02], [-36, -8, 0.045]]) pl(-42, 42, e0, e1, o, [6, 2]);
  B.setPart(3); B.mat(K.plate); B.shell([0, by + u * 0.4, u * 0.1], [u * 0.52, u * 0.45, u * 0.66], -70, 70, -24, 42, u * 0.06, { out: u * 0.02, rim: 0.8, rivets: [7, 3], riv: K.brass, rr: u * 0.034 });
  B.setPart(-1);
  // the mane: three rows of thorns, tallest at the shoulders
  B.mat(K.spike); for (const [x, z, h] of [[0, 0.62, 0.3], [0.2, 0.5, 0.28], [0.34, 0.3, 0.27], [0.18, 0.18, 0.36], [0.4, 0.02, 0.28], [0.26, -0.2, 0.3], [0.42, -0.42, 0.26], [0.2, -0.9, 0.22]]) for (const sx of x ? [-1, 1] : [1]) { const X = x * u, y = z > -0.3 ? by + u * 0.42 + u * 0.5 * Math.sqrt(Math.max(0, 1 - (x / 0.6) ** 2 - ((z - 0.08) / 0.78) ** 2)) : c[1] + u * 0.68 * Math.sqrt(Math.max(0, 1 - (x / 0.78) ** 2 - ((z + 0.15) / 1.04) ** 2)); K.horn([sx * X, y - u * 0.03, z * u], [sx * x * 1.6, 1, -0.6], u * h, u * 0.07, 0.35); }
  // a brow of five red eyes
  for (const [x, y, z, r, d] of [[0.145, 0.5, 1.045, 0.09, [0.2, 0.12, 1]], [0.335, 0.4, 0.96, 0.072, [0.65, 0.08, 1]]]) K.lens(u * x, by + u * y, u * z, u * r, d, { lid: -0.4, lidM: K.dark, rim: K.dark });
  // six barrels in a ring, bound by two plates, a hot breech behind them
  const gy = by - u * 0.05, tube = (x, y, z) => B.push().t(x, y, z).rx(Math.PI / 2);
  B.mat(K.fire); tube(0, gy, bl * 0.47).cyl(u * 0.3, u * 0.3, u * 0.06).pop();
  B.mat(K.dark); K.seg([0, gy, bl * 0.4], [0, gy, bl * 0.8], u * 0.12); B.mat(K.brass); K.ball(0, gy, bl * 0.81, u * 0.1);
  for (let i = 0; i < 6; i++) { const a = i / 6 * TAU, x = Math.cos(a) * u * 0.225, y = gy + Math.sin(a) * u * 0.225, P = (m, r0) => { B.mat(m); tube(x, y, 0); B.revolve(HD.fillet(r0.map(([r, z]) => [r * u, z * bl]), u * 0.014, 1), HD.sides(u * 0.1, 10, 13), { open: true, angle: 45 }); B.pop(); };
    P(K.iron, [[0.098, 0.4], [0.098, 0.73], [0.112, 0.735], [0.112, 0.775], [0.07, 0.78]]); P(K.steel, [[0.07, 0.76], [0.07, 0.93], [0.088, 0.935], [0.088, 0.985], [0.052, 0.988], [0.046, 0.94], [0, 0.93]]); B.mat(K.ember); tube(x, y, bl * 0.934).cyl(u * 0.044, u * 0.044, u * 0.006).pop(); }
  for (const [z, r] of [[0.53, 0.4], [0.7, 0.372]]) { B.mat(z < 0.6 ? K.rust : K.dark); tube(0, gy, bl * z).tube(u * r, u * (r - 0.08), u * 0.11).pop(); B.mat(K.brass); for (let i = 0; i < 6; i++) { const a = (i + 0.5) / 6 * TAU, C = [Math.cos(a), Math.sin(a)]; B.rivet([C[0] * u * r * 0.99, gy + C[1] * u * r * 0.99, bl * z], [C[0] * u * 2, gy + C[1] * u * 2, bl * z], u * 0.028); } }
  // the cleaver: a bellied blade with a hooked nose, on a riveted spine, saw teeth behind the edge
  const cy = by - u * 0.42, bz = bl * 0.75; B.push().t(0, cy, bz).ry(-Math.PI / 2);
  B.mat(K.steel); { const e = [[-0.66, 0.2], [0.6, 0.2], [0.74, 0.32], [0.72, 0.08], [0.62, -0.12], [0.4, -0.26], [0.1, -0.31], [-0.2, -0.29], [-0.45, -0.2], [-0.62, -0.06]]; B.extrude(e.map(p => [p[0] * u, p[1] * u]), u * 0.075); B.mat(['#a8a297', 0.22, 1, 0]); B.sweep([[0.72, 0.06], [0.62, -0.13], [0.4, -0.27], [0.1, -0.32], [-0.2, -0.3], [-0.45, -0.21]].map(p => [p[0] * u, p[1] * u, 0]), u * 0.04, { flat: [0.35, 1.2], n: 6, sub: 3 }); }
  B.mat(K.rust); B.push().t(-u * 0.05, u * 0.2, 0).box(u * 1.3, u * 0.1, u * 0.14, u * 0.035).pop(); B.mat(K.brass); for (let i = 0; i < 6; i++) for (const s of [-1, 1]) B.rivet([u * (-0.6 + i * 0.22), u * 0.2, s * u * 0.068], [u * (-0.6 + i * 0.22), u * 0.2, s * u], u * 0.028);
  B.pop();
  B.mat(K.dark); for (const z of [-0.45, 0.2]) for (const sx of [-1, 1]) B.sweep([[sx * u * 0.24, gy - u * 0.24, bz + z * u], [sx * u * 0.14, gy - u * 0.3, bz + z * u], [sx * u * 0.05, cy + u * 0.18, bz + z * u]], u * 0.04, { sub: 2 });
  B.mat(K.spike); for (let i = 0; i < 5; i++) K.horn([0, cy - u * (0.02 + 0.045 * i), bz - u * (0.62 - i * 0.075)], [0, -1, -0.5], u * 0.13, u * 0.035, 0.3, [0, 0, 1]);
  // tusks, curling up either side of the guns
  for (const sx of [-1, 1]) { B.mat(K.bone); B.sweep([[0.36, -0.02, 0.86], [0.56, -0.14, 1.12], [0.68, 0.02, 1.42], [0.62, 0.34, 1.56]].map(p => [sx * p[0] * u, by + p[1] * u, p[2] * u]), [u * 0.12, u * 0.11, u * 0.075, u * 0.01], { sub: 4 }); B.mat(K.brass); B.push().t(sx * u * 0.43, by - u * 0.07, u * 0.95).rx(Math.PI / 2 + 0.4).rz(-sx * 0.5).torus(u * 0.115, u * 0.032).pop(); }
  // steam and drive
  K.gear(u * 0.8, by + u * 0.12, -u * 0.72, u * 0.3, 'x', 10, u * 0.09).gear(-u * 0.8, by + u * 0.12, -u * 0.72, u * 0.3, 'x', 10, u * 0.09);
  K.stack(u * 0.27, by + u * 0.5, -u * 0.62, u * 0.1, u * 0.75).stack(0, by + u * 0.52, -u * 0.77, u * 0.11, u * 0.93).stack(-u * 0.27, by + u * 0.5, -u * 0.62, u * 0.1, u * 0.75);
  return { key: [0, by + u * 0.75, -u * 0.05], ks: u * 0.5, center: by, plates: true, box: [0, by + u * 0.1, -u * 0.1, u * 0.72, u * 0.62, bl * 0.5] };
}
