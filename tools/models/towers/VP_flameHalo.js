// The wheel of fire behind a wrathful god: a gilt ring, live flames all round it. o: r, n
(TW, B, M, o = {}) => {
  const r = o.r || 1.8, n = o.n || 18, g = M.glow, C = Math.cos, S = Math.sin, TAU = Math.PI * 2; B.mat(M.metal); B.push().rx(Math.PI / 2); B.revolve([[r * 0.93, 0], [r * 0.96, 0.07], [r * 1.04, 0.05], [r * 1.07, 0], [r * 1.04, -0.05], [r * 0.96, -0.07], [r * 0.93, 0]].reverse(), 40, { open: true, angle: 40 }); B.pop();
  for (let i = 0; i < n; i++) { const a = i / n * TAU, len = r * (0.55 + 0.22 * ((i * 7) % 3)); TW.flame(B, [C(a) * r * 0.97, S(a) * r * 0.97, 0], [C(a + 0.35), S(a + 0.35), 0], len, r * 0.17, g, { lift: 0.45 }); }   // live flames all round it, blown one way
}
