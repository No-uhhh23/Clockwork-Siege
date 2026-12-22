// A ring of stacked charred logs with embers between and flames licking up. o: r
(TW, B, M, o = {}) => {
  const r = o.r || 2.4, T = TW.shapes(B), g = M.glow, ch = TW.own('#2a1e16', 0.95, 0, 0, 'wood'), hot = TW.own('#ffd27a', 0.5, 0, (g[3] || 3) * 0.9); for (let i = 0; i < 14; i++) { const a = i / 14 * Math.PI * 2, y = 0.15 + (i % 2) * 0.22; B.push().t(Math.cos(a) * r, 0, Math.sin(a) * r).ry(-a + (i % 2 ? 0.5 : -0.35)); B.mat(ch); T.log([0, y, -0.68], [0, y + 0.05, 0.68], 0.14, 0.12, { n: 8, end: TW.like(g, { e: g[3] * 0.25, k: 0.6 }), rough: 0.14 }); B.pop(); }
  for (let i = 0; i < 9; i++) { const a = i / 9 * Math.PI * 2 + 0.2; B.push().t(Math.cos(a) * r, 0, Math.sin(a) * r); T.fire(0, 0.3, 0, 0.6 + 0.25 * (i % 3), TW.like(g, { e: g[3] * 0.8 }), i % 2 ? hot : null); B.pop(); }
}
