// Karakuri Hound: a riveted iron hunting dog. Deep chest, tucked waist, heavy haunches; lapped plates down its spine, a furnace in its jaws,
// swept iron ears and two war banners.
(B, K, HD) => {
  const u = K.u, lg = u * 0.95, by = lg + u * 0.25, bl = u * 1.7, om = K.om(lg * 1.3), { swingD, swingT } = window.__ksx, hz = bl * 0.55;
  // legs: hind ones with a real hock
  for (const [sx, z, ph] of [[1, bl * 0.32, 0], [-1, bl * 0.32, 1], [1, -bl * 0.34, 1], [-1, -bl * 0.34, 0]]) {
    const fr = z > 0, X = sx * u * 0.33;
    swingD(B, X, by - u * 0.05, z, 1, 0, 0, 0.5, om, ph);
    if (fr) { B.mat(K.iron); B.sweep([[X * 0.92, by + u * 0.02, z], [X, by - lg * 0.28, z - u * 0.1], [X, by - lg * 0.55, z - u * 0.02]], [u * 0.17, u * 0.15, u * 0.085], { sub: 4 }); B.mat(K.dark); B.sweep([[X, by - lg * 0.52, z - u * 0.03], [X, u * 0.36, z + u * 0.03], [X, u * 0.1, z + u * 0.05]], [u * 0.082, u * 0.075, u * 0.07], { sub: 3 }); }
    else { B.mat(K.iron); B.sweep([[X * 0.92, by + u * 0.02, z], [X, by - lg * 0.26, z + u * 0.1], [X, by - lg * 0.5, z - u * 0.06], [X, u * 0.44, z - u * 0.24]], [u * 0.2, u * 0.18, u * 0.1, u * 0.066], { sub: 4 }); B.mat(K.dark); B.sweep([[X, u * 0.46, z - u * 0.25], [X, u * 0.26, z - u * 0.14], [X, u * 0.1, z - u * 0.03]], [u * 0.078, u * 0.066, u * 0.07], { sub: 3 }); B.mat(K.steel); K.seg([X, by - lg * 0.4, z - u * 0.16], [X, u * 0.5, z - u * 0.3], u * 0.022); }
    // knee / hock axle, paw and claws
    const kn = fr ? [X, by - lg * 0.54, z - u * 0.025] : [X, u * 0.46, z - u * 0.25], pz = fr ? z + u * 0.08 : z + u * 0.02;
    B.mat(K.brass); B.push().t(...kn).rz(Math.PI / 2).cyl(u * 0.098, u * 0.098, u * 0.2).pop();
    B.mat(K.iron); B.push().t(X, u * 0.075, pz).s(1.1, 0.72, 1.45).sphere(u * 0.105).pop();
    B.mat(K.spike); for (const f of [-1, 0, 1]) K.horn([X + f * u * 0.06, u * 0.07, pz + u * 0.1], [f * 0.25, 0.1, 1], u * 0.12, u * 0.03, 0.5, [0, -1, 0]);
    // the round shoulder / haunch plate
    B.mat(K.rust); B.shell([X * 0.9, by - u * 0.03, z + (fr ? 0 : u * 0.03)], [u * 0.2, u * (fr ? 0.27 : 0.3), u * (fr ? 0.24 : 0.29)], sx > 0 ? 8 : -172, sx > 0 ? 172 : -8, -62, 62, u * 0.035, { out: u * 0.02, rim: 0.7, rivets: [4, 3], riv: K.brass, rr: u * 0.024 });
    B.nospin();
  }
  // the body: ribcage, waist, rump, withers and neck in one skin
  B.mat(K.iron); B.sculpt([
    { b: [[0, by + u * 0.02, bl * 0.2], [u * 0.33, u * 0.42, u * 0.5]] },
    { b: [[0, by + u * 0.06, -bl * 0.12], [u * 0.25, u * 0.25, u * 0.5]], k: u * 0.2 },
    { b: [[0, by + u * 0.06, -bl * 0.34], [u * 0.3, u * 0.31, u * 0.36]], k: u * 0.18 },
    { b: [[u * 0.2, by, -bl * 0.34], [u * 0.17, u * 0.27, u * 0.27]], mir: true, k: u * 0.12 },
    { b: [[u * 0.2, by, bl * 0.3], [u * 0.17, u * 0.3, u * 0.24]], mir: true, k: u * 0.12 },
    { s: [[0, by + u * 0.16, bl * 0.34], [0, by + u * 0.32, bl * 0.56], u * 0.26, u * 0.19], k: u * 0.16, m: K.dark },
  ], { cell: u * 0.07 });
  // ribs of light: vents over the furnace between bent straps
  for (const sx of [-1, 1]) for (let i = 0; i < 4; i++) { const z = bl * (0.05 + i * 0.062) - u * 0.1, a = (y) => sx * u * (0.335 - y * y * 0.28) ; B.mat(i % 2 ? K.fire : K.dark); B.sweep([[a(-0.55) * 0.94, by - u * 0.26, z - u * 0.05], [a(0) * 1.0, by - u * 0.04, z], [a(0.4) * 0.97, by + u * 0.17, z - u * 0.02]], i % 2 ? u * 0.026 : u * 0.036, { sub: 3, n: 7 }); }
  // the spine: six lapped plates, a raked thorn on each
  for (let i = 0; i < 6; i++) { const t = i / 5, z = bl * (0.4 - t * 0.86), w = u * (0.36 - 0.1 * Math.sin(t * Math.PI) - (i === 5 ? 0.05 : 0)), y = by + u * (0.13 - 0.06 * Math.sin(t * Math.PI)); B.mat(i % 2 ? K.plate : K.rust); B.push().t(0, y, z).rx(0.13); B.shell([0, 0, 0], [w, u * 0.32, u * 0.24], -72, 72, -52, 34, u * 0.04, { out: u * 0.012, rim: 0.6, rivets: [5, 2], riv: K.brass, rr: u * 0.022 }); B.pop(); B.mat(K.spike); K.horn([0, y + u * 0.3, z - u * 0.02], [0, 1, -0.45], u * (0.27 - 0.03 * i), u * 0.058, 0.35); }
  K.gear(u * 0.36, by + u * 0.0, -bl * 0.08, u * 0.17, 'x', 10, u * 0.06).gear(-u * 0.36, by + u * 0.0, -bl * 0.08, u * 0.17, 'x', 10, u * 0.06);
  B.mat(K.brass); for (const sx of [-1, 1]) B.sweep([[sx * u * 0.3, by - u * 0.24, -bl * 0.26], [sx * u * 0.36, by - u * 0.22, 0], [sx * u * 0.36, by - u * 0.28, bl * 0.24]], u * 0.03, { sub: 4 });
  // the head nods: a long skull, a gaping jaw full of fire
  swingD(B, 0, by + u * 0.1, bl * 0.48, 1, 0, 0, 0.06, om * 2, 0);
  B.mat(K.iron); B.sculpt([
    { b: [[0, by + u * 0.36, hz], [u * 0.27, u * 0.25, u * 0.3]] },
    { q: [[0, by + u * 0.31, hz + u * 0.42], [u * 0.17, u * 0.125, u * 0.34], u * 0.1, [0.1, 0, 0]], k: u * 0.14 },
    { b: [[0, by + u * 0.36, hz + u * 0.73], [u * 0.115, u * 0.085, u * 0.09]], k: u * 0.05, m: K.dark },
    { b: [[u * 0.15, by + u * 0.46, hz + u * 0.17], [u * 0.12, u * 0.075, u * 0.17], [0.2, 0.15, -0.5]], mir: true, k: u * 0.06 },
    { b: [[u * 0.19, by + u * 0.22, hz + u * 0.08], [u * 0.11, u * 0.16, u * 0.18]], mir: true, k: u * 0.08 },
  ], { cell: u * 0.052 });
  B.mat(K.rust); B.sculpt([{ q: [[0, by + u * 0.03, hz + u * 0.36], [u * 0.145, u * 0.05, u * 0.34], u * 0.045, [0.24, 0, 0]] }, { b: [[0, by - u * 0.02, hz + u * 0.62], [u * 0.12, u * 0.07, u * 0.1]], k: u * 0.06 }, { b: [[u * 0.16, by + u * 0.13, hz + u * 0.08], [u * 0.07, u * 0.12, u * 0.12]], mir: true, k: u * 0.07 }], { cell: u * 0.055 });
  B.mat(K.fire); B.push().t(0, by + u * 0.13, hz + u * 0.32).rx(0.16).box(u * 0.24, u * 0.1, u * 0.52, u * 0.04).pop();
  B.mat(K.bone); for (const sx of [-1, 1]) for (let i = 0; i < 5; i++) { const z = hz + u * (0.69 - i * 0.105), L = i === 0 ? 0.2 : 0.1; K.horn([sx * u * (0.12 + i * 0.008), by + u * 0.225, z], [0, -1, 0.12], u * L, u * 0.027, 0.15); if (i < 4) K.horn([sx * u * (0.105 + i * 0.008), by + u * (0.015 + i * 0.025), z - u * 0.05], [0, 1, 0.1], u * (i === 0 ? 0.16 : 0.09), u * 0.024, 0.15); }
  K.lens(u * 0.185, by + u * 0.42, hz + u * 0.27, u * 0.082, [0.7, 0.2, 1], { lid: 0.5 });
  B.mat(K.dark); for (const sx of [-1, 1]) B.sweep([[sx * u * 0.17, by + u * 0.5, hz - u * 0.02], [sx * u * 0.23, by + u * 0.72, hz - u * 0.1], [sx * u * 0.27, by + u * 0.9, hz - u * 0.3]], [u * 0.105, u * 0.085, u * 0.006], { sub: 4, flat: [0.95, 0.42], n: 10, wear: 1 });
  B.mat(K.plate); B.shell([0, by + u * 0.34, hz + u * 0.02], [u * 0.27, u * 0.27, u * 0.3], -58, 58, -38, 50, u * 0.035, { out: u * 0.012, rim: 0.6, rivets: [4, 2], riv: K.brass, rr: u * 0.02 });
  B.mat(K.spike); B.nospin();
  // collar of thorns
  B.mat(K.dark); B.push().t(0, by + u * 0.24, bl * 0.46).rx(Math.PI / 2 - 0.55).torus(u * 0.27, u * 0.045).pop();
  B.mat(K.spike); for (let i = 0; i < 9; i++) { const a = -2.2 + i * 0.55, n = [Math.sin(a), Math.cos(a) * 0.85, -Math.cos(a) * 0.52]; K.spk([n[0] * u * 0.28, by + u * 0.24 + n[1] * u * 0.28, bl * 0.46 + n[2] * u * 0.28], n, u * 0.14, u * 0.034); }
  // tail: a tapering whip of iron with a blade
  swingT(B, 0, by + u * 0.1, -bl * 0.5, 0, 1, 0, 0.3, 2.4, 0);
  { const p = [[0, by + u * 0.12, -bl * 0.46], [0, by + u * 0.16, -bl * 0.62], [0, by + u * 0.34, -bl * 0.78], [0, by + u * 0.62, -bl * 0.84]]; B.mat(K.dark); B.sweep(p, [u * 0.085, u * 0.065, u * 0.05, u * 0.035], { sub: 4 }); B.mat(K.brass); for (const i of [1, 2]) K.ball(...p[i], u * 0.078); B.mat(K.spike); K.horn(p[3], [0, 1, -0.1], u * 0.26, u * 0.05, 0.4, [0, 0, 1]); }
  B.nospin();
  K.banner(u * 0.15, by + u * 0.3, -bl * 0.05, u * 1.1, u * 0.4).banner(-u * 0.1, by + u * 0.3, -bl * 0.2, u * 0.85, u * 0.32);
  return { key: [0, by + u * 0.42, bl * 0.05], ks: u * 0.42, center: by, box: [0, by, 0, u * 0.4, u * 0.36, bl * 0.5] };
}
