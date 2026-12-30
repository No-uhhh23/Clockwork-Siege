// Rotary Gun: six cast barrels held in the grip of four steel talons, lapped black armour with fire in its joints, a crest of blades, shell drums on
// both flanks and four burning exhausts behind.
(c, TW) => {
  const { M, head: B, gun: G, out } = c, X = window.__ks.B16, U = TW.files._guns(TW), K = X.towerKit(B, M), L = X.towerKit(G, M), W = TW.files._war(TW, B, K), Z = TW.files._war(TW, G, L), Q = TW.shapes(G), H2 = Math.PI / 2, TAU = Math.PI * 2; HD.tol *= 1.25;
  const y = U.deck(B, K, 0.98, 0.26, { ks: 0.4 }); W.thorns(12, 0.98, 0.3, 0.42, 0.13);
  W.pedestal(y, 0.32, 0.46); for (const s of [-1, 1]) { W.piston([s * 0.72, y + 0.02, 0.3], [s * 0.34, y + 0.36, 0.08], 0.07); W.piston([s * 0.72, y + 0.02, -0.4], [s * 0.34, y + 0.36, -0.12], 0.07); }
  // spent shells heaped on the deck
  B.mat(K.brass); for (let i = 0; i < 16; i++) { const a = 0.25 + i * 0.37, r = 0.7 + (i % 3) * 0.09; B.push().t(Math.sin(a) * r * (i % 2 ? 1 : -1), y + 0.05, Math.cos(a * 0.7) * 0.55 + 0.1).ry(i * 1.9).rz(H2); B.revolve([[0.03, 0], [0.034, 0.02], [0.03, 0.17], [0.024, 0.17], [0.024, 0.05]], 7, { open: true, angle: 40 }); B.pop(); }
  // the motor and its armour
  G.push().rx(H2); G.mat(L.dark); G.revolve(HD.fillet([[0, -0.9], [0.2, -0.89], [0.34, -0.8], [0.38, -0.6], [0.38, 0.1], [0, 0.1]], 0.03), 26, { angle: 44 }); G.mat(L.brass); G.push().t(0, -0.9, 0).cyl(0.1, 0.13, 0.06, 16).pop(); G.pop();
  Z.lames(4, -0.72, 0.42, 0.42, 0.44);
  Z.talons(4, 0.3, 0.45, 1.42, 0.335, 0.62, 0.27, { a0: 0.5, th: 0.075, pow: 0.6 });
  Z.crest(4, [0, 0.46, 0.28], [0, 0.42, -0.62], 0.46, 0.24, { th: 0.05 }); for (const s of [-1, 1]) Z.crest(3, [s * 0.3, 0.36, 0.1], [s * 0.3, 0.33, -0.6], 0.26, 0.16, { up: [1, -s * 0.8, 0], back: [s * 0.5, 0.2, -1], th: 0.04 });
  // shell drums, their belts running into the breech, geared to the motor
  for (const s of [-1, 1]) { Z.magazine(s * 0.68, -0.12, -0.3, 0.3, 0.26); Z.belt([[s * 0.68, 0.2, -0.2], [s * 0.62, 0.32, -0.2], [s * 0.5, 0.34, -0.2], [s * 0.38, 0.24, -0.2]], 6, { r: 0.03, len: 0.24 }); G.mat(L.dark); Q.box(s * 0.5, -0.12, -0.3, 0.16, 0.14, 0.2, 0.02); U.gear(G, L, [s * 0.52, -0.1, 0.12], [s, 0, 0.05], 0.17, 1.2);
    for (const h of [0.14, -0.16]) Z.pipe([s * 0.17, h, -0.82], [s * 0.45, 0.5, -1], 0.34, 0.06, 0.42); }
  // ---- the drum (spun by the tower): six cast barrels in brass rings, a fluted shaft
  const D = new window.__ksx.MB(), KD = X.towerKit(D, M); for (let i = 0; i < 6; i++) { const a = i / 6 * TAU; D.push().t(Math.cos(a) * 0.22, Math.sin(a) * 0.22, 0); D.rx(H2); D.mat(KD.iron); D.revolve([[0.072, 0.12], [0.066, 0.7], [0.056, 1.86], [0.07, 1.94], [0.07, 2.0], [0.04, 2.01], [0.036, 1.9]], 12, { open: true, angle: 40 }); D.mat(U.black); D.revolve([[0.037, 1.92], [0, 1.921]], 10, { open: true, wear: 0 }); D.pop(); }
  D.push().rx(H2); for (const [y, r] of [[0.58, 0.31], [1.2, 0.31], [1.82, 0.32]]) { D.mat(KD.brass); D.push().t(0, y, 0); D.revolve(HD.fillet([[r - 0.03, -0.045], [r, -0.045], [r + 0.022, 0], [r, 0.045], [r - 0.03, 0.045]], 0.01), 30, { open: true, angle: 40 }); D.pop(); D.mat(KD.dark); D.push().t(0, y, 0); D.revolve([[0, -0.03], [r - 0.02, -0.03], [r - 0.02, 0.03], [0, 0.03]], 30, { angle: 40 }); D.pop(); }
  D.mat(KD.dark); D.push().t(0, 0.95, 0).cyl(0.085, 0.085, 1.75, 12).pop(); D.mat(KD.ember); D.push().t(0, 1.86, 0); D.revolve([[0.07, 0], [0.05, 0.03], [0, 0.04]], 12, { open: true, wear: 0 }); D.pop(); D.pop();
  out.drum = D; out.drumZ = 0; out.gunY = 0.95; out.muzzles = [[0, 0, 2.05]]; out.eye = [0, 1.35, -1.7];
}
