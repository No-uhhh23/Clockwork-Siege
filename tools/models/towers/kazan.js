// Vow of the Volcano: the fire god's bowl has grown into a mountain. Split black rock climbs round it to a broken crater rim, lava wells through the
// cracks and runs over the lip; veins of fire and shards of rock below, as V6.2 had them.
(k, TW) => {
  HD.tol *= 1.3; const { VP, vAt, TAU, mulberry32, lerp } = window.__ksx, B = k.head, S = TW.files.spirit(TW, B, {}), own = TW.own, rn = mulberry32(12), n = 40, m = 9, rock = own('#4a3e3a', 0.92, 0, 0, 'stone'), rockL = own('#6e5a50', 0.92, 0, 0, 'stone'), lava = own('#ff6a14', 0.5, 0, 0.95, 'plain');
  // rock: buttresses and gullies, the crater rim torn into teeth; the outside only just clears the bowl
  const but = Array.from({ length: n }, (_, j) => { const a = j / n * TAU; return 0.5 + 0.5 * Math.sin(a * 7 + 0.6 * Math.sin(a * 3)); }), rim = Array.from({ length: n }, () => rn()), J = Array.from({ length: n * m }, () => rn() - 0.5);
  const P = (i, j, dr = 0) => { j = (j + n) % n; const t = i / (m - 1), a = j / n * TAU, top = 1.06 + rim[j] * 0.16 + but[j] * 0.1, r = lerp(0.55, 1.4, Math.pow(t, 0.62)) + but[j] * 0.15 * Math.sin(Math.PI * Math.min(1, t + 0.15)) + J[i * n + j] * 0.07 + dr; return [Math.sin(a) * r, lerp(-0.22, top, t) + J[((i * 7 + 3) % m) * n + j] * 0.05, Math.cos(a) * r]; };
  const rows = Array.from({ length: m }, (_, i) => Array.from({ length: n }, (_, j) => P(i, j))); rows.push(Array.from({ length: n }, (_, j) => { const p = P(m - 1, j, -0.13); p[1] -= 0.09; return p; })); rows.unshift(rows[0].map(() => [0, -0.2, 0])); B.mat(rock); B.surf(rows.reverse(), { close: true, open: true, angle: 34, wear: 0.9, col: (i) => J[i % (n * m)] > 0.28 ? rockL : null });
  // lava in seven gullies, spilling from the rim in thick tongues
  for (let g = 0; g < 7; g++) { const j = Math.round((g / 7 * TAU + 3 * Math.PI / 14) / TAU * n), l = 3 + (g * 3) % 4, pts = []; { const p = P(m - 1, j, -0.1); pts.push(p); } for (let i = m - 1; i >= m - 1 - l; i--) pts.push(P(i, j + ((i + g) % 3 === 0 ? 1 : 0), 0.0)); S.tongue(pts, [0.06, 0.11, 0.1, 0.075, 0.06, 0.05, 0.065, 0], [S.FIRE[0], S.FIRE[1], S.FIRE[2], S.FIRE[3]], { n: 6, sub: 2, flat: [1.1, 0.6] }); }
  for (let i = 0; i < 12; i++) { const a = i * 2.4, r = 1.28 + rn() * 0.12; B.mat(i % 3 ? rock : lava); B.push().t(Math.sin(a) * r, 1.06 + rn() * 0.1, Math.cos(a) * r).ry(i).rz(i * 1.3); TW.shapes(B).slab(0.16, 0.13, 0.14, 0.04); B.pop(); }
  vAt(k.base, 0, 0.6, 0, () => VP.veins(k.base, k.M, { n: 14, r: 2.3, h: 2.6, y0: 0.6 })); vAt(k.base, 0, 0.9, 0, () => VP.shards(k.base, k.M, { n: 9, r: 2.7 }));
}
