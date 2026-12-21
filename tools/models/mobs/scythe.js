// Centipede Scythe: a mantis-centipede on wheels. A long lapped back, the front reared up under three collars of plate, a wedge of a head with
// pincers, and two folded arms that carry great curved sickles.
(B, K, HD) => {
  const u = K.u, y0 = u * 0.5, segL = u * 0.5, n = 8, om = K.om(u * 0.6), { swingD, swingT } = window.__ksx, P = (x, y, z) => [x * u, y0 + y * u, z * u], R = (i) => u * 0.42 * (1 - i / 11), end = -7 * segL;
  B.mat(K.dark); B.sweep([P(0, 0, 0.25), [0, y0, 0], [0, y0, end * 0.5], [0, y0, end], [0, y0 + u * 0.03, end - u * 0.3]], [u * 0.3, u * 0.35, u * 0.26, u * 0.16, u * 0.05], { sub: 4, n: 14, flat: [1.1, 0.85] });
  for (let i = 0; i < n; i++) { const z = -i * segL, r = R(i);
    B.mat(i % 2 ? K.plate : K.rust); K.tergite(z, y0 - r * 0.08, r, segL * 1.06, { az: [-102, 102], wx: 1.2, wy: 0.96, flare: 0.17, peak: 0.12, lobe: 0.32, t: r * 0.09, nv: 2 });
    if (i !== 1) { B.mat(K.spike); K.horn([0, y0 + r * 0.92, z - segL * 0.1], [0, 1, -0.5], r * 0.75, r * 0.13, 0.4); }
    B.mat(K.spike); for (const s of [-1, 1]) K.horn([s * r * 1.14, y0 + r * 0.15, z - segL * 0.25], [s, 0.3, -0.7], r * 0.6, r * 0.1, 0.35);
  }
  for (const s of [-1, 1]) K.horn([s * u * 0.06, y0 + u * 0.03, end - u * 0.24], [s * 0.4, 0.35, -1], u * 0.5, u * 0.042, 0.3, [0, 1, 0]);
  K.wheels(n, segL, u * 0.42, 3, u * 0.24, 1.2, { bolts: 0 });
  // the reared front: a curved thorax under collars of plate, ribbed in front over the furnace
  swingD(B, 0, y0, 0, 1, 0, 0, 0.05, om * 2, 0);
  B.mat(K.dark); B.sweep([P(0, 0.02, 0.02), P(0, 0.2, 0.3), P(0, 0.52, 0.42), P(0, 0.84, 0.5)], [u * 0.36, u * 0.33, u * 0.27, u * 0.2], { sub: 4, n: 16 });
  for (const [y, z, a, r, m] of [[0.12, 0.2, -0.75, 0.38, K.rust], [0.36, 0.34, -1.1, 0.34, K.plate], [0.6, 0.42, -1.3, 0.3, K.rust]]) { B.mat(m); B.push().t(...P(0, y, z)).rx(a); K.tergite(0, 0, r * u, u * 0.31, { az: [-118, 118], flare: 0.2, peak: 0.25, lobe: 0.1, t: u * 0.032, rivets: 5, rr: u * 0.02 }); B.mat(K.spike); if (r < 0.37) K.horn([0, r * u * 1.1, -u * 0.05], [0, 1, -0.6], u * 0.22, u * 0.045, 0.4); B.pop(); }
  B.mat(K.ember); for (let i = 0; i < 3; i++) { const y = 0.34 + i * 0.15, z = 0.62 + i * 0.045, w = 0.17 - i * 0.02; B.sweep([P(-w, y + 0.04, z - 0.06), P(0, y, z + 0.045), P(w, y + 0.04, z - 0.06)], u * 0.02, { sub: 2, n: 5 }); }
  // the head: a wedge with a crest swept back from the brow
  B.mat(K.rust); B.sculpt([{ b: [P(0, 0.9, 0.58), [u * 0.34, u * 0.27, u * 0.36]] }, { b: [P(0, 0.8, 0.86), [u * 0.19, u * 0.14, u * 0.18]], k: u * 0.12 }, { b: [P(0.22, 0.95, 0.74), [u * 0.14, u * 0.13, u * 0.17]], mir: true, k: u * 0.06 }, { s: [P(0, 1.1, 0.5), P(0, 1.24, 0.12), u * 0.13, u * 0.04], k: u * 0.12 }], { cell: u * 0.056 });
  B.mat(K.iron); B.shell(P(0, 0.9, 0.56), [u * 0.34, u * 0.27, u * 0.36], -60, 60, -24, 44, u * 0.034, { out: u * 0.03, rim: 0.7, rivets: [4, 2], riv: K.brass, rr: u * 0.02 });
  K.lens(u * 0.25, y0 + u * 0.96, u * 0.87, u * 0.075, [0.65, 0.2, 1], { lid: 0.45 });
  for (const s of [-1, 1]) { B.mat(K.spike); B.sweep([P(s * 0.14, 0.74, 0.88), P(s * 0.23, 0.64, 1.04), P(s * 0.17, 0.54, 1.18), P(s * 0.03, 0.5, 1.22)], [u * 0.06, u * 0.056, u * 0.038, u * 0.004], { sub: 3, wear: 0.4 });
    B.mat(K.dark); B.sweep([P(s * 0.12, 1.1, 0.7), P(s * 0.22, 1.38, 0.76), P(s * 0.4, 1.52, 0.6), P(s * 0.52, 1.5, 0.3)], [u * 0.03, u * 0.024, u * 0.018, u * 0.006], { sub: 3, n: 6 }); }
  B.nospin();
  // the scythes
  for (const s of [-1, 1]) {
    swingT(B, s * u * 0.3, y0 + u * 0.75, u * 0.45, 1, 0, 0, 0.25, 2.3, s > 0);
    const sh = P(s * 0.27, 0.66, 0.46), el = P(s * 0.62, 1.24, 0.62), wr = P(s * 0.66, 1.0, 0.98);
    B.mat(K.dark); K.ball(...sh, u * 0.13); B.mat(K.iron); B.sweep([sh, P(s * 0.5, 0.92, 0.46), el], [u * 0.085, u * 0.115, u * 0.07], { sub: 4 }); B.mat(K.brass); B.push().t(...el).rz(Math.PI / 2).cyl(u * 0.095, u * 0.095, u * 0.2).pop();
    B.mat(K.rust); B.sweep([el, P(s * 0.66, 1.17, 0.84), wr], [u * 0.075, u * 0.1, u * 0.07], { sub: 3 }); B.mat(K.dark); K.ball(...wr, u * 0.085);
    B.mat(K.steel); const c = [P(s * 0.66, 1.06, 0.92), P(s * 0.65, 1.16, 1.2), P(s * 0.6, 1.04, 1.52), P(s * 0.52, 0.7, 1.72), P(s * 0.45, 0.3, 1.7)]; B.sweep(c, [u * 0.075, u * 0.13, u * 0.12, u * 0.085, u * 0.004], { sub: 5, n: 10, flat: [0.24, 1], angle: 35, wear: 1 });
    B.mat(K.spike); for (const [y, z] of [[1.04, 1.2], [0.94, 1.38], [0.76, 1.52]]) K.horn(P(s * 0.62, y, z), [0, -1, -0.35], u * 0.13, u * 0.026, 0.2);
    B.nospin();
  }
  K.banner(u * 0.1, y0 + u * 0.35, -segL * 2, u * 1.2, u * 0.4).banner(-u * 0.1, y0 + u * 0.3, -segL * 3.5, u * 1.0, u * 0.35, K.clothD);
  return { key: [0, y0 + u * 0.38, -segL * 1.0], ks: u * 0.42, center: y0, box: [0, y0, -segL * 2.5, u * 0.45, u * 0.35, segL * 3.5] };
}
