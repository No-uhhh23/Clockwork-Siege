// Vow of Dragon's Breath: nine hooked blades close round the barrels, lapped armour behind them, and fire roars out between; scales run back along the drum.
(k, TW) => {
  HD.tol *= 1.5;
  const { M, gun: G, base: D } = k, U = TW.files._guns(TW), { at, VP } = U, L = U.kit(G, k), TAU = Math.PI * 2;
  const Z = TW.files._war(TW, G, L); Z.lames(4, 0.92, 1.66, 0.4, 0.43, { m: L.brass, m2: L.dark }); Z.talons(9, 1.5, 0.44, 2.5, 0.4, 0.62, 0.22); Z.crest(4, [0, 0.42, 1.6], [0, 0.4, 0.9], 0.5, 0.2);
  G.mat(L.fire); for (let i = 0; i < 8; i++) { const a = (i + 0.5) / 8 * TAU; TW.flame(G, [Math.sin(a) * 0.32, Math.cos(a) * 0.32, 1.95], [Math.sin(a) * 0.35, Math.cos(a) * 0.35, 1], 0.42, 0.11, L.fire, { lift: 0.5 }); }
  at(G, 0, 0, 0.2, () => VP.scales(G, M, { r: 0.42, len: 1.2 })); at(D, 0, 0, 0, () => VP.braziers(D, M, { n: 2, r: 2.0, off: 0.8 }));
}
