// War crests, facing +z (they took the place of V6.2's carved masks: Noah wants no faces on any tower). o: s, kind oni / fox / guardian / tengu, mat.
// oni: a spiked round shield with cleavers crossed behind it; fox: nine hooked claws fanned over a caged fire; guardian: a gilt wheel of thunderbolts;
// tengu: a fan of feather-shaped blades behind a cog. About 1.1 wide and 1.2 tall at s = 1.
(TW, B, M, o = {}) => {
  const s = o.s || 1, kind = o.kind || 'oni', K = window.__ks.B16.towerKit(B, M), W = TW.files._war(TW, B, K), TAU = Math.PI * 2, H2 = Math.PI / 2, C = Math.cos, S = Math.sin, g = M.glow, glow = (k) => TW.like(g, { e: g[3] * k }), p = (r, a, z) => [S(a) * r, C(a) * r, z];
  B.push().s(s);
  if (kind === 'oni') {
    for (const q of [-1, 1]) { W.blade([[q * 0.5, -0.62, -0.1], [q * 0.05, -0.05, -0.12], [-q * 0.42, 0.52, -0.12], [-q * 0.6, 0.98, -0.1]], 0.27, [0, 0, 1], { th: 0.05, base: 0.45, pow: 0.45 }); B.mat(M.cloth); B.sweep([[q * 0.48, -0.6, -0.1], [q * 0.62, -0.8, -0.1]], 0.05, { sub: 1, n: 7 }); B.mat(K.brass); B.push().t(q * 0.64, -0.83, -0.1).sphere(0.07).pop(); }
    B.push().rx(H2); B.mat(TW.like(M.lac, { k: 0.75, r: 0.36 })); B.revolve([[0.5, -0.02], [0.4, 0.12], [0.22, 0.2], [0, 0.22]], 32, { open: true, angle: 50 }); B.mat(K.dark); B.revolve([[0, -0.06], [0.5, -0.04]], 28, { open: true, angle: 40 }); B.mat(K.iron); B.revolve(HD.fillet([[0.44, -0.05], [0.56, -0.05], [0.57, 0.05], [0.47, 0.09], [0.44, 0.06]], 0.012), 32, { open: true, angle: 42 }); B.pop();
    for (let i = 0; i < 12; i++) { const a = (i + 0.5) / 12 * TAU, l = i % 2 ? 0.2 : 0.3; W.blade([p(0.52, a, 0.02), p(0.52 + l * 0.6, a + 0.05, 0.05), p(0.52 + l, a + 0.16, 0.1)], 0.13, [0, 0, 1], { th: 0.045 }); } B.mat(K.brass); for (let i = 0; i < 12; i++) { const a = i / 12 * TAU; B.rivet(p(0.51, a, 0.07), p(0.51, a, 9), 0.028); }
    for (let i = 0; i < 6; i++) { const a = i / 6 * TAU; W.blade([p(0.1, a, 0.21), p(0.24, a + 0.25, 0.22), p(0.37, a + 0.75, 0.16)], 0.12, [0, 0, 1], { m: K.iron, th: 0.04 }); } B.mat(K.spike); B.sweep([[0, 0, 0.18], [0, 0, 0.36], [0, 0, 0.58]], [0.12, 0.075, 0.003], { sub: 1, n: 10 }); B.mat(K.brass); B.push().t(0, 0, 0.23).rx(H2).torus(0.125, 0.03).pop();
  } else if (kind === 'fox') {
    for (let i = 0; i < 9; i++) { const a = (i - 4) * 0.33, l = 1.02 - Math.abs(i - 4) * 0.05, b = a + Math.sign(i - 4) * 0.14; W.blade([p(0.08, a, -0.06), p(l * 0.45, a, -0.14), p(l * 0.82, b, -0.02), p(l, b, 0.2)], 0.2, [0, 0, 1], { m: i % 2 ? K.iron : K.dark, th: 0.06 }); }
    B.mat(K.brass); B.push().t(0, 0, -0.06).rx(H2); B.revolve(HD.fillet([[0, -0.06], [0.3, -0.06], [0.32, 0.03], [0.24, 0.08], [0, 0.08]], 0.015), 22, { angle: 42 }); B.pop(); B.push().t(0, 0, 0.18); W.core(0.22, glow(0.5), { ribs: 6, fire: 0.62, c: g, bands: [0] }); B.pop();
    for (const q of [-1, 0, 1]) W.blade([[q * 0.13, -0.18, 0.02], [q * 0.2, -0.4, 0.08], [q * 0.14, -0.66, 0.02]], 0.13, [0, 0, 1], { th: 0.045 });
  } else if (kind === 'guardian') {
    const gd = TW.like(M.metal, { r: 0.36 }); B.push().rx(H2); B.mat(gd); for (const r of [0.44, 0.28]) B.revolve(HD.fillet([[r - 0.045, -0.05], [r + 0.045, -0.05], [r + 0.06, 0], [r + 0.045, 0.05], [r - 0.045, 0.05]], 0.012), 32, { open: true, angle: 42 }); B.revolve(HD.fillet([[0, -0.08], [0.14, -0.07], [0.15, 0.06], [0.07, 0.12], [0, 0.13]], 0.014), 18, { angle: 45 }); B.pop();
    for (let i = 0; i < 8; i++) { const a = i / 8 * TAU, big = i % 2 === 0; B.mat(gd); B.sweep([p(0.1, a, 0), p(0.26, a, 0.02), p(0.42, a, 0)], [0.04, 0.026, 0.04], { sub: 1, n: 6 }); const l = big ? 0.36 : 0.2; W.blade([p(0.46, a, 0), p(0.46 + l * 0.4, a, 0), p(0.46 + l, a, 0)], big ? 0.15 : 0.1, [0, 0, 1], { m: gd, th: 0.06, two: true }); if (big) for (const q of [-1, 1]) { const x = q * 0.16; W.blade([p(0.48, a + x * 0.7, 0), p(0.6, a + x * 1.7, 0), p(0.74, a + x * 1.05, 0)], 0.07, [0, 0, 1], { m: gd, th: 0.035 }); } }
    B.mat(glow(0.55)); B.push().t(0, 0, 0.045).rx(H2).torus(0.36, 0.022).pop(); for (let i = 0; i < 8; i++) { const a = (i + 0.5) / 8 * TAU; B.push().t(...p(0.36, a, 0.05)).sphere(0.034).pop(); }
  } else {
    for (const [n, r, w, z, m] of [[11, 1.0, 0.2, -0.1, K.dark], [8, 0.68, 0.18, -0.02, TW.like(M.lac, { k: 0.7 })]]) for (let i = 0; i < n; i++) { const a = ((i + 0.5) / n - 0.5) * 3.7; W.blade([p(0.1, a, z), p(r * 0.5, a, z + 0.04), p(r, a, z - 0.05)], w, [0, 0, 1], { m, th: 0.03, two: true, base: 0.5 }); }
    B.mat(K.brass); B.push().rx(H2).gearRing(0.26, 0.16, 14, 0.09, 0.06).pop(); B.mat(glow(0.6)); B.push().rx(H2).cyl(0.13, 0.13, 0.08, 14).pop(); B.mat(K.dark); for (let i = 0; i < 3; i++) { const a = i / 3 * TAU; B.sweep([p(0.2, a, 0.05), p(0, 0, 0.1)], 0.028, { sub: 1, n: 5 }); }
  }
  B.pop();
}
