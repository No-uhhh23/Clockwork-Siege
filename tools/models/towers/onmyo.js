// Spirit Shrine: a modest spirit light, a pale heart in a veil of drifting wisps, four paper wards on a straw cord circling it.
(c, TW) => {
  const { M, gun: B, out } = c, T = TW.shapes(B), H = TW.H, TAU = Math.PI * 2, g = M.glow; void T;
  B.mat(TW.like(g, { e: g[3] * 0.34, k: 0.8 })); B.push().sphere(0.3, 2).pop(); B.mat(TW.own('#ffffff', 0.4, 0, g[3] * 0.8)); B.push().t(0, 0.02, 0.0).sphere(0.17, 1).pop();
  // three wisps wound round the heart, turning
  for (let k = 0; k < 3; k++) { B.spin(0, 0, 0, 0, 1, k === 1 ? 0.35 : -0.2, 0, k % 2 ? -1.1 : 0.8); B.mat(TW.like(g, { e: g[3] * (0.75 + 0.2 * k), k: 1 })); const a0 = k * 2.1, P = [], n = 14; for (let i = 0; i <= n; i++) { const t = i / n, a = a0 + t * 4.4, r = 0.35 + 0.06 * Math.sin(t * Math.PI); P.push([Math.cos(a) * r, (t - 0.5) * 0.5 + 0.05 * Math.sin(a * 2), Math.sin(a) * r]); } B.sweep(P, (t) => 0.004 + 0.036 * Math.sin(Math.PI * Math.min(1, t * 1.25)) * (1 - t * 0.5), { sub: 1, n: 6, wear: 0 }); }
  // the wards on their cord
  B.spin(0, 0, 0, 0, 1, 0.1, 0, 0.9); B.mat(H.rope); { const P = []; for (let i = 0; i < 32; i++) { const a = i / 32 * TAU; P.push([Math.cos(a) * 0.62, Math.sin(a * 2) * 0.05, Math.sin(a) * 0.62]); } B.sweep(P, 0.013, { sub: 1, n: 5, loop: true }); }
  for (let i = 0; i < 4; i++) { const a = i / 4 * TAU, x = Math.cos(a), z = Math.sin(a), y0 = Math.sin(a * 2) * 0.05; const at = (u, v, d) => [x * (0.64 + d) - z * u, y0 + v, z * (0.64 + d) + x * u]; const bow = (v) => 0.05 * Math.pow((0.06 - v) / 0.36, 2);
    B.mat(H.paper); B.surf([0.06, -0.06, -0.18, -0.3].map(v => [-0.075, 0, 0.075].map(u => at(u, v, bow(v)))), { two: true, wear: 0, angle: 60 });
    B.mat(TW.own('#8a1c12', 0.9, 0, 0.12)); for (const [u0, v0, u1, v1, w] of [[0, 0.02, 0, -0.25, 0.014], [-0.045, -0.04, 0.045, -0.055, 0.011], [-0.04, -0.12, 0.04, -0.13, 0.011], [-0.045, -0.2, 0.045, -0.2, 0.011]]) for (const s of [1, -1]) B.sweep([0, 0.5, 1].map(t => { const u = u0 + (u1 - u0) * t, v = v0 + (v1 - v0) * t; return at(u, v, bow(v) + s * 0.004); }), [w, w * 0.8, w * 0.4], { sub: 1, n: 4, flat: [1, 0.4] });
    B.mat(H.rope); B.push().t(...at(0, 0.03, 0.0)).sphere(0.024).pop(); }
  B.nospin(); out.gunY = 0.85; out.float = true; out.muzzles = [[0, 0, 0.35]]; out.eye = [0, 0.85, -1.6];
}
