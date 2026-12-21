// Pangolin Plate-Hide: one long arched body shingled nose to tail in leaf-shaped iron scales, great hooked digging claws, a slim tube snout
// (the head tucks) and a heavy tail that is all scales.
(B, K, HD) => {
  const u = K.u, by = u * 0.72, om = K.om(u * 0.85), { swingT, lerp } = window.__ksx, gilt = ['#64502f', 0.4, 0.95, 0];
  for (const [sx, sz, ph] of [[1, 1, 0], [-1, 1, 1], [1, -1, 1], [-1, -1, 0]]) K.stump([sx * u * 0.33, by * 0.8, sz * u * 0.47], [sx * u * 0.46, 0, sz * u * 0.54], u * 0.135, om, ph, 0.4, { claws: 3, clawL: sz > 0 ? 1.9 : 1.1, plate: false, back: sz > 0 ? -0.2 : 0.5 });
  B.mat(K.dark); B.sculpt([
    { b: [[0, by * 0.98, -u * 0.08], [u * 0.45, u * 0.4, u * 0.8]] }, { b: [[0, by * 0.94, -u * 0.72], [u * 0.33, u * 0.3, u * 0.42]], k: u * 0.18 }, { b: [[0, by * 0.95, u * 0.56], [u * 0.3, u * 0.28, u * 0.36]], k: u * 0.18 },
  ], { cell: u * 0.09 });
  const M = [K.rust, K.plate, gilt], X7 = [-1, -0.55, 0, 0.55, 1];
  const leaf = (v) => v < 0.45 ? 0.62 + 0.38 * Math.sin(v / 0.45 * Math.PI / 2) : Math.pow(Math.max(0, 1 - Math.pow((v - 0.45) / 0.55, 1.8)), 0.8);
  // the coat: rows from the neck back, every other row shifted by half a scale, front rows lying over the ones behind
  let part = 0; const R = (z) => { const t = (z + 0.06) / 1.02; return Math.sqrt(Math.max(0.12, 1 - t * t)); };
  for (let i = 0; i < 9; i++) {
    const z = lerp(0.7, -0.86, i / 8), rr = R(z), n = i % 2 ? 6 : 7, dr = (R(z - 0.1) - rr) * 0.45;
    for (let k = 0; k < n; k++) {
      const a = (k - (n - 1) / 2) * 0.545, s = Math.sin(a), c = Math.cos(a), x = s * u * 0.44 * rr, y = by * 0.97 + c * u * 0.41 * rr, m = (0.78 + 0.3 * rr) * (1 - 0.1 * Math.abs(a));
      B.setPart(part++ % 4); B.mat(M[(i * 2 + k * (i % 2 ? 1 : 2)) % 3]);
      K.petal([x, y, u * z + u * 0.13], [s * (dr + 0.2), c * (dr + 0.2), -1], [s, c, 0.2], u * 0.41 * m, u * 0.31 * m, u * 0.05, { prof: leaf, cup: 0.22, ridge: 0.8, nv: 6, xs: X7, bend: 0.05 }); B.setPart(-1);
    }
  }
  // the tail: three scales abreast in lapped rings, one long curve
  swingT(B, 0, by * 0.85, -u * 0.95, 0, 1, 0, 0.28, 1.5, 0);
  { const T = (f) => [0, by * (0.88 - 0.62 * f + 0.2 * f * f), -u * (0.8 + f * 1.62)], W = (f) => u * (0.3 - 0.235 * f); B.mat(K.dark); B.sweep([0, 0.25, 0.5, 0.75, 1].map(T), (t) => W(t) * 0.92, { sub: 3, flat: [1.1, 0.75] });
    for (let i = 0; i < 9; i++) { const f = i / 9.4, p = T(f), q = T(f + 0.06), d = [0, q[1] - p[1], q[2] - p[2]], l = Math.hypot(...d), w = W(f), N = [0, -d[2] / l, d[1] / l], five = i < 6; for (const k of i % 2 ? [-1.5, -0.5, 0.5, 1.5] : [-2, -1, 0, 1, 2]) { if (!five && Math.abs(k) > 1.5) continue; const a = k * 0.62, s = Math.sin(a), c = Math.cos(a); B.mat(M[(i + Math.round(k + 4)) % 3]); K.petal([s * w * 0.98, p[1] + N[1] * c * w * 0.72, p[2] + N[2] * c * w * 0.72 + u * 0.05], [s * 0.2, d[1] / l + c * 0.2, d[2] / l], [s, N[1] * c, N[2] * c], u * (0.36 - f * 0.12), w * 0.98, u * 0.036, { prof: leaf, cup: 0.22, ridge: 0.8, nv: 5 }); } }
    B.mat(gilt); K.petal([0, T(0.93)[1] + u * 0.04, T(0.93)[2]], [0, -0.1, -1], [0, 1, 0], u * 0.26, u * 0.15, u * 0.04, { prof: leaf, two: true }); }
  B.nospin();
  // the head
  K.tuck(u * 0.55); const hy = by * 0.94, hz = u * 0.97;
  B.mat(K.iron); B.sculpt([
    { b: [[0, hy, hz], [u * 0.17, u * 0.155, u * 0.23]] }, { s: [[0, by * 0.93, u * 0.6], [0, hy, hz], u * 0.21, u * 0.15], k: u * 0.08 },
    { s: [[0, hy - u * 0.02, hz + u * 0.14], [0, by * 0.8, u * 1.36], u * 0.105, u * 0.06], k: u * 0.09 }, { b: [[u * 0.1, hy - u * 0.03, hz + u * 0.04], [u * 0.08, u * 0.09, u * 0.13]], mir: true, k: u * 0.05 },
  ], { cell: u * 0.036 });
  B.mat(K.rust); B.sweep([[0, by * 0.855, u * 1.2], [0, by * 0.8, u * 1.37], [0, by * 0.74, u * 1.51]], [u * 0.085, u * 0.066, u * 0.048], { sub: 3 });
  B.mat(K.brass); for (const [y, z, r] of [[0.85, 1.215, 0.09], [0.755, 1.475, 0.056]]) B.push().t(0, by * y, u * z).rx(Math.PI / 2 + 0.3).torus(u * r, u * 0.014).pop();
  B.mat(K.gum); B.sweep([[0, by * 0.735, u * 1.51], [0, by * 0.68, u * 1.62], [0, by * 0.7, u * 1.73]], [u * 0.016, u * 0.014, u * 0.005], { sub: 3, n: 5 });
  for (let i = 0; i < 5; i++) { const z = 1.13 - i * 0.1, w = 0.115 + 0.02 * i; for (const k of i % 2 ? [-0.5, 0.5] : [-1, 0, 1]) { const a = k * 0.85, s = Math.sin(a), c = Math.cos(a), r = u * (0.125 + 0.05 * Math.sin(Math.min(1, i / 2.5) * Math.PI / 2)); B.mat(M[(i + Math.round(k * 2 + 4)) % 3]); K.petal([s * r, hy + c * r * 0.95, u * z + u * 0.03], [s * 0.18, c * 0.2 + (i < 2 ? 0.2 : 0), -1], [s, c, 0.2], u * 0.2, u * w * 1.35, u * 0.026, { prof: leaf, cup: 0.2, ridge: 0.7, nv: 5 }); } }
  B.mat(K.iron); for (const s of [-1, 1]) K.petal([s * u * 0.17, hy + u * 0.03, hz - u * 0.07], [s * 0.8, 0.45, -0.7], [s * 0.4, 0, 1], u * 0.13, u * 0.11, u * 0.02, { cup: -0.3, two: true, nv: 5 });
  K.lens(u * 0.135, hy + u * 0.03, hz + u * 0.15, u * 0.047, [0.8, 0.15, 0.8], { lid: 0.4 });
  B.setPart(-1);
  K.banner(u * 0.2, by + u * 0.38, -u * 0.35, u * 1.0, u * 0.32);
  return { key: [-u * 0.15, by + u * 0.42, -u * 0.1], ks: u * 0.32, center: by, box: [0, by, -u * 0.05, u * 0.48, u * 0.42, u * 0.98], plates: true };
}
