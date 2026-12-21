// Iron Centipedlet: a small iron centipede on wheels. Six lapped back plates with hooked side lobes, a round head with pincers, four hot eyes
// and two long feelers.
(B, K, HD) => {
  const u = K.u, y0 = u * 0.42, segL = u * 0.46, n = 6, P = (x, y, z) => [x * u, y0 + y * u, z * u], R = (i) => u * 0.36 * (1 - i / 10), end = -5 * segL;
  B.mat(K.dark); B.sweep([P(0, 0, 0.3), [0, y0, 0], [0, y0, end * 0.5], [0, y0, end], [0, y0 + u * 0.02, end - u * 0.26]], [u * 0.27, u * 0.3, u * 0.24, u * 0.17, u * 0.07], { sub: 3, n: 12, flat: [1.1, 0.8] });
  for (let i = 0; i < n; i++) { const z = -i * segL, r = R(i);
    B.mat(i % 2 ? K.iron : K.rust); K.tergite(z, y0 - r * 0.1, r, segL * 1.06, { az: [-100, 100], wx: 1.18, wy: 0.95, flare: 0.16, peak: 0.1, lobe: 0.3, t: r * 0.1, nv: 2 });
    B.mat(K.brass); for (const s of [-1, 1]) B.rivet([s * r * 0.86, y0 + r * 0.62, z - segL * 0.16], [s * r * 2, y0 + r * 1.6, z - segL * 0.16], r * 0.11);
    if (i !== 1) { B.mat(K.spike); K.horn([0, y0 + r * 0.9, z - segL * 0.1], [0, 1, -0.4], r * 0.8, r * 0.15, 0.4); }
    B.mat(K.spike); for (const s of [-1, 1]) K.horn([s * r * 1.12, y0 + r * 0.12, z - segL * 0.25], [s, 0.25, -0.7], r * 0.6, r * 0.11, 0.35);
  }
  K.wheels(n, segL, u * 0.36, 4, u * 0.2, 1.15, { bolts: 0 });
  // the head: round and low, a brow plate over the eyes, pincers that hook inward
  B.mat(K.iron); B.sculpt([{ b: [P(0, 0.03, 0.34), [u * 0.34, u * 0.25, u * 0.29]] }, { b: [P(0, -0.04, 0.54), [u * 0.21, u * 0.14, u * 0.15]], k: u * 0.1 }, { b: [P(0.17, -0.06, 0.46), [u * 0.11, u * 0.1, u * 0.14]], mir: true, k: u * 0.06, m: K.dark }], { cell: u * 0.062 });
  B.mat(K.rust); B.shell(P(0, 0.03, 0.32), [u * 0.34, u * 0.25, u * 0.3], -72, 72, -30, 34, u * 0.035, { out: u * 0.015, rim: 0.7 });
  B.mat(K.eye); for (const s of [-1, 1]) { B.rivet(P(s * 0.12, 0.11, 0.56), P(s * 0.3, 0.25, 1.2), u * 0.062); B.rivet(P(s * 0.23, 0.085, 0.49), P(s * 0.8, 0.2, 0.9), u * 0.05); }
  for (const s of [-1, 1]) {
    B.mat(K.spike); B.sweep([P(s * 0.17, -0.08, 0.54), P(s * 0.25, -0.12, 0.72), P(s * 0.17, -0.15, 0.88), P(s * 0.03, -0.15, 0.93)], [u * 0.058, u * 0.055, u * 0.036, u * 0.004], { sub: 3, wear: 0.4 });
    B.mat(K.dark); B.sweep([P(s * 0.1, 0.2, 0.46), P(s * 0.2, 0.42, 0.64), P(s * 0.33, 0.54, 0.88), P(s * 0.48, 0.5, 1.08)], [u * 0.03, u * 0.024, u * 0.018, u * 0.007], { sub: 3, n: 6 });
    B.mat(K.spike); K.horn([s * u * 0.06, y0 + u * 0.02, end - u * 0.2], [s * 0.45, 0.35, -1], u * 0.34, u * 0.035, 0.3, [0, 1, 0]);
  }
  return { key: [0, y0 + u * 0.3, -segL * 1.5], ks: u * 0.42, center: y0, box: [0, y0, -segL * 2, u * 0.4, u * 0.3, segL * 3] };
}
