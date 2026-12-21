// Scrap-Beetle: a beetle hammered out of scrap. Two domed wing cases, split over a furnace that glows along the seam, patched with odd
// riveted plates and bristling with bent blades; a broad collar, a small low head with pincers and elbowed feelers.
(B, K, HD) => {
  const u = K.u, by = u * 0.85, om = K.om(u * 0.8), { at: on, out } = HD, v = (x, y, z) => [x * u, by + y * u, z * u], R = (...a) => a.map(x => x * u);
  for (const sx of [-1, 1]) for (let k = 0; k < 3; k++) K.bugLeg(sx, [sx * u * 0.4, by - u * 0.1, u * (0.35 - k * 0.38)], u * 0.85, u * 0.25, u * (0.3 - k * 0.3), u * 0.075, om, (k + (sx > 0)) % 2, 0.45);
  // belly, waist and head in one dark casting
  B.mat(K.dark); B.sculpt([
    { b: [v(0, -0.03, -0.2), R(0.52, 0.33, 0.7)], m: K.dark },
    { b: [v(0, -0.02, 0.34), R(0.42, 0.28, 0.28)], k: u * 0.12 },
    { b: [v(0, -0.02, 0.68), R(0.27, 0.21, 0.24)], k: u * 0.06, m: K.iron },
    { q: [v(0, -0.02, 0.88), R(0.17, 0.05, 0.1), u * 0.045, [0.25, 0, 0]], k: u * 0.07, m: K.iron },
  ], { cell: u * 0.07 });
  // the wing cases, ribbed, a hot seam between them
  const c = v(0, 0.02, -0.2), r = R(0.57, 0.47, 0.75);
  B.mat(K.fire); B.sweep([-62, -30, 0, 30, 46].map(e => on(c, r, 0, e, -u * 0.005)), u * 0.04, { sub: 2, flat: [1, 0.5] });
  for (const sx of [-1, 1]) {
    B.mat(K.rust); B.shell(c, r, sx > 0 ? 4.5 : -100, sx > 0 ? 100 : -4.5, -88, 50, u * 0.05, { rim: 0.8, edge: (t) => 0.03 * (1 - t) * (1 - t) });
    B.mat(K.iron); for (const a of [30, 58, 84]) B.sweep([-66, -40, -10, 20, 42].map(e => on(c, r, sx * a, e, u * 0.05)), [u * 0.012, u * 0.026, u * 0.026, u * 0.012], { sub: 2, n: 6, wear: 1 });
  }
  B.mat(K.dark); K.ball(...v(0, 0.02, -0.95), u * 0.09, 1.3, 1, 0.8);
  // scrap patches, no two alike
  const patch = (m, az0, az1, e0, e1, tilt, o = {}) => { B.mat(m); B.push().t(...c).rz(tilt); B.shell([0, 0, 0], r, az0, az1, e0, e1, u * 0.04, { out: u * 0.055, rim: 0.5, rivets: [3, 2], riv: K.brass, rr: u * 0.026, edge: (t) => 0.07 * Math.sin(t * 7 + az0), ...o }); B.pop(); };
  patch(K.plate, 14, 66, -8, 34, 0.1); patch(K.iron, -70, -20, -46, -8, -0.08);
  B.setPart(2); patch(K.plate, -62, -10, 2, 40, 0.06); patch(K.plate, 10, 58, -56, -14, -0.1); B.setPart(-1);
  // blades: bent offcuts driven through the shell, all raked back
  for (const [a, e, L, w, tw] of [[24, 30, 0.42, 0.1, 0.3], [-22, 22, 0.5, 0.11, -0.4], [40, 2, 0.46, 0.1, 0.5], [-46, -6, 0.44, 0.1, -0.2], [20, -22, 0.5, 0.11, 0.2], [-24, -34, 0.4, 0.1, -0.5], [62, -30, 0.36, 0.085, 0.2], [-70, 18, 0.34, 0.085, 0]]) {
    const p = on(c, r, a, e, -u * 0.02), n = out(r, a, e), q = (t) => [p[0] + n[0] * L * u * t + tw * 0.1 * u * t * t, p[1] + (n[1] * 0.75 + 0.35) * L * u * t, p[2] + (n[2] * 0.4 - 0.12) * L * u * t - 0.3 * L * u * t * t];
    B.mat(K.steel); B.sweep([q(0), q(0.4), q(0.75), q(1)], [w * u, w * u * 1.08, w * u * 0.8, w * u * 0.12], { flat: [0.16, 1], n: 10, sub: 2, up: [n[0] * 0.2, 0, 1], wear: 1 });
    B.mat(K.dark); K.ball(p[0], p[1], p[2], u * 0.075, 0.8, 0.8, 1.3);
  }
  // collar: a broad bent plate with a thorn on each shoulder
  const pc = v(0, 0, 0.32), pr = R(0.5, 0.42, 0.36);
  B.mat(K.iron); B.shell(pc, pr, -104, 104, -36, 50, u * 0.055, { rim: 0.8, rivets: [9, 2], riv: K.brass, rr: u * 0.026 });
  B.mat(K.spike); for (const sx of [-1, 1]) { K.horn(on(pc, pr, sx * 74, 14, u * 0.02), [sx, 0.35, 0.5], u * 0.26, u * 0.06, 0.4, [0, 0, 1]); K.horn(on(pc, pr, sx * 38, 14, u * 0.02), [sx * 0.5, 1, 0.1], u * 0.17, u * 0.045, 0.3); }
  // the armour that chips off: flank skirts and a brow
  for (const p of [0, 1]) { B.setPart(p); for (const sx of [-1, 1]) { const a = [sx > 0 ? 70 : -122, sx > 0 ? 122 : -70], e = p ? [-58, -16] : [-10, 34]; B.mat(K.plate); B.shell(c, r, a[0], a[1], e[0], e[1], u * 0.05, { out: u * 0.075, rim: 0.7, rivets: [3, 3], riv: K.brass, rr: u * 0.03 }); } }
  B.setPart(3); B.mat(K.plate); B.shell(v(0, 0, 0.66), R(0.28, 0.23, 0.26), -62, 62, -20, 46, u * 0.04, { out: u * 0.015, rim: 0.7, rivets: [4, 2], riv: K.brass, rr: u * 0.024 }); B.setPart(-1);
  K.gear(u * 0.6, by + u * 0.05, -u * 0.05, u * 0.2, 'x', 9).gear(-u * 0.62, by, -u * 0.3, u * 0.16, 'x', 8);
  // face: hot eyes, curved pincers, elbowed feelers with leafed clubs
  K.lens(u * 0.185, by + u * 0.05, u * 0.83, u * 0.085, [0.75, 0.25, 1], { lid: 0.35 });
  for (const sx of [-1, 1]) {
    B.mat(K.spike); B.sweep([v(sx * 0.13, -0.08, 0.84), v(sx * 0.24, -0.12, 1.0), v(sx * 0.18, -0.14, 1.16), v(sx * 0.03, -0.14, 1.22)], [u * 0.062, u * 0.06, u * 0.04, u * 0.006], { sub: 3, flat: [1, 0.75] }); K.horn(v(sx * 0.2, -0.13, 1.06), [-sx, 0, 0.2], u * 0.09, u * 0.03, 0.1);
    B.mat(K.dark); B.sweep([v(sx * 0.2, 0.0, 0.8), v(sx * 0.42, 0.1, 0.94), v(sx * 0.46, 0.13, 1.14)], u * 0.02, { sub: 2, n: 6 }); B.mat(K.brass); for (const q of [-1, 0, 1]) K.ball(sx * u * (0.465 + q * 0.012), by + u * (0.14 + q * 0.045), u * 1.17, u * 0.065, 0.8, 0.28, 1.2);
  }
  return { key: [0, by + u * 0.5, -u * 0.55], ks: u * 0.4, center: by, plates: 1, box: [0, by, -u * 0.1, u * 0.6, u * 0.42, u * 0.72] };
}
