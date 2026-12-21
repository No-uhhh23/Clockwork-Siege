// Scrap Scuttler: a beaked scrap-bug on four stilt legs. A pear-shaped body on a thin neck, a big hooked beak, one hot lens a side, and a
// back of odd, overlapping scrap plates lashed down with rope.
(B, K, HD) => {
  const u = K.u, by = u * 1.05, om = K.om(u * 1.2);
  for (const sx of [-1, 1]) { K.bugLeg(sx, [sx * u * 0.27, by, u * 0.26], u * 1.05, u * 0.5, u * 0.3, u * 0.085, om, sx > 0, 0.5); K.bugLeg(sx, [sx * u * 0.27, by, -u * 0.3], u * 0.95, u * 0.45, -u * 0.35, u * 0.085, om, sx < 0, 0.5); }
  // body, neck and head as one casting
  B.mat(K.iron); B.sculpt([
    { b: [[0, by, -u * 0.16], [u * 0.45, u * 0.37, u * 0.52]] },
    { b: [[0, by + u * 0.02, u * 0.24], [u * 0.33, u * 0.28, u * 0.3]], k: u * 0.16 },
    { s: [[0, by + u * 0.04, u * 0.36], [0, by + u * 0.13, u * 0.6], u * 0.17, u * 0.16], k: u * 0.12, m: K.dark },
    { b: [[0, by + u * 0.16, u * 0.66], [u * 0.25, u * 0.22, u * 0.26]], k: u * 0.07 },
    { b: [[0, by + u * 0.3, u * 0.68], [u * 0.07, u * 0.1, u * 0.24]], k: u * 0.09 },
    { b: [[0, by - u * 0.3, -u * 0.2], [u * 0.2, u * 0.14, u * 0.34]], k: u * 0.1, m: K.dark },
  ], { cell: u * 0.066 });
  // the beak: a long hooked upper half over a short lower one
  B.mat(K.dark); B.sweep([[0, by + u * 0.2, u * 0.74], [0, by + u * 0.21, u * 0.98], [0, by + u * 0.08, u * 1.2], [0, by - u * 0.14, u * 1.24]], [u * 0.19, u * 0.155, u * 0.09, u * 0.008], { sub: 4, flat: [0.85, 1], n: 12 });
  B.sweep([[0, by + u * 0.05, u * 0.76], [0, by - u * 0.02, u * 0.95], [0, by - u * 0.03, u * 1.08]], [u * 0.12, u * 0.085, u * 0.01], { sub: 3, flat: [1, 0.7], n: 10 });
  B.mat(K.brass); B.push().t(0, by + u * 0.15, u * 0.8).rx(Math.PI / 2 + 0.1).s(1, 1, 1.05).torus(u * 0.19, u * 0.028).pop();
  K.fangs(-u * 0.09, u * 0.09, by + u * 0.08, u * 0.94, 4, u * 0.09, -1);
  K.lens(u * 0.205, by + u * 0.25, u * 0.76, u * 0.115, [0.85, 0.25, 0.7], { lid: 0.3 });
  // the scrap on its back: six bent plates, no two alike, each biting over the next, jagged at the hem
  const r = HD.V && window.__ksx.mulberry32(5), M = [K.rust, K.plate, K.iron];
  for (let i = 0; i < 6; i++) { const e = 48 - i * 21, tl = (r() - 0.5) * 34; B.mat(M[i % 3]); B.push().t(0, by + u * 0.02, -u * 0.12).rz((r() - 0.5) * 0.36); B.shell([0, 0, 0], [u * 0.46, u * 0.39, u * 0.6], -62 + tl * 0.4, 62 + tl * 0.4, e - 26, e, u * 0.045, { out: u * (0.03 + 0.022 * (i % 2) + 0.012 * i), rim: 0.5, edge: (v) => 0.06 + 0.05 * Math.sin(v * 9 + i * 2), rivets: [4, 2], riv: K.brass, rr: u * 0.026 }); B.pop(); }
  B.mat(K.spike); for (const [x, z, a] of [[0.1, -0.52, 0.2], [-0.16, -0.3, -0.5], [0.2, -0.05, 0.5], [-0.08, 0.16, -0.2]]) K.horn([x * u, by + u * 0.41, z * u], [a, 1, -0.5], u * 0.24, u * 0.05, 0.4);
  K.ropeBand(0, by + u * 0.01, -u * 0.34, u * 0.47, u * 0.42).ropeBand(0, by + u * 0.01, u * 0.04, u * 0.47, u * 0.42);
  // a rag under the belly, a gear on the flank, a coil tail
  B.mat(K.clothD); B.sheet(5, 5, (a, v) => [u * (0.14 + 0.05 * Math.sin(v * 3 + a * 4)), by - u * 0.3 - v * u * (0.3 + 0.1 * Math.sin(a * 11)), -u * 0.34 + a * u * 0.5]);
  K.gear(u * 0.46, by - u * 0.02, -u * 0.14, u * 0.15, 'x', 8, u * 0.06);
  B.mat(K.steel); K.spring([0, by - u * 0.02, -u * 0.64], [0, by + u * 0.16, -u * 0.92], u * 0.06, u * 0.018, 4); B.mat(K.dark); K.ball(0, by + u * 0.18, -u * 0.95, u * 0.075);
  return { key: [0, by + u * 0.38, -u * 0.22], ks: u * 0.42, center: by, box: [0, by, 0, u * 0.48, u * 0.38, u * 0.58] };
}
