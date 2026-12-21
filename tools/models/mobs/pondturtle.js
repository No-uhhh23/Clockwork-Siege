// Iron Pond Turtle: a cooking pot of a tortoise. A real carapace of stepped scutes with a flared rim, stout clawed legs, a wrinkled neck and a
// blunt beaked head with big round lamps for eyes (the head tucks).
(B, K, HD) => {
  const u = K.u, om = K.om(u * 0.7), sy = u * 0.62, cy = sy * 0.66;
  for (const [sx, sz, ph] of [[1, 1, 0], [-1, 1, 1], [1, -1, 1], [-1, -1, 0]]) K.stump([sx * u * 0.4, sy * 0.72, sz * u * 0.4], [sx * u * 0.58, 0, sz * u * 0.5], u * 0.135, om, ph, 0.38, { plate: false, claws: 3 });
  // the belly plate, and the shell
  B.mat(K.dark); K.ball(0, cy - u * 0.02, 0, 1, u * 0.62, u * 0.23, u * 0.72);
  B.mat(K.brass); B.push().t(0, cy - u * 0.05, 0).s(1, 1, 1.16).torus(u * 0.61, u * 0.028).pop();
  K.tortoise([0, cy, -u * 0.02], [u * 0.64, u * 0.5, u * 0.74], { rim: 18, t: u * 0.04, peak: 2.0, mat: (k, i) => k === 'v' ? K.plate : k === 'm' ? K.iron : i % 2 ? K.plate : K.rust });
  B.mat(K.brass); for (const [x, z] of [[0, 0.34], [0, -0.34], [0.38, 0.17], [-0.38, 0.17], [0.38, -0.2], [-0.38, -0.2]]) { const y = cy + u * 0.545 * Math.sqrt(1 - (x / 0.68) ** 2 - (z / 0.78) ** 2); B.rivet([x * u, y + u * 0.01, z * u - u * 0.02], [x * 1.6 * u, y + u, z * 1.3 * u], u * 0.036); }
  // stub of a tail
  B.mat(K.iron); B.sweep([[0, cy - u * 0.04, -u * 0.6], [0, cy - u * 0.08, -u * 0.8], [0, cy - u * 0.2, -u * 0.95]], [u * 0.1, u * 0.065, u * 0.01], { sub: 3 });
  // neck and head
  K.tuck(u * 0.42);
  B.mat(K.rust); B.sweep([[0, cy - u * 0.02, u * 0.42], [0, cy + u * 0.02, u * 0.68], [0, cy + u * 0.12, u * 0.88]], [u * 0.17, u * 0.155, u * 0.14], { sub: 3 });
  B.mat(K.dark); for (let k = 0; k < 3; k++) B.push().t(0, cy + u * (0.0 + k * 0.035), u * (0.62 + k * 0.08)).rx(Math.PI / 2 - 0.3 - k * 0.1).torus(u * (0.16 - k * 0.006), u * 0.022).pop();
  const hy = cy + u * 0.2, hz = u * 0.98;
  B.mat(K.iron); B.sculpt([
    { b: [[0, hy, hz], [u * 0.19, u * 0.165, u * 0.21]], m: K.iron },
    { b: [[0, hy - u * 0.035, hz + u * 0.15], [u * 0.13, u * 0.105, u * 0.13]], k: u * 0.08, m: K.iron },
    { b: [[u * 0.09, hy + u * 0.08, hz + u * 0.07], [u * 0.08, u * 0.07, u * 0.1]], mir: true, k: u * 0.05, m: K.iron },
    { b: [[0, hy - u * 0.105, hz + u * 0.06], [u * 0.14, u * 0.045, u * 0.18]], k: u * 0.02, m: K.rust },
    { q: [[0, hy - u * 0.075, hz + u * 0.24], [u * 0.2, u * 0.01, u * 0.16], u * 0.008], cut: true, k: u * 0.015, m: K.dark },
  ], { cell: u * 0.032 });
  B.mat(K.bone); B.sweep([[0, hy + u * 0.0, hz + u * 0.22], [0, hy - u * 0.02, hz + u * 0.31], [0, hy - u * 0.11, hz + u * 0.325]], [u * 0.075, u * 0.06, u * 0.006], { sub: 3, flat: [1, 0.7] });
  K.lens(u * 0.158, hy + u * 0.075, hz + u * 0.15, u * 0.062, [0.7, 0.15, 0.9], { lid: 0.2 });
  B.mat(K.plate); B.shell([0, hy, hz - u * 0.02], [u * 0.19, u * 0.17, u * 0.21], -62, 62, -52, 30, u * 0.022, { out: u * 0.01, rim: 0.6, rivets: [3, 2], riv: K.brass, rr: u * 0.014 });
  B.setPart(-1);
  K.gear(u * 0.7, cy + u * 0.0, 0, u * 0.12, 'x', 7);
  return { key: [0, sy * 0.66 + u * 0.5, -u * 0.1], ks: u * 0.36, center: sy * 0.75, box: [0, sy * 0.7, 0, u * 0.66, u * 0.45, u * 0.78], radK: 1.05, plates: true };
}
