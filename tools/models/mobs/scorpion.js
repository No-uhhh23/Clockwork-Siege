// Multi-Armed Scorpion: a rolling fortress. Seven lapped back plates over a line of fire, shield-broad claws held before it, eight armoured
// legs, and a jointed tail curling over to a gear-ringed mace with a hooked sting.
(B, K, HD) => {
  HD.tol *= 1.5;   // many small parts: a little coarser, to stay in the triangle budget
  const u = K.u, by = u * 0.9, om = K.om(u * 0.9), { swingT } = window.__ksx, v = (x, y, z) => [x * u, by + y * u, z * u], R = (...a) => a.map(x => x * u), TAU = Math.PI * 2;
  for (const sx of [-1, 1]) for (let k = 0; k < 4; k++) K.bugLeg(sx, [sx * u * 0.55, by - u * 0.1, u * (0.25 - k * 0.32)], u * 1.35, u * 0.5, u * (0.35 - k * 0.32), u * 0.085, om, (k + (sx > 0)) % 2, 0.4);
  // the hull
  B.mat(K.dark); B.sculpt([
    { b: [v(0, 0.02, -0.3), R(0.66, 0.36, 0.86)] }, { b: [v(0, 0.06, 0.42), R(0.6, 0.35, 0.42)], k: u * 0.14 }, { b: [v(0, 0.08, -1.0), R(0.36, 0.27, 0.32)], k: u * 0.16 },
    { b: [v(0, 0.02, 0.78), R(0.4, 0.27, 0.3)], k: u * 0.1 }, { b: [v(0.46, 0, 0.62), R(0.2, 0.18, 0.2)], mir: true, k: u * 0.1 },
  ], { cell: u * 0.075 });
  // back plates: each a bent shield, its hem turned up over the next, fire in the laps
  const seg = [[0.12, 0.72], [-0.12, 0.76], [-0.36, 0.75], [-0.6, 0.7], [-0.84, 0.6], [-1.06, 0.46]];
  seg.forEach(([z, w], i) => {
    B.mat(K.fire); B.sweep([-60, -30, 0, 30, 60].map(a => { const t = a * Math.PI / 180; return v(Math.sin(t) * w * 0.98, 0.04 + Math.cos(t) * 0.415, z + 0.125); }), u * 0.03, { sub: 2, n: 5, wear: 0 });
    if (i === 1 || i === 3) B.setPart(2);
    B.mat(i % 2 ? K.plate : K.rust); B.push().t(...v(0, 0.03, z)).rx(0.16); B.shell([0, 0, 0], R(w, 0.42, 0.34), -98, 98, -36, 24, u * 0.055, { out: u * 0.015, rim: 1, rivets: [9, 2], riv: K.brass, rr: u * 0.026 }); B.pop(); B.setPart(-1);
    B.mat(K.spike); for (const sx of [-1, 1]) { K.horn(v(sx * w * 0.86, 0.26, z - 0.06), [sx, 0.75, -0.35], u * 0.23, u * 0.055, 0.35); K.horn(v(sx * w * 0.4, 0.44, z - 0.07), [sx * 0.35, 1, -0.5], u * 0.2, u * 0.05, 0.35); }
  });
  // the prosoma: one great shield with a keel
  B.mat(K.iron); B.shell(v(0, 0.04, 0.42), R(0.68, 0.43, 0.5), -100, 100, -36, 58, u * 0.065, { rim: 1, rivets: [11, 2], riv: K.brass, rr: u * 0.03 });
  K.gear(u * 0.74, by + u * 0.1, -u * 0.25, u * 0.25, 'x', 10).gear(-u * 0.74, by + u * 0.1, -u * 0.25, u * 0.25, 'x', 10).gear(u * 0.4, by + u * 0.45, u * 0.0, u * 0.2, 'x', 9, null, K.brass, 0);
  // the armour that chips off: flank skirts and the brow
  for (const p of [0, 1]) { B.setPart(p); for (const sx of [-1, 1]) { B.mat(K.plate); B.shell(v(0, 0, p ? -0.62 : -0.02), R(p ? 0.72 : 0.79, 0.42, 0.5), sx > 0 ? 62 : -118, sx > 0 ? 118 : -62, -32, 32, u * 0.06, { out: u * 0.05, rim: 0.9, rivets: [4, 4], riv: K.brass, rr: u * 0.03 }); } }
  B.setPart(3); B.mat(K.plate); B.shell(v(0, 0.03, 0.78), R(0.43, 0.3, 0.32), -78, 78, -26, 42, u * 0.055, { out: u * 0.012, rim: 1, rivets: [7, 2], riv: K.brass, rr: u * 0.028 }); B.setPart(-1);
  // face: four burning eyes, a comb of fangs between two hooked jaws
  K.lens(u * 0.13, by + u * 0.12, u * 1.06, u * 0.075, [0.2, 0.25, 1], { lid: 0.35 }); K.lens(u * 0.29, by + u * 0.09, u * 0.99, u * 0.055, [0.6, 0.2, 1]);
  B.mat(K.gum); B.push().t(0, by - u * 0.08, u * 1.0).s(1, 0.5, 0.5).sphere(u * 0.2).pop(); K.fangs(-u * 0.15, u * 0.15, by - u * 0.03, u * 1.08, 6, u * 0.12, -1); K.fangs(-u * 0.11, u * 0.11, by - u * 0.18, u * 1.05, 5, u * 0.08, 1);
  B.mat(K.spike); for (const sx of [-1, 1]) B.sweep([v(sx * 0.24, -0.08, 0.94), v(sx * 0.32, -0.13, 1.14), v(sx * 0.22, -0.19, 1.3), v(sx * 0.07, -0.2, 1.34)], [u * 0.075, u * 0.07, u * 0.04, u * 0.006], { sub: 3 });
  // the claws
  for (const sx of [-1, 1]) {
    swingT(B, sx * u * 0.5, by, u * 0.65, 0, 1, 0, 0.12, 1.8, sx > 0);
    const V = (x, y, z) => v(sx * x, y, z);
    B.mat(K.dark); K.ball(...V(0.5, 0, 0.65), u * 0.17); B.sweep([V(0.5, 0, 0.65), V(0.74, 0.08, 0.82), V(0.87, 0.15, 1.05)], [u * 0.12, u * 0.13, u * 0.11], { sub: 3 }); B.sweep([V(0.87, 0.15, 1.05), V(0.87, 0.18, 1.24), V(0.77, 0.2, 1.42)], [u * 0.11, u * 0.12, u * 0.11], { sub: 3 });
    B.mat(K.rust); B.sweep([V(0.58, 0.07, 0.68), V(0.75, 0.13, 0.81), V(0.84, 0.19, 0.97)], [u * 0.12, u * 0.15, u * 0.12], { sub: 3, wear: 1 }); B.mat(K.brass); B.push().t(...V(0.875, 0.15, 1.06)).cyl(u * 0.1, u * 0.1, u * 0.27).pop();
    // palm: a swollen casting, carried behind a bent shield
    const pc = V(0.76, 0.21, 1.62), pr = R(0.27, 0.27, 0.42);
    B.mat(K.iron); B.sculpt([{ b: [pc, R(0.25, 0.24, 0.39)] }, { s: [V(0.82, 0.26, 1.8), V(0.85, 0.29, 2.02), u * 0.14, u * 0.11], k: u * 0.1 }, { s: [V(0.66, 0.1, 1.8), V(0.65, 0.07, 1.96), u * 0.11, u * 0.09], k: u * 0.09 }], { cell: u * 0.06 });
    B.mat(K.rust); B.shell(pc, pr, sx > 0 ? -58 : -140, sx > 0 ? 140 : 58, -66, 34, u * 0.055, { out: u * 0.01, rim: 1, rivets: [6, 3], riv: K.brass, rr: u * 0.028 });
    B.mat(K.steel); B.sweep([V(0.84, 0.28, 1.94), V(0.88, 0.32, 2.14), V(0.79, 0.31, 2.34), V(0.6, 0.27, 2.47)], [u * 0.125, u * 0.115, u * 0.075, u * 0.008], { sub: 4, flat: [0.8, 1], wear: 1 });
    B.sweep([V(0.65, 0.075, 1.9), V(0.65, 0.04, 2.06), V(0.6, 0.07, 2.22), V(0.52, 0.14, 2.31)], [u * 0.1, u * 0.09, u * 0.058, u * 0.007], { sub: 4, flat: [0.8, 1], wear: 1 });
    B.mat(K.spike); for (const [x, y, z] of [[0.8, 0.22, 2.08], [0.77, 0.23, 2.2], [0.69, 0.23, 2.32]]) K.horn(V(x, y, z), [-sx * 0.4, -1, 0], u * 0.09, u * 0.034, 0);
    for (let k = 0; k < 3; k++) K.horn(V(0.95 - k * 0.0, 0.38, 1.42 + k * 0.17), [sx, 0.6, -0.1], u * (0.24 - k * 0.03), u * 0.055, 0.3);
    B.nospin();
  }
  // the tail: seven swollen joints, each lapping the next, thorned down the back
  swingT(B, 0, by + u * 0.2, -u * 1.0, 1, 0, 0, 0.12, 1.6, 0);
  const P = [[0.14, -0.98], [0.46, -1.42], [0.9, -1.63], [1.34, -1.55], [1.67, -1.26], [1.8, -0.86], [1.74, -0.46], [1.56, -0.16]].map(([y, z]) => v(0, y, z));   // held high, so the mace shows over the back
  B.mat(K.dark); B.sweep(P, [0.2, 0.18, 0.165, 0.15, 0.14, 0.13, 0.12, 0.11].map(x => x * u), { sub: 3 });
  for (let i = 0; i < 7; i++) { const a = P[i], b = P[i + 1], q = (f) => a.map((x, k) => x + (b[k] - x) * f), w = u * (0.265 - i * 0.02), L = Math.hypot(b[1] - a[1], b[2] - a[2]), n = [0, (b[2] - a[2]) / L, -(b[1] - a[1]) / L];
    B.mat(i % 2 ? K.rust : K.iron); B.sweep([q(0.06), q(0.45), q(0.86), q(1.02)], [w * 0.74, w * 1.04, w * 1.02, w * 0.8], { sub: 3, wear: 1 }); B.mat(K.brass); const m = q(1.04), dx = Math.atan2(b[2] - a[2], b[1] - a[1]); B.push().t(...m).rx(dx).torus(w * 0.74, u * 0.03).pop();
    B.mat(K.spike); const p = q(0.7), out = n; for (const sx of [-1, 1]) K.horn([sx * w * 0.5, p[1] + out[1] * w * 0.8, p[2] + out[2] * w * 0.8], [sx * 0.5, out[1], out[2]], u * 0.18, u * 0.045, 0.3, [0, 1, 0]); }
  { const p = P[7], x = 0, y = p[1] + u * 0.1, z = p[2] + u * 0.1; K.gear(x, y, z, u * 0.34, 'x', 10, u * 0.15, K.dark, 0); K.mace(x, y, z, u * 0.2, 9);
    B.mat(K.steel); B.sweep([[0, y - u * 0.02, z + u * 0.14], [0, y + u * 0.04, z + u * 0.4], [0, y - u * 0.12, z + u * 0.66], [0, y - u * 0.4, z + u * 0.74]], [u * 0.13, u * 0.12, u * 0.065, u * 0.006], { sub: 4, wear: 1 }); B.mat(K.ember); B.push().t(0, y + u * 0.02, z + u * 0.24).rx(Math.PI / 2 - 0.1).torus(u * 0.14, u * 0.03).pop(); }
  B.nospin();
  K.banner(u * 0.3, by + u * 0.45, -u * 0.2, u * 1.0, u * 0.35).banner(-u * 0.3, by + u * 0.45, -u * 0.4, u * 0.85, u * 0.3);
  return { key: [0, by + u * 0.5, u * 0.15], ks: u * 0.42, center: by, plates: 1, box: [0, by, -u * 0.2, u * 0.7, u * 0.42, u * 0.95] };
}
