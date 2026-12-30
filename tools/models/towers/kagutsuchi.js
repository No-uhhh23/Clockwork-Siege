// Fire God's Brazier: a great iron bowl on lotus petals, horned, burning; over it a molten heart roars in a cage of black iron ribs,
// hooked blades standing out all round it, a gilt wheel of fire behind.
(c, TW) => {
  HD.tol *= 1.6; const { M, head: B, gun: G, out } = c, X = window.__ks.B16, K = X.towerKit(B, M, c.tier >= 4), L = X.towerKit(G, M, c.tier >= 4), S = TW.files.spirit(TW, B, K), F = TW.files.spirit(TW, G, L), U = TW.files._guns(TW), Z = TW.files._war(TW, G, L), TAU = Math.PI * 2, own = TW.own, H2 = Math.PI / 2;
  const rad = (y) => 0.42 + 0.72 * Math.pow(Math.max(0, Math.min(1, (y - 0.05) / 0.9)), 0.62);
  B.mat(K.iron); B.revolve(HD.fillet([[0.34, 0.04], [0.5, 0.1], [0.8, 0.32], [1.04, 0.66], [1.14, 0.96], [1.2, 1.02], [1.17, 1.09], [1.06, 1.08], [0.98, 0.98], [0.8, 0.86], [0, 0.8]], 0.035), 40, { open: true, angle: 46 });
  S.lotus(11, rad, 0.06, 0.66, { m: K.rust, rim: K.brass, out: 0.05, flare: 0.09, w: 1.05, rr: 0.02 }); B.mat(K.brass); B.push().t(0, 1.04, 0).torus(1.19, 0.03).pop(); for (let i = 0; i < 22; i++) { const a = (i + 0.5) / 22 * TAU, p = (r) => [Math.sin(a) * r, 0.9, Math.cos(a) * r]; B.rivet(p(1.125), p(2), 0.034); }
  B.mat(own('#e2430c', 0.6, 0, 0.8, 'plain')); B.revolve([[1.0, 0.98], [0.6, 0.95], [0, 0.95]], 24, { open: true, wear: 0 });
  for (let i = 0; i < 22; i++) { const r = 0.94 * Math.sqrt((i + 6) / 28), a = i * 2.4; B.mat(i % 5 === 1 ? own('#ff7a1c', 0.6, 0, 0.9, 'plain') : own('#1c1410', 0.9, 0, 0, 'plain')); B.push().t(Math.sin(a) * r, 0.98, Math.cos(a) * r).ry(i).rz(i * 1.7); TW.shapes(B).slab(0.2, 0.13, 0.17, 0.045); B.pop(); }
  for (let i = 0; i < 7; i++) { const a = i / 7 * TAU + 0.45; B.push().t(Math.sin(a) * 0.86, 0.96, Math.cos(a) * 0.86); S.blaze(0.42 + (i % 2) * 0.12, 0.13, 2, S.FIRE.slice(1), { seed: i + 2 }); B.pop(); }
  for (const x of [-1, 1]) { S.horn([x * 1.08, 0.86, 0], [x * 0.75, 0.62, 0], 1.05, 0.13, S.C.bone, { to: [x * -0.45, 0.9, 0.1], curl: 0.75, band: K.brass, ridges: 7 }); }
  // two gilt ring handles, front and back
  for (const z of [-1, 1]) { B.mat(K.brass); B.push().t(0, 0.72, z * 1.09).s(1, 1, 0.6).sphere(0.12).pop(); B.push().t(0, 0.58, z * 1.16).rx(H2 - z * 0.12).torus(0.15, 0.026).pop(); }
  // the heart: molten rock in a cage of ribs, and a fire over all of it
  { const lava = own('#ff5a12', 0.6, 0, 0.9, 'plain'), hot = own('#ffc050', 0.5, 0, 1.2, 'plain'); U.meteor(G, hot, [0, 0, 0], 0.42, 2.2, 30); void lava; }
  for (let i = 0; i < 8; i++) { const a = i / 8 * TAU, q = (e, r) => [Math.sin(a) * Math.cos(e) * r, Math.sin(e) * r, Math.cos(a) * Math.cos(e) * r]; G.mat(i % 2 ? L.dark : L.iron); G.sweep([q(-1.4, 0.56), q(-0.8, 0.58), q(-0.1, 0.6), q(0.55, 0.62), q(0.95, 0.7), q(1.1, 0.95)], [0.05, 0.065, 0.075, 0.065, 0.045, 0.003], { sub: 3, n: 8, flat: [0.75, 1.3] }); if (i % 2 === 0) Z.blade([q(-0.05, 0.6), q(0.02, 0.78), q(0.2, 0.92), q(0.45, 1.04)], 0.17, [Math.cos(a), 0, -Math.sin(a)], { th: 0.055 }); }
  G.mat(L.brass); for (const e of [-0.75, 0.5]) G.push().t(0, Math.sin(e) * 0.61, 0).torus(Math.cos(e) * 0.63, 0.035).pop();
  TW.flame(G, [0, -0.4, 0], [0, 1, 0], 1.9, 0.62, F.FIRE); TW.flame(G, [0.16, -0.2, 0.2], [0.1, 1, 0], 1.25, 0.4, F.FIRE); TW.flame(G, [-0.2, -0.2, -0.1], [-0.12, 1, 0], 1.4, 0.42, F.FIRE);
  // the wheel: a gilt ring with sixteen burning jets, blown one way
  G.spin(0, 0, 0, 0, 0, 1, 0, 0.6); G.mat(L.brass); for (const [r, w] of [[0.98, 0.036], [0.84, 0.018]]) G.push().t(0, 0, -0.4).rx(H2).torus(r, w).pop(); for (let i = 0; i < 16; i++) { const a = i / 16 * TAU, p = (r, z) => [Math.cos(a) * r, Math.sin(a) * r, z]; G.mat(i % 2 ? L.dark : L.brass); G.push().t(...p(0.95, -0.4)).s(1, 1, 0.7).sphere(0.055).pop(); if (i % 2) Z.blade([p(0.98, -0.4), p(1.12, -0.4), p(1.24, -0.36), p(1.36, -0.26)], 0.12, [0, 0, 1], { th: 0.04 }); } G.nospin();
  for (let i = 0; i < 12; i++) { const a = i / 12 * TAU, d = a + 0.5; TW.flame(G, [Math.cos(a) * 0.96, Math.sin(a) * 0.96, -0.4], [Math.cos(d), Math.sin(d), 0], i % 2 ? 0.62 : 0.9, 0.17, F.FIRE, { lift: 0.4 }); }
  out.gunY = 1.4; out.float = true; out.muzzles = [[0, -0.18, 0.9]]; out.eye = [0, 0.9, -2.0];
}
