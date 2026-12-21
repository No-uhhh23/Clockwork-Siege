// Menacing Lantern: a skull mask grinning out of a caged war lantern of dark oiled paper, curved spikes, bent stove pipes on its roof, riding
// on its own fire.
(B, K, HD) => {
  const u = K.u * 1.1, R = u * 0.7, TAU = Math.PI * 2, bone = ['#a8926a', 0.55, 0, 0.02], soot = ['#1a0a06', 0.8, 0, 0], hot = ['#fff0c0', 0.4, 0, 5.5];
  K.lanternSkin(R * 0.99, R * 1.1, 8, { paper: ['#76542e', 0.88, 0, 0.22], hot: ['#96703c', 0.88, 0, 0.36], shade: ['#40280f', 0.9, 0, 0.06], rib: K.dark, burn: [[2.6, 0.3, 0.32], [-2.0, -0.4, 0.28]] });
  B.mat(K.dark); for (let i = 0; i < 6; i++) { const a = (i + 0.5) / 6 * TAU, p = (r, y) => [Math.sin(a) * r * R, y * R, Math.cos(a) * r * R]; B.sweep([p(0.36, 1.1), p(0.74, 0.86), p(1.06, 0.3), p(1.07, -0.28), p(0.78, -0.84), p(0.36, -1.12)], R * 0.042, { sub: 4, n: 8 }); }
  // the skull
  B.mat(bone); B.sculpt([
    { b: [[0, R * 0.3, R * 0.62], [R * 0.62, R * 0.56, R * 0.5]], m: bone },
    { b: [[R * 0.4, -R * 0.02, R * 0.82], [R * 0.19, R * 0.11, R * 0.22], [0, 0.5, 0.25]], mir: true, k: R * 0.12, m: bone },
    { q: [[0, -R * 0.2, R * 0.86], [R * 0.3, R * 0.16, R * 0.22], R * 0.12], k: R * 0.14, m: bone },
    { b: [[R * 0.27, R * 0.37, R * 0.98], [R * 0.24, R * 0.075, R * 0.13], [0, 0.3, -0.35]], mir: true, k: R * 0.06, m: bone },
    { b: [[R * 0.27, R * 0.16, R * 1.1], [R * 0.185, R * 0.17, R * 0.24], [0, 0, 0.3]], mir: true, cut: true, k: R * 0.05, m: soot },
    { b: [[R * 0.055, -R * 0.05, R * 1.1], [R * 0.045, R * 0.1, R * 0.12], [0, 0, 0.35]], mir: true, cut: true, k: R * 0.03, m: soot },
  ], { cell: R * 0.062 });
  B.mat(bone); B.sculpt([{ q: [[0, -R * 0.6, R * 0.76], [R * 0.33, R * 0.09, R * 0.24], R * 0.08], m: bone }, { b: [[0, -R * 0.64, R * 0.94], [R * 0.17, R * 0.12, R * 0.12]], k: R * 0.08, m: bone }, { s: [[R * 0.34, -R * 0.56, R * 0.68], [R * 0.5, -R * 0.12, R * 0.62], R * 0.085, R * 0.075], mir: true, k: R * 0.08, m: bone }], { cell: R * 0.064 });
  B.mat(K.fire); B.push().t(0, -R * 0.42, R * 0.8).box(R * 0.56, R * 0.24, R * 0.2, R * 0.08).pop();
  B.mat(K.bone); for (let i = 0; i < 7; i++) { const x = (i - 3) * R * 0.09, z = R * (1.06 - Math.abs(i - 3) * 0.028), big = i === 1 || i === 5; K.horn([x, -R * 0.33, z], [0, -1, 0.1], R * (big ? 0.24 : 0.13), R * 0.042, 0.1); if (i < 6) K.horn([x + R * 0.045, -R * 0.54, z - R * 0.03], [0, 1, 0.1], R * (i === 0 || i === 5 ? 0.17 : 0.11), R * 0.038, 0.1); }
  B.mat(hot); for (const sx of [-1, 1]) B.push().t(sx * R * 0.26, R * 0.15, R * 0.96).sphere(R * 0.1).pop(); B.mat(K.dark); B.sweep([[R * 0.06, R * 0.84, R * 0.83], [R * 0.13, R * 0.68, R * 1.0], [R * 0.05, R * 0.6, R * 1.07], [R * 0.12, R * 0.47, R * 1.09]], [R * 0.006, R * 0.017, R * 0.014, R * 0.004], { sub: 2, n: 5 });
  // iron straps that hold the mask on
  B.mat(K.iron); for (const sx of [-1, 1]) for (const [y, z] of [[0.42, 0.86], [-0.44, 0.6]]) { B.sweep([[sx * R * 0.5, y * R, z * R], [sx * R * 0.78, y * R, R * 0.68], [sx * R * 1.0, y * R * 0.95, R * 0.2], [sx * R * 0.98, y * R * 0.95, -R * 0.12]], R * 0.055, { sub: 3, flat: [0.45, 1], n: 8 }); B.mat(K.brass); K.ball(sx * R * 0.52, y * R, z * R + R * 0.02, R * 0.055); B.mat(K.iron); }
  // roof, foot, stove pipes
  B.mat(K.iron); B.push().t(0, R * 1.04, 0); B.revolve(HD.fillet([[R * 0.3, -R * 0.08], [R * 0.68, -R * 0.12], [R * 0.72, -R * 0.05], [R * 0.48, R * 0.07], [R * 0.33, R * 0.19], [R * 0.27, R * 0.28], [0, R * 0.3]], R * 0.03, 2), 28, { open: true }); B.pop();
  B.mat(K.brass); B.push().t(0, R * 1.22, 0).torus(R * 0.33, R * 0.032).pop(); B.mat(K.dark); for (let i = 0; i < 6; i++) { const a = (i + 0.5) / 6 * TAU, s = Math.sin(a), c = Math.cos(a); B.sweep([[s * R * 0.34, R * 1.2, c * R * 0.34], [s * R * 0.58, R * 1.05, c * R * 0.58], [s * R * 0.78, R * 1.0, c * R * 0.78], [s * R * 0.92, R * 1.16, c * R * 0.92]], [R * 0.032, R * 0.04, R * 0.035, R * 0.006], { sub: 3, n: 7 }); }
  for (const [p, r] of [[[[0.2, 1.18, 0], [0.28, 1.36, -0.03], [0.44, 1.46, -0.08], [0.47, 1.66, -0.1]], 0.062], [[[-0.22, 1.16, 0.08], [-0.27, 1.32, 0.1], [-0.4, 1.4, 0.1], [-0.42, 1.54, 0.1]], 0.052]]) { const q = p.map(v => v.map(x => x * R)), e = q[3]; B.mat(K.brass); B.sweep(q, R * r, { sub: 4, n: 12 }); B.push().t(e[0], e[1], e[2]).torus(R * r * 1.05, R * r * 0.32).pop(); B.mat(K.fire); B.push().t(e[0], e[1] + R * r * 0.35, e[2]).s(1, 0.4, 1).sphere(R * r * 0.85).pop(); }
  B.mat(K.iron); B.push().t(0, -R * 1.1, 0); B.revolve(HD.fillet([[R * 0.2, -R * 0.24], [R * 0.36, -R * 0.2], [R * 0.38, -R * 0.1], [R * 0.3, -R * 0.02], [R * 0.46, R * 0.05], [R * 0.48, R * 0.11], [R * 0.3, R * 0.15]], R * 0.03, 2), 26, { open: true }); B.pop(); B.mat(K.brass); B.push().t(0, -R * 1.13, 0).torus(R * 0.315, R * 0.03).pop();
  // the fire it rides on: tongues curling down to a white core
  B.mat(K.fire); for (let i = 0; i < 7; i++) { const a = i / 7 * TAU, s = Math.sin(a), c = Math.cos(a), L = 0.34 + 0.12 * (i % 2); B.sweep([[s * R * 0.2, -R * 1.28, c * R * 0.2], [s * R * 0.27, -R * (1.32 + L * 0.35), c * R * 0.27], [s * R * 0.15, -R * (1.32 + L * 0.75), c * R * 0.15], [s * R * 0.2, -R * (1.32 + L), c * R * 0.2]], [R * 0.09, R * 0.1, R * 0.05, R * 0.004], { sub: 3, n: 8 }); }
  B.mat(['#ffd27a', 0.5, 0, 4]); B.push().t(0, -R * 1.44, 0).s(1, 1.45, 1).sphere(R * 0.17).pop();
  B.mat(K.spike); for (let i = 0; i < 7; i++) { const a = (i / 7) * TAU + 0.449 * 2, y = i % 2 ? 0.32 : -0.2; if (Math.cos(a) > 0.75) continue; K.horn([Math.sin(a) * R * 0.98, y * R, Math.cos(a) * R * 0.98], [Math.sin(a), 0.05, Math.cos(a)], R * 0.55, R * 0.07, 0.3, [0, 1, 0]); }
  K.gear(R * 1.0, -R * 0.02, -R * 0.05, R * 0.25, 'x', 10, R * 0.08, K.rust, 0).gear(-R * 1.0, -R * 0.02, -R * 0.05, R * 0.25, 'x', 10, R * 0.08, K.rust, 0);
  K.tags(R * 0.75, -R * 0.55, R * 0.45, 2, R * 0.3, R * 0.65).tags(-R * 0.75, -R * 0.55, R * 0.45, 2, R * 0.3, R * 0.65);
  return { key: [0, R * 1.24, -R * 0.15], ks: R * 0.55, center: 0, ward: 1, box: [0, 0, 0, R, R, R] };
}
