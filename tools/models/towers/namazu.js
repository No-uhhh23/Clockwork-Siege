// Vow of the Namazu: an earthquake engine on the muzzle: a stepped ram's head with eight iron wedges, four barbed chains, a sail of blades.
(k, TW) => {
  const { M, gun: G, base: D } = k, U = TW.files._guns(TW), { at, VP } = U, L = U.kit(G, k), TAU = Math.PI * 2;
  // the earthquake engine: a ram's head of stepped iron on the muzzle, eight blunt wedges that hammer the ground, four barbed chains whipping from it, a sail of blades
  const Z = TW.files._war(TW, G, L), hide = TW.like(M.lac, { k: 0.95, r: 0.3, m: 0.4 }), H2 = Math.PI / 2; G.push().rx(H2); G.mat(hide); G.revolve(HD.fillet([[0.38, 1.7], [0.56, 1.76], [0.6, 2.14], [0.74, 2.24], [0.76, 2.72], [0.62, 2.84], [0.42, 2.84]], 0.03), 36, { open: true, angle: 42 }); G.mat(L.brass); for (const [y, r] of [[1.86, 0.585], [2.3, 0.765], [2.66, 0.77]]) G.push().t(0, y, 0).torus(r, 0.035).pop(); G.pop();
  for (let i = 0; i < 8; i++) { const a = (i + 0.5) / 8 * TAU, s = Math.sin(a), c = Math.cos(a), q = (r, z) => [s * r, c * r, z]; Z.blade([q(0.66, 2.5), q(0.86, 2.8), q(0.78, 3.12), q(0.6, 3.34)], 0.34, [c, -s, 0], { m: i % 2 ? L.dark : L.iron, th: 0.2, pow: 0.45 }); }
  for (const s of [-1, 1]) for (const [y, l] of [[0.25, 1], [-0.3, 0.8]]) { Z.chain([s * 0.7, y, 2.5], [s * (0.7 + 0.75 * l), y - 0.1, 2.1], 0.06, 0.16); const e = [s * (0.7 + 0.75 * l), y - 0.1, 2.1]; for (const d of [-1, 0, 1]) Z.blade([e, [e[0] + s * 0.14, e[1] + d * 0.12, e[2] - 0.1], [e[0] + s * 0.2, e[1] + d * 0.24, e[2] - 0.32]], 0.11, [0, 0, 1], { th: 0.04 }); }
  Z.crest(6, [0, 0.74, 2.62], [0, 0.42, 1.5], 0.62, 0.26, { m: L.dark });
  at(D, 0, 0, 0, () => VP.shards(D, M, { n: 10, r: 2.5, mat: M.stoneDark })); at(D, 0, 0.1, 0, () => VP.veins(D, M, { n: 8, r: 2.15, h: 0.8, y0: 0.1 }));
}
