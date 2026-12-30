// Vow of the Ruined Province: ten black talons close on the muzzle over a drum of lapped iron, burning within, chains from the deck, fire in the barrel's veins.
(k, TW) => {
  HD.tol *= 1.4;
  const { M, gun: G, base: D } = k, U = TW.files._guns(TW), { at, VP } = U, L = U.kit(G, k);
  // a drum of lapped iron on the muzzle, ten talons round it, spikes standing off it, fire curling out from under the lip
  const Z = TW.files._war(TW, G, L), TAU = Math.PI * 2; Z.lames(3, 2.12, 2.82, 0.46, 0.56); Z.talons(10, 2.66, 0.56, 3.62, 0.44, 0.84, 0.3); U.hoop(G, L.brass, 0, 0, 2.42, 0.5, 0.07, 0.1, 28);
  for (let i = 0; i < 10; i++) { const a = i / 10 * TAU, s = Math.sin(a), c = Math.cos(a); if (c < -0.6) continue; Z.blade([[s * 0.5, c * 0.5, 2.3], [s * 0.78, c * 0.78, 2.12], [s * 1.02, c * 1.02, 1.74]], 0.24, [c, -s, 0], { m: i % 2 ? L.iron : L.dark, th: 0.08 }); }
  for (let i = 0; i < 6; i++) { const a = (i + 0.5) / 6 * TAU, s = Math.sin(a), c = Math.cos(a); TW.flame(G, [s * 0.44, c * 0.44, 2.86], [s * 0.4, c * 0.4 + 0.3, 1], 0.6, 0.17, L.fire, { lift: 0.5 }); }
  at(D, 0, k.topY - 0.72, 0, () => VP.chains(D, M, { n: 8, r: 1.5, len: 1.1 })); at(G, 0, 0, 0.8, () => VP.veins(G, M, { n: 6, r: 0.44, h: 0.6, y0: -0.3 }));
}
