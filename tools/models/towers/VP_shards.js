// Clusters of crystal breaking out of the ground: leaning polished crystals with round points, small ones round a tall one, rubble at the root
(TW, B, M, o = {}) => {
  const n = o.n || 8, r = o.r || 2.4, rng = window.__ksx.mulberry32(o.seed || 7), rr = window.__ksx.mulberry32(91), g = M.glow, hot = TW.like(g, { e: g[3] * 0.085, r: 0.12 }), m0 = o.mat || TW.own('#17131c', 0.14, 0.3, 0, 'plain'), m = Object.assign(m0.slice(), { slot: m0.slot, cls: m0.cls ?? 'plain' }); m[3] = Math.min(m[3] || 0, 0.18);
  let mt = m; const prism = (w, h, lx, lz, rot) => { B.push().ry(rot); const c = Math.cos(rot), q = Math.sin(rot), X = lx * c - lz * q, Z = lx * q + lz * c; TW.gem(B, [[w * 0.75, -0.1], [w, h * 0.3], [w * 0.88, h * 0.66], [w * 0.42, h * 0.92], [0, h]], { n: 12, sub: 2, lobe: 0.07, mats: [TW.dim(mt, 0.5), mt, mt], at: (p) => [p[0] + X * p[1], p[1], p[2] + Z * p[1]] }); B.pop(); };
  for (let i = 0; i < n; i++) { const a = i / n * Math.PI * 2 + rng() * 0.4, h = 0.6 + rng() * 1.2; B.push().t(Math.cos(a) * r, 0, Math.sin(a) * r); const main = i % 3 === 0 ? hot : m, ox = Math.cos(a), oz = Math.sin(a);
    mt = main; prism(0.15 + h * 0.055, h * 0.95, ox * 0.36, oz * 0.36, rr() * 6);
    for (let k = 0; k < 4; k++) { const b = rr() * 6.28, d = 0.16 + rr() * 0.12, hh = h * (0.28 + rr() * 0.34); mt = k === 1 ? hot : m; B.push().t(Math.cos(b) * d, 0, Math.sin(b) * d); prism(0.07 + hh * 0.07, hh, Math.cos(b) * 0.55 + ox * 0.15, Math.sin(b) * 0.55 + oz * 0.15, rr() * 6); B.pop(); }
    B.pop(); }
}
