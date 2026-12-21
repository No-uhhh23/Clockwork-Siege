// Aero-Sentinel: a guardian post that flies. A carved, iron-banded wooden head with a deep brow, a rope-wound spine in a cage of bent hoops,
// four blade legs hanging from its yoke, a furnace pot and a rotor underneath.
(B, K, HD) => {
  const u = K.u * 0.95, { swingT } = window.__ksx, grain = ['#5a3a24', 0.75, 0, 0], ringC = ['#8a6a48', 0.85, 0, 0], fire = K.fire;
  // the head: a turned post, swelling at the brow, a carved face
  B.mat(grain); B.sculpt([
    { s: [[0, u * 0.14, 0], [0, u * 0.86, 0], u * 0.215, u * 0.225], m: grain },
    { b: [[0, u * 0.79, u * 0.1], [u * 0.21, u * 0.075, u * 0.17], [0.25, 0, 0]], k: u * 0.07, m: grain },
    { b: [[0, u * 0.62, u * 0.2], [u * 0.05, u * 0.14, u * 0.09], [-0.2, 0, 0]], k: u * 0.05, m: grain },
    { b: [[u * 0.12, u * 0.52, u * 0.14], [u * 0.075, u * 0.07, u * 0.09]], mir: true, k: u * 0.05, m: grain },
    { b: [[0, u * 0.3, u * 0.16], [u * 0.12, u * 0.07, u * 0.1]], k: u * 0.06, m: grain },
    { b: [[u * 0.105, u * 0.695, u * 0.225], [u * 0.075, u * 0.05, u * 0.07]], mir: true, cut: true, k: u * 0.03, m: K.dark },
    { q: [[0, u * 0.42, u * 0.24], [u * 0.13, u * 0.035, u * 0.08], u * 0.03], cut: true, k: u * 0.02, m: K.dark },
  ], { cell: u * 0.05, wear: 0.3 });
  B.mat(fire); B.push().t(0, u * 0.42, u * 0.165).box(u * 0.22, u * 0.05, u * 0.05, u * 0.02).pop(); K.fangs(-u * 0.1, u * 0.1, u * 0.46, u * 0.215, 5, u * 0.06, -1);
  K.lens(u * 0.1, u * 0.695, u * 0.185, u * 0.052, [0.3, 0, 1], { lid: 0.35 });
  // sawn top with its rings, iron hoops, a crown of spikes
  B.mat(ringC); B.push().t(0, u * 1.0, 0); B.revolve(HD.fillet([[u * 0.225, -u * 0.1], [u * 0.22, u * 0.035], [u * 0.15, u * 0.045], [u * 0.145, u * 0.03], [u * 0.09, u * 0.045], [u * 0.085, u * 0.03], [0, u * 0.045]], u * 0.012, 1), 22, { open: true }); B.pop();
  B.mat(K.iron); for (const [y, r] of [[0.92, 0.235], [0.16, 0.225]]) B.push().t(0, y * u, 0).tube(u * r * 1.04, u * r * 0.93, u * 0.075).pop();
  B.mat(K.brass); for (let i = 0; i < 8; i++) { const a = i * Math.PI / 4 + 0.39; for (const y of [0.92, 0.16]) B.rivet([Math.sin(a) * u * 0.238, y * u, Math.cos(a) * u * 0.238], [Math.sin(a), y * u, Math.cos(a)], u * 0.018); }
  B.mat(K.spike); for (let i = 0; i < 7; i++) { const a = i / 7 * Math.PI * 2 + 0.45; K.horn([Math.sin(a) * u * 0.225, u * 0.93, Math.cos(a) * u * 0.225], [Math.sin(a), 0.9, Math.cos(a)], u * 0.17, u * 0.028, 0.35, [0, 1, 0]); }
  // yoke: a bent beam with iron caps, bound on with rope
  B.mat(K.woodD); B.sweep([[-u * 0.74, u * 0.0, 0], [-u * 0.38, u * 0.08, 0], [0, u * 0.1, 0], [u * 0.38, u * 0.08, 0], [u * 0.74, u * 0.0, 0]], [u * 0.05, u * 0.066, u * 0.08, u * 0.066, u * 0.05], { sub: 3 });
  B.mat(K.iron); for (const sx of [-1, 1]) { K.seg([sx * u * 0.66, u * 0.018, 0], [sx * u * 0.77, -u * 0.005, 0], u * 0.066); K.seg([sx * u * 0.31, u * 0.09, 0], [sx * u * 0.39, u * 0.08, 0], u * 0.082); } B.mat(K.spike); for (const sx of [-1, 1]) K.horn([sx * u * 0.76, 0, 0], [sx, 0.1, 0], u * 0.17, u * 0.042, 0.4, [0, 1, 0]);
  B.mat(K.rope); for (const s of [-1, 1]) for (const d of [0, 0.045]) B.sweep([[s * u * (0.13 + d), u * 0.19, u * 0.06], [s * u * d, u * 0.09, u * 0.1], [-s * u * (0.13 - d), -u * 0.0, u * 0.07]], u * 0.02, { sub: 3, n: 6 });
  // the spine: rope-wound, inside hoops that taper to the pot, tied by four ribs
  B.mat(K.woodD); K.seg([0, u * 0.1, 0], [0, -u * 0.95, 0], u * 0.085, u * 0.065);
  { const p = [], n = 60; for (let i = 0; i <= n; i++) { const t = i / n, a = t * Math.PI * 2 * 7; p.push([Math.cos(a) * u * 0.1, u * (-0.12 - t * 0.68), Math.sin(a) * u * 0.1]); } B.mat(K.rope); B.sweep(p, u * 0.026, { sub: 1, n: 6, wear: 0 }); }
  const hr = (y) => u * (0.33 - 0.19 * Math.pow(Math.max(0, (-0.12 - y) / 0.75), 1.4));
  B.mat(K.rust); for (let k = 0; k < 5; k++) { const y = -0.14 - k * 0.15; B.push().t(0, y * u, 0).s(1, 1, 0.82).torus(hr(y), u * 0.028).pop(); }
  B.mat(K.iron); for (let i = 0; i < 6; i++) { const a = i / 6 * Math.PI * 2 + 0.52, pt = (y, k = 1) => [Math.sin(a) * hr(y) * k, y * u, Math.cos(a) * hr(y) * 0.82 * k]; B.sweep([[Math.sin(a) * u * 0.12, u * 0.03, Math.cos(a) * u * 0.1], pt(-0.12, 1.02), pt(-0.42, 1.05), pt(-0.72, 1.03), pt(-0.9, 1.0)], u * 0.021, { sub: 3, n: 7 }); }
  B.mat(K.ember); B.push().t(0, -u * 0.83, 0).s(1, 0.7, 1).sphere(u * 0.1).pop();
  // blade legs, swaying from the yoke
  for (const sx of [-1, 1]) for (const k of [0, 1]) {
    const r0 = [sx * u * (0.35 + k * 0.3), u * 0.05 - k * u * 0.05, 0]; swingT(B, r0[0], r0[1], r0[2], 1, 0, 0, 0.25, 1.6 + k * 0.4, (k + (sx > 0)) % 2);
    const el = [sx * u * (0.6 + k * 0.35), -u * 0.35, u * 0.15], ft = [sx * u * (0.55 + k * 0.3), -u * 1.02, u * 0.23];
    B.mat(K.brass); K.ball(...r0, u * 0.062); B.mat(K.woodD); B.sweep([r0, [(r0[0] + el[0]) / 2 + sx * u * 0.045, (r0[1] + el[1]) / 2 + u * 0.03, u * 0.08], el], [u * 0.048, u * 0.055, u * 0.036], { sub: 3 });
    B.mat(K.iron); K.ball(...el, u * 0.062); B.mat(K.rope); K.seg([el[0], el[1] + u * 0.07, el[2] - u * 0.03], [el[0], el[1] - u * 0.07, el[2] + u * 0.01], u * 0.05);
    B.mat(K.dark); B.sweep([el, [(el[0] + ft[0]) / 2 + sx * u * 0.03, (el[1] + ft[1]) / 2, (el[2] + ft[2]) / 2 + u * 0.03], ft], [u * 0.034, u * 0.044, u * 0.03], { sub: 3 }); B.mat(K.brass); K.seg([ft[0], ft[1] + u * 0.05, ft[2]], [ft[0], ft[1] - u * 0.03, ft[2]], u * 0.045);
    B.mat(K.steel); K.leaf([ft[0], ft[1] - u * 0.0, ft[2]], [0, -1, 0.12], [1, 0, 0], u * 0.52, u * 0.14, u * 0.034, 0, { k: 0.55, n: 8 }); B.nospin();
  }
  // the furnace pot, wrapped in cloth and rope, over the rotor
  B.push().t(0, -u * 1.05, 0); B.mat(K.dark); B.revolve(HD.fillet([[0, -u * 0.2], [u * 0.12, -u * 0.19], [u * 0.2, -u * 0.08], [u * 0.21, u * 0.04], [u * 0.15, u * 0.16], [u * 0.16, u * 0.2], [u * 0.1, u * 0.21], [0, u * 0.21]], u * 0.03, 2), 22, {});
  B.mat(K.clothD); B.surf(Array.from({ length: 6 }, (_, j) => Array.from({ length: 28 }, (_, i) => { const a = i / 28 * Math.PI * 2, t = j / 5, r = u * (0.2 + 0.03 * t + 0.016 * Math.sin(a * 7 + t * 2) * t); return [Math.sin(a) * r, u * (0.09 - t * (0.2 + 0.035 * Math.sin(a * 5))), Math.cos(a) * r]; })), { close: true, two: true, wear: 0, angle: 80 });
  B.mat(K.rope); B.push().t(0, u * 0.08, 0).torus(u * 0.198, u * 0.022).pop(); B.pop();
  K.prop(0, -u * 1.25, 0, u * 1.0, 3, -24);
  K.banner(-u * 0.35, u * 0.08, -u * 0.05, u * 1.3, u * 0.38, K.clothD).banner(u * 0.35, u * 0.08, -u * 0.05, u * 1.2, u * 0.34, K.clothD);
  return { key: [u * 0.05, u * 0.55, -u * 0.2], ks: u * 0.42, keyTilt: -0.7, center: 0, box: [0, 0, 0, u * 0.35, u * 0.6, u * 0.3] };
}
