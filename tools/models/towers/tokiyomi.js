// Void Rift: a wound torn open in the air. A heavy iron ring of scales, hooked blades crowding inward from it and thrown outward like a saw's teeth,
// violet light being dragged round and down into black, violet fire along its top.
(c, TW) => {
  HD.tol *= 1.2; const { M, head: B, gun: G, out } = c, X = window.__ks.B16, K = X.towerKit(B, M, c.tier >= 4), L = X.towerKit(G, M, c.tier >= 4), S = TW.files.spirit(TW, B, K), F = TW.files.spirit(TW, G, L), Z = TW.files._war(TW, G, L), TAU = Math.PI * 2, own = TW.own, H2 = Math.PI / 2, glow = (k, d = 1) => TW.like(M.glow, { e: M.glow[3] * k, k: d });
  const at = (a, r, z) => [Math.cos(a) * r, Math.sin(a) * r, z];
  // the ring: a thick casting, eighteen lapped scales over it, a gilt inner lip
  G.mat(L.iron); G.push().rx(H2).torus(1.0, 0.115).pop(); for (let i = 0; i < 18; i++) { const a0 = i / 18 * TAU, n = 6, rows = []; for (let j = 0; j <= 4; j++) { const t = j / 4, a = a0 + t * 0.42, h = 0.128 + 0.035 * t; rows.push(Array.from({ length: n + 1 }, (_, k) => { const b = (k / n - 0.5) * 3.7, w = 1 - 0.16 * t * Math.abs(k / n * 2 - 1); return at(a - (1 - w) * 0.5, 1.0 + Math.cos(b) * h, Math.sin(b) * h * (0.8 + 0.2 * w)); })); } G.mat(i % 2 ? L.dark : L.rust); G.sheet(n, 4, (u, v) => rows[Math.round(v * 4)][Math.round(u * n)], { angle: 50, wear: 0.6 }); }
  G.mat(L.brass); for (const z of [-0.1, 0.1]) G.push().t(0, 0, z).rx(H2).torus(0.9, 0.02).pop();
  // the dark: a funnel falling away behind, glowing arms spiralling down its wall
  const dish = (r) => -0.02 - 0.4 * Math.pow(1 - r / 0.9, 1.7); G.mat(own('#050208', 0.35, 0, 0, 'plain')); G.surf(Array.from({ length: 8 }, (_, i) => { const r = 0.9 * (1 - i / 7); return Array.from({ length: 28 }, (_, j) => at(j / 28 * TAU, r, dish(r))); }).reverse(), { close: true, two: true, wear: 0, angle: 80 });
  G.spin(0, 0, 0, 0, 0, 1, 0, -1.4); for (let k = 0; k < 7; k++) { const P = []; for (let i = 0; i <= 8; i++) { const t = i / 8, r = 0.86 - 0.72 * t; P.push(at(k / 7 * TAU + t * 2.3 + (k % 2) * 0.12, r, dish(r) + 0.03)); } F.tongue(P, [0.01, k % 2 ? 0.045 : 0.075, 0.05, 0.022, 0], [glow(0.75), glow(0.45, 0.9), glow(0.25, 0.7)], { n: 5, sub: 1, flat: [1, 0.25], up: [0, 0, 1] }); }
  G.spin(0, 0, 0, 0, 0, 1, 0, -2.6); for (let i = 0; i < 10; i++) { const r = 0.3 + (i % 5) * 0.12; G.mat(glow(0.8)); G.push().t(...at(i * 2.4, r, dish(r) + 0.07)).sphere(0.018 + (i % 3) * 0.006).pop(); } G.nospin();
  // seen from behind: six bent ribs clasped by a gilt boss hold the dark in
  for (let i = 0; i < 6; i++) { const a = i / 6 * TAU + 0.52; G.mat(L.iron); G.sweep([at(a, 0.98, -0.08), at(a + 0.08, 0.72, -0.27), at(a + 0.2, 0.4, -0.43), at(a + 0.36, 0.1, -0.5)], [0.06, 0.05, 0.045, 0.04], { sub: 3, n: 7 }); G.mat(L.brass); G.push().t(...at(a + 0.08, 0.72, -0.28)).sphere(0.062).pop(); } G.push().t(0, 0, -0.49).s(1, 1, 0.55).sphere(0.15).pop(); G.mat(glow(0.45)); G.push().t(0, 0, -0.56).s(1, 1, 0.5).sphere(0.07).pop();
  // hooked blades crowding inward, and a crown of longer ones thrown outward: a saw torn open in the air
  for (let i = 0; i < 15; i++) { const a = (i + 0.5) / 15 * TAU, l = i % 3 ? 0.26 : 0.42, q = (r, z, d = 0) => at(a + d, r, z); Z.blade([q(0.97, 0.05), q(0.97 - l * 0.4, 0.13, 0.05), q(0.97 - l * 0.8, 0.12, 0.2), q(0.97 - l * 0.9, 0.05, 0.42)], 0.16, [0, 0, 1], { m: i % 3 ? L.iron : L.dark, th: 0.05 }); }
  for (let i = 0; i < 12; i++) { const a = i / 12 * TAU, l = i % 2 ? 0.34 : 0.62, q = (r, d, z = 0) => at(a + d, r, z); Z.blade([q(1.06, 0), q(1.06 + l * 0.4, 0.06), q(1.06 + l * 0.8, 0.2), q(1.06 + l, 0.42)], i % 2 ? 0.17 : 0.24, [0, 0, 1], { th: 0.07 }); G.mat(L.brass); G.push().t(...q(1.1, 0, 0.08)).sphere(0.05).pop(); }
  // four iron clamps biting on the ring, chained to its stand; violet fire along its top
  for (let i = 0; i < 4; i++) { const a = (i + 0.5) / 4 * TAU; G.push().rz(a).t(1.02, 0, 0); G.mat(L.dark); TW.shapes(G).box(0, 0, 0, 0.32, 0.2, 0.36, 0.04); G.mat(L.brass); for (const y of [-0.06, 0.06]) G.rivet([0.03, y, 0.18], [0.03, y, 3], 0.028); G.pop(); }
  for (let i = 0; i < 7; i++) { const a = Math.PI * (0.14 + 0.72 * i / 6); TW.flame(G, at(a, 1.05, 0), [Math.cos(a) * 0.5, 1, 0], 0.7 + 0.25 * (i % 2), 0.19, M.glow); }
  // the stand: an iron stem forking to grip the ring from behind
  B.mat(K.iron); B.revolve(HD.fillet([[0.3, 0.1], [0.2, 0.2], [0.12, 0.34], [0.1, 0.5], [0, 0.5]], 0.03), 16, { open: true, angle: 48 }); void S;
  out.gunY = 1.6; out.float = true; out.muzzles = [[0, 0, 0.2]]; out.eye = [0, 1.0, -2.1];
}
