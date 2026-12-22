// Vow of Black Powder: smoke stacks and rolling black clouds; soot-black cooling rings round the mortar, leaking embers.
(k, TW) => {
  HD.tol *= 1.3;
  const { M, head: B, gun: G, base: D } = k, U = TW.files._guns(TW), { at, VP } = U, L = U.kit(G, k), H2 = Math.PI / 2;
  at(D, 0, 2.0, 0, () => VP.stacks(D, M, { n: 3, r: 1.8, h: 3.4 })); at(B, 0, 2.6, 0, () => VP.smokeRing(B, M, { n: 7, r: 1.3 }));
  for (const z of [0.62, 0.74]) U.hoop(G, L.dark, 0, 0, z, 0.56, 0.085, 0.06, 32); G.mat(M.glow); G.push().t(0, 0, 0.68).rx(H2).torus(0.6, 0.014).pop(); for (const s of [-1, 1]) { G.mat(L.dark); G.sweep([[s * 0.5, 0.5, -0.45], [s * 0.62, 0.62, -0.72], [s * 0.64, 0.95, -0.82]], [0.12, 0.1, 0.12], { sub: 3, n: 12 }); G.push().t(s * 0.64, 1.0, -0.825); G.mat(L.brass); G.torus(0.12, 0.026); G.mat(L.ember); G.revolve([[0.11, 0.0], [0, 0.001]], 12, { open: true, wear: 0 }); G.pop(); G.mat(TW.own('#2a2628', 0.98, 0, 0, 'plain')); for (const [x, y, z, r] of [[0, 1.12, -0.84, 0.1], [0.07, 1.25, -0.9, 0.13], [-0.04, 1.42, -0.98, 0.17]]) L.ball(s * (0.64 + x), y, z, r); }
}
