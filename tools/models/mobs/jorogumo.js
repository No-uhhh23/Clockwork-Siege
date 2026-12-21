// Jorogumo Machinist: the spider-woman as a walking workshop. A great banded abdomen with a burning hourglass, a pale noh-skull face with
// long fangs, black hair swept back under brass pins, a reel of steel thread on her flank and eight thin legs.
(B, K, HD) => {
  HD.tol *= 1.55;   // many small parts: a little coarser, to stay in the triangle budget
  const u = K.u, by = u * 1.25, om = K.om(u * 1.0), { at: on, out } = HD, v = (x, y, z) => [x * u, by + y * u, z * u], R = (...a) => a.map(x => x * u);
  for (const sx of [-1, 1]) for (let k = 0; k < 4; k++) K.spiderLeg(sx, [sx * u * 0.35, by - u * 0.1, u * (0.25 - k * 0.22)], u * 1.55, u * 0.85, u * (0.55 - k * 0.42), u * 0.075, om, (k + (sx > 0)) % 2, 0.45, { thorns: [0.3, 0.55] });
  const c = v(0, 0.15, -0.36), r = R(0.66, 0.6, 0.7);
  B.mat(K.dark); B.sculpt([{ b: [c, R(0.63, 0.57, 0.67)] }, { b: [v(0, 0, 0.27), R(0.33, 0.27, 0.27)], k: u * 0.12 }, { b: [v(0, -0.02, -1.02), R(0.14, 0.13, 0.16)], k: u * 0.12 }], { cell: u * 0.1 });
  // the abdomen: broad hoops, lapped back over front, split behind round the hourglass
  for (let i = 0; i < 4; i++) { const e = 58 - i * 27; B.mat(i % 2 ? K.iron : K.rust); B.shell(c, r, -108, 108, e - 29, e, u * 0.05, { out: u * (0.01 + 0.014 * (3 - i)), rim: 0.8, rivets: [9, 2], riv: K.brass, rr: u * 0.024 }); }
  B.mat(K.dark); B.shell(c, r, -46, 46, -80, -47, u * 0.04, { out: u * 0.02, rim: 0.6 });
  B.mat(K.ember); B.shell(c, r, -34, 34, -76, -26, u * 0.03, { out: u * 0.055, rim: 0, edge: (t) => 0.44 * (1 - Math.abs(2 * t - 1)) });
  B.mat(K.spike); for (const [a, e, l] of [[0, 44, 0.24], [28, 30, 0.28], [-28, 30, 0.28], [52, 14, 0.3], [-52, 14, 0.3], [30, 0, 0.3], [-30, 0, 0.3], [70, -14, 0.28], [-70, -14, 0.28], [48, -32, 0.28], [-48, -32, 0.28], [82, 24, 0.22], [-82, 24, 0.22]]) { const d = out(r, a, e); K.horn(on(c, r, a, e, u * 0.04), [d[0], d[1] + 0.25, d[2] - 0.2], u * l, u * 0.066, 0.3); }
  // spinnerets, a strand of steel thread, and its reel
  B.mat(K.brass); for (const sx of [-1, 1]) B.sweep([v(sx * 0.08, -0.02, -1.08), v(sx * 0.12, -0.04, -1.2), v(sx * 0.08, -0.1, -1.3)], [u * 0.06, u * 0.05, u * 0.028], { sub: 2 });
  B.mat(K.steel); B.sweep([v(-0.08, -0.1, -1.29), v(-0.4, -0.3, -1.1), v(-0.68, -0.05, -0.7), v(-0.8, 0.28, -0.38)], u * 0.011, { sub: 5, n: 5 });
  B.push().t(-u * 0.72, by + u * 0.12, -u * 0.36).rz(Math.PI / 2); B.mat(K.woodD); B.cyl(u * 0.11, u * 0.11, u * 0.26); B.mat(K.steel); for (let i = -2; i <= 2; i++) { B.push().t(0, i * u * 0.036, 0).torus(u * 0.14, u * 0.024); B.pop(); } B.mat(K.iron); for (const s of [-1, 1]) { B.push().t(0, s * u * 0.115, 0).cyl(u * 0.21, u * 0.21, u * 0.03).pop(); } B.pop();
  K.gear(u * 0.69, by + u * 0.2, -u * 0.35, u * 0.32, 'x', 12, null, K.rust);
  // the face: a pale mask with carved sockets, high cheeks and a narrow jaw
  const PALE = ['#b8a88e', 0.36, 0, 0], VOID = ['#0a0606', 0.7, 0, 0];
  B.mat(PALE); B.sculpt([
    { b: [v(0, 0.08, 0.5), R(0.245, 0.24, 0.23)], m: PALE },
    { b: [v(0, -0.12, 0.57), R(0.13, 0.17, 0.14)], m: PALE, k: u * 0.09 },
    { b: [v(0.135, -0.03, 0.63), R(0.07, 0.05, 0.07)], mir: true, m: PALE, k: u * 0.05 },
    { b: [v(0, -0.0, 0.72), R(0.03, 0.075, 0.045), [-0.25, 0, 0]], m: PALE, k: u * 0.04 },
    { b: [v(0.095, 0.17, 0.68), R(0.09, 0.025, 0.05), [0, 0, -0.35]], mir: true, m: PALE, k: u * 0.04 },
    { b: [v(0.102, 0.075, 0.74), R(0.077, 0.052, 0.1), [0, 0, 0.3]], mir: true, cut: true, k: u * 0.02, m: VOID },
    { b: [v(0, -0.165, 0.73), R(0.085, 0.036, 0.09)], cut: true, k: u * 0.02, m: VOID },
  ], { cell: u * 0.04 });
  B.mat(K.eye); for (const sx of [-1, 1]) B.push().t(sx * u * 0.1, by + u * 0.072, u * 0.672).rz(sx * 0.3).s(1.25, 0.72, 0.6).sphere(u * 0.042).pop();
  K.fangs(-u * 0.05, u * 0.05, by - u * 0.135, u * 0.69, 4, u * 0.05, -1);
  B.mat(K.spike); for (const sx of [-1, 1]) B.sweep([v(sx * 0.13, -0.1, 0.58), v(sx * 0.17, -0.2, 0.72), v(sx * 0.12, -0.34, 0.8), v(sx * 0.04, -0.44, 0.76)], [u * 0.05, u * 0.052, u * 0.034, u * 0.005], { sub: 3 });
  B.mat(K.ink); for (const sx of [-1, 1]) K.ball(sx * u * 0.095, by + u * 0.235, u * 0.655, u * 0.03, 1.3, 0.8, 0.5);
  // hair, parted and swept back over the shoulders; a fan of brass pins
  const HAIR = ['#15100f', 0.3, 0, 0]; B.mat(HAIR); B.push().t(0, by + u * 0.14, u * 0.42).s(1.08, 1, 1).sphere(u * 0.245).pop();
  for (const sx of [-1, 1]) for (let i = 0; i < 5; i++) { const w = i / 4; B.sweep([v(sx * 0.02, 0.36 - w * 0.03, 0.56 - w * 0.1), v(sx * (0.17 + w * 0.05), 0.3 - w * 0.06, 0.56 - w * 0.16), v(sx * (0.3 + w * 0.03), 0.06 - w * 0.02, 0.48 - w * 0.14), v(sx * (0.36 + w * 0.07), -0.22 - w * 0.08, 0.42 - w * 0.2), v(sx * (0.3 + w * 0.12), -0.5 - w * 0.1, 0.42 - w * 0.24)], [u * 0.045, u * 0.066, u * 0.062, u * 0.045, u * 0.006], { sub: 2, n: 6, wear: 0 }); }
  K.ball(0, by + u * 0.42, u * 0.34, u * 0.13, 1.2, 0.8, 1);
  for (let i = -2; i <= 2; i++) { const a = i * 0.5, p = v(Math.sin(a) * 0.1, 0.42, 0.34), q = v(Math.sin(a) * 0.42, 0.44 + Math.cos(a) * 0.28, 0.32); B.mat(K.brass); B.sweep([p, q], u * 0.013, { n: 6 }); K.ball(...q, u * 0.034); }
  // feelers held like a seamstress's hands, each with a small pincer
  for (const sx of [-1, 1]) { B.mat(K.dark); B.sweep([v(sx * 0.2, -0.14, 0.44), v(sx * 0.4, -0.18, 0.72), v(sx * 0.27, -0.36, 0.94)], [u * 0.05, u * 0.045, u * 0.035], { sub: 3 }); B.mat(K.brass); K.ball(...v(sx * 0.395, -0.18, 0.725), u * 0.055); B.mat(K.steel); for (const q of [-1, 1]) K.horn(v(sx * 0.27, -0.36, 0.94), [-sx * 0.4 + q * 0.4, -0.5, 0.7], u * 0.15, u * 0.026, 0.4, [-q, 0, 0]); }
  K.banner(-u * 0.2, by + u * 0.65, -u * 0.6, u * 1.0, u * 0.32).banner(u * 0.15, by + u * 0.7, -u * 0.7, u * 0.85, u * 0.28).banner(u * 0.35, by + u * 0.55, -u * 0.45, u * 0.7, u * 0.24);
  return { key: [0, by + u * 0.75, -u * 0.25], ks: u * 0.45, center: by, mech: 1, box: [0, by, -u * 0.2, u * 0.65, u * 0.55, u * 0.75] };
}
