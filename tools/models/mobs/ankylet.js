// Spike-Back Ankylo: a low, broad calf of the Iron Ankylosaur. Keeled plates in lapped rows with a hooked thorn on each, a fringe of blades
// round the flanks, a ringed tail with a mace, and a boulder of a brow set in an iron collar (it tucks).
(B, K, HD) => {
  const u = K.u, by = u * 0.92, om = K.om(u * 0.95), { swingT } = window.__ksx, stone = ['#5a544c', 0.95, 0, 0], stoneD = ['#45413b', 0.95, 0, 0];
  for (const [sx, sz, ph] of [[1, 1, 0], [-1, 1, 1], [1, -1, 1], [-1, -1, 0]]) K.stump([sx * u * 0.48, by * 0.86, sz * u * 0.53], [sx * u * 0.62, 0, sz * u * 0.58], u * 0.175, om, ph, 0.3, { claws: 3, clawL: 0.6, clawM: K.spike, back: sz > 0 ? -0.2 : 0.4 });
  // one barrel of a body, hips and shoulders in it
  B.mat(K.iron); B.sculpt([
    { b: [[0, by * 0.98, -u * 0.05], [u * 0.68, u * 0.42, u * 0.92]] },
    { b: [[0, by * 0.94, -u * 0.72], [u * 0.44, u * 0.34, u * 0.42]], k: u * 0.2 },
    { b: [[0, by * 0.94, u * 0.62], [u * 0.44, u * 0.32, u * 0.36]], k: u * 0.2 },
  ], { cell: u * 0.1 });
  B.mat(K.dark); K.ball(0, by * 0.8, -u * 0.05, 1, u * 0.6, u * 0.3, u * 0.92);
  // the plates: five rows of five, each lapping the one behind, a keel and a thorn
  let part = 0;
  for (let i = 0; i < 5; i++) for (let k = -2; k <= 2; k++) {
    const z = u * (0.62 - i * 0.33), a = k * 0.44, sh = Math.sqrt(Math.max(0.2, 1 - ((z + u * 0.05) / (u * 1.08)) ** 2)), n = [Math.sin(a), Math.cos(a) * 1.25, 0], rx = u * 0.69 * sh, ry = u * 0.43 * sh, ang = a * 1.12, x = Math.sin(ang) * rx, y = by * 0.98 + Math.cos(ang) * ry, m = k === 0 ? 1 : Math.abs(k) === 1 ? 0.94 : 0.86;
    B.setPart(part++ % 4); B.mat((i + k) % 2 ? K.rust : K.plate);
    K.petal([x - n[0] * u * 0.02, y, z + u * 0.2], [0, -0.03, -1], [n[0], n[1], 0.16], u * 0.44 * m, u * 0.31 * m, u * 0.075, { prof: (v) => Math.pow(Math.max(0, 1 - Math.pow(Math.abs(v * 2 - 1), 2.4)), 0.55), ridge: 0.7, cup: 0.12, nv: 7 });
    B.mat(K.spike); if (Math.abs(k) < 2) K.horn([x + n[0] * u * 0.05, y + n[1] * u * 0.05, z - u * 0.02], [n[0], n[1] + 0.1, -0.35], u * (k === 0 ? 0.36 : Math.abs(k) === 1 ? 0.3 : 0.24), u * (k === 0 ? 0.075 : 0.062), 0.3); B.setPart(-1);
  }
  // the fringe: flat blades along each flank
  for (const sx of [-1, 1]) { B.mat(K.brass); B.sweep([[sx * u * 0.5, by * 0.86, u * 0.72], [sx * u * 0.71, by * 0.87, u * 0.3], [sx * u * 0.73, by * 0.87, -u * 0.3], [sx * u * 0.5, by * 0.88, -u * 0.86]], u * 0.036, { sub: 4 });
    B.mat(K.spike); for (let i = 0; i < 6; i++) { const f = i / 5, z = u * (0.62 - f * 1.36), x = sx * u * (0.5 + 0.23 * Math.sin((0.12 + f * 0.76) * Math.PI)); K.petal([x, by * 0.87, z], [sx, 0.02, (0.5 - f) * 0.7 - 0.1], [0, 1, 0], u * (0.3 - 0.07 * Math.abs(f - 0.45)), u * 0.19, u * 0.05, { two: true, nv: 4, bend: 0.12, prof: (v) => 1 - v * 0.98 }); } }
  // the tail: one tapering whip in iron rings, and the mace
  swingT(B, 0, by * 0.95, -u * 0.98, 0, 1, 0, 0.3, 1.6, 0);
  { const T = [[0, by * 0.95, -u * 0.86], [0, by * 0.9, -u * 1.35], [0, by * 0.8, -u * 1.75], [0, by * 0.75, -u * 2.1]]; B.mat(K.iron); B.sweep(T, [u * 0.27, u * 0.18, u * 0.12, u * 0.105], { sub: 5 });
    for (let i = 0; i < 6; i++) { const f = i / 5, z = -u * (1.06 + f * 0.9), y = by * (0.935 - f * 0.17), r = u * (0.235 - f * 0.105); B.mat(i % 2 ? K.plate : K.rust); B.push().t(0, y, z).rx(-0.18); B.shell([0, 0, 0], [r * 1.05, r * 1.02, u * 0.16], -118, 118, -42, 36, u * 0.028, { out: u * 0.008, rim: 0.6 }); B.pop(); B.mat(K.spike); K.horn([0, y + r, z], [0, 1, -0.5], u * (0.19 - f * 0.07), u * 0.045); if (i % 2 === 0) for (const s of [-1, 1]) K.horn([s * r, y, z], [s, 0.1, -0.6], u * (0.2 - f * 0.06), u * 0.045); } }
  K.mace(0, by * 0.74, -u * 2.25, u * 0.24, 10);
  B.nospin();
  // the head
  K.tuck(u * 0.55); const hy = by * 0.9, hz = u * 1.2;
  B.mat(K.dark); B.sweep([[0, by * 0.92, u * 0.6], [0, by * 0.9, u * 1.1]], [u * 0.3, u * 0.25], {});
  B.mat(K.iron); B.push().t(0, by * 0.92, u * 1.0).rx(Math.PI / 2).tube(u * 0.35, u * 0.25, u * 0.15).pop();
  B.mat(K.brass); for (let i = 0; i < 8; i++) { const a = (i + 0.5) / 8 * 6.283, c = Math.cos(a), s = Math.sin(a); B.rivet([c * u * 0.345, by * 0.92 + s * u * 0.345, u * 1.0], [c * u, by * 0.92 + s * u, u * 1.0], u * 0.026); }
  B.mat(K.spike); for (let i = 0; i < 8; i++) { const a = i / 8 * 6.283; K.horn([Math.cos(a) * u * 0.33, by * 0.92 + Math.sin(a) * u * 0.33, u * 1.04], [Math.cos(a), Math.sin(a), 0.45], u * 0.17, u * 0.042, 0.2, [0, 0, 1]); }
  B.mat(stone); B.sculpt([
    { b: [[0, hy + u * 0.06, hz + u * 0.04], [u * 0.32, u * 0.22, u * 0.27]], m: stone },
    { b: [[u * 0.13, hy + u * 0.17, hz + u * 0.1], [u * 0.15, u * 0.1, u * 0.15]], mir: true, k: u * 0.03, m: stone },
    { b: [[0, hy + u * 0.21, hz + u * 0.0], [u * 0.12, u * 0.09, u * 0.17]], k: u * 0.025, m: stone },
    { b: [[u * 0.24, hy + u * 0.02, hz + u * 0.03], [u * 0.11, u * 0.13, u * 0.16]], mir: true, k: u * 0.03, m: stoneD },
    { q: [[0, hy - u * 0.06, hz + u * 0.24], [u * 0.19, u * 0.11, u * 0.15], u * 0.09], k: u * 0.07, m: stoneD },
    { b: [[0, hy - u * 0.16, hz + u * 0.16], [u * 0.19, u * 0.055, u * 0.21]], k: u * 0.015, m: K.rust },
    { q: [[0, hy - u * 0.125, hz + u * 0.32], [u * 0.3, u * 0.008, u * 0.2], u * 0.006], cut: true, k: u * 0.012, m: K.gum },
  ], { cell: u * 0.05, wear: 0.3 });
  B.mat(K.dark); B.sweep([[0, hy + u * 0.0, hz + u * 0.31], [0, hy - u * 0.05, hz + u * 0.41], [0, hy - u * 0.17, hz + u * 0.405]], [u * 0.12, u * 0.085, u * 0.012], { sub: 3, flat: [1.1, 0.7] });
  B.mat(K.spike); for (const s of [-1, 1]) { K.horn([s * u * 0.27, hy + u * 0.17, hz - u * 0.02], [s, 0.5, -0.6], u * 0.24, u * 0.062); K.horn([s * u * 0.31, hy - u * 0.03, hz + u * 0.02], [s, -0.3, -0.4], u * 0.19, u * 0.055); }
  K.lens(u * 0.185, hy + u * 0.035, hz + u * 0.28, u * 0.055, [0.55, 0.1, 1], { lid: 0.45, lidM: stoneD }); K.eyes([[u * 0.075, hy + u * 0.075, hz + u * 0.335]], u * 0.026);
  B.setPart(-1);
  K.banner(-u * 0.25, by + u * 0.32, -u * 0.5, u * 1.1, u * 0.34);
  return { key: [u * 0.18, by + u * 0.4, -u * 0.25], ks: u * 0.36, center: by, box: [0, by, -u * 0.05, u * 0.72, u * 0.46, u * 1.0], plates: true };
}
