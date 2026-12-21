// Iron Snapper: an alligator snapping turtle. A low ridged shell with three keels of hooked thorns and moss in its seams, a massive skull with a
// hooked beak and a jaw that snaps, a saw-backed tail (the head tucks).
(B, K, HD) => {
  const u = K.u, by = u * 0.62, om = K.om(u * 0.8), { swingT } = window.__ksx, cy = by * 0.72, moss = ['#3a4e26', 0.95, 0, 0], mossD = ['#2c3d20', 0.95, 0, 0];
  for (const [sx, sz, ph] of [[1, 1, 0], [-1, 1, 1], [1, -1, 1], [-1, -1, 0]]) K.stump([sx * u * 0.54, by * 0.72, sz * u * 0.48], [sx * u * 0.8, 0, sz * u * 0.62], u * 0.165, om, ph, 0.35, { claws: 4, clawL: 1.0, knee: 0.5 });
  B.mat(K.dark); K.ball(0, cy - u * 0.06, 0, 1, u * 0.76, u * 0.22, u * 0.9);
  // the shell: keels are horns on the scutes (they break off with them)
  K.tortoise([0, cy, 0], [u * 0.8, u * 0.47, u * 0.93], { rim: 22, t: u * 0.05, peak: 2.6, hook: 0.05, flare: 0.13, gap: 0.024, base: mossD, parts: true, mat: (k, i) => k === 'v' ? K.plate : k === 'm' ? (i % 2 ? K.iron : K.dark) : i % 2 ? K.iron : K.rust,
    horn: (k, i) => k === 'v' ? [u * (i === 2 ? 0.34 : 0.3), u * 0.075] : k === 'c' ? [u * 0.25, u * 0.065] : (i % 22 > 6 && i % 22 < 16) ? [u * 0.17, u * 0.048] : null });
  // moss creeping out of the seams
  { const rnd = window.__ksx.mulberry32(31); for (let i = 0; i < 16; i++) { const a = rnd() * 6.283, e = 0.12 + rnd() * 0.9, n = [Math.sin(a) * Math.cos(e), Math.sin(e), Math.cos(a) * Math.cos(e)], k = 0.5 + rnd() * 0.6; B.mat(i % 3 ? moss : mossD); B.push().t(n[0] * u * 0.82, cy + n[1] * u * 0.485, n[2] * u * 0.95).rz(-Math.asin(n[0] * 0.75)).rx(Math.asin(n[2] * 0.6)).s(u * 0.085 * k, u * 0.03, u * 0.07 * k).sphere(1).pop(); } }
  // the tail: thick, ringed, saw-backed
  swingT(B, 0, by * 0.6, -u * 0.9, 0, 1, 0, 0.25, 1.4, 1);
  { const p = [[0, by * 0.62, -u * 0.72], [0, by * 0.55, -u * 1.05], [0, by * 0.4, -u * 1.36], [0, by * 0.34, -u * 1.68]]; B.mat(K.rust); B.sweep(p, [u * 0.21, u * 0.17, u * 0.1, u * 0.015], { sub: 4 });
    for (let i = 0; i < 5; i++) { const z = -u * (0.95 + i * 0.135), f = i / 4, y = by * (0.585 - f * 0.23), r = u * (0.185 - f * 0.115); B.mat(K.dark); B.push().t(0, y, z).rx(Math.PI / 2 - 0.35).torus(r, r * 0.14).pop(); B.mat(K.plate); K.petal([0, y + r * 0.75, z + r * 0.5], [0, 0.75, -1], [0, 1, 0.75], r * 1.7, r * 0.75, r * 0.3, { two: true, nv: 4, bend: 0.12 }); } }
  B.nospin();
  // the head
  K.tuck(u * 0.6); const hy = by * 0.84, hz = u * 1.2;
  B.mat(K.rust); B.sweep([[0, by * 0.68, u * 0.6], [0, by * 0.7, u * 0.86], [0, by * 0.78, u * 1.08]], [u * 0.3, u * 0.29, u * 0.26], { sub: 3 });
  B.mat(K.dark); for (let k = 0; k < 3; k++) B.push().t(0, by * (0.7 + k * 0.03), u * (0.8 + k * 0.09)).rx(Math.PI / 2 - 0.15).torus(u * (0.292 - k * 0.012), u * 0.026).pop();
  B.mat(K.iron); B.sculpt([
    { b: [[0, hy, hz], [u * 0.33, u * 0.21, u * 0.3]], m: K.iron },
    { b: [[0, hy - u * 0.01, hz + u * 0.22], [u * 0.19, u * 0.15, u * 0.2]], k: u * 0.14, m: K.iron },
    { b: [[u * 0.2, hy + u * 0.12, hz + u * 0.07], [u * 0.1, u * 0.08, u * 0.17], [0.25, 0, -0.3]], mir: true, k: u * 0.07, m: K.iron },
    { b: [[u * 0.24, hy - u * 0.03, hz - u * 0.08], [u * 0.13, u * 0.17, u * 0.18]], mir: true, k: u * 0.08, m: K.iron },
    { b: [[0, hy - u * 0.2, hz + u * 0.16], [u * 0.22, u * 0.1, u * 0.34]], cut: true, k: u * 0.04, m: K.gum },
  ], { cell: u * 0.043 });
  // the beak: a wedge that ends in a hook
  B.mat(K.dark); B.sweep([[0, hy + u * 0.03, hz + u * 0.27], [0, hy + u * 0.0, hz + u * 0.42], [0, hy - u * 0.12, hz + u * 0.49], [0, hy - u * 0.25, hz + u * 0.455]], [u * 0.17, u * 0.125, u * 0.07, u * 0.006], { sub: 4, flat: [1, 0.85], n: 12 });
  for (const sx of [-1, 1]) B.sweep([[sx * u * 0.05, hy - u * 0.05, hz + u * 0.43], [sx * u * 0.17, hy - u * 0.1, hz + u * 0.25], [sx * u * 0.24, hy - u * 0.1, hz + u * 0.02]], [u * 0.05, u * 0.042, u * 0.02], { sub: 3, flat: [0.7, 1] });
  B.mat(K.plate); B.shell([0, hy, hz - u * 0.02], [u * 0.33, u * 0.225, u * 0.3], -58, 58, -56, 22, u * 0.034, { out: u * 0.012, rim: 0.6, rivets: [5, 2], riv: K.brass, rr: u * 0.02 });
  B.mat(K.spike); for (const sx of [-1, 1]) { K.horn([sx * u * 0.26, hy + u * 0.12, hz - u * 0.14], [sx * 0.8, 0.5, -0.6], u * 0.17, u * 0.045); K.horn([sx * u * 0.31, hy + u * 0.0, hz - u * 0.13], [sx, 0.1, -0.5], u * 0.13, u * 0.04); K.horn([sx * u * 0.1, hy + u * 0.21, hz - u * 0.06], [sx * 0.3, 1, -0.5], u * 0.11, u * 0.034); }
  K.lens(u * 0.235, hy + u * 0.09, hz + u * 0.235, u * 0.066, [0.7, 0.15, 0.95], { lid: 0.45 });
  swingT(B, 0, by * 0.66, u * 1.0, 1, 0, 0, 0.22, 7, 0);
  B.mat(K.iron); B.sculpt([{ b: [[0, hy - u * 0.27, hz + u * 0.02], [u * 0.25, u * 0.08, u * 0.3]], m: K.iron }, { b: [[0, hy - u * 0.24, hz + u * 0.27], [u * 0.13, u * 0.055, u * 0.14]], k: u * 0.08, m: K.dark }, { b: [[0, hy - u * 0.17, hz + u * 0.1], [u * 0.17, u * 0.06, u * 0.24]], cut: true, k: u * 0.03, m: K.gum }], { cell: u * 0.046 });
  B.mat(K.bone); for (const sx of [-1, 1]) for (let i = 0; i < 4; i++) K.horn([sx * u * (0.06 + i * 0.045), hy - u * 0.215, hz + u * (0.36 - i * 0.09)], [sx * 0.15, 1, 0.1], u * (i ? 0.07 : 0.1), u * 0.022, 0.15);
  B.nospin(); B.setPart(-1);
  return { key: [0, by * 0.72 + u * 0.55, -u * 0.2], ks: u * 0.34, center: by * 0.75, box: [0, by * 0.75, 0, u * 0.82, u * 0.5, u * 0.95], plates: true };
}
