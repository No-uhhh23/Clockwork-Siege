// Sword-Back Stegosaur: a high-arched iron hull on pillar legs, two staggered rows of tall bronze plates whose rims glow, plated flanks over a
// lit furnace, a banded tail with four long spikes, and a small beaked head held low (it tucks).
(B, K, HD) => {
  const u = K.u, by = u * 0.95, om = K.om(u * 1.0), { swingT } = window.__ksx, bronze = ['#8a5a32', 0.36, 1, 0], hot = ['#ff6a1a', 0.5, 0, 1.6];
  for (const [sx, sz, ph] of [[1, 1, 0], [-1, 1, 1], [1, -1, 1], [-1, -1, 0]]) { const big = sz < 0 ? 1.14 : 1; K.stump([sx * u * 0.33, by * (sz < 0 ? 1.06 : 0.86), sz * u * 0.5], [sx * u * 0.46, 0, sz * u * 0.52], u * 0.165 * big, om, ph, 0.28, { claws: 3, clawL: 0.5, clawM: K.spike, knee: 0.1, back: sz > 0 ? -0.25 : 0.55 }); }
  // the back's height along z, and the body under it
  const dome = (y, h, z0, r) => (z) => y + h * Math.sqrt(Math.max(0, 1 - ((z - z0) / r) ** 2)), hump = [dome(0.12, 0.53, -0.22, 0.72), dome(0.02, 0.42, 0.38, 0.52), dome(0.08, 0.36, -0.78, 0.36)];
  const top = (z) => by + u * (Math.max(...hump.map(f => f(z / u))) + 0.05);
  B.mat(K.iron); B.sculpt([
    { b: [[0, by + u * 0.12, -u * 0.22], [u * 0.42, u * 0.53, u * 0.72]], m: K.iron },
    { b: [[0, by + u * 0.02, u * 0.38], [u * 0.36, u * 0.42, u * 0.52]], k: u * 0.25, m: K.iron },
    { b: [[0, by + u * 0.08, -u * 0.78], [u * 0.3, u * 0.36, u * 0.36]], k: u * 0.22, m: K.iron },
    { b: [[u * 0.24, by + u * 0.06, -u * 0.5], [u * 0.2, u * 0.34, u * 0.32]], mir: true, k: u * 0.16, m: K.iron },
    { b: [[u * 0.22, by - u * 0.06, u * 0.5], [u * 0.18, u * 0.28, u * 0.24]], mir: true, k: u * 0.14, m: K.iron },
    { s: [[0, by - u * 0.04, u * 0.72], [0, by - u * 0.12, u * 0.94], u * 0.26, u * 0.21], k: u * 0.16, m: K.iron },
    { b: [[0, by - u * 0.28, -u * 0.05], [u * 0.33, u * 0.18, u * 0.78]], k: u * 0.12, m: K.dark },
  ], { cell: u * 0.06 });
  // ribs of light on the flank between bent straps
  for (const sx of [-1, 1]) for (let i = 0; i < 7; i++) { const z = u * (0.26 - i * 0.078), X = (y) => sx * u * (0.425 - 0.02 * i / 7) * Math.sqrt(Math.max(0.1, 1 - ((y - 0.08) / 0.62) ** 2)); B.mat(i % 2 ? hot : K.dark); const Y = i % 2 ? [-0.2, 0.02, 0.2] : [-0.26, 0.02, 0.25]; B.sweep(Y.map((y, j) => [X(y) * (i % 2 ? 0.985 : 1.0), by + y * u, z - (j === 1 ? 0 : u * 0.02)]), i % 2 ? u * 0.022 : u * 0.04, { sub: 3, n: 8 }); }
  // two rows of plates lying on each flank
  for (const sx of [-1, 1]) for (let i = 0; i < 5; i++) for (const [a0, a1] of [[20, 45], [49, 74]]) { const e = 34 - i * 17 - (a0 > 30 ? 8 : 0); B.mat((i + (a0 > 30 ? 1 : 0)) % 2 ? K.plate : K.rust); B.shell([0, by + u * 0.12, -u * 0.22], [u * 0.42, u * 0.53, u * 0.72], sx > 0 ? a0 : -a1, sx > 0 ? a1 : -a0, e - 15, e, u * 0.026, { out: u * 0.012, rim: 0.3, bulge: u * 0.02 }); }
  // the great plates
  const prof = (v) => v < 0.42 ? 0.42 + 0.58 * Math.sin(v / 0.42 * Math.PI / 2) : Math.pow(Math.max(0, Math.cos((v - 0.42) / 0.58 * Math.PI / 2)), 0.85);
  let part = 0;
  for (const sx of [-1, 1]) for (let i = 0; i < 6; i++) {
    const f = i / 5, z = u * (0.62 - f * 1.57) + (sx > 0 ? u * 0.13 : 0), h = u * (0.42 + 0.46 * Math.sin(Math.PI * (0.2 + f * 0.75))), y = top(z) - u * 0.09, sd = [sx * 0.3, 1, -0.16], l = Math.hypot(...sd), d = sd.map(x => x / l);
    B.setPart(part++ % 4); B.mat(i % 2 ? K.plate : bronze); K.petal([sx * u * 0.1, y, z], d, [sx, -0.3, 0], h * 1.12, h * 0.84, u * 0.07, { two: true, nv: 9, prof, ridge: 0.35, xs: [-1, -0.9, -0.62, 0, 0.62, 0.9, 1], edge: hot });
    // cast veins fanning from the root, a riveted shoe
    B.mat(K.brass); for (const s of [-1, 1]) for (const a of [-0.42, 0, 0.42]) { const o = [s * u * 0.046, 0, 0], P = (t, w) => [sx * u * 0.1 + d[0] * h * t + o[0] * (1 - t * 0.55), y + d[1] * h * t, z + d[2] * h * t + w * h * 0.55]; B.sweep([P(0.14, a * 0.35), P(0.42, a * 0.9), P(a ? 0.62 : 0.86, a * (a ? 1.0 : 1))], [u * 0.017, u * 0.014, u * 0.004], { sub: 2, n: 5 }); }
    B.mat(K.dark); B.push().t(sx * u * 0.1, y + h * 0.03, z).rz(-sx * 0.3).box(u * 0.12, u * 0.09, h * 0.36, u * 0.035).pop(); B.setPart(-1);
  }
  // the tail and its thagomizer
  swingT(B, 0, by * 1.0, -u * 0.95, 0, 1, 0, 0.32, 1.3, 0);
  { const T = [[0, by * 1.06, -u * 0.8], [0, by * 0.99, -u * 1.25], [0, by * 0.85, -u * 1.75], [0, by * 0.78, -u * 2.3]]; B.mat(K.iron); B.sweep(T, [u * 0.28, u * 0.2, u * 0.125, u * 0.05], { sub: 5 });
    for (let i = 0; i < 6; i++) { const f = i / 5, z = -u * (1.02 + f * 0.86), y = by * (1.04 - f * 0.21), r = u * (0.245 - f * 0.12); B.mat(i % 2 ? K.plate : K.rust); B.push().t(0, y, z).rx(-0.22); B.shell([0, 0, 0], [r * 1.06, r * 1.04, u * 0.17], -122, 122, -42, 34, u * 0.028, { out: u * 0.01, rim: 0.6, rivets: [5, 1], riv: K.brass, rr: u * 0.016 }); B.pop(); if (i < 5) { B.mat(bronze); K.petal([0, y + r * 0.8, z + u * 0.02], [0, 1, -0.45], [1, 0, 0], u * (0.32 - f * 0.17), u * (0.24 - f * 0.1), u * 0.04, { two: true, prof, nv: 6, edge: hot, xs: [-1, -0.85, 0, 0.85, 1] }); } } }
  for (const dz of [0, 0.25]) { B.mat(K.brass); B.push().t(0, by * (0.805 - dz * 0.1), -u * (1.99 + dz)).rx(Math.PI / 2 - 0.12).torus(u * (0.1 - dz * 0.1), u * 0.026).pop(); B.mat(K.spike); for (const sx of [-1, 1]) K.horn([sx * u * 0.05, by * 0.81, -u * (1.98 + dz)], [sx, 0.62, -0.25], u * 0.58, u * 0.068, 0.22, [0, 1, -0.4]); }
  B.nospin();
  // the head
  K.tuck(u * 0.45); const hy = by * 0.67, hz = u * 1.3;
  B.mat(K.rust); B.sweep([[0, by * 0.88, u * 0.76], [0, by * 0.78, u * 1.02], [0, by * 0.69, u * 1.24]], [u * 0.22, u * 0.175, u * 0.14], { sub: 4 });
  for (let k = 0; k < 3; k++) { const f = k / 2; B.mat(k % 2 ? K.rust : K.plate); B.push().t(0, by * (0.845 - f * 0.12), u * (0.9 + f * 0.24)).rx(0.3 + f * 0.1); B.shell([0, 0, 0], [u * (0.205 - f * 0.04), u * (0.2 - f * 0.04), u * 0.15], -95, 95, -34, 34, u * 0.022, { out: u * 0.006, rim: 0.6 }); B.pop(); }
  B.mat(K.iron); B.sculpt([
    { b: [[0, hy, hz], [u * 0.155, u * 0.14, u * 0.2]], m: K.iron },
    { q: [[0, hy - u * 0.02, hz + u * 0.19], [u * 0.095, u * 0.075, u * 0.14], u * 0.06, [0.12, 0, 0]], k: u * 0.09, m: K.iron },
    { b: [[u * 0.09, hy + u * 0.09, hz + u * 0.07], [u * 0.05, u * 0.038, u * 0.1], [0.2, 0, -0.3]], mir: true, k: u * 0.035, m: K.iron },
    { b: [[0, hy - u * 0.11, hz + u * 0.12], [u * 0.1, u * 0.04, u * 0.19], [0.12, 0, 0]], k: u * 0.02, m: K.rust },
    { q: [[0, hy - u * 0.085, hz + u * 0.24], [u * 0.2, u * 0.008, u * 0.2], u * 0.006, [0.12, 0, 0]], cut: true, k: u * 0.012, m: K.gum },
  ], { cell: u * 0.026 });
  B.mat(K.dark); B.sweep([[0, hy - u * 0.0, hz + u * 0.28], [0, hy - u * 0.045, hz + u * 0.37], [0, hy - u * 0.135, hz + u * 0.375]], [u * 0.072, u * 0.055, u * 0.006], { sub: 3, flat: [1.1, 0.75] });
  B.mat(K.bone); for (const s of [-1, 1]) for (let i = 0; i < 3; i++) K.horn([s * u * (0.075 + i * 0.012), hy - u * 0.075 + i * u * 0.006, hz + u * (0.27 - i * 0.05)], [0, -1, 0.1], u * 0.045, u * 0.012, 0.1);
  K.lens(u * 0.118, hy + u * 0.05, hz + u * 0.125, u * 0.042, [0.8, 0.15, 0.8], { lid: 0.5 });
  B.mat(K.plate); B.shell([0, hy, hz - u * 0.02], [u * 0.155, u * 0.145, u * 0.2], -56, 56, -48, 24, u * 0.02, { out: u * 0.006, rim: 0.6, rivets: [4, 2], riv: K.brass, rr: u * 0.011 });
  B.setPart(-1);
  K.gear(u * 0.44, by * 0.95, u * 0.1, u * 0.16, 'x', 9);
  return { key: [0, by + u * 0.55, -u * 0.05], ks: u * 0.3, keyTilt: -0.3, center: by, box: [0, by + u * 0.15, -u * 0.05, u * 0.46, u * 0.62, u * 0.98], plates: true };
}
