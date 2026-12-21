// Banded Roller: an iron armadillo. A shoulder shield and a hip shield of studded plate with eight lobster-tail bands sliding between them, digging
// claws, tall leaf ears, a long tube of a snout under its brow shield (the head tucks) and a ringed tail with a turning gear.
(B, K, HD) => {
  const u = K.u, by = u * 0.7, om = K.om(u * 0.75), { swingT } = window.__ksx, cy = by * 0.88;
  for (const [sx, sz, ph] of [[1, 1, 0], [-1, 1, 1], [1, -1, 1], [-1, -1, 0]]) K.stump([sx * u * 0.33, by * 0.72, sz * u * 0.47], [sx * u * 0.43, 0, sz * u * 0.56], u * 0.115, om, ph, 0.5, { plate: false, claws: 3, clawL: 1.25, clawM: K.spike, back: sz > 0 ? -0.3 : 0.6 });
  // the soft body inside the armour
  B.mat(K.dark); B.sculpt([{ b: [[0, by * 0.86, -u * 0.02], [u * 0.47, u * 0.44, u * 0.84]] }, { b: [[0, by * 0.6, 0], [u * 0.38, u * 0.22, u * 0.68]], k: u * 0.1 }], { cell: u * 0.1 });
  // bands: each flares toward its rear edge and laps over the next, a brass hem and a row of studs on it
  const nb = 8;
  for (let i = 0; i < nb; i++) {
    const f = i / (nb - 1), z = u * (0.42 - f * 0.92), r = u * (0.52 + 0.1 * Math.sin(Math.PI * (0.12 + f * 0.76)));
    B.setPart(i % 4); B.mat(i % 2 ? K.rust : K.plate); B.push().t(0, cy, z - u * 0.09); B.shell([0, 0, 0], [r, r * 0.93, u * 0.3], -112, 112, 2, 40, u * 0.03, { rim: 0.5 });
    B.mat(K.brass); const hem = []; for (let k = 0; k <= 10; k++) { const a = (k / 10 - 0.5) * 3.8; hem.push([Math.sin(a) * (r + u * 0.012), Math.cos(a) * (r * 0.93 + u * 0.012), u * 0.0]); } B.sweep(hem, u * 0.017, { sub: 2, n: 5 });
    B.mat(K.spike); for (let k = -2; k <= 2; k++) { const a = k * 0.46; K.horn([Math.sin(a) * (r + u * 0.02), Math.cos(a) * (r * 0.93 + u * 0.02), u * 0.055], [Math.sin(a), Math.cos(a), -0.45], u * 0.115, u * 0.032, 0.3); }
    B.pop(); B.setPart(-1);
  }
  // the shields: domes over the shoulders and the rump, set with bosses
  const boss = (z0, s, n) => { for (let j = 0; j < n; j++) { const e = (0.32 + j * 0.36), m = 7 - j * 2; for (let i = 0; i < m; i++) { const a = (i - (m - 1) / 2) * (0.5 + j * 0.1), q = [Math.sin(a) * Math.cos(e), Math.cos(a) * Math.cos(e), s * Math.sin(e)], p = [q[0] * u * 0.575, cy + q[1] * u * 0.535, z0 + q[2] * u * 0.44]; B.rivet(p, [p[0] + q[0], p[1] + q[1], p[2] + q[2] * 1.3], u * 0.042); } } };
  B.mat(K.rust); B.shell([0, cy, u * 0.36], [u * 0.55, u * 0.51, u * 0.42], -108, 108, -4, 64, u * 0.035, { rim: 0.7 }); B.mat(K.brass); boss(u * 0.36, 1, 2);
  B.mat(K.plate); B.shell([0, cy, -u * 0.5], [u * 0.55, u * 0.51, u * 0.42], -112, 112, -74, 2, u * 0.035, { rim: 0.7 }); B.mat(K.brass); boss(-u * 0.5, -1, 3);
  // the tail
  swingT(B, 0, by * 0.75, -u * 0.7, 0, 1, 0, 0.35, 2.2, 1);
  { const T = [[0, by * 0.74, -u * 0.72], [0, by * 0.66, -u * 1.0], [0, by * 0.5, -u * 1.24], [0, by * 0.42, -u * 1.42]]; B.mat(K.dark); B.sweep(T, [u * 0.14, u * 0.1, u * 0.065, u * 0.045], { sub: 4 });
    for (let i = 0; i < 5; i++) { const f = i / 4, z = -u * (0.88 + f * 0.36), y = by * (0.71 - f * 0.2), r = u * (0.13 - f * 0.055); B.mat(i % 2 ? K.brass : K.iron); B.push().t(0, y, z).rx(Math.PI / 2 - 0.35 - f * 0.25); B.revolve([[r * 0.8, -u * 0.05], [r * 1.02, -u * 0.035], [r * 1.2, u * 0.03], [r * 0.9, u * 0.045]], 12, { open: true }); B.pop(); } }
  K.gear(0, by * 0.42, -u * 1.42, u * 0.14, 'x', 8, u * 0.04, K.brass, 0);
  B.nospin();
  // the head
  K.tuck(u * 0.5); const hy = by * 0.95, hz = u * 0.84;
  B.mat(K.iron); B.sculpt([
    { b: [[0, hy, hz], [u * 0.21, u * 0.19, u * 0.25]] }, { s: [[0, hy - u * 0.02, hz - u * 0.3], [0, hy, hz], u * 0.2, u * 0.17], k: u * 0.08 },
    { s: [[0, hy - u * 0.02, hz + u * 0.16], [0, by * 0.8, u * 1.24], u * 0.125, u * 0.07], k: u * 0.1 }, { b: [[u * 0.13, hy - u * 0.05, hz + u * 0.08], [u * 0.09, u * 0.1, u * 0.12]], mir: true, k: u * 0.05 },
  ], { cell: u * 0.042 });
  B.mat(K.rust); B.sweep([[0, hy - u * 0.07, hz + u * 0.2], [0, by * 0.82, u * 1.18], [0, by * 0.72, u * 1.39]], [u * 0.108, u * 0.078, u * 0.052], { sub: 3 });
  B.mat(K.brass); for (const [y, z, r] of [[0.862, 1.12, 0.094], [0.795, 1.24, 0.078]]) B.push().t(0, by * y, u * z).rx(Math.PI / 2 + 0.4).torus(u * r, u * 0.016).pop();
  B.mat(K.dark); K.ball(0, by * 0.705, u * 1.41, u * 0.064, 1.1, 0.9, 1);
  B.mat(K.plate); B.shell([0, hy, hz], [u * 0.215, u * 0.2, u * 0.26], -66, 66, -50, 42, u * 0.026, { out: u * 0.01, rim: 0.7, rivets: [4, 2], riv: K.brass, rr: u * 0.016 });
  for (const s of [-1, 1]) { const p = [s * u * 0.12, by * 1.12, hz - u * 0.1], d = [s * 0.3, 1, -0.22]; const ear = (v) => Math.pow(Math.max(0, Math.sin(Math.PI * (0.16 + 0.84 * v))), 0.8); B.mat(K.iron); K.petal(p, d, [s * 0.3, 0.1, 1], u * 0.42, u * 0.17, u * 0.03, { two: true, prof: ear, cup: -0.35, ridge: 0.1, nv: 6, bend: -0.12 }); B.mat(K.gum); K.petal([p[0], p[1] + u * 0.05, p[2] + u * 0.026], d, [s * 0.3, 0.1, 1], u * 0.31, u * 0.095, u * 0.012, { prof: ear, cup: -0.3, ridge: 0, nv: 4, bend: -0.1 }); }
  K.lens(u * 0.165, hy + u * 0.03, hz + u * 0.18, u * 0.055, [0.75, 0.15, 0.85], { lid: 0.35 });
  B.setPart(-1);
  return { key: [0, by * 0.88 + u * 0.55, -u * 0.05], ks: u * 0.34, center: by * 0.88, box: [0, by * 0.88, 0, u * 0.55, u * 0.5, u * 0.7], plates: true };
}
