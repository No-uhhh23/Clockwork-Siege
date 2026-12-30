// Thunder Drums: a ring of eight lacquered war drums on a gilt hoop turning round a ball of storm; the storm is held in a cage of two crossed, three-pronged
// thunderbolts of black iron and spits lightning at the drums.
(c, TW) => {
  HD.tol *= 1.4; const { M, head: B, gun: G, out } = c, X = window.__ks.B16, K = X.towerKit(B, M, c.tier >= 4), L = X.towerKit(G, M, c.tier >= 4), F = TW.files.spirit(TW, G, L), Z = TW.files._war(TW, G, L), TAU = Math.PI * 2, own = TW.own, H2 = Math.PI / 2;
  const gold = own('#a5742a', 0.3, 1, 0, 'metal'), skin = own('#b0a07e', 0.7, 0, 0, 'plain'), ink = own('#16100e', 0.6, 0, 0, 'plain');
  B.push().t(0, 0.9, 0); B.spin(0, 0, 0, 0, 1, 0, 0, 0.9);
  for (let i = 0; i < 8; i++) { const a = i / 8 * TAU; B.push().t(Math.cos(a) * 1.2, 0, Math.sin(a) * 1.2).ry(-a).rz(H2);
    B.mat(TW.like(M.lac, { r: 0.28 })); B.revolve([[0.265, -0.16], [0.315, -0.08], [0.33, 0], [0.315, 0.08], [0.265, 0.16]], 16, { open: true, wear: 0.3 });
    for (const y of [-1, 1]) { B.push(); if (y < 0) B.rx(Math.PI); B.mat(skin); B.revolve([[0.292, 0.12], [0.288, 0.165], [0.262, 0.182], [0, 0.186]], 16, { open: true, wear: 0.3 }); B.mat(gold); B.push().t(0, 0.115, 0).torus(0.297, 0.018).pop(); for (let k = 0; k < 6; k++) { const t = k / 6 * TAU, p = (r) => [Math.cos(t) * r, 0.146, Math.sin(t) * r]; B.rivet(p(0.288), p(2), 0.02); } B.pop(); }
    // the whorl of three on the face that looks out (the drum lies with +Y inward)
    B.mat(ink); B.push().t(0, -0.189, 0); B.torus(0.2, 0.009); for (let k = 0; k < 3; k++) { const P = [0, 0.33, 0.66, 1].map(e => { const t = k / 3 * TAU + e * 1.9, r = 0.085 + e * 0.075; return [Math.cos(t) * r, 0, Math.sin(t) * r]; }); B.sweep(P, [0.052, 0.042, 0.022, 0.002], { sub: 2, n: 6, flat: [1, 0.2], up: [0, 1, 0], wear: 0 }); } B.pop(); B.pop();
    // the clasp between two drums
    const b = a + TAU / 16; B.mat(gold); B.push().t(Math.cos(b) * 1.2, 0, Math.sin(b) * 1.2).s(1, 1.3, 1).sphere(0.072).pop(); B.mat(TW.like(M.glow, { e: M.glow[3] * 0.5 })); B.push().t(Math.cos(b) * 1.27, 0, Math.sin(b) * 1.27).sphere(0.036).pop(); }
  B.mat(gold); for (const y of [-0.05, 0.05]) B.push().t(0, y, 0).torus(1.2, 0.026).pop(); B.nospin(); B.pop();
  // the storm: a dark blue ball, bright veins over it, bolts leaping out
  const deep = own('#1d3f86', 0.3, 0, 0.5, 'plain'), hot = own('#bfe9ff', 0.4, 0, 1.2, 'plain'); G.mat(deep); G.push().sphere(0.34).pop();
  G.spin(0, 0, 0, 0, 1, 0.3, 0, 1.5); for (let k = 0; k < 7; k++) { const P = []; for (let i = 0; i <= 6; i++) { const e = -1.2 + i * 0.4, a = k * 0.9 + (i % 2 ? 0.16 : -0.16); P.push([Math.cos(e) * Math.cos(a) * 0.35, Math.sin(e) * 0.35, Math.cos(e) * Math.sin(a) * 0.35]); } G.mat(hot); G.sweep(P, 0.014, { sub: 1, n: 4, wear: 0 }); }
  G.spin(0, 0, 0, 0, 1, 0, 0, -0.7); for (let i = 0; i < 6; i++) { const a = i / 6 * TAU; F.zigzag([Math.cos(a) * 0.3, -0.05, Math.sin(a) * 0.3 - 0.05], [Math.cos(a + 0.2) * 1.0, -0.62 + (i % 2) * 0.35, Math.sin(a + 0.2) * 1.0], 6, 0.08, 0.026, hot, i + 3); } G.nospin();
  // the thunderbolts: iron hafts through the storm, prongs closing on its light at both ends, all bound by a toothed ring
  for (const [rz, rx] of [[0, H2], [0, 0], [H2, 0]]) for (const e of [1, -1]) { G.push().rx(rx).rz(rz); if (e < 0) G.rx(Math.PI); G.mat(L.brass); G.revolve(HD.fillet([[0.05, 0.3], [0.13, 0.36], [0.07, 0.42], [0.12, 0.47], [0.04, 0.52]], 0.01), 14, { open: true, angle: 44 }); for (let i = 0; i < 4; i++) { const a = i / 4 * TAU + 0.4, q = (r, h) => [Math.cos(a) * r, h, Math.sin(a) * r]; Z.blade([q(0.07, 0.46), q(0.24, 0.58), q(0.2, 0.84), q(0.02, 1.02)], 0.1, [-Math.sin(a), 0, Math.cos(a)], { m: L.dark, th: 0.05 }); } G.mat(hot); G.push().t(0, 0.7, 0).sphere(0.075).pop(); G.pop(); }
  G.mat(L.iron); for (const r of [0, H2]) G.push().rz(r).torus(0.42, 0.04).pop(); G.mat(L.brass); for (let i = 0; i < 12; i++) { const a = i / 12 * TAU; G.push().t(Math.cos(a) * 0.45, 0, Math.sin(a) * 0.45).sphere(0.03).pop(); }
  out.gunY = 1.8; out.float = true; out.muzzles = [[0, -0.15, 0.8]]; out.eye = [0, 0.6, -2.1];
}
