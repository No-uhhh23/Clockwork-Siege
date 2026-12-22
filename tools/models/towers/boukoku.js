// Vow of the Ruined Province: the muzzle is a second, horned maw of black iron, chains from the deck, fire in the barrel's veins.
(k, TW) => {
  HD.tol *= 1.4;
  const { M, gun: G, base: D } = k, U = TW.files._guns(TW), { at, VP } = U, L = U.kit(G, k);
  const ir = TW.like(L.iron, { k: 0.9 }); G.mat(ir); G.sculpt([{ b: [[0, 0.02, 2.68], [0.6, 0.56, 0.3]] }, { b: [[0, 0.4, 2.8], [0.42, 0.2, 0.2]], k: 0.1 }, { b: [[0.27, 0.5, 2.84], [0.2, 0.1, 0.14], [0.2, 0.1, 0.42]], mir: true, k: 0.05 }, { b: [[0, -0.46, 2.8], [0.38, 0.16, 0.2]], k: 0.1 }, { s: [[0, 0, 2.2], [0, 0, 3.3], 0.36, 0.5], cut: true, k: 0.05, m: U.mouth }], { cell: 0.075, base: true }); const g0 = [0.24, 0.42, 2.97]; U.eyes(G, L, g0, 0.07, [0.3, 0.05, 1], { rim: L.dark, lid: -0.45, lidM: ir }); U.hoop(G, L.brass, 0, 0, 2.42, 0.42, 0.07, 0.1, 28);
  U.teeth(G, U.ivory, [-1, 1].flatMap(s => [[s * 0.33, 0.3, 2.9, -1, 0.26, 0.05], [s * 0.14, 0.4, 2.95, -1, 0.15, 0.036], [s * 0.3, -0.34, 2.9, 1, 0.24, 0.046], [s * 0.13, -0.42, 2.93, 1, 0.13, 0.034]]));
  for (const s of [-1, 1]) for (let i = 0; i < 4; i++) { const a = 0.9 + i * 0.45; U.lock(G, i % 2 ? L.rust : L.dark, [s * Math.sin(a) * 0.54, Math.cos(a) * 0.5, 2.6], [s * Math.sin(a), Math.cos(a), -0.9], [0, 0.3, -1], 0.34, 0.075, 0.8, { flat: [1, 0.6], st: 4 }); }
  at(G, 0, 0, 2.5, () => { G.push().t(0, 0.45, 0.2); VP.horns(G, M, { n: 2, len: 1.0, spread: 0.3, mat: M.metal }); G.pop(); }); at(D, 0, k.topY - 0.72, 0, () => VP.chains(D, M, { n: 8, r: 2.4, len: 1.1 })); at(G, 0, 0, 0.8, () => VP.veins(G, M, { n: 6, r: 0.44, h: 0.6, y0: -0.3 }));
}
