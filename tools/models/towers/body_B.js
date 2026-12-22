// The Spirit Shrine's bodies. Tier 1: a cairn of river stones under a thatched wayside shrine, a straw rope with paper wards. Tier 2: the same
// with a stone ring, copper tiles and a torii. Tiers 3-4: a two-storeyed lacquered pagoda with shining windows and a spire of turning brass.
(B, M, tier, TW) => {
  const X = window.__ksx, { TAU, mulberry32, angDiff, lerp } = X, vow = tier >= 4, K = window.__ks.B16.towerKit(B, M, vow), F = X.TART.fins(M, 'B', vow), T = TW.shapes(B), H = TW.H, H2 = Math.PI / 2, rnd = mulberry32(23);
  const torii = (z, w0, w1, h, wide) => { B.mat(F.beam); for (const sx of [-1, 1]) T.log([sx * w0, 0, z], [sx * w1, h, z], 0.095, 0.08, { rough: 0.01, n: 12 }); T.box(0, h - 0.32, z, w1 * 2 + 0.36, 0.12, 0.11, 0.02);
    const up = (s) => h + 0.02 + 0.13 * s * s, L = Array.from({ length: 9 }, (_, i) => i / 4 - 1); B.sweep(L.map(s => [s * wide, up(s), z]), 0.082, { sub: 1, n: 8, flat: [1, 0.9] }); B.mat(F.roof); const rows = L.map(s => [[0.17, 0.08], [0.17, 0.12], [0.03, 0.2], [-0.03, 0.2], [-0.17, 0.12], [-0.17, 0.08]].map(([a, b]) => [s * (wide + 0.1), up(s) + b, z + a])); const c = (r) => r.map(() => [0, 1, 2].map(k => r.reduce((a, v) => a + v[k], 0) / r.length)); B.surf([c(rows[0]), ...rows, c(rows[8])], { close: true, angle: 35 });
    B.mat(F.trim); T.box(0, h - 0.14, z + 0.03, 0.25, 0.28, 0.08, 0.02); for (const sx of [-1, 1]) { B.push().t(sx * (wide + 0.1), up(1) + 0.13, z).s(0.6, 1, 1).sphere(0.07).pop(); } B.mat(TW.own('#2a1d16', 0.7, 0, 0, 'plain')); for (const sx of [-1, 1]) B.push().t(sx * w0, 0.12, z).cyl(0.145, 0.12, 0.26).pop(); };
  const toro = (x, z) => { B.push().t(x, 0, z); B.mat(TW.dim(H.stone, 0.95)); B.revolve(HD.fillet([[0, 0.1], [0.24, 0.1], [0.2, 0.26], [0.09, 0.32], [0.075, 0.5], [0.1, 0.64], [0.19, 0.7], [0.17, 0.75], [0, 0.75]], 0.025), 12, { angle: 50 }); for (const [a, b] of [[-1, -1], [1, -1], [1, 1], [-1, 1]]) T.box(a * 0.1, 0.84, b * 0.1, 0.055, 0.2, 0.055, 0.012); B.mat(TW.like(K.fire, { e: K.fire[3] * 0.7 })); T.box(0, 0.84, 0, 0.17, 0.16, 0.17, 0.03); B.mat(H.stoneD); B.revolve(HD.fillet([[0, 0.93], [0.26, 0.93], [0.29, 0.985], [0.14, 1.06], [0.05, 1.12], [0.065, 1.19], [0, 1.26]], 0.02), 12, { angle: 45 }); B.mat(H.moss); B.push().t(0.09, 1.03, 0.09).s(1.3, 0.4, 1).sphere(0.075).pop(); B.pop(); };
  const shide = (x, y, z, i) => { X.swingT(B, x, y, z, 1, 0, 0, 0.18, 2.1 + i * 0.3, i % 2); B.mat(H.paper); const L = [[-0.035, 0], [0.035, 0], [0.035, -0.1], [0.085, -0.1], [0.085, -0.21], [0.02, -0.21], [0.02, -0.32], [-0.03, -0.32], [-0.03, -0.19], [-0.005, -0.19], [-0.005, -0.09], [-0.035, -0.09]]; void L; for (let k = 0; k < 4; k++) { const dx = (k % 2 ? 0.03 : -0.03), a = y - 0.02 - k * 0.095, sl = k % 2 ? 0.03 : -0.03; B.surf([[[x + dx - 0.045, a, z + sl], [x + dx + 0.045, a, z + sl]], [[x + dx - 0.045, a - 0.1, z - sl], [x + dx + 0.045, a - 0.1, z - sl]]], { two: true, wear: 0 }); } B.nospin(); };
  if (tier < 3) {
    B.mat(H.dirt); { const n = 36, rows = [[2.36, -0.02], [2.24, 0.07], [1.8, 0.15], [0, 0.18]].map(([r, y]) => Array.from({ length: n }, (_, i) => { const a = i / n * TAU, k = 1 + 0.035 * Math.sin(a * 4 + 2) + 0.02 * Math.sin(a * 9); return [Math.sin(a) * r * k, y, Math.cos(a) * r * k]; })); B.surf(rows.reverse(), { close: true, open: true, angle: 80, wear: 0 }); }
    // the cairn: great river stones, small ones wedged between, moss on their shoulders
    for (let i = 0; i < 8; i++) { const a = i / 8 * TAU + 0.2, r = 1.3; B.mat(TW.dim(i % 3 ? H.stone : H.stoneD, 0.85 + rnd() * 0.25)); T.boulder(Math.sin(a) * r, 0.36, Math.cos(a) * r, 0.44 + rnd() * 0.08, 1.12, 0.82, 1, i + 2); }
    for (let i = 0; i < 6; i++) { const a = i / 6 * TAU + 0.6, r = 0.78; B.mat(TW.dim(i % 2 ? H.stone : H.stoneD, 0.9 + rnd() * 0.2)); T.boulder(Math.sin(a) * r, 0.86, Math.cos(a) * r, 0.37 + rnd() * 0.06, 1.12, 0.78, 1, i + 12); }
    for (let i = 0; i < 9; i++) { const a = i / 9 * TAU + 0.55, r = 1.62 + rnd() * 0.12; B.mat(TW.dim(H.stoneD, 0.95 + rnd() * 0.3)); T.boulder(Math.sin(a) * r, 0.2, Math.cos(a) * r, 0.15 + rnd() * 0.08, 1.2, 0.7, 1, i + 22); }
    B.mat(H.moss); for (let i = 0; i < 9; i++) { const a = i / 9 * TAU + rnd() * 0.4, u = i % 2; B.push().t(Math.sin(a) * (u ? 0.86 : 1.38), u ? 1.12 : 0.68, Math.cos(a) * (u ? 0.86 : 1.38)).rz(-Math.sin(a) * 0.4).rx(Math.cos(a) * 0.4).s(1.35, 0.2, 1.15).sphere(0.12 + rnd() * 0.04).pop(); }
    B.mat(H.stoneD); B.revolve(HD.fillet([[0, 1.08], [0.98, 1.08], [1.03, 1.16], [1.0, 1.29], [0, 1.3]], 0.05), 22, { angle: 50 });
    // the little shrine (hokora) on its slab: posts, plank walls, a lattice door with a light behind, a gabled roof
    const y = 1.3; B.push().t(0, y, 0).s(1.35);
    for (const sx of [-1, 1]) for (const sz of [-1, 1]) { B.mat(H.woodD); T.box(sx * 0.38, 0.33, sz * 0.3, 0.085, 0.68, 0.085, 0.015); }
    B.mat(H.woodD); T.box(0, 0.05, 0, 0.92, 0.09, 0.78, 0.02); T.box(0, 0.64, 0, 0.92, 0.07, 0.76, 0.015);
    for (const [q, w] of [[1, 0.58], [2, 0.7], [3, 0.58]]) { B.push().ry(q * H2).t(0, 0.33, q === 2 ? 0.27 : 0.355); T.boards(w, 0.54, 4, H.wood, { d: 0.04, seed: q }); B.pop(); }
    B.push().t(0, 0.33, 0.27); T.boards(0.7, 0.54, 5, H.wood, { dir: 'v', d: 0.03, seed: 8 }); B.push().t(0, -0.02, 0.02); T.window(0.32, 0.38, { frame: H.woodD, paper: TW.like(K.ember, { e: K.ember[3] * 0.8 }), nx: 3, ny: 3, f: 0.045 }); B.pop(); B.pop();
    // gable ends, then the roof: straw, or copper tiles from the second tier
    B.mat(H.wood); for (const s of [-1, 1]) B.surf([[[s * -0.44 * (s < 0 ? -1 : 1) * -1, 0.66, s * 0.3], [0, 1.0, s * 0.3], [0.44, 0.66, s * 0.3]], [[-0.44, 0.66, s * 0.3], [0, 0.66, s * 0.3], [0.44, 0.66, s * 0.3]]].map(r => r.map((p, i) => [[-0.44, 0, 0.44][i], p[1], p[2]])), { two: true, wear: 0 });
    B.push().ry(H2); if (tier === 1) T.gable({ lx: 0.54, hz: 0.62, y: 0.58, h: 0.48, straw: true, fin: H.straw, fin2: H.strawD, ridge: H.strawD, fascia: H.woodD, rows: 4 }); else T.gable({ lx: 0.58, hz: 0.62, y: 0.6, h: 0.46, fin: F.roof, ridge: TW.dim(F.roof, 0.8), trim: F.trim, fascia: F.fascia, soffit: H.woodD, rows: 5, cols: 8, lift: 0.1 }); B.pop();
    if (tier === 1) for (const sz of [-1, 1]) for (const sx of [-1, 1]) { B.mat(H.woodD); T.beam([sx * -0.07, 1.06, sz * 0.5], [sx * 0.2, 1.4, sz * 0.52], 0.045, 0.045, 0.01); }
    B.pop();
    // the straw rope (shimenawa): two strands twisted fat in the middle, paper wards and tassels hanging
    if (tier === 1 || true) { const zz = 1.95, sag = f => 1.45 - 0.22 * Math.sin(Math.PI * f); for (const sx of [-1, 1]) { B.mat(H.woodD); T.log([sx * 1.1, 0.1, zz], [sx * 1.1, 1.6, zz], 0.065, 0.055, { end: H.end, n: 9 }); T.lash([sx * 1.1, 1.44, zz], [0, 1, 0], 0.07, 3, 0.02, H.rope); }
      B.mat(H.straw); for (const s of [0, 1]) B.sweep(Array.from({ length: 25 }, (_, i) => { const f = i / 24, a = f * 17 + s * Math.PI, r = 0.015 + 0.034 * Math.sin(Math.PI * f); return [lerp(-1.1, 1.1, f), sag(f) + Math.cos(a) * r, zz + Math.sin(a) * r]; }), (t) => 0.024 + 0.042 * Math.sin(Math.PI * t), { sub: 1, n: 7 });
      for (let i = 0; i < 4; i++) { const f = 0.2 + i * 0.2; shide(lerp(-1.1, 1.1, f), sag(f) - 0.05, zz + 0.01, i); } B.mat(H.strawD); for (const f of [0.3, 0.5, 0.7]) B.push().t(lerp(-1.1, 1.1, f), sag(f) - 0.16, zz).thorn(0.045, 0.24).pop(); }
    for (const sx of [-1, 1]) toro(sx * 1.65, 1.1);
    if (tier === 1) return;
    // ---- tier 2: a ring of fitted stone with a coping, steps, brass feet and a turning ring, a torii with lanterns, lamp posts
    T.ringStones(2.18, 2.02, 0, 0.5, { mats: [F.stone, F.stone, TW.dim(F.stone, 0.82)], size: 0.44, open: true, skip: (a) => Math.abs(a) < 0.34 });
    for (let i = 0; i < 24; i++) { const a = (i + 0.5) / 24 * TAU; if (Math.abs(angDiff(a, 0)) < 0.34) continue; B.mat(TW.dim(F.stone, 0.92 + rnd() * 0.22)); B.push().t(Math.sin(a) * 1.94, 0.51, Math.cos(a) * 1.94).ry(a); T.slab(0.5, 0.1, 0.31, 0.028); B.pop(); }
    for (let i = 0; i < 3; i++) { B.mat(TW.dim(F.stone, 1.02 - i * 0.04)); T.box(0, 0.12 + i * 0.22, 2.1 - i * 0.2, 1.2, 0.22, 0.42, 0.03); }
    B.mat(F.trim); for (const sx of [-1, 1]) for (const sz of [-1, 1]) T.box(sx * 0.52, 1.38, sz * 0.41, 0.17, 0.15, 0.17, 0.025);
    B.spin(0, 0, 0, 0, 1, 0, 0, 0.4); B.mat(F.trim).push().t(0, 1.24, 0).gearRing(1.16, 1.06, 30, 0.07, 0.07).pop(); B.nospin();
    torii(2.36, 1.1, 1.02, 2.1, 1.36); for (const sx of [-1, 1]) { T.lantern(sx * 1.22, 2.05, 2.36, 0.95, F);
      const x = sx * 1.75, z = -0.9; B.mat(F.stone); B.push().t(x, 0.08, z).cyl(0.17, 0.13, 0.18, 10).pop(); B.mat(F.beam); T.log([x, 0.1, z], [x, 1.5, z], 0.06, 0.048, { n: 8, rough: 0.01 }); T.box(x + sx * 0.14, 1.44, z, 0.4, 0.05, 0.05, 0.01); B.push().t(x + sx * 0.1, 0, z); T.roof({ ex: 0.25, tx: 0.03, y: 1.52, h: 0.17, lift: 0.05, cols: 5, rows: 2, fin: F.roof, fascia: F.fascia, wall: 0.02, th: 0.02 }); B.pop(); T.lantern(x + sx * 0.24, 1.44, z, 0.95, F); }
    return;
  }
  // ================================================================ tiers 3-4: the pagoda
  const t0 = vow ? 4 : 3, y0 = 1.0, ty = y0 + 2.3 + t0 * 0.22 + 1.05 + t0 * 0.08, ya = y0 + 1.34, yb = y0 + 2.3 + (t0 - 3) * 0.12;
  T.ishigaki(2.12, 1.9, 0, 0.87, { mats: [F.stone, F.stone, TW.dim(F.stone, 0.84)], size: 0.52, seed: 43, sag: 0.08 });
  for (let q = 0; q < 4; q++) { B.push().ry(q * H2); for (let i = 0; i < 4; i++) { B.mat(TW.dim(F.stone, 1.0 + rnd() * 0.18)); T.box((i - 1.5) * 0.975, 0.92, 1.78, 0.96, 0.14, 0.36, 0.03); } B.pop(); } B.mat(TW.dim(F.beam, 0.9)); T.box(0, 0.93, 0, 3.3, 0.1, 3.3);
  for (let i = 0; i < 4; i++) { B.mat(TW.dim(F.stone, 1.06 - i * 0.03)); T.box(0, 0.12 + i * 0.235, 2.5 - i * 0.18, 1.5, 0.235, 0.5, 0.035); } for (const s of [-1, 1]) { B.mat(TW.dim(F.stone, 0.9)); T.beam([s * 0.83, 0.2, 2.78], [s * 0.83, 1.02, 1.98], 0.16, 0.22, 0.03); }
  // the lower hall: a lacquered frame, shining paper screens, a railed veranda all round
  B.mat(F.wall); T.box(0, y0 + 0.68, 0, 2.42, 1.4, 2.42, 0.02);
  for (let q = 0; q < 4; q++) { B.push().ry(q * H2); for (const x of [-0.6, 0.6]) { B.push().t(x, y0 + 0.68, 1.21); T.window(0.88, 0.8, { frame: F.beam, paper: F.paper, nx: 3, ny: 3, f: 0.06 }); B.pop(); } B.mat(F.beam); for (const x of [0, 1.23]) T.log([x, y0, 1.23], [x, y0 + 1.42, 1.23], 0.095, 0.09, { rough: 0, n: 12 }); T.box(0, y0 + 1.24, 1.24, 2.6, 0.13, 0.12, 0.02);
    B.mat(TW.dim(F.board, 1.1)); for (let k = 0; k < 3; k++) T.box(0, y0 + 0.06, 1.38 + k * 0.17, 3.3 + k * 0.17 * 0, 0.07, 0.16, 0.012); B.mat(F.beam); const zr = 1.76; T.box(0, y0 + 0.4, zr, 3.62, 0.06, 0.06, 0.014); T.box(0, y0 + 0.24, zr, 3.56, 0.035, 0.035, 0.008); if (q === 0) { /* the railing opens at the steps */ } for (let i = 0; i < 7; i++) { const x = (i - 3) * 0.57; if (q === 0 && i === 3) continue; T.box(x, y0 + 0.2, zr, 0.06, 0.4, 0.06, 0.012); } B.mat(F.trim); B.push().t(1.76, y0 + 0.44, zr); B.revolve([[0.06, 0], [0.065, 0.04], [0.035, 0.07], [0.055, 0.13], [0.02, 0.2], [0, 0.22]], 10, { angle: 60 }); B.pop();
    // brackets under the lower eave
    for (const x of [-1.23, -0.62, 0, 0.62]) for (let k = 0; k < 2; k++) { B.mat(k ? F.trim : F.beam); T.box(x, y0 + 1.33 + k * 0.1, 1.3 + k * 0.12, 0.13 + k * 0.1, 0.09, 0.24, 0.015); } B.pop(); }
  const R = { fin: F.roof, ridge: TW.dim(F.roof, 0.82), end: vow ? F.trim : TW.dim(F.roof, 1.3), trim: F.trim, fascia: F.fascia, soffit: F.soffit, rafter: F.beam };
  T.roof(Object.assign({ ex: 2.2, tx: 0.96, y: ya, h: 0.64, lift: 0.38, pitch: 0.45, wall: 1.25 }, R));
  // the upper room
  B.mat(F.wall); T.box(0, (ya + yb) / 2 + 0.24, 0, 1.72, yb - ya - 0.3, 1.72, 0.02);
  for (let q = 0; q < 4; q++) { B.push().ry(q * H2); B.push().t(0, (ya + yb) / 2 + 0.28, 0.865); T.window(1.2, 0.24, { frame: F.beam, paper: F.paper, nx: 7, ny: 0, f: 0.05 }); B.pop(); B.mat(F.beam); T.log([0.87, ya + 0.5, 0.87], [0.87, yb + 0.1, 0.87], 0.075, 0.07, { rough: 0, n: 10 }); B.mat(F.trim); T.box(0, yb + 0.02, 0.9, 1.86, 0.06, 0.08, 0.014); B.pop(); }
  T.roof(Object.assign({ ex: 1.78, tx: 0.17, y: yb, h: ty - yb - 0.02, lift: 0.36, wall: 0.9, cols: 11, rows: 9, prof: (u) => u * (0.46 + 0.54 * u) }, R));
  // the spire: a lotus foot, brass wheels turning against each other, a flaming jewel at the tip (the head's thread rises from it)
  B.mat(F.trim); B.push().t(0, ty - 0.1, 0); B.revolve(HD.fillet([[0, 0], [0.38, 0], [0.4, 0.07], [0.3, 0.12], [0.33, 0.18], [0.2, 0.27], [0.1, 0.32], [0, 0.32]], 0.03), 22, { angle: 50 }); B.pop();
  const nf = 2 + t0; B.mat(F.iron); K.seg([0, ty + 0.1, 0], [0, ty + 0.4 + nf * 0.2, 0], 0.065, 0.045);
  for (let i = 0; i < nf; i++) { const r = 0.4 - i * 0.045, y = ty + 0.2 + i * 0.2; B.spin(0, 0, 0, 0, 1, 0, 0, (i % 2 ? -1 : 1) * (0.7 + i * 0.15)); B.mat(i % 2 ? F.iron : F.trim).push().t(0, y, 0).gearRing(r, r * 0.74, 14 - i, 0.06, 0.07).pop(); for (let k = 0; k < 4; k++) { const a = k * H2; B.sweep([[Math.sin(a) * 0.05, y, Math.cos(a) * 0.05], [Math.sin(a + 0.25) * r * 0.45, y + 0.02, Math.cos(a + 0.25) * r * 0.45], [Math.sin(a) * r * 0.8, y, Math.cos(a) * r * 0.8]], 0.02, { sub: 2, n: 5 }); } B.nospin(); }
  // the orrery: a toothed brass ring round the upper room, spirit lights riding on it
  { const y = (ya + yb) / 2 + 0.34, R0 = 1.62; B.spin(0, 0, 0, 0, 1, 0, 0, 0.35); B.mat(F.trim).push().t(0, y, 0).gearRing(R0 + 0.1, R0, 40, 0.07, 0.07).pop(); for (let i = 0; i < 4; i++) { const a = i / 4 * TAU, s = Math.sin(a), c = Math.cos(a); B.mat(F.iron); B.sweep([[s, y, c], [s * 1.3, y + 0.05, c * 1.3], [s * R0, y, c * R0]], 0.028, { sub: 2, n: 6 }); B.mat(F.trim); B.push().t(s * (R0 + 0.06), y + 0.06, c * (R0 + 0.06)); B.revolve([[0.03, -0.04], [0.085, 0], [0.09, 0.03], [0, 0.02]], 10); B.pop(); B.mat(TW.like(F.glowM, { e: 1.3 })); B.push().t(s * (R0 + 0.06), y + 0.16, c * (R0 + 0.06)).sphere(0.085).pop(); } B.nospin(); }
  for (const sx of [-1, 1]) for (const sz of [-1, 1]) T.lantern(sx * 2.02, ya + 0.2, sz * 2.02, 0.95, F, false);
  for (let i = 0; i < 5; i++) shide((i - 2) * 0.34, ya - 0.1, 2.12, i);
  torii(3.02, 0.94, 0.86, 1.94, 1.3);
  if (!vow) return;
  // a vow: a gilded ring of gems turning about the spire, golden fins on its eaves
  { const y = yb + 0.9, R0 = 1.95; B.spin(0, 0, 0, 0, 1, 0, 0, -0.3); B.mat(F.trim).push().t(0, y, 0).gearRing(R0 + 0.09, R0, 48, 0.07, 0.08).pop(); for (let i = 0; i < 6; i++) { const a = i / 6 * TAU, s = Math.sin(a), c = Math.cos(a); B.mat(F.trim); B.sweep([[s * 0.5, y + 0.1, c * 0.5], [s * 1.2, y + 0.16, c * 1.2], [s * R0, y, c * R0]], [0.034, 0.03, 0.026], { sub: 2, n: 6 }); B.push().t(s * (R0 + 0.16), y, c * (R0 + 0.16)).torus(0.075, 0.018).pop(); B.mat(TW.like(F.glowM, { e: 1.6 })); B.push().t(s * (R0 + 0.16), y, c * (R0 + 0.16)); B.revolve([[0, -0.24], [0.06, -0.1], [0.1, 0.02], [0.06, 0.13], [0, 0.24]], 6, { angle: 20, wear: 0 }); B.pop(); } B.nospin();
    B.mat(F.trim); for (const sx of [-1, 1]) for (const sz of [-1, 1]) B.sweep([[sx * 2.18, ya + 0.42, sz * 2.18], [sx * 2.36, ya + 0.52, sz * 2.36], [sx * 2.44, ya + 0.8, sz * 2.44]], [0.06, 0.05, 0.005], { sub: 4 }); }
}
