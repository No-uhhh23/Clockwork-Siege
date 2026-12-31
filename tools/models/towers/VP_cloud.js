// A thunderhead: live billows (TW.smoke), a darker flat belly, lightning flickering inside, short bolts under it. o: r, seed, mat
(TW, B, M, o = {}) => {
  const r = o.r || 1.6, rng = window.__ksx.mulberry32(o.seed || 9), C = Math.cos, S = Math.sin, m = o.mat || '#343a4a';
  for (let i = 0; i < 6; i++) { const a = i * 1.05, d = r * 0.58; TW.smoke(B, [C(a) * d, -r * 0.08, S(a) * d], r * 0.52, m, { k: 0.55, storm: 0.8 }); }
  for (let i = 0; i < 9; i++) { const a = i * 2.4, d = r * 0.74 * Math.sqrt(i / 9), q = r * (0.56 - 0.2 * i / 9 + rng() * 0.1); TW.smoke(B, [C(a) * d, r * (0.2 - 0.16 * i / 9 + rng() * 0.08), S(a) * d], q, m, { k: 0.8, storm: i % 2 ? 0.5 : 1 }); }
  B.mat(M.glow); for (let i = 0; i < 4; i++) { const a = i * 1.7 + 0.3, d = r * 0.5, Q = [[C(a) * d, -r * 0.15, S(a) * d]]; for (let k = 1; k < 6; k++) Q.push([C(a) * d + (k % 2 ? 0.1 : -0.08) * r, -r * (0.15 + k * 0.13), S(a) * d + (rng() - 0.5) * 0.12 * r]); B.sweep(Q, (t) => 0.035 * r * (1 - t) + 0.004, { sub: 1, n: 4, wear: 0 }); }
}
