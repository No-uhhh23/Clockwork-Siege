// Fire God's Brazier: a great iron bowl on lotus petals, horned, burning; over it the fire god's gilt face before his raging heart, a turning aureole
// of curling flames behind him, as behind Fudo.
(c, TW) => {
  HD.tol *= 1.6; const { M, head: B, gun: G, out } = c, X = window.__ks.B16, K = X.towerKit(B, M, c.tier >= 4), L = X.towerKit(G, M, c.tier >= 4), S = TW.files.spirit(TW, B, K), F = TW.files.spirit(TW, G, L), TAU = Math.PI * 2, own = TW.own, H2 = Math.PI / 2;
  const rad = (y) => 0.42 + 0.72 * Math.pow(Math.max(0, Math.min(1, (y - 0.05) / 0.9)), 0.62);
  B.mat(K.iron); B.revolve(HD.fillet([[0.34, 0.04], [0.5, 0.1], [0.8, 0.32], [1.04, 0.66], [1.14, 0.96], [1.2, 1.02], [1.17, 1.09], [1.06, 1.08], [0.98, 0.98], [0.8, 0.86], [0, 0.8]], 0.035), 40, { open: true, angle: 46 });
  S.lotus(11, rad, 0.06, 0.66, { m: K.rust, rim: K.brass, out: 0.05, flare: 0.09, w: 1.05, rr: 0.02 }); B.mat(K.brass); B.push().t(0, 1.04, 0).torus(1.19, 0.03).pop(); for (let i = 0; i < 22; i++) { const a = (i + 0.5) / 22 * TAU, p = (r) => [Math.sin(a) * r, 0.9, Math.cos(a) * r]; B.rivet(p(1.125), p(2), 0.034); }
  B.mat(own('#e2430c', 0.6, 0, 0.8, 'plain')); B.revolve([[1.0, 0.98], [0.6, 0.95], [0, 0.95]], 24, { open: true, wear: 0 });
  for (let i = 0; i < 22; i++) { const r = 0.94 * Math.sqrt((i + 6) / 28), a = i * 2.4; B.mat(i % 5 === 1 ? own('#ff7a1c', 0.6, 0, 0.9, 'plain') : own('#1c1410', 0.9, 0, 0, 'plain')); B.push().t(Math.sin(a) * r, 0.98, Math.cos(a) * r).ry(i).rz(i * 1.7); TW.shapes(B).slab(0.2, 0.13, 0.17, 0.045); B.pop(); }
  for (let i = 0; i < 7; i++) { const a = i / 7 * TAU + 0.45; B.push().t(Math.sin(a) * 0.86, 0.96, Math.cos(a) * 0.86); S.blaze(0.42 + (i % 2) * 0.12, 0.13, 2, S.FIRE.slice(1), { seed: i + 2 }); B.pop(); }
  for (const x of [-1, 1]) { S.horn([x * 1.08, 0.86, 0], [x * 0.75, 0.62, 0], 1.05, 0.13, S.C.bone, { to: [x * -0.45, 0.9, 0.1], curl: 0.75, band: K.brass, ridges: 7 }); }
  // two gilt ring handles, front and back
  for (const z of [-1, 1]) { B.mat(K.brass); B.push().t(0, 0.72, z * 1.09).s(1, 1, 0.6).sphere(0.12).pop(); B.push().t(0, 0.58, z * 1.16).rx(H2 - z * 0.12).torus(0.15, 0.026).pop(); }
  // the heart of fire behind the mask
  G.mat(own('#ffd980', 0.5, 0, 1.3, 'plain')); G.push().t(0, 0, -0.02).sphere(0.36).pop(); G.push().t(0, -0.55, -0.08); F.blaze(1.35, 0.5, 7, F.FIRE, { seed: 6, w: 0.34 }); G.pop();
  F.mask('oni', [0, 0.02, 0.5], 1.12, { face: own('#a8742a', 0.26, 1, 0.02, 'metal'), shade: own('#74481a', 0.34, 0.9, 0, 'metal'), lip: own('#7a1a10', 0.36, 0.2, 0, 'plain'), eye: own('#fff0b0', 0.3, 0, 1.6, 'plain'), cell: 0.043, mane: [F.FIRE[2], F.FIRE[1], F.FIRE[0]] });
  // the aureole: a gilt ring, sixteen flames all leaning one way, long and short by turns
  G.spin(0, 0, 0, 0, 0, 1, 0, 0.6); G.mat(L.brass); for (const [r, w] of [[0.9, 0.036], [0.78, 0.016]]) G.push().t(0, 0, -0.35).rx(H2).torus(r, w).pop(); for (let i = 0; i < 8; i++) { const a = i / 8 * TAU; G.push().t(Math.cos(a) * 0.84, Math.sin(a) * 0.84, -0.35).s(1, 1, 0.6).sphere(0.05).pop(); }
  for (let i = 0; i < 16; i++) { const a = i / 16 * TAU, l = i % 2 ? 0.42 : 0.68, q = (r, d) => [Math.cos(a + d) * r, Math.sin(a + d) * r, -0.35]; F.tongue([q(0.88, 0), q(0.98, 0.07), q(0.94 + l * 0.55, 0.05), q(0.92 + l * 0.82, 0.15), q(0.92 + l, 0.32)], [0.07, 0.125, 0.09, 0.045, 0], F.FIRE, { n: 6, sub: 2, flat: [0.45, 1], up: [Math.cos(a), Math.sin(a), 0] }); } G.nospin();
  out.gunY = 1.4; out.float = true; out.muzzles = [[0, -0.18, 0.9]]; out.eye = [0, 0.9, -2.0];
}
