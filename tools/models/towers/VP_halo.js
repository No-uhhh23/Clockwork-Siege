// A temple halo turning behind the head: a broad gilt ring with a glowing inner band, long and short rays, jewels. o: r, rate, spokes, mat
(TW, B, M, o = {}) => {
  const r = o.r || 1.6, sp = o.spokes || 12, m = o.mat || M.metal, C = Math.cos, S = Math.sin, TAU = Math.PI * 2, t = Math.max(0.05, r * 0.05), n = 40; B.spin(0, 0, 0, 0, 0, 1, 0, o.rate ?? 0.6);
  B.push().rx(Math.PI / 2); B.mat(m); B.revolve([[r * 0.9, -t * 0.7], [r * 0.9, t * 0.7], [r * 0.94, t], [r * 1.0, t * 0.55], [r * 1.05, t], [r * 1.09, t * 0.6], [r * 1.09, -t * 0.6], [r * 1.05, -t], [r * 0.94, -t], [r * 0.9, -t * 0.7]].reverse(), n, { open: true, angle: 35 }); B.mat(TW.like(M.glowSoft, { k: 1 })); B.torus(r * 0.84, t * 0.42); B.pop();
  B.mat(m); for (let i = 0; i < sp; i++) { const a = i / sp * TAU, l = r * (i % 2 ? 0.24 : 0.44), w = r * 0.05 + 0.02, rows = []; for (const [v, k] of [[0, 0.7], [0.3, 1], [0.7, 0.55], [1, 0.03]]) { const d = r * 1.07 + l * v; rows.push([[-w * k, 0], [0, t * 0.75 * k], [w * k, 0], [0, -t * 0.75 * k]].map(([x, z]) => [C(a) * d - S(a) * x, S(a) * d + C(a) * x, z])); } B.surf(rows, { close: true, angle: 20, wear: 0.6 }); }
  for (let i = 0; i < sp; i++) { const a = (i + 0.5) / sp * TAU, d = r * 0.995; B.mat(i % 3 ? m : TW.like(M.glow, { e: M.glow[3] * 0.6 })); for (const s of [1, -1]) B.push().t(C(a) * d, S(a) * d, s * t * 0.6).s(1, 1, 0.6).sphere(t * 0.6, 0).pop(); }
  // arabesques tying the glowing band to the ring
  B.mat(m); for (let i = 0; i < 6; i++) { const a = i / 6 * TAU, P = []; for (let k = 0; k <= 6; k++) { const q = k / 6, b = a + q * 0.7, d = r * (0.92 - 0.2 * S(q * Math.PI)); P.push([C(b) * d, S(b) * d, 0]); } B.sweep(P, t * 0.32, { sub: 1, n: 5 }); } B.nospin();
}
