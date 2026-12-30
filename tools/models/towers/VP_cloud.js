// A thunderhead: soft billows joined in one shape, a flat dark belly, lightning crackling round it, short bolts under it. o: r, seed, mat
(TW, B, M, o = {}) => {
  const r = o.r || 1.6, rng = window.__ksx.mulberry32(o.seed || 9), P = [], C = Math.cos, S = Math.sin; for (let i = 0; i < 11; i++) { const a = i * 2.4, d = r * 0.8 * Math.sqrt(i / 11), q = r * (0.42 - 0.17 * i / 11 + rng() * 0.1); P.push({ b: [[C(a) * d, (rng() - 0.3) * r * 0.2, S(a) * d], [q, q * 0.74, q]], k: r * 0.08 }); } P.push({ b: [[0, 0, 0], [r * 0.85, r * 0.2, r * 0.85]], k: r * 0.12 });
  B.mat(o.mat ? Object.assign(o.mat.slice(), { cls: 'cloth' }) : TW.own('#343a4a', 0.95, 0, 0, 'cloth')); B.sculpt(P, { cell: r * 0.13, wear: 0 }); 
  // cracks of lightning run round its flanks (spirals here looked like a pair of eyes)
  B.mat(M.glow); for (let i = 0; i < 7; i++) { const a = i / 7 * 6.283 + 0.3, Q = []; for (let k = 0; k <= 6; k++) { const b = a + (k - 3) * 0.115, R = r * (0.99 + 0.03 * (k % 2)); Q.push([C(b) * R, (k % 2 ? 0.07 : -0.06) * r - (k - 3) * 0.035 * r, S(b) * R]); } B.sweep(Q, (t) => 0.02 * r * S(Math.PI * Math.min(1, 0.1 + t * 0.88)) + 0.003, { sub: 1, n: 4, wear: 0 }); }
  B.mat(M.glow); for (let i = 0; i < 4; i++) { const a = i * 1.7 + 0.3, d = r * 0.5, Q = [[C(a) * d, -r * 0.15, S(a) * d]]; for (let k = 1; k < 6; k++) Q.push([C(a) * d + (k % 2 ? 0.1 : -0.08) * r, -r * (0.15 + k * 0.13), S(a) * d + (rng() - 0.5) * 0.12 * r]); B.sweep(Q, (t) => 0.035 * r * (1 - t) + 0.004, { sub: 1, n: 4, wear: 0 }); }
}
