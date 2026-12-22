// Rotary Gun, the tiger: a crouching clockwork tiger; six cast barrels turn in its open jaws. Striped skull, round ears, ruff, whiskers.
(c, TW) => {
  const { M, head: B, gun: G, out } = c, X = window.__ks.B16, U = TW.files._guns(TW), K = X.towerKit(B, M), L = X.towerKit(G, M), Q = TW.shapes(G), H2 = Math.PI / 2, TAU = Math.PI * 2;
  HD.tol *= 1.25; const F0 = TW.own('#96501c', 0.42, 0.6, 0, 'metal'), fur = () => F0, tan = TW.own('#6b3a18', 0.5, 0.5, 0, 'metal'), pale = TW.own('#b08d5c', 0.5, 0.3, 0, 'metal');
  const top = U.deck(B, K, 0.98, 0.26, { ks: 0.4 });
  // ---- the body, crouched on the deck: chest, shoulders, haunches, forelegs stretched forward
  { const y = top, a = U.mark(B); B.mat(fur(K)); B.sculpt([{ b: [[0, y + 0.36, 0.12], [0.34, 0.36, 0.4]] }, { b: [[0, y + 0.3, -0.36], [0.33, 0.3, 0.4]], k: 0.18 }, { b: [[0.36, y + 0.26, -0.42], [0.17, 0.27, 0.3]], mir: true, k: 0.1 }, { b: [[0.33, y + 0.34, 0.2], [0.17, 0.27, 0.23], [0.3, 0, 0]], mir: true, k: 0.1 },
      { s: [[0.38, y + 0.2, 0.3], [0.42, y + 0.07, 0.58], 0.12, 0.09], mir: true, k: 0.08 }, { b: [[0.42, y + 0.06, 0.68], [0.12, 0.08, 0.14]], mir: true, k: 0.05 }, { b: [[0.46, y + 0.05, -0.2], [0.11, 0.07, 0.17]], mir: true, k: 0.05 }, { s: [[0, y + 0.38, 0.14], [0, y + 0.46, 0.18], 0.26, 0.22], k: 0.12 }], { cell: 0.09 });
    const hit = U.skin(B, a); B.mat(K.dark); for (const [z, n, w] of [[-0.62, 5, 0.03], [-0.44, 6, 0.036], [-0.26, 6, 0.036], [-0.08, 6, 0.036], [0.1, 5, 0.032]]) for (const s of [-1, 1]) U.stripe(B, Array.from({ length: n }, (_, i) => { const t = 0.12 + i / (n - 1) * 1.45; return hit([s * Math.sin(t) * 1.4, y + 0.28 + Math.cos(t) * 1.4, z + i * 0.018], [-s * Math.sin(t), -Math.cos(t), 0]); }), w);
    B.mat(K.spike); for (const s of [-1, 1]) for (const f of [-1, 0, 1]) K.horn([s * 0.42 + f * 0.065, y + 0.05, 0.78], [f * 0.2, 0.05, 1], 0.12, 0.026, 0.4, [0, -1, 0]);
    for (const s of [-1, 1]) { B.mat(K.plate); B.shell([s * 0.33, y + 0.34, 0.2], [0.2, 0.3, 0.27], s > 0 ? 18 : -132, s > 0 ? 132 : -18, -48, 48, 0.032, { out: 0.012, rim: 0.7, rivets: [4, 2], riv: K.brass, rr: 0.022 }); }
    U.collar(B, K, [0, y + 0.64, 0.24], [0, 1, 0.42], 0.22);
    // the tail, ringed, curling up round the flank
    const t = [[0, y + 0.3, -0.7], [0.18, y + 0.2, -0.86], [0.48, y + 0.18, -0.84], [0.68, y + 0.34, -0.68], [0.7, y + 0.58, -0.6]]; B.mat(fur(K)); B.sweep(t, [0.07, 0.066, 0.06, 0.056, 0.03], { sub: 4, n: 9, col: (i) => Math.floor(i / 9) % 5 > 2 || i > 9 * 17 ? K.dark : null }); }
  // ---- the motor behind the skull
  G.push().rx(H2); G.mat(L.dark); G.revolve(HD.fillet([[0, -0.84], [0.2, -0.83], [0.3, -0.74], [0.33, -0.55], [0.36, -0.5], [0.36, -0.1], [0, -0.1]], 0.03), 26, { angle: 44 }); G.mat(L.brass); for (const y of [-0.56, -0.7]) G.push().t(0, y, 0).torus(y < -0.6 ? 0.31 : 0.355, 0.026).pop(); G.push().t(0, -0.84, 0).cyl(0.1, 0.13, 0.06, 16).pop(); G.mat(L.ember); for (let i = 0; i < 8; i++) { const a = i / 8 * TAU; G.push().ry(a).t(0.245, -0.795, 0).rz(0.7); Q.slab(0.09, 0.02, 0.035, 0.006); G.pop(); } G.pop();
  // ---- the skull
  const a0 = U.mark(G); G.mat(fur(L)); const drum = { s: [[0, 0, -0.1], [0, 0, 1.2], 0.355, 0.355], cut: true, k: 0.03, m: U.mouth };
  G.sculpt([{ b: [[0, 0.52, -0.22], [0.42, 0.36, 0.4]] }, { b: [[0, 0.52, 0.16], [0.25, 0.19, 0.3]], k: 0.16 }, { b: [[0.135, 0.46, 0.38], [0.16, 0.13, 0.14]], mir: true, k: 0.06, m: pale }, { s: [[0, 0.74, -0.05], [0, 0.61, 0.4], 0.11, 0.085], k: 0.1 }, { b: [[0.21, 0.75, 0.0], [0.17, 0.085, 0.17], [0.25, 0.2, -0.32]], mir: true, k: 0.06 },
    { b: [[0.4, 0.3, -0.2], [0.13, 0.36, 0.3]], mir: true, k: 0.12 }, { b: [[0.36, -0.2, -0.16], [0.12, 0.28, 0.24]], mir: true, k: 0.1 }, { q: [[0, -0.46, 0.06], [0.28, 0.085, 0.34], 0.08, [0.06, 0, 0]], k: 0.12 }, { b: [[0, -0.47, 0.36], [0.17, 0.1, 0.12]], k: 0.08, m: pale }, drum], { cell: 0.062, base: true });
  const hit = U.skin(G, a0);
  // stripes: over the crown, down the cheeks, three on the brow
  G.mat(L.dark); for (const s of [-1, 1]) { for (const [z, t0, t1, w] of [[-0.14, 0.28, 1.1, 0.034], [-0.3, 0.12, 1.3, 0.038], [-0.46, 0.1, 1.35, 0.036]]) U.stripe(G, Array.from({ length: 8 }, (_, i) => { const t = t0 + (t1 - t0) * i / 7; return hit([s * Math.sin(t) * 2, 0.45 + Math.cos(t) * 2, z + i * 0.012], [-s * Math.sin(t), -Math.cos(t), 0]); }), w); for (const [y, w] of [[0.3, 0.034], [0.12, 0.032], [-0.06, 0.03], [-0.24, 0.028]]) U.stripe(G, Array.from({ length: 6 }, (_, i) => hit([s * 2, y - i * 0.022, -0.36 + i * 0.075], [-s, 0, 0])), w); }
  for (const [z, w] of [[-0.02, 0.1], [-0.12, 0.13]]) U.stripe(G, Array.from({ length: 7 }, (_, i) => { const x = (i / 6 - 0.5) * 2 * w; return hit([x, 2, z - Math.abs(x) * 0.5], [0, -1, 0]); }), 0.024);
  // lapped iron plates from the brow back over the crown, edged in brass
  for (let i = 0; i < 3; i++) { G.mat(i % 2 ? L.plate : L.iron); G.shell([0, 0.52, -0.22], [0.42, 0.36, 0.4], -30 + i * 4, 30 - i * 4, 22 - i * 32, 58 - i * 32, 0.024, { out: 0.012 + 0.006 * i, rim: 0.9, rivets: [3, 2], riv: L.brass, rr: 0.018 }); }
  // nose, eyes, ears
  G.mat(U.black); G.push().t(0, 0.6, 0.47).s(1.25, 0.75, 0.7).sphere(0.075).pop(); U.eyes(G, L, [0.215, 0.665, 0.13], 0.09, [0.42, 0.2, 1], { slit: true, lid: -0.42, lidM: fur(L), rim: U.black });
  for (const s of [-1, 1]) { G.push().t(s * 0.33, 0.83, -0.34).rz(-s * 0.62).rx(-0.3); G.mat(fur(L)); G.sculpt([{ b: [[0, 0.04, 0], [0.13, 0.17, 0.075]] }, { b: [[0, 0.05, 0.08], [0.08, 0.11, 0.055]], cut: true, k: 0.02, m: L.dark }], { cell: 0.036, base: true }); G.pop();
    // ruff: three rows of swept locks behind the cheeks
    for (const [n, z, r0, len, w, m] of [[8, -0.36, 0.4, 0.36, 0.13, fur(L)], [7, -0.5, 0.36, 0.42, 0.14, tan]]) for (let i = 0; i < n; i++) { const t = 0.5 + (i + (z < -0.4 ? 0.5 : 0)) * 0.3, x = Math.sin(t), y = Math.cos(t); U.lock(G, m, [s * x * r0, 0.24 + y * r0 * 1.2, z], [s * x, y * 0.95 - 0.1, -0.55], [0, 0.4, -1], len, w, 0.7, { flat: [1, 0.55], st: 4 }); }
    G.mat(L.spike); for (let k = 0; k < 3; k++) G.sweep([[s * 0.24, 0.49 - k * 0.045, 0.42], [s * 0.48, 0.51 - k * 0.035 + (1 - k) * 0.04, 0.47], [s * 0.74, 0.42 - k * 0.05 + (1 - k) * 0.09, 0.36]], [0.011, 0.009, 0.002], { sub: 3, n: 4 }); }
  // jaws: long fangs over and under the barrels, small teeth between
  U.teeth(G, U.ivory, [[0.2, 0.4, 0.43, -1, 0.27, 0.042], [-0.2, 0.4, 0.43, -1, 0.27, 0.042], [0.19, -0.4, 0.38, 1, 0.2, 0.036], [-0.19, -0.4, 0.38, 1, 0.2, 0.036], ...[-0.09, -0.03, 0.03, 0.09].map(x => [x, 0.385, 0.47, -1, 0.065, 0.02]), ...[-0.09, -0.03, 0.03, 0.09].map(x => [x, -0.39, 0.43, 1, 0.06, 0.018])]);
  // a brass collar in the throat, geared at the hinge of the jaw
  G.push().rx(H2); G.mat(L.brass); G.revolve(HD.fillet([[0.31, 0.0], [0.375, 0.0], [0.375, 0.1], [0.34, 0.14], [0.31, 0.12]], 0.014), 30, { open: true, angle: 44 }); G.pop(); for (const s of [-1, 1]) U.gear(G, L, [s * 0.47, -0.12, -0.14], [s, 0, 0.05], 0.14, 1.2);
  // ---- the drum (spun by the tower): six cast barrels in brass rings, a fluted shaft
  const D = new window.__ksx.MB(), KD = X.towerKit(D, M); for (let i = 0; i < 6; i++) { const a = i / 6 * TAU; D.push().t(Math.cos(a) * 0.22, Math.sin(a) * 0.22, 0); D.rx(H2); D.mat(KD.iron); D.revolve([[0.072, 0.12], [0.066, 0.7], [0.056, 1.86], [0.07, 1.94], [0.07, 2.0], [0.04, 2.01], [0.036, 1.9]], 12, { open: true, angle: 40 }); D.mat(U.black); D.revolve([[0.037, 1.92], [0, 1.921]], 10, { open: true, wear: 0 }); D.pop(); }
  D.push().rx(H2); for (const [y, r] of [[0.58, 0.31], [1.2, 0.31], [1.82, 0.32]]) { D.mat(KD.brass); D.push().t(0, y, 0); D.revolve(HD.fillet([[r - 0.03, -0.045], [r, -0.045], [r + 0.022, 0], [r, 0.045], [r - 0.03, 0.045]], 0.01), 30, { open: true, angle: 40 }); D.pop(); D.mat(KD.dark); D.push().t(0, y, 0); D.revolve([[0, -0.03], [r - 0.02, -0.03], [r - 0.02, 0.03], [0, 0.03]], 30, { angle: 40 }); D.pop(); }
  D.mat(KD.dark); D.push().t(0, 0.95, 0).cyl(0.085, 0.085, 1.75, 12).pop(); D.mat(KD.ember); D.push().t(0, 1.86, 0); D.revolve([[0.07, 0], [0.05, 0.03], [0, 0.04]], 12, { open: true, wear: 0 }); D.pop(); D.pop();
  out.drum = D; out.drumZ = 0; out.gunY = 0.95; out.muzzles = [[0, 0, 2.05]]; out.eye = [0, 1.35, -1.7];
}
