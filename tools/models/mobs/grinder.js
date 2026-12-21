// Gear-Grinder: a spiked grinding wheel under an iron hood, built like a temple lion-dog: lapped plates over its back, a visor with one slit of
// light, two tusks beside the wheel, a sacred rope with paper tags on its crown. Four stilt legs steady it.
(B, K, HD) => {
  const u = K.u, wr = u * 0.85, cy = wr + u * 0.05, om = K.om(u * 0.9), TAU = Math.PI * 2, D = Math.PI / 180, S = (r, a, b) => HD.sides(r * u, a, b);
  // the wheel (V6.2's speed): a steel tyre in two bevels, dished sides with fire in the slots, thorns in two staggered rows
  const wz = u * 0.05, w = u * 0.55;
  B.spin(0, wr, wz, 1, 0, 0, 1 / wr, 0);
  B.push().t(0, wr, wz).rz(Math.PI / 2);
  B.mat(K.steel); B.revolve(HD.fillet([[wr * 0.76, -w * 0.5], [wr * 0.93, -w * 0.52], [wr * 1.0, -w * 0.38], [wr * 1.0, -w * 0.07], [wr * 0.95, 0], [wr * 1.0, w * 0.07], [wr * 1.0, w * 0.38], [wr * 0.93, w * 0.52], [wr * 0.76, w * 0.5]], u * 0.025, 1), S(0.85, 24, 40), { open: true, angle: 42 });
  B.mat(K.dark); for (const s of [-1, 1]) { const r = [[wr * 0.78, w * 0.44], [wr * 0.6, w * 0.3], [wr * 0.2, w * 0.34], [0, w * 0.4]].map(([a, b]) => [a, s * b]); B.revolve(s > 0 ? r : r.reverse(), 24, { open: true, angle: 60 }); }
  B.pop();
  B.mat(K.spike); for (let i = 0; i < 14; i++) for (const s of [-1, 1]) { const a = (i + (s > 0 ? 0.5 : 0)) / 14 * TAU, d = [s * 0.12, Math.cos(a), Math.sin(a)]; K.horn([s * w * 0.24, wr + d[1] * wr * 0.96, wz + d[2] * wr * 0.96], d, wr * 0.2, wr * 0.085, 0); }
  B.nospin();
  // the hood, seen along the axle: x stays x, angles run from the front (-) over the top (0) to the back (+)
  const c = [0, cy + u * 0.12, -u * 0.05], hood = (a0, a1, e0, e1, R, t, o) => { B.push().t(...c).ry(Math.PI / 2); B.shell([0, 0, 0], R, a0, a1, e0, e1, t, o); B.pop(); };
  const on = (a, e, r, rx) => [c[0] + Math.sin(e * D) * rx, c[1] + Math.cos(a * D) * Math.cos(e * D) * r, c[2] - Math.sin(a * D) * Math.cos(e * D) * r];
  // the body behind the plates: two cheeks either side of the wheel, joined over the top
  B.mat(K.iron); B.sculpt([
    { b: [[0, cy + u * 0.17, -u * 0.12], [u * 0.62, u * 0.83, u * 0.86]], m: K.iron },
    { b: [[u * 0.42, cy - u * 0.1, u * 0.1], [u * 0.2, u * 0.42, u * 0.6]], mir: true, k: u * 0.14, m: K.iron },
    { q: [[0, wr - u * 0.12, u * 0.3], [w * 0.62, u * 1.02, u * 1.05], u * 0.12], cut: true, k: u * 0.04, m: K.dark },
  ], { cell: u * 0.1 });
  // four lapped hoops from the brow to the tail, embers in the seams
  for (const [a0, a1, o, m] of [[84, 128, 0.0, K.iron], [42, 88, 0.03, K.rust], [0, 46, 0.06, K.iron], [-44, 4, 0.09, K.rust]]) { B.mat(m); hood(a0, a1, -40, 40, [u * 0.86, u * 0.86, u * 0.72], u * 0.055, { out: u * o, rim: 0.8, rivets: [2, 5], riv: K.brass, rr: u * 0.032 }); }
  B.mat(K.spike); for (const [a, r] of [[104, 0.9], [64, 0.93], [22, 0.96], [-22, 0.99]]) for (const e of a % 4 ? [-24, 0, 24] : [-15, 15]) { const p = on(a, e, u * r, u * 0.76); K.horn(p, [Math.sin(e * D), Math.cos(a * D), -Math.sin(a * D) - 0.35], u * 0.25, u * 0.065, 0.3); }
  // cheeks: round side plates with a hub
  for (const sx of [-1, 1]) {
    B.mat(K.rust); B.shell([sx * u * 0.3, cy + u * 0.02, u * 0.0], [u * 0.42, u * 0.66, u * 0.72], sx > 0 ? 42 : -138, sx > 0 ? 138 : -42, -56, 56, u * 0.05, { rim: 0.8, rivets: [5, 4], riv: K.brass, rr: u * 0.032 });
    B.mat(K.dark); B.push().t(sx * u * 0.72, cy + u * 0.0, 0).rz(-sx * Math.PI / 2); B.revolve(HD.fillet([[u * 0.27, -u * 0.05], [u * 0.25, u * 0.05], [u * 0.17, u * 0.07], [u * 0.14, u * 0.15], [0, u * 0.17]], u * 0.025, 2), S(0.27, 14, 24), { open: true, angle: 50 }); B.pop();
  }
  // the visor: a heavy brow, a slit of light, eyes burning in it, tusks and a mane of curls under it
  B.mat(K.dark); B.sculpt([{ q: [[0, cy + u * 0.56, u * 0.66], [u * 0.4, u * 0.17, u * 0.16], u * 0.08, [-0.25, 0, 0]] }, { b: [[u * 0.36, cy + u * 0.42, u * 0.56], [u * 0.14, u * 0.22, u * 0.2]], mir: true, k: u * 0.1 }], { cell: u * 0.075 });
  B.mat(K.fire); B.push().t(0, cy + u * 0.55, u * 0.815).rx(-0.25).box(u * 0.54, u * 0.06, u * 0.03, u * 0.012).pop();
  K.lens(u * 0.17, cy + u * 0.555, u * 0.83, u * 0.092, [0.15, 0.12, 1], { lid: -0.45, lidM: K.iron });
  for (const sx of [-1, 1]) { B.mat(K.bone); B.sweep([[0.4, 0.34, 0.68], [0.47, 0.12, 0.9], [0.43, -0.14, 0.98], [0.36, -0.36, 0.9]].map(p => [sx * p[0] * u, cy + p[1] * u, p[2] * u]), [u * 0.085, u * 0.09, u * 0.06, u * 0.008], { sub: 4 }); B.mat(K.brass); K.ball(sx * u * 0.4, cy + u * 0.36, u * 0.67, u * 0.105);
    B.mat(K.brass); for (const [x, y, z, r] of [[0.5, 0.56, 0.5, 0.12], [0.55, 0.32, 0.5, 0.1]]) { const p = []; for (let i = 0; i <= 8; i++) { const a = i * 0.85, q = u * r * (1 - i * 0.1); p.push([sx * u * (x + i * 0.008), cy + u * y + Math.cos(a) * q, u * z + Math.sin(a) * q]); } B.sweep(p, [u * 0.035, u * 0.04, u * 0.03, u * 0.012], { sub: 2, n: 6 }); } }
  // the piston arm on its right flank, gears on the left
  { const a = [u * 0.78, cy + u * 0.32, -u * 0.55], b = [u * 0.8, cy - u * 0.12, u * 1.08], m = (f) => a.map((v, i) => v + (b[i] - v) * f); B.mat(K.iron); K.seg(a, m(0.6), u * 0.1); B.mat(K.brass); for (const f of [0.04, 0.32, 0.6]) K.seg(m(f - 0.03), m(f + 0.03), u * 0.118); B.mat(K.steel); K.seg(m(0.55), b, u * 0.06); B.mat(K.dark); K.ball(...b, u * 0.1); }
  K.gear(-u * 0.82, cy + u * 0.1, -u * 0.25, u * 0.3, 'x', 10, u * 0.08).gear(-u * 0.82, cy + u * 0.4, u * 0.14, u * 0.18, 'x', 8, u * 0.07);
  for (const sx of [-1, 1]) for (const z of [-0.55, 0.35]) K.bugLeg(sx, [sx * u * 0.52, cy - u * 0.25, z * u], u * 0.72, u * 0.15, z * u * 0.4, u * 0.07, om, (z > 0) === (sx > 0), 0.4);
  // the crown: a sacred rope over the hood, paper tags hanging from its ends
  B.mat(K.rope); for (const f of [0, Math.PI]) { const p = []; for (let i = 0; i <= 24; i++) { const e = -44 + i / 24 * 88, t = i * 1.05 + f, q = on(-3 + Math.sin(t) * 1.6, e, u * (1.03 + 0.022 * Math.cos(t)), u * 0.84); p.push(q); } B.sweep(p, u * 0.034, { sub: 1, n: 5, wear: 0 }); }
  for (const sx of [-1, 1]) K.tags(sx * u * 0.66, cy + u * 0.8, u * 0.24, 2, u * 0.17, u * 0.42);
  return { key: [0, cy + u * 0.92, -u * 0.25], ks: u * 0.4, center: cy, ward: 1, box: [0, cy, 0, u * 0.6, u * 0.7, u * 0.8] };
}
