// Clusters of crystal breaking out of the ground: leaning six-sided prisms with cut points, small ones round a tall one, rubble at the root
(TW, B, M, o = {}) => {
  const n = o.n || 8, r = o.r || 2.4, rng = window.__ksx.mulberry32(o.seed || 7), rr = window.__ksx.mulberry32(91), g = M.glow, hot = TW.like(g, { e: g[3] * 0.45, r: 0.12 }), m0 = o.mat || TW.own('#17131c', 0.14, 0.3, 0, 'plain'), m = Object.assign(m0.slice(), { slot: m0.slot, cls: m0.cls ?? 'plain' }); m[3] = Math.min(m[3] || 0, 0.5);
  const prism = (w, h, lx, lz, rot) => { const k = 6, row = (s, y, f = 0) => Array.from({ length: k }, (_, i) => { const a = rot + i / k * Math.PI * 2, q = s * (i % 2 ? 0.86 : 1.08); return [Math.cos(a) * q + lx * y, y + f * Math.cos(a), Math.sin(a) * q + lz * y]; }); B.surf([row(w * 0.75, -0.1), row(w, h * 0.3), row(w * 0.92, h * 0.72, w * 0.35), row(w * 0.1, h)].reverse(), { close: true, angle: 12, wear: 0.8 }); };
  for (let i = 0; i < n; i++) { const a = i / n * Math.PI * 2 + rng() * 0.4, h = 0.6 + rng() * 1.2; B.push().t(Math.cos(a) * r, 0, Math.sin(a) * r); const main = i % 3 === 0 ? hot : m, ox = Math.cos(a), oz = Math.sin(a);
    B.mat(main); prism(0.15 + h * 0.055, h * 0.95, ox * 0.36, oz * 0.36, rr() * 6);
    for (let k = 0; k < 4; k++) { const b = rr() * 6.28, d = 0.16 + rr() * 0.12, hh = h * (0.28 + rr() * 0.34); B.mat(k === 1 ? hot : m); B.push().t(Math.cos(b) * d, 0, Math.sin(b) * d); prism(0.07 + hh * 0.07, hh, Math.cos(b) * 0.55 + ox * 0.15, Math.sin(b) * 0.55 + oz * 0.15, rr() * 6); B.pop(); }
    B.pop(); }
}
