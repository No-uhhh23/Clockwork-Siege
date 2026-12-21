// Iron Centipede: a great armoured centipede on wheels. Ten broad back plates with hooked side lobes over a furnace-lit body, a flat shield of
// a head with six burning eyes, sickle jaws, long feelers and red war banners.
(B, K, HD) => {
  const u = K.u, y0 = u * 0.55, segL = u * 0.5, n = 10, om = K.om(u * 0.6), { swingD } = window.__ksx, P = (x, y, z) => [x * u, y0 + y * u, z * u], R = (i) => u * 0.5 * (1 - i / 14), end = -9 * segL;
  B.mat(K.dark); B.sweep([P(0, 0, 0.3), [0, y0, 0], [0, y0, end * 0.5], [0, y0, end], [0, y0 + u * 0.02, end - u * 0.36]], [u * 0.38, u * 0.44, u * 0.32, u * 0.19, u * 0.07], { sub: 5, n: 16, flat: [1.14, 0.82] });
  for (let i = 0; i < n; i++) { const z = -i * segL, r = R(i);
    B.mat(K.fire); B.push().t(0, y0, z - segL * 0.5).rx(Math.PI / 2).s(1.2, 1, 0.88); B.revolve([[r * 0.89, -segL * 0.09], [r * 0.89, segL * 0.09]], 14, { open: true, wear: 0 }); B.pop();
    B.mat(i % 2 ? K.iron : K.rust); K.tergite(z, y0 - r * 0.08, r, segL * 0.98, { az: [-103, 103], wx: 1.24, wy: 0.95, flare: 0.16, peak: 0.14, lobe: 0.36, t: r * 0.085, rivets: 5, rr: r * 0.05 });
    B.mat(K.plate); K.tergite(z - segL * 0.04, y0 - r * 0.08, r, segL * 0.72, { az: [-26, 26], wx: 1.24, wy: 0.95, out: 0.08, flare: 0.16, peak: 0.45, t: r * 0.07, nv: 2 });
    B.mat(K.spike); if (i !== 2) K.horn([0, y0 + r * 1.0, z - segL * 0.12], [0, 1, -0.5], r * 0.85, r * 0.13, 0.4); for (const s of [-1, 1]) { K.horn([s * r * 0.86, y0 + r * 0.72, z - segL * 0.12], [s * 0.7, 1, -0.5], r * 0.5, r * 0.09, 0.4); K.horn([s * r * 1.2, y0 + r * 0.1, z - segL * 0.28], [s, 0.2, -0.8], r * 0.66, r * 0.11, 0.35); }
    if (i % 2) { B.mat(K.brass); K.gear(r * 1.36, y0 + r * 0.2, z, r * 0.25, 'x', 8, r * 0.08, K.brass, 0); }
  }
  for (const s of [-1, 1]) { B.mat(K.spike); B.sweep([P(s * 0.08, 0.02, -4.78), P(s * 0.24, 0.06, -5.1), P(s * 0.3, 0.2, -5.45), P(s * 0.24, 0.42, -5.75)], [u * 0.055, u * 0.048, u * 0.032, u * 0.004], { sub: 3 }); }
  K.wheels(n, segL, u * 0.5, 4, u * 0.27, 1.25, { bolts: 3 });
  // the head: a broad flat shield over the jaws
  swingD(B, 0, y0, u * 0.1, 1, 0, 0, 0.05, om * 2, 0);
  B.mat(K.iron); B.sculpt([{ b: [P(0, 0.08, 0.46), [u * 0.56, u * 0.36, u * 0.46]] }, { b: [P(0, 0.12, 0.78), [u * 0.4, u * 0.2, u * 0.26]], k: u * 0.14 }, { b: [P(0.34, 0.0, 0.72), [u * 0.18, u * 0.17, u * 0.24]], mir: true, k: u * 0.08 }, { b: [P(0, -0.08, 0.96), [u * 0.2, u * 0.09, u * 0.14]], k: u * 0.06 }], { cell: u * 0.066 });
  B.mat(K.rust); B.bent((p, v) => { const a = (p * 2 - 1), w = 0.6 - 0.18 * v * v; return P(a * w, 0.5 - 0.24 * a * a - 0.17 * v * v - 0.05 * (1 - v), 0.12 + v * 0.8 - a * a * (0.1 + 0.26 * v) - (1 - v) * 0.12 * Math.abs(a)); }, 12, 7, u * 0.045, { c: P(0, -0.1, 0.45), rim: 0.8 });
  B.mat(K.brass); for (const s of [-1, 1]) for (const [x, y, z] of [[0.14, 0.44, 0.72], [0.4, 0.37, 0.5], [0.42, 0.36, 0.26]]) B.rivet(P(s * x, y, z), P(s * x * 1.4, y + 1, z + 0.1), u * 0.03);
  B.mat(K.spike); K.horn(P(0, 0.44, 0.52), [0, 1, -0.7], u * 0.34, u * 0.06, 0.4); for (const s of [-1, 1]) K.horn(P(s * 0.5, 0.3, 0.16), [s * 0.9, 0.35, -0.9], u * 0.4, u * 0.065, 0.3);
  { for (const [x, y, z, r] of [[0.12, 0.2, 1.0, 0.07], [0.27, 0.17, 0.95, 0.062], [0.41, 0.13, 0.86, 0.052]]) for (const s of [-1, 1]) { B.mat(K.dark); B.rivet(P(s * x, y, z - 0.02), P(s * x * 2.8, y + 0.12, z + 1), u * r * 1.45); B.mat(K.eye); B.rivet(P(s * x * 1.03, y, z + r * 0.62), P(s * x * 2.83, y + 0.12, z + 1), u * r * 1.05); } }
  for (const s of [-1, 1]) {
    B.mat(K.rust); B.sweep([P(s * 0.3, -0.06, 0.74), P(s * 0.5, -0.06, 0.95), P(s * 0.52, -0.06, 1.14)], [u * 0.13, u * 0.14, u * 0.1], { sub: 3 }); B.mat(K.brass); K.ball(...P(s * 0.52, -0.06, 1.14), u * 0.11);
    B.mat(K.steel); B.sweep([P(s * 0.52, -0.06, 1.14), P(s * 0.52, -0.08, 1.34), P(s * 0.36, -0.1, 1.52), P(s * 0.07, -0.12, 1.57)], [u * 0.095, u * 0.09, u * 0.062, u * 0.005], { sub: 4, wear: 0.7, flat: [1, 0.72] });
    B.mat(K.spike); for (const [x, z] of [[0.45, 1.27], [0.38, 1.4]]) K.horn(P(s * x, -0.09, z), [-s, 0, 0.1], u * 0.14, u * 0.035, 0.2);
    B.mat(K.dark); B.sweep([P(s * 0.18, 0.32, 0.84), P(s * 0.34, 0.7, 1.04), P(s * 0.58, 0.9, 1.3), P(s * 0.86, 0.86, 1.5)], [u * 0.04, u * 0.032, u * 0.022, u * 0.007], { sub: 4, n: 7 });
  }
  B.nospin();
  K.regen(0, y0 + u * 0.03, end - u * 0.3, u * 0.17);
  K.banner(u * 0.15, y0 + u * 0.4, -segL * 2.5, u * 1.5, u * 0.5).banner(-u * 0.15, y0 + u * 0.38, -segL * 4.5, u * 1.3, u * 0.45).banner(0, y0 + u * 0.35, -segL * 6.5, u * 1.1, u * 0.4, K.clothD);
  return { key: [0, y0 + u * 0.48, -segL * 1.2], ks: u * 0.5, center: y0, smoke: 0, regen: 1, box: [0, y0, -segL * 3.5, u * 0.55, u * 0.42, segL * 5] };
}
