// Vow of the Fire Dragon: a gilt fire-dragon crowns the rack like the old Ming rocket, its jaws above and below the tubes, a crest of flame down the back.
(k, TW) => {
  HD.tol *= 1.35;
  const { M, gun: G, base: D } = k, U = TW.files._guns(TW), { at, VP } = U, L = U.kit(G, k);
  const red = TW.own('#8a2016', 0.32, 0.3, 0, 'metal'), g = TW.like(L.brass, { k: 0.9 }); G.mat(red); G.sculpt([{ b: [[0, 0.76, 0.86], [0.34, 0.22, 0.42]] }, { q: [[0, 0.68, 1.42], [0.22, 0.1, 0.4], 0.09, [0.14, 0, 0]], k: 0.14 }, { b: [[0.12, 0.72, 1.76], [0.1, 0.085, 0.1]], mir: true, k: 0.05, m: g }, { b: [[0.2, 0.9, 1.08], [0.13, 0.075, 0.2], [0.25, 0.2, -0.32]], mir: true, k: 0.05, m: g }, { b: [[0, 0.56, 1.76], [0.17, 0.07, 0.08]], k: 0.06, m: g }], { cell: 0.056, base: true });
  U.eyes(G, L, [0.21, 0.86, 1.26], 0.062, [0.65, 0.2, 1], { slit: true, rim: L.dark, lid: -0.42, lidM: g }); U.teeth(G, U.ivory, [-1, 1].flatMap(s => [[s * 0.17, 0.52, 1.74, -1, 0.17, 0.034], [s * 0.2, 0.55, 1.52, -1, 0.1, 0.026], [s * 0.21, 0.56, 1.34, -1, 0.09, 0.026]])); G.mat(g); for (const s of [-1, 1]) { G.sweep([[s * 0.18, 0.66, 1.78], [s * 0.42, 0.74, 1.8], [s * 0.68, 0.6, 1.5], [s * 0.86, 0.68, 1.1]], [0.03, 0.025, 0.016, 0.003], { sub: 4, n: 6 }); G.sweep([[s * 0.2, 0.555, 1.68], [s * 0.225, 0.57, 1.3], [s * 0.3, 0.62, 0.95]], 0.022, { sub: 2, n: 6 });
    for (let i = 0; i < 3; i++) U.lock(G, i % 2 ? L.ember : L.rust, [s * (0.3 + i * 0.03), 0.84 - i * 0.12, 0.8], [s * 0.9, 0.4 - i * 0.2, -0.6], [0, 1, 0], 0.4, 0.075, 1.2, { flat: [1, 0.6], st: 4 }); }
  // the lower jaw under the rack
  G.mat(red); G.sculpt([{ q: [[0, -0.56, 1.22], [0.26, 0.07, 0.4], 0.06, [-0.12, 0, 0]] }, { b: [[0, -0.5, 1.6], [0.17, 0.08, 0.1]], k: 0.07, m: g }], { cell: 0.06, base: true }); U.teeth(G, U.ivory, [-1, 1].flatMap(s => [[s * 0.15, -0.46, 1.62, 1, 0.16, 0.03], [s * 0.2, -0.48, 1.42, 1, 0.09, 0.024]]));
  G.push().t(0, 0.86, 0.92); VP.horns(G, M, { n: 2, len: 0.8, spread: 0.3, mat: M.metal }); G.pop(); for (let i = 0; i < 7; i++) U.lock(G, i % 2 ? L.fire : L.rust, [0, 0.86 - i * i * 0.012, 0.62 - i * 0.14], [0, 1, -0.7 - i * 0.1], [0, 0, -1], 0.48 - i * 0.03, 0.085, 0.9, { flat: [0.5, 1], st: 4 });
  at(D, 0, 0.9, 0, () => VP.braziers(D, M, { n: 2, r: 2.6, off: 2 }));
}
