// Vow of the Thunder Shot: a copper winding along the barrel between porcelain discs, lightning rods behind.
(k, TW) => {
  const { M, head: B, gun: G } = k, U = TW.files._guns(TW), { at, VP } = U, H2 = Math.PI / 2, TAU = Math.PI * 2;
  const cu = TW.own('#9a5530', 0.32, 1, 0, 'metal'), por = TW.own('#c9c6bb', 0.25, 0, 0, 'plain'); { const P = [], n = 88; for (let i = 0; i <= n; i++) { const u = i / n, a = u * TAU * 11; P.push([Math.sin(a) * 0.135, Math.cos(a) * 0.135, 1.24 + u * 1.55]); } G.mat(cu); G.sweep(P, 0.032, { sub: 1, n: 5, wear: 0.8 }); }
  for (const z of [1.17, 2.02, 2.87]) { U.tube(G, por, 0, 0, [[0.09, z - 0.07], [0.17, z - 0.06], [0.24, z - 0.025], [0.24, z], [0.17, z + 0.02], [0.21, z + 0.05], [0.12, z + 0.07], [0.09, z + 0.07]], 20); } G.mat(M.glow); for (const z of [1.17, 2.02, 2.87]) G.push().t(0, 0, z + 0.075).rx(H2).torus(0.125, 0.014).pop(); G.mat(cu); for (const s of [-1, 1]) G.sweep([[s * 0.13, 0, 1.24], [s * 0.3, -0.1, 0.9], [s * 0.26, -0.08, 0.2], [s * 0.2, 0.0, -0.25]], 0.022, { sub: 4, n: 5 });
  at(B, 0, 0.8, -0.5, () => VP.coils(B, M, { n: 2, r: 0.5, h: 1.0 })); at(G, 0, 0, 1.4, () => VP.arcs(G, M, { n: 3, r: 0.6 }));
}
