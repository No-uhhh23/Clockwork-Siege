// Vow of Koan: spoils of the 1281 fleet: a bomb rack, an anchor, a warship's mast with its battened sail.
(k, TW) => {
  const { M, head: B, base: D } = k, U = TW.files._guns(TW), { at, VP } = U, H2 = Math.PI / 2, TAU = Math.PI * 2;
  const DT = TW.shapes(D), H = TW.H; at(B, 0, 0.6, -1.0, () => VP.bombRack(B, M, { n: 8 }));
  D.push().t(0, 1.0, -2.3); D.mat(H.woodD); DT.log([0, -0.9, 0], [0, 4.4, 0], 0.1, 0.06, { n: 10, end: H.end }); D.mat(M.metal); D.push().t(0, 4.42, 0); D.revolve([[0.06, 0], [0.09, 0.05], [0.04, 0.12], [0.05, 0.2], [0, 0.34]], 10, { open: true, angle: 50 }); D.pop(); for (const y of [0.4, 1.6, 4.1]) DT.lash([0, y, 0], [0, 1, 0], 0.1, 4, 0.026, H.rope);
  // the junk sail: five panels between bamboo battens, bellied by the wind, its trailing edge torn
  { const n = 5, at2 = (u, v) => { const w = 1.3 - 0.34 * v, y = 1.78 + v * 2.2 + u * 0.2 * v, b = Math.sin(u * Math.PI) * 0.22 + 0.05 * Math.sin(v * n * Math.PI * 2 - 1); return [b, y, -0.14 + u * w - (u > 0.98 ? 0.05 * Math.abs(Math.sin(v * 23)) : 0)]; }; D.mat(M.cloth); D.sheet(8, 20, at2); D.mat(H.woodL); for (let i = 0; i <= n; i++) { const v = i / n; D.sweep([-0.04, 0.25, 0.5, 0.75, 1.03].map(u => { const p = at2(Math.min(1, Math.max(0, u)), v); return [p[0] + 0.03, p[1], p[2] + (u > 1 ? 0.05 : u < 0 ? -0.05 : 0)]; }), i % n ? 0.022 : 0.036, { sub: 2, n: 6 }); } D.mat(H.rope); for (let i = 0; i <= n; i += 1) { const p = at2(1, i / n); D.sweep([p, [0.12, 1.2 + i * 0.12, 1.1], [0, 0.5, 0.2]], 0.011, { sub: 2, n: 4 }); }
    D.mat(M.metal); const c = at2(0.5, 0.5); D.push().t(c[0] + 0.03, c[1], c[2]).rz(H2).torus(0.3, 0.035).pop(); for (let i = 0; i < 3; i++) { const a = i / 3 * TAU; D.sweep([0, 0.6, 1.2, 1.8].map((e, j) => [c[0] + 0.035, c[1] + Math.cos(a + e) * (0.06 + j * 0.055), c[2] + Math.sin(a + e) * (0.06 + j * 0.055)]), [0.055, 0.045, 0.03, 0.005], { sub: 2, n: 6 }); } } D.pop();
  at(D, 2.4, 0.9, 1.0, () => VP.anchor(D, M, { s: 1.2 }));
}
