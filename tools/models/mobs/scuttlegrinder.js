// Scuttle-Grinder: a hooped brass boiler on eight spider legs, a saw for a face between two fork arms, a bent crane swinging a wrecking ball.
(B, K, HD) => {
  HD.tol *= 1.2;   // many small parts: a little coarser, to stay in the triangle budget
  const u = K.u, by = u * 1.2, om = K.om(u * 1.1), { swingT } = window.__ksx, { at: on, out } = HD, v = (x, y, z) => [x * u, by + y * u, z * u], R = (...a) => a.map(x => x * u), TAU = Math.PI * 2;
  for (const sx of [-1, 1]) for (let k = 0; k < 4; k++) K.spiderLeg(sx, [sx * u * 0.45, by - u * 0.1, u * (0.3 - k * 0.3)], u * 1.5, u * 0.7, u * (0.5 - k * 0.42), u * 0.075, om, (k + (sx > 0)) % 2, 0.42);
  // boiler: a dark core, lapped brass staves of plate between iron hoops, a hot seam at each hoop
  const c = v(0, 0.2, -0.22), r = R(0.68, 0.53, 0.82);
  B.mat(K.dark); B.sculpt([
    { b: [c, R(0.65, 0.5, 0.79)] }, { b: [v(0, 0.0, -0.2), R(0.5, 0.36, 0.6)], k: u * 0.12 }, { b: [v(0, 0.02, 0.45), R(0.46, 0.35, 0.3)], k: u * 0.14 },
    { b: [v(0.24, 0.24, 0.58), R(0.16, 0.14, 0.18)], mir: true, k: u * 0.08 },
  ], { cell: u * 0.085 });
  const AB = ['#7d5c30', 0.42, 1, 0];
  for (const [e0, e1] of [[-86, -46], [-39, -4], [3, 32], [38, 62]]) { B.mat(AB); B.shell(c, r, -112, 112, e0, e1, u * 0.045, { out: u * 0.01, rim: 0.4, rivets: e0 < -80 ? null : [10, 2], riv: K.iron, rr: u * 0.026 }); }
  for (const e of [-42.5, -0.5, 35]) {
    const ring = (h) => Array.from({ length: 28 }, (_, i) => on(c, r, i / 28 * 360, e, h));
    B.mat(K.fire); B.sweep(ring(u * 0.005), u * 0.055, { loop: true, sub: 1, n: 6, wear: 0 });
    B.mat(K.iron); for (const s of [-1, 1]) B.sweep(Array.from({ length: 28 }, (_, i) => on(c, r, i / 28 * 360, e + s * 4, u * 0.035)), u * 0.045, { loop: true, sub: 1, n: 7, wear: 1 });
  }
  B.mat(K.iron); B.push().t(...v(0, 0.2, -1.03)).rx(-Math.PI / 2); B.revolve(HD.fillet([[u * 0.3, -u * 0.04], [u * 0.28, u * 0.04], [u * 0.14, u * 0.07], [0, u * 0.08]], u * 0.02), 20, { open: true }); B.mat(K.brass); for (let i = 0; i < 8; i++) { const a = i / 8 * TAU; B.rivet([Math.cos(a) * u * 0.235, u * 0.045, Math.sin(a) * u * 0.235], [Math.cos(a) * u * 0.235, u, Math.sin(a) * u * 0.235], u * 0.03); } B.pop();
  // pipes along the flank, a relief stack behind
  for (const sx of [-1, 1]) { B.mat(K.brass); B.sweep([v(sx * 0.4, 0.62, -0.72), v(sx * 0.68, 0.46, -0.55), v(sx * 0.78, 0.22, -0.1), v(sx * 0.66, 0.1, 0.36), v(sx * 0.44, 0.06, 0.55)], u * 0.045, { sub: 4 }); B.mat(K.dark); for (const p of [v(sx * 0.7, 0.42, -0.48), v(sx * 0.755, 0.18, 0.06)]) K.ball(...p, u * 0.075); }
  K.stack(u * 0.26, by + u * 0.58, -u * 0.72, u * 0.085, u * 0.42);
  // the saw: a dished disc with hooked teeth, turning with the ground, in a fork with a bent guard over it
  const sy = by - u * 0.05, sz = u * 0.9, sr = u * 0.5;
  B.spin(0, sy, sz, 1, 0, 0, 1 / Math.max(0.05, sr), 0); B.push().t(0, sy, sz).rz(Math.PI / 2);
  { const nT = 20, pr = [[0, 0.88], [0.18, 1.19], [0.4, 1.02], [0.75, 0.9]], rows = [], line = []; for (let i = 0; i < nT; i++) for (const [f, k] of pr) line.push([-(i + f) / nT * TAU, k]);
    const lay = (f, y) => line.map(([a, k]) => { const q = f(k); return [Math.cos(a) * q * sr, y * u, Math.sin(a) * q * sr]; });
    B.mat(K.steel); B.surf([lay(() => 0.3, 0.035), lay(() => 0.8, 0.026), lay(k => k, 0.012), lay(k => k, -0.012), lay(() => 0.8, -0.026), lay(() => 0.3, -0.035)], { close: true, open: false, angle: 35, wear: 1 });
    B.mat(K.rust); for (const s of [-1, 1]) { B.push().t(0, s * u * 0.03, 0).torus(sr * 0.62, u * 0.022).pop(); for (let i = 0; i < 6; i++) { const a = i / 6 * TAU; K.ball(Math.cos(a) * sr * 0.46, s * u * 0.032, Math.sin(a) * sr * 0.46, u * 0.05, 1, 0.35, 1); } }
    B.mat(K.brass); B.revolve(HD.fillet([[0, -u * 0.14], [u * 0.09, -u * 0.13], [u * 0.17, -u * 0.04], [u * 0.17, u * 0.04], [u * 0.09, u * 0.13], [0, u * 0.14]], u * 0.02, 1), 18); }
  B.pop(); B.nospin();
  for (const sx of [-1, 1]) { B.mat(K.iron); B.sweep([v(sx * 0.36, 0.08, 0.5), v(sx * 0.33, 0.1, 0.74), v(sx * 0.18, -0.05, 0.9)], [u * 0.11, u * 0.085, u * 0.075], { sub: 4 }); B.mat(K.brass); B.push().t(...v(sx * 0.19, -0.05, 0.9)).rz(Math.PI / 2).cyl(u * 0.1, u * 0.1, u * 0.08).pop(); }
  B.mat(K.rust); B.sweep([112, 96, 80, 64, 50].map(a => [0, sy + Math.sin(a * Math.PI / 180) * sr * 1.32, sz + Math.cos(a * Math.PI / 180) * sr * 1.32]), u * 0.1, { flat: [1, 0.24], sub: 3, n: 12, wear: 1 });
  B.mat(K.dark); for (const sx of [-1, 1]) B.sweep([v(sx * 0.3, 0.2, 0.66), v(sx * 0.2, 0.46, 0.78), v(sx * 0.06, 0.6, 0.92)], u * 0.035, { sub: 3 });
  // eyes either side of the saw, under a riveted brow; tusks below
  K.lens(u * 0.3, by + u * 0.28, u * 0.74, u * 0.105, [0.45, 0.2, 1], { lid: 0.35 });
  B.mat(K.spike); for (const sx of [-1, 1]) { B.sweep([v(sx * 0.36, -0.12, 0.62), v(sx * 0.5, -0.24, 0.86), v(sx * 0.42, -0.34, 1.1), v(sx * 0.26, -0.34, 1.2)], [u * 0.09, u * 0.08, u * 0.045, u * 0.006], { sub: 3 }); for (const [a, e] of [[48, 20], [60, -18], [48, -58]]) { const d = out(r, sx * a, e); K.horn(on(c, r, sx * a, e, u * 0.03), [d[0], d[1] + 0.2, d[2] - 0.2], u * 0.26, u * 0.06, 0.35); } }
  // the crane: a bent iron jib with a stay and a winding drum
  B.mat(K.dark); B.push().t(...v(0.1, 0.72, -0.3)).cyl(u * 0.2, u * 0.16, u * 0.14).pop();
  B.mat(K.iron); B.sweep([v(0.1, 0.66, -0.3), v(0.12, 1.15, -0.2), v(0.17, 1.52, 0.14), v(0.22, 1.6, 0.58), v(0.25, 1.47, 1.0)], [u * 0.1, u * 0.085, u * 0.075, u * 0.065, u * 0.055], { sub: 5, wear: 1 });
  B.mat(K.brass); for (const [a, b] of [[v(0.115, 1.0, -0.245), v(0.12, 1.08, -0.225)], [v(0.165, 1.49, 0.1), v(0.175, 1.53, 0.18)]]) K.seg(a, b, u * 0.105);
  B.mat(K.steel); B.sweep([v(0.1, 0.98, -0.42), v(0.16, 1.5, -0.1), v(0.25, 1.53, 0.98)], u * 0.016, { sub: 1, n: 5 }); K.seg(v(0.14, 1.42, -0.0), v(0.14, 1.68, -0.08), u * 0.03);
  B.mat(K.woodD); B.push().t(...v(0.1, 0.94, -0.44)).rz(Math.PI / 2).cyl(u * 0.09, u * 0.09, u * 0.26).pop(); B.mat(K.rope); for (let i = -2; i <= 2; i++) B.push().t(u * (0.1 + i * 0.045), by + u * 0.94, -u * 0.44).rz(Math.PI / 2).torus(u * 0.1, u * 0.024).pop();
  B.mat(K.brass); B.push().t(...v(0.25, 1.46, 1.0)).rz(Math.PI / 2).cyl(u * 0.1, u * 0.1, u * 0.09).pop();
  swingT(B, u * 0.25, by + u * 1.45, u * 1.0, 1, 0, 0.3, 0.3, 1.7, 0);
  B.mat(K.dark); K.chain([u * 0.25, by + u * 1.42, u * 1.0], [u * 0.25, by + u * 0.68, u * 1.0], 6, u * 0.034);
  K.mace(u * 0.25, by + u * 0.45, u * 1.0, u * 0.25, 12); B.nospin();
  K.banner(-u * 0.35, by + u * 0.6, -u * 0.7, u * 1.3, u * 0.42, K.clothD);
  return { key: [-u * 0.15, by + u * 0.72, -u * 0.55], ks: u * 0.45, center: by, box: [0, by, -u * 0.1, u * 0.7, u * 0.55, u * 0.85] };
}
