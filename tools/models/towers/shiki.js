// Dark Sanctum: a black star with violet cracks, held over a basin by four iron talons; before it a pale hannya mask with gilt horns and black hair;
// blades of dark light circle them.
(c, TW) => {
  const { M, head: B, gun: G, out } = c, X = window.__ks.B16, K = X.towerKit(B, M), L = X.towerKit(G, M), S = TW.files.spirit(TW, B, K), F = TW.files.spirit(TW, G, L), TAU = Math.PI * 2, own = TW.own, glow = (k) => TW.like(M.glow, { e: M.glow[3] * k });
  const rad = (y) => 0.32 + 0.6 * Math.pow(Math.max(0, Math.min(1, (y - 0.08) / 0.5)), 0.7);
  B.mat(K.iron); B.revolve(HD.fillet([[0.28, 0.06], [0.46, 0.14], [0.68, 0.3], [0.86, 0.46], [0.92, 0.56], [0.88, 0.6], [0.78, 0.54], [0.5, 0.42], [0, 0.4]], 0.03), 32, { open: true, angle: 46 }); S.lotus(10, rad, 0.08, 0.52, { m: K.dark, rim: K.brass, out: 0.05, flare: 0.06, w: 1.05, rr: 0.016 }); B.mat(K.brass); B.push().t(0, 0.585, 0).torus(0.9, 0.024).pop();
  // black water in the basin, a slow whirl of violet in it
  B.mat(own('#0b0712', 0.08, 0.2, 0, 'plain')); B.revolve([[0.8, 0.53], [0, 0.53]], 26, { open: true, wear: 0 }); B.spin(0, 0, 0, 0, 1, 0, 0, 0.6); for (let k = 0; k < 3; k++) { const P = []; for (let i = 0; i <= 9; i++) { const t = i / 9, a = k * TAU / 3 + t * 3.4; P.push([Math.cos(a) * (0.72 - t * 0.6), 0.535, Math.sin(a) * (0.72 - t * 0.6)]); } S.tongue(P, [0, 0.045, 0.035, 0], glow(0.4), { n: 6, flat: [1, 0.25], up: [0, 1, 0], sub: 3 }); } B.nospin();
  // the talons: knuckled, hooked in over the star
  for (let i = 0; i < 4; i++) { const a = i / 4 * TAU + Math.PI / 4, s = Math.sin(a), q = Math.cos(a), at = (r, y) => [s * r, y, q * r]; B.mat(K.dark); B.sweep([at(0.84, 0.5), at(0.98, 0.78), at(0.93, 1.06)], [0.085, 0.066, 0.06], { sub: 4, n: 8 }); B.mat(K.brass); B.push().t(...at(0.93, 1.07)).sphere(0.08).pop(); B.mat(K.spike); B.sweep([at(0.93, 1.08), at(0.86, 1.34), at(0.66, 1.52), at(0.5, 1.53)], [0.062, 0.052, 0.03, 0.002], { sub: 4, n: 8 }); }
  // the star: polished black, split by glowing cracks, thorns of the same glass
  const z0 = -0.2, night = own('#0a0612', 0.1, 0.5, 0, 'plain'); G.mat(night); G.push().t(0, 0, z0).sphere(0.4).pop();
  const on = (a, e, r) => [Math.cos(e) * Math.sin(a) * r, Math.sin(e) * r, z0 + Math.cos(e) * Math.cos(a) * r]; for (let k = 0; k < 7; k++) { const a0 = k * 0.9 + 0.4, P = []; for (let i = 0; i <= 5; i++) P.push(on(a0 + (i % 2 ? 0.13 : -0.13) + i * 0.09, -1.15 + i * 0.46, 0.4)); F.tongue(P, [0, 0.02, 0.026, 0.02, 0], glow(0.7), { n: 6, sub: 4, up: on(a0, 0, 1) }); }
  for (let i = 0; i < 12; i++) { const y = 1 - (i + 0.5) / 6, e = Math.asin(y), a = i * 2.4 + 1.2; if (Math.cos(e) * Math.cos(a) > 0.45) continue; const p = on(a, e, 0.38), q = on(a, e, 0.62); G.mat(night); G.sweep([p, on(a + 0.05, e + 0.05, 0.5), on(a + 0.16, e + 0.12, 0.63)], [0.06, 0.03, 0.002], { sub: 4, n: 9 }); }
  F.mask('hannya', [0, 0.02, 0.26], 0.98, { face: own('#a89470', 0.36, 0, 0, 'plain'), shade: own('#7e6846', 0.42, 0, 0, 'plain'), lip: own('#8e1a18', 0.32, 0, 0, 'plain'), eye: own('#c070ff', 0.3, 0, 1.6, 'plain') });
  // sickles of dark light
  G.spin(0, 0, 0, 0, 1, 0, 0, 1.8); for (let k = 0; k < 3; k++) { const P = []; G.push().t(0, 0, z0).ry(k / 3 * TAU).rz((k - 1) * 0.45); for (let i = 0; i <= 12; i++) { const a = i / 12 * Math.PI * 0.72; P.push([Math.cos(a) * 0.88, 0, Math.sin(a) * 0.88]); } F.tongue(P, [0, 0.035, 0.065, 0.05, 0.02, 0], [glow(0.35), glow(0.5), glow(0.75)], { n: 8, sub: 3, flat: [1, 0.3], up: [0, 1, 0] }); G.pop(); } G.nospin();
  out.gunY = 1.45; out.float = true; out.muzzles = [[0, -0.1, 0.65]]; out.eye = [0, 0.85, -1.7];
}
