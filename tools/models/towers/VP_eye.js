// A caged fire (it took the place of V6.2's watching eye: no eyes on towers): a ball of the tower's own light behind iron ribs, five hooked claws closing
// over it, a flame out of the top. o.r: about 3 r wide
(TW, B, M, o = {}) => {
  const r = o.r || 0.5, g = M.glow, K = window.__ks.B16.towerKit(B, M), W = TW.files._war(TW, B, K), TAU = Math.PI * 2; B.push().s(r);
  W.core(0.62, TW.like(g, { e: g[3] * 0.55 }), { ribs: 6, bands: [0], fire: 1.7, c: g });
  B.mat(K.dark); B.revolve(HD.fillet([[0, -1.15], [0.16, -1.0], [0.42, -0.78], [0.62, -0.55], [0.5, -0.48], [0, -0.48]], 0.03), 18, { angle: 44 }); B.mat(K.brass); B.push().t(0, -0.56, 0).torus(0.6, 0.05).pop();
  for (let i = 0; i < 5; i++) { const a = (i + 0.5) / 5 * TAU, s = Math.sin(a), c = Math.cos(a), q = (d, h) => [s * d, h, c * d]; W.blade([q(0.5, -0.62), q(1.15, -0.35), q(1.25, 0.45), q(0.72, 1.15)], 0.4, [c, 0, -s], { m: i % 2 ? K.iron : K.dark, th: 0.12, base: 0.8 }); }
  B.pop();
}
