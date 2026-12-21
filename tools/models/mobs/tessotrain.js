// Tesso-Centipede Train: the iron-rat engine as a war train. A locomotive with a rat's head (round iron ears, a furnace behind bars, a fanged
// maw), a curved, thorned plow, two cranes that swing a mace and a log, and three armoured cars whose lapped plates glow at the seams like a
// centipede's back. The engine's plates chip off (parts 0-3).
(B, K, HD) => {
  const u = K.u, wr = u * 0.32, carL = u * 1.15, TAU = Math.PI * 2, D = Math.PI / 180, { swingT } = window.__ksx;
  // a spoked iron wheel with a thorned tyre, turning with the ground as V6.2's did
  const wheel = (x, y, z, r, w, n) => {
    const s = Math.sign(x); B.spin(x, y, z, 1, 0, 0, 1 / r, 0); B.push().t(x, y, z).rz(-s * Math.PI / 2);
    B.mat(K.steel); B.revolve(HD.fillet([[r * 0.76, -w * 0.5], [r * 1.0, -w * 0.5], [r * 1.0, w * 0.3], [r * 0.97, w * 0.5], [r * 0.8, w * 0.52], [r * 0.76, w * 0.3], [r * 0.76, -w * 0.1]], r * 0.03, 1), 22, { angle: 42, open: true });
    B.mat(K.dark); B.revolve([[r * 0.8, -w * 0.1], [r * 0.3, w * 0.05], [0, w * 0.05]], 16, { open: true }); B.mat(K.brass); B.revolve(HD.fillet([[r * 0.27, 0], [r * 0.25, w * 0.55], [r * 0.14, w * 0.75], [0, w * 0.8]], r * 0.03, 1), 10, { open: true }); B.pop();
    B.mat(K.rust); for (let i = 0; i < 5; i++) { const a = i / 5 * TAU, p = (f, o) => [x + s * w * o, y + Math.cos(a) * r * f, z + Math.sin(a) * r * f]; B.sweep([p(0.2, 0.3), p(0.82, 0.25)], [r * 0.1, r * 0.07], { n: 6, caps: 'none' }); }
    B.mat(K.spike); for (let i = 0; i < n; i++) { const a = i / n * TAU, d = [0, Math.cos(a), Math.sin(a)]; B.sweep([[x, y + d[1] * r * 0.95, z + d[2] * r * 0.95], [x, y + d[1] * r * 1.28, z + d[2] * r * 1.28]], [r * 0.1, r * 0.01], { n: 6, sub: 1, caps: 'none' }); }
    B.nospin();
  };
  // ---- the cars
  for (let i = 0; i < 3; i++) {
    const z = -u * 1.3 - i * carL, w = u * (0.7 - i * 0.05), y = wr + u * 0.5, c = [0, y, z], R = [w * 0.86, u * 0.52, u * 1.5];
    B.mat(K.iron); B.push().t(0, wr + u * 0.2, z).box(w * 1.3, u * 0.24, carL * 0.86, u * 0.08).pop();
    B.mat(K.fire); B.push().t(0, y, z).s(R[0] * 0.98, R[1] * 0.98, carL * 0.4).sphere(1).pop();   // the furnace inside
    for (let k = 0; k < 3; k++) { const e = 13.4 * (1 - k); B.mat(k % 2 ? K.iron : K.plate); B.shell(c, R, -104, 104, e - 5.5, e + 5.5, u * 0.055, { out: u * 0.02, rim: 1, rivets: [5, 2], riv: K.brass, rr: u * 0.03 });
      const zz = z + Math.sin(e * D) * R[2]; B.mat(K.spike); K.horn([0, y + R[1] + u * 0.04, zz + u * 0.04], [0, 1, -0.75], u * (0.4 - (k % 2) * 0.08), u * 0.075, 0.25, [0, 0.4, -1]); for (const sx of [-1, 1]) K.horn([sx * R[0] * 0.75, y + R[1] * 0.68, zz], [sx, 0.75, -0.45], u * 0.22, u * 0.05, 0.3); }
    B.mat(K.dark); for (const s of [-1, 1]) { B.push().t(0, y, z + s * carL * 0.41).rx(Math.PI / 2).s(1, 1, u * 0.52 / (w * 0.86)); B.revolve(HD.fillet([[0, s * u * 0.05], [w * 0.62, s * u * 0.04], [w * 0.8, 0], [w * 0.8, -s * u * 0.08]], u * 0.03, 1), 26, { open: s > 0, angle: 50 }); B.pop(); }
    if (i === 2) { B.push().t(0, y + u * 0.05, z - carL * 0.475).ry(Math.PI); K.grille(0, 0, 0, u * 0.42, u * 0.34, 4, u * 0.06); B.pop(); }   // a stoke hole in the tail
    B.mat(K.steel); K.seg([0, wr + u * 0.2, z + carL * 0.4], [0, wr + u * 0.2, z + carL * 0.62], u * 0.06);   // coupling
    B.mat(K.spike); for (const sx of [-1, 1]) K.horn([sx * w * 0.85, wr + u * 0.3, z], [sx, 0.1, 0.2], u * 0.32, u * 0.065, 0.2);
    // trophies: a skull between the wheels, hung on a chain
    for (const sx of [-1, 1]) { const x = sx * w * 0.93, q = wr + u * 0.03; B.mat(K.dark); K.chain([x, wr + u * 0.32, z], [x, q + u * 0.1, z], 2, u * 0.026); B.mat(K.bone); K.ball(x, q, z, u * 0.1, 0.85, 1, 1); K.ball(x + sx * u * 0.02, q - u * 0.09, z, u * 0.06, 0.9, 0.8, 1); B.mat(K.ember); for (const s of [-1, 1]) K.ball(x + sx * u * 0.075, q + u * 0.0, z + s * u * 0.042, u * 0.024); }
    for (const sx of [-1, 1]) for (const dz of [-0.3, 0.3]) wheel(sx * w * 0.8, wr, z + dz * carL, wr, u * 0.13, 7);
  }
  K.stack(0, wr + u * 0.95, -u * 1.3 - carL, u * 0.12, u * 0.68);
  // ---- the locomotive
  const by = wr + u * 1.05, bz = -u * 0.3;
  for (const sx of [-1, 1]) { for (const z of [-0.62, 0.24]) wheel(sx * u * 0.74, wr * 1.3, z * u, wr * 1.3, u * 0.16, 9); B.mat(K.steel); K.seg([sx * u * 0.88, wr * 1.05, -u * 0.62], [sx * u * 0.88, wr * 1.05, u * 0.24], u * 0.036);
    B.mat(K.rust); B.sweep([[0.72, 0.62], [0.98, 0.5], [1.02, 0.2], [1.0, -0.2], [1.02, -0.6], [0.96, -0.92], [0.7, -1.06]].map(([y, z]) => [sx * u * 0.74, y * u - u * 0.02, z * u]), u * 0.15, { flat: [1, 0.22], n: 12, sub: 3, wear: 1 }); }
  B.mat(K.iron); B.sculpt([
    { q: [[0, wr + u * 0.52, bz], [u * 0.52, u * 0.4, u * 0.74], u * 0.16], m: K.iron },
    { s: [[0, by, -u * 0.86], [0, by, u * 0.36], u * 0.5, u * 0.5], k: u * 0.14, m: K.iron },
    // the rat's head: skull, muzzle, cheeks, brow, a mouth cut into it
    { q: [[0, wr + u * 0.95, u * 0.52], [u * 0.54, u * 0.52, u * 0.26], u * 0.24], k: u * 0.12, m: K.iron },
    { b: [[0, wr + u * 1.4, u * 0.42], [u * 0.44, u * 0.28, u * 0.36]], k: u * 0.16, m: K.iron },
    { b: [[u * 0.4, wr + u * 0.8, u * 0.6], [u * 0.2, u * 0.3, u * 0.24]], mir: true, k: u * 0.12, m: K.dark },
    { b: [[u * 0.27, wr + u * 1.47, u * 0.68], [u * 0.24, u * 0.09, u * 0.15], [0.2, 0, 0.32]], mir: true, k: u * 0.08, m: K.dark },
    { q: [[0, wr + u * 0.86, u * 0.86], [u * 0.36, u * 0.36, u * 0.17], u * 0.12], cut: true, k: u * 0.06, m: K.dark },
  ], { cell: u * 0.078 });
  // the face: bars over the fire, eyes in a cluster, the jaw with its fangs
  K.grille(0, wr + u * 1.0, u * 0.73, u * 0.58, u * 0.34, 5, u * 0.07);
  B.mat(K.fire); B.push().t(0, wr + u * 0.66, u * 0.72).box(u * 0.6, u * 0.18, u * 0.1, u * 0.04).pop();
  B.mat(K.dark); B.sculpt([{ q: [[0, wr + u * 0.46, u * 0.8], [u * 0.42, u * 0.075, u * 0.2], u * 0.07, [0.2, 0, 0]] }, { b: [[0, wr + u * 0.4, u * 0.92], [u * 0.3, u * 0.1, u * 0.12]], k: u * 0.08 }, { b: [[u * 0.42, wr + u * 0.56, u * 0.66], [u * 0.09, u * 0.17, u * 0.16]], mir: true, k: u * 0.08 }], { cell: u * 0.07 });
  B.mat(K.bone); for (let i = 0; i < 7; i++) { const f = (i - 3) / 3; K.horn([f * u * 0.34, wr + u * 0.79, u * (0.88 - f * f * 0.06)], [0, -1, 0.15], u * (i === 2 || i === 4 ? 0.3 : 0.18), u * 0.046, 0.12); if (i < 6) K.horn([(i - 2.5) / 2.5 * u * 0.31, wr + u * 0.5, u * 0.93], [0, 1, 0.1], u * 0.16, u * 0.04, 0.12); }
  K.lens(u * 0.29, wr + u * 1.33, u * 0.8, u * 0.095, [0.3, 0.05, 1], { lid: -0.45 }); K.lens(u * 0.47, wr + u * 1.17, u * 0.74, u * 0.055, [0.7, 0, 1], { rim: K.dark }); K.lens(u * 0.14, wr + u * 1.55, u * 0.75, u * 0.05, [0.2, 0.4, 1], { rim: K.dark });
  for (const sx of [-1, 1]) {   // ears: round dished plates; whiskers of wire
    B.push().t(sx * u * 0.46, wr + u * 1.72, u * 0.3).rz(-sx * 0.5).ry(sx * 0.35).rx(Math.PI / 2); B.mat(K.rust); B.revolve(HD.fillet([[0, -u * 0.05], [u * 0.17, -u * 0.045], [u * 0.25, u * 0.03], [u * 0.215, u * 0.055], [u * 0.14, u * 0.005], [0, -u * 0.01]], u * 0.012, 1), 22, { angle: 60 }); B.pop();
    B.mat(K.steel); for (const [y, d] of [[0.78, 0.12], [0.7, 0], [0.62, -0.12]]) B.sweep([[sx * u * 0.52, wr + y * u, u * 0.74], [sx * u * 0.78, wr + (y + d * 0.5) * u, u * 0.86], [sx * u * 1.02, wr + (y + d * 0.4 - 0.06) * u, u * 0.84]], [u * 0.017, u * 0.013, u * 0.004], { sub: 3, n: 5 });
  }
  // boiler: embers in the seams, the plates that break off, thorns down its back
  const c = [0, by, bz], R = [u * 0.53, u * 0.53, u * 2.2], pl = (a0, a1, z0, z1, o, riv) => { const e = (z) => Math.asin((z * u - bz) / R[2]) / D; B.mat(K.plate); B.shell(c, R, Math.min(a0, a1), Math.max(a0, a1), e(z0), e(z1), u * 0.05, { out: u * o, rim: 0.9, rivets: riv, riv: K.brass, rr: u * 0.028 }); };
  B.mat(K.fire); for (const sx of [-1, 1]) { const x = Math.sin(56 * D) * u * 0.53, y = by + Math.cos(56 * D) * u * 0.53; B.sweep([[sx * x, y, -u * 0.86], [sx * x, y, u * 0.2]], u * 0.03, { n: 5, wear: 0 }); }
  B.setPart(0); for (const sx of [-1, 1]) pl(sx * 60, sx * 112, -0.28, 0.2, 0.03, [4, 4]);
  B.setPart(1); for (const sx of [-1, 1]) pl(sx * 60, sx * 112, -0.88, -0.33, 0.03, [4, 4]);
  B.setPart(2); for (const [z0, z1, o] of [[-0.9, -0.5, 0.02], [-0.54, -0.14, 0.045], [-0.18, 0.22, 0.07]]) { pl(-52, 52, z0, z1, o, [6, 2]); B.mat(K.spike); for (const sx of [-1, 1]) K.horn([sx * u * 0.36, by + u * 0.47, (z0 + z1) / 2 * u], [sx, 1, -0.6], u * 0.3, u * 0.065, 0.3); }
  B.setPart(3); B.mat(K.plate); B.shell([0, wr + u * 1.38, u * 0.4], [u * 0.47, u * 0.31, u * 0.4], -66, 66, -38, 34, u * 0.05, { out: u * 0.02, rim: 0.9, rivets: [7, 2], riv: K.brass, rr: u * 0.028 }); B.mat(K.spike); for (const x of [-0.2, 0, 0.2]) K.horn([x * u, wr + u * (1.72 - Math.abs(x) * 0.25), u * 0.48], [x * 1.5, 1, 0.1], u * (0.3 - Math.abs(x) * 0.4), u * 0.06, 0.35);
  B.setPart(-1);
  K.stack(-u * 0.25, wr + u * 1.45, -u * 0.6, u * 0.13, u * 0.85).stack(u * 0.25, wr + u * 1.45, -u * 0.7, u * 0.12, u * 0.7).stack(0, wr + u * 1.5, -u * 0.1, u * 0.1, u * 0.55);
  // the plow: a curled blade, bent back from its prow, thorns along it
  { const rows = [], N = 14, prof = [[0.0, -0.14], [0.06, 0.06], [0.03, 0.24], [0.0, 0.42], [0.05, 0.58], [0.12, 0.66]], T = 0.07; for (let j = 0; j <= N; j++) { const f = j / N * 2 - 1, zz = 1.12 - Math.abs(f) ** 1.5 * 0.3, h = 1 - 0.18 * f * f, a = (o) => prof.map(([z, y]) => [f * u * 0.72, wr + (y * h - 0.02) * u, (zz + z - o) * u]); rows.push([...a(0), ...a(T).reverse()]); }
    const cap = (r) => r.map((p, i) => { const q = r[r.length - 1 - i]; return p.map((v, k) => (v + q[k]) / 2); }); B.mat(K.steel); B.surf([cap(rows[0]), ...rows, cap(rows[N])], { close: true, angle: 45 });
    B.mat(K.spike); for (let i = 0; i < 5; i++) for (let j = 0; j < 2; j++) { const f = (i - 2) * 0.36, zz = 1.12 - Math.abs(f) ** 1.5 * 0.3; K.horn([f * u * 0.72, wr + u * (0.08 + j * 0.36), (zz + 0.02) * u], [f * 0.5, 0.2, 1], u * 0.26, u * 0.065, 0.25, [0, 1, 0]); }
    B.mat(K.dark); for (const sx of [-1, 1]) B.sweep([[sx * u * 0.34, wr + u * 0.32, u * 0.62], [sx * u * 0.4, wr + u * 0.2, u * 0.85], [sx * u * 0.36, wr + u * 0.2, u * 0.93]], u * 0.055, { sub: 3 }); }
  // the cranes: bent timbers shod in iron, a chain, and what swings from it
  for (const sx of [-1, 1]) {
    const p = [[0.5, 1.32, -0.6], [0.7, 1.9, -0.4], [0.82, 2.3, 0.02], [0.94, 2.24, 0.42], [1.0, 2.02, 0.7]].map(q => [sx * q[0] * u, wr + q[1] * u, q[2] * u]);
    B.mat(K.woodD); B.sweep(p, [u * 0.08, u * 0.075, u * 0.07, u * 0.06, u * 0.05], { sub: 4 }); B.mat(K.brass); for (const i of [0, 2, 4]) K.ball(...p[i], u * (0.12 - i * 0.012)); B.mat(K.iron); for (const i of [1, 3]) K.seg(p[i].map((v, k) => v - (p[i + 1][k] - p[i - 1][k]) * 0.05), p[i].map((v, k) => v + (p[i + 1][k] - p[i - 1][k]) * 0.05), u * 0.09);
    B.mat(K.steel); K.seg([sx * u * 0.62, wr + u * 1.3, -u * 0.15], p[2], u * 0.034);
    swingT(B, sx * u * 1.0, wr + u * 2.0, u * 0.7, 1, 0, 0, 0.25, 1.6, sx > 0);
    B.mat(K.dark); K.chain([sx * u * 1.0, wr + u * 2.0, u * 0.7], [sx * u * 1.0, wr + u * 1.24, u * 0.7], 5, u * 0.034);
    if (sx > 0) K.mace(u * 1.0, wr + u * 1.0, u * 0.7, u * 0.22, 10);
    else { B.mat(K.wood); B.sweep([[-u, wr + u * 1.1, u * 0.33], [-u, wr + u * 1.1, u * 1.02]], [u * 0.17, u * 0.18], { n: 18 }); B.mat(K.iron); for (const z of [0.42, 0.7, 0.98]) B.push().t(-u, wr + u * 1.1, z * u).rx(Math.PI / 2).tube(u * 0.2, u * 0.16, u * 0.08).pop(); B.mat(K.spike); K.horn([-u, wr + u * 1.1, u * 1.06], [0, 0, 1], u * 0.26, u * 0.12, 0); }
    B.nospin();
  }
  K.banner(-u * 0.55, wr + u * 1.0, -u * 1.0, u * 1.4, u * 0.45).banner(u * 0.55, wr + u * 1.0, -u * 1.0, u * 1.2, u * 0.4);
  return { key: [0, wr + u * 1.55, -u * 0.35], ks: u * 0.5, center: wr + u * 0.7, radK: 1.0, plates: true, box: [0, wr + u * 0.7, -u * 0.2, u * 0.62, u * 0.6, u * 0.8] };
}
