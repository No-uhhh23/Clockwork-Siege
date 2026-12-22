// Flame Sanctum: an iron lotus holding a bed of coals, a fire that curls up out of it, and a gilt ring of six fire-breathing nozzles turning round it.
(c, TW) => {
  HD.tol *= 1.2; const { M, head: B, gun: G, out } = c, X = window.__ks.B16, K = X.towerKit(B, M), L = X.towerKit(G, M), S = TW.files.spirit(TW, B, K), F = TW.files.spirit(TW, G, L), TAU = Math.PI * 2, own = TW.own, H2 = Math.PI / 2;
  const rad = (y) => 0.3 + 0.62 * Math.pow(Math.max(0, Math.min(1, (y - 0.08) / 0.56)), 0.55);
  B.mat(K.iron); B.revolve(HD.fillet([[0.26, 0.06], [0.42, 0.12], [0.64, 0.26], [0.8, 0.46], [0.87, 0.6], [0.83, 0.64], [0.7, 0.52], [0, 0.46]], 0.03), 32, { open: true, angle: 46 });
  S.lotus(9, rad, 0.1, 0.64, { m: TW.dim(K.dark, 1.1), out: 0.03, flare: 0.1, w: 1.2 }); S.lotus(9, rad, 0.08, 0.5, { a0: 0.5, m: K.rust, rim: K.brass, out: 0.075, flare: 0.13, w: 1.0, rr: 0.018 });
  B.mat(K.brass); B.push().t(0, 0.625, 0).torus(0.85, 0.028).pop();
  // the coals: black lumps over a red glow
  B.mat(own('#e2430c', 0.6, 0, 0.8, 'plain')); B.revolve([[0.74, 0.54], [0.5, 0.57], [0, 0.6]], 20, { open: true, wear: 0 });
  for (let i = 0; i < 26; i++) { const r = 0.68 * Math.sqrt((i + 0.5) / 26), a = i * 2.4; B.mat(i % 4 === 1 ? own('#ff7a1c', 0.6, 0, 0.9, 'plain') : own('#1c1410', 0.9, 0, 0, 'plain')); B.push().t(Math.sin(a) * r, 0.58 + (0.7 - r) * 0.09, Math.cos(a) * r).ry(i).rz(i * 1.7); TW.shapes(B).slab(0.15, 0.1, 0.13, 0.035); B.pop(); }
  for (let i = 0; i < 5; i++) { const a = i / 5 * TAU + 0.5; B.push().t(Math.sin(a) * 0.45, 0.58, Math.cos(a) * 0.45); S.blaze(0.34, 0.1, 2, S.FIRE.slice(1), { seed: i + 2 }); B.pop(); }
  // the fire itself: a white-gold heart, tongues winding up round it, an outer ring licking the other way
  G.mat(own('#ffe9a8', 0.5, 0, 1.5, 'plain')); G.push().t(0, -0.04, 0).s(1, 1.25, 1).sphere(0.2).pop();
  G.spin(0, 0, 0, 0, 1, 0, 0, 1.6); G.push().t(0, -0.36, 0); F.blaze(1.1, 0.3, 5, F.FIRE.slice(0, 3), { seed: 4, w: 0.5 }); G.pop();
  G.spin(0, 0, 0, 0, 1, 0, 0, -0.9); G.push().t(0, -0.42, 0); F.blaze(0.95, 0.46, 7, F.FIRE, { seed: 9, w: 0.32, twist: -1.0 }); G.pop();
  // the ring of nozzles: little flared bells on a gilt band, each breathing a flame out and round
  G.spin(0, 0, 0, 0, 1, 0, 0, 2.0); G.mat(L.brass); G.torus(0.74, 0.026); G.push().t(0, -0.07, 0).torus(0.72, 0.012).pop();
  for (let i = 0; i < 6; i++) { G.push().ry(i / 6 * TAU).t(0.74, 0, 0).ry(0.6).rz(0.35); G.push().rz(-H2); G.mat(L.dark); G.revolve(HD.fillet([[0, -0.13], [0.05, -0.12], [0.062, -0.04], [0.05, 0.03], [0.09, 0.15], [0.065, 0.15], [0.035, 0.05], [0, 0.05]], 0.01), 12, { angle: 44 }); G.mat(L.brass); for (const [y, r] of [[-0.03, 0.066], [0.148, 0.084]]) G.push().t(0, y, 0).torus(r, 0.013).pop(); G.pop(); F.tongue([[0.1, 0, 0], [0.2, 0.02, 0.01], [0.3, 0.1, 0.05], [0.33, 0.24, 0.13]], [0.035, 0.062, 0.045, 0], F.FIRE.slice(0, 3), { n: 6, sub: 2 }); G.pop(); }
  G.nospin();
  out.gunY = 1.32; out.float = true; out.muzzles = [[0, 0, 0.5]]; out.eye = [0, 0.8, -1.7];
}
