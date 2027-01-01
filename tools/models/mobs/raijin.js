// The Thunder Drummer: a crouched storm demon standing in his own cloud, tiger skin at the waist, a white mane blown back.
// Parts: drums (the ring of eight drums turns behind him), arm1 / arm2 (each with its stick).
(MB, kitFor, HD, X) => {
  const B = new MB(), K = kitFor(B), M = { ...X.RAI_M, skin: ['#272a33', 0.55, 0.45, 0], skinD: ['#15171d', 0.6, 0.45, 0], skinL: ['#434753', 0.5, 0.45, 0], hair: ['#565a66', 0.9, 0, 0.0], horn: ['#6f6555', 0.45, 0.2, 0], tiger: ['#94672a', 0.9, 0, 0], drumF: ['#a8946c', 0.85, 0, 0.02], gold: ['#8f7030', 0.35, 1, 0.02], cloud: ['#2f323a', 0.95, 0, 0], cloudL: ['#484c56', 0.95, 0, 0], hole: ['#08080a', 0.9, 0, 0] }, { swingD, swingT, mobKey, gLerp3, lerp, mulberry32 } = X, TAU = Math.PI * 2, PI = Math.PI, om = PI / 6; HD.tol *= 1.35;
  // a bank of cloud: round puffs of many sizes melted into one billowing shape
  const cloud = (cx, cy, cz, rx, rz, n, r, seed, cell) => { const q = mulberry32(seed), P = []; for (let i = 0; i < n; i++) { const a = i * 2.4 + 0.5, d = Math.sqrt((i + 0.3) / n), s = r * (0.62 + q() * 0.55) * (1.2 - d * 0.45); P.push({ b: [[cx + Math.cos(a) * d * rx, Math.max(s * 0.8, cy + (1 - d) * r * 1.0 + (q() - 0.6) * r * 0.5), cz + Math.sin(a) * d * rz], [s, s * 0.94, s]], k: r * 0.1 }); } B.mat(M.cloudL); B.sculpt(P, { cell, wear: 0 }); };
  // a curl of cloud: a tapering spiral
  const curl = (x, y, z, r, s, m) => { const p = []; for (let i = 0; i <= 11; i++) { const t = i / 11, a = -0.6 + t * 4.6, R = r * (1 - t * 0.72); p.push([x + s * Math.cos(a) * R, y + Math.sin(a) * R, z + t * r * 0.25]); } B.mat(m); B.sweep(p, t => r * (0.34 - t * 0.16), { sub: 2, n: 9, wear: 0 }); };
  // ---- legs: bent and heavy, a gold ring at the ankle, clawed toes, the cloud boiling round each foot
  for (const sx of [-1, 1]) {
    const hip = [sx * 2.2, 7.9, -0.3], kn = [sx * 4.3, 5.0, 2.0], an = [sx * 3.6, 1.35, 0.5];
    swingD(B, sx * 2.4, 7.8, -0.4, 1, 0, 0, 0.26, om, sx > 0 ? 1 : 0);
    B.mat(M.skin); B.sculpt([
      { s: [hip, kn, 1.55, 1.0] }, { b: [gLerp3(hip, kn, 0.45), [1.35, 1.2, 1.7], [0.5, sx * 0.4, 0]], k: 0.5 }, { b: [[kn[0], kn[1], kn[2] + 0.45], [0.75, 0.8, 0.65]], k: 0.25, m: M.skinL }, { s: [kn, an, 0.95, 0.6], k: 0.4 }, { b: [[sx * 4.0, 3.7, 0.75], [0.8, 1.25, 0.85], [-0.35, 0, 0]], k: 0.4 },
      { b: [[an[0], 0.55, an[2] + 0.75], [0.95, 0.55, 1.5]], k: 0.35 }, ...[-1, 0, 1].map(i => ({ s: [[an[0] + i * 0.55, 0.45, an[2] + 1.7], [an[0] + i * 0.72, 0.36, an[2] + 2.45], 0.4, 0.33], k: 0.15 })),
    ], { cell: 0.27, base: true });
    B.mat(M.horn); for (const i of [-1, 0, 1]) K.horn([an[0] + i * 0.73, 0.45, an[2] + 2.65], [i * 0.15, 0.1, 1], 0.8, 0.2, 0.5, [0, -1, 0]);
    B.mat(M.gold); for (const y of [0.55, 0.85]) B.push().t(an[0], an[1] + y, an[2] + 0.05).torus(0.82, 0.14).pop();
    cloud(an[0], 0.9, an[2] - 0.5, 2.0, 1.9, 13, 1.15, sx > 0 ? 5 : 9, 0.36); curl(an[0] + sx * 1.9, 2.0, an[2] + 1.2, 1.05, sx, M.cloudL);
    B.nospin();
  }
  // the bank behind and under him, in three pieces that drift
  [[-4.6, 3.0, -3.4, 2.7, 5], [0, 3.3, -3.9, 3.0, 7], [4.6, 3.0, -3.4, 2.7, 11]].forEach(([x, y, z, rx, sd], i) => { swingT(B, x, y, z, 0, 1, 0, 0.06, 0.6 + i * 0.13, i % 2); cloud(x, y - 0.5, z, rx, 1.8, 15, 1.75, sd, 0.5); curl(x + (i - 1 || 0.6) * 2.2, y + 1.5, z + 0.9, 1.5, i ? 1 : -1, M.cloudL); if (i !== 1) curl(x - (i - 1) * 0.6, y + 0.1, z + 1.7, 1.2, i ? -1 : 1, M.cloudL); B.nospin(); });
  // ---- the torso: a demon's belly and chest, muscled, leaning forward
  B.mat(M.skin); B.sculpt([
    { b: [[0, 8.3, -0.1], [2.75, 1.6, 2.0]] }, { b: [[0, 10.3, 0.35], [2.85, 2.5, 2.45]], k: 0.7 }, { b: [[0, 13.1, 0.7], [3.55, 2.7, 2.6], [0.2, 0, 0]], k: 0.8 }, { b: [[1.55, 13.7, 2.55], [1.65, 1.15, 0.95], [-0.25, 0.3, -0.12]], mir: true, k: 0.2, m: M.skinL },
    { b: [[0, 10.4, 2.0], [1.75, 1.75, 1.1]], k: 0.45, m: M.skinL }, { b: [[0, 11.9, 2.75], [0.5, 0.35, 0.35]], mir: true, k: 0.2 }, { s: [[0.75, 11.7, 2.9], [0.8, 11.3, 3.0], 0.42, 0.42], mir: true, k: 0.18, m: M.skinL }, { b: [[2.5, 11.4, 1.2], [0.75, 1.5, 1.3], [0, 0, 0.25]], mir: true, k: 0.3 },
    { b: [[3.05, 14.9, 0.85], [1.55, 1.4, 1.5]], mir: true, k: 0.5 }, { s: [[2.6, 15.6, 0.5], [0.5, 16.3, 1.7], 0.85, 0.95], mir: true, k: 0.5 }, { s: [[0, 15.2, 1.4], [0, 17.0, 2.1], 1.35, 1.1], k: 0.4 }, { b: [[1.75, 14.5, -1.15], [1.35, 1.0, 0.6], [0, 0, -0.35]], mir: true, k: 0.6 }, { b: [[1.9, 12.3, -1.1], [1.0, 1.9, 0.7], [0, 0, -0.35]], mir: true, k: 0.7 }, { s: [[0, 15.2, -1.9], [0, 9.5, -2.2], 0.22, 0.3], cut: true, k: 0.6 },
    { b: [[0, 10.0, 3.05], [0.2, 0.26, 0.25]], cut: true, k: 0.18, m: M.skinD }, { b: [[0, 12.9, 3.6], [0.1, 1.3, 0.55]], cut: true, k: 0.25, m: M.skinD },
  ], { cell: 0.28, base: true });
  // the bead necklace, with a big curved jewel in the middle
  B.mat(M.gold); for (let i = 0; i < 15; i++) { const a = -1.75 + i * 0.25, c = Math.cos(a); if (i !== 7) K.ball(Math.sin(a) * 2.05, 15.75 - Math.max(-0.2, c) * 1.15, 1.75 + c * 1.95, 0.29); } B.mat(M.volt); B.sweep([[0.15, 14.95, 3.9], [0.2, 14.35, 3.95], [-0.15, 13.95, 3.85]], [0.34, 0.26, 0.05], { sub: 4 });
  // ---- the tiger skin: a flared, ragged kilt with painted stripes, a rope belt, a tail hanging at the side
  const kilt = (u, v, o = 0) => { const a = u * TAU, r = 2.75 + v * 0.75 + o + Math.sin(a * 9) * 0.12 * v; return [Math.sin(a) * r, 9.0 - v * (2.7 + 0.45 * Math.sin(a * 5 + 1) + 0.25 * Math.sin(a * 13)), Math.cos(a) * r * 0.82 + 0.1]; };
  B.mat(M.tiger); B.sheet(64, 6, (u, v) => kilt(u, v));
  B.mat(M.stripe); for (let i = 0; i < 20; i++) { const u0 = (i + 0.5) / 20, up = i % 2; B.sheet(2, 5, (s, t) => { const w = 0.017 * Math.sin(PI * Math.min(1, t * 0.9 + 0.12)) * (1 - t * 0.55), v = up ? 1 - t * 0.68 : 0.08 + t * 0.62; return kilt(u0 + (s - 0.5) * 2 * w + Math.sin(t * 4 + i) * 0.007, v, 0.05); }); }
  B.mat(M.horn); K.ropeBand(0, 8.95, 0.1, 2.85, 2.35, 0, 'y');
  swingT(B, -2.4, 8.2, 1.2, 1, 0, 0, 0.2, 2.2, 0); for (let i = 0; i < 7; i++) { const c = (t) => [-2.6 - t * 1.1, 8.3 - t * 4.3, 1.5 + Math.sin(t * 5) * 0.3]; B.mat(i % 2 ? M.stripe : M.tiger); B.sweep([c(i / 7), c((i + 0.5) / 7), c((i + 1.05) / 7)], 0.36 - (i === 6 ? 0.1 : 0), { sub: 1, n: 10 }); } B.nospin();
  for (const sx of [-1, 1]) { swingT(B, sx * 0.9, 7.6, 2.4, 1, 0, 0, 0.2, 2.6, sx > 0); K.strip(sx * 0.75, 8.5, 2.35, 1.3, 3.9, M.tiger, { out: [sx * 0.2, 0.7] }); B.mat(M.stripe); for (let j = 0; j < 3; j++) { const y = 7.4 - j * 0.85, v = (8.5 - y) / 3.9; B.sweep([[sx * 0.2, y + 0.1, 2.52 + 0.7 * v * v], [sx * 0.75, y - 0.1, 2.6 + 0.7 * v * v], [sx * 1.15, y + 0.05, 2.52 + 0.7 * v * v]], [0.02, 0.12, 0.02], { sub: 2, n: 5 }); } B.nospin(); }
  mobKey(B, 0, 13.2, -2.4, 1.6, -PI / 2 - 0.2);
  // ---- the head
  const hy = 17.3, hz = 2.6;
  // a drowned demon's face: brows like an axe, eyes far back in the dark, the mouth torn to the ears with lightning in the throat
  B.push().t(0, hy, hz).s(1.16, 1.16, 1.16).t(0, -hy, -hz);
  B.mat(M.skin); B.sculpt([
    { b: [[0, hy + 0.3, hz], [1.5, 1.6, 1.55]] }, { b: [[0, hy - 0.35, hz + 0.75], [1.25, 0.9, 1.05]], k: 0.35 }, { s: [[0.16, hy + 0.52, hz + 1.85], [1.4, hy + 1.2, hz + 1.0], 0.34, 0.26], mir: true, k: 0.12 }, { b: [[1.05, hy + 0.0, hz + 1.15], [0.42, 0.32, 0.55], [0, 0.2, 0.4]], mir: true, k: 0.16, m: M.skinL }, { s: [[0, hy + 0.5, hz + 1.65], [0, hy + 0.0, hz + 2.05], 0.17, 0.3], k: 0.12, m: M.skinL }, { b: [[0.32, hy - 0.02, hz + 1.85], [0.24, 0.17, 0.22], [0, 0, 0.4]], mir: true, k: 0.08, m: M.skinL },
    { s: [[1.15, hy - 0.5, hz + 0.45], [0.62, hy - 2.1, hz + 1.25], 0.36, 0.3], mir: true, k: 0.2 }, { b: [[0, hy - 2.15, hz + 1.35], [0.72, 0.34, 0.5]], k: 0.2 }, { s: [[0, hy - 2.2, hz + 1.5], [0, hy - 2.75, hz + 1.95], 0.26, 0.04], k: 0.12 },
    { b: [[0.66, hy + 0.38, hz + 1.55], [0.52, 0.27, 0.62], [0, 0, 0.45]], mir: true, cut: true, k: 0.06, m: M.hole }, { b: [[0, hy - 1.15, hz + 1.45], [0.98, 0.78, 0.95]], cut: true, k: 0.08, m: M.mouth }, { s: [[0.8, hy - 0.75, hz + 1.45], [1.55, hy - 0.05, hz + 0.65], 0.2, 0.06], mir: true, cut: true, k: 0.04, m: M.mouth }, { b: [[0.2, hy - 0.06, hz + 2.1], [0.1, 0.07, 0.15]], mir: true, cut: true, k: 0.03, m: M.hole },
    { s: [[1.35, hy + 0.1, hz], [2.5, hy + 1.1, hz - 0.5], 0.4, 0.06], mir: true, k: 0.15 }, { s: [[-1.0, hy + 1.35, hz + 1.1], [-0.35, hy - 0.25, hz + 1.75], 0.06, 0.05], cut: true, k: 0.03, m: M.mouth },
  ], { cell: 0.105, base: true });
  B.mat(M.eye); for (const s of [-1, 1]) B.push().t(s * 0.64, hy + 0.37, hz + 1.24).rz(s * 0.45).s(1.7, 0.6, 0.8).sphere(0.12).pop(); for (const x of [-0.45, 0, 0.45]) K.gash([[x * 0.6, hy - 0.5, hz + 0.8], [x * 1.1, hy - 0.9, hz + 1.1], [x * 0.7, hy - 1.3, hz + 1.15], [x * 1.3, hy - 1.75, hz + 1.3]], 0.05, M.volt, 30 + x * 10);
  for (const s of [-1, 1]) K.gash([[s * 0.72, hy + 0.1, hz + 1.66], [s * 0.86, hy - 0.25, hz + 1.68], [s * 1.02, hy - 0.5, hz + 1.5], [s * 1.28, hy - 0.8, hz + 0.95]], 0.035, M.volt, 4 + s);
  B.mat(M.fang); for (let i = 0; i < 12; i++) { const f = (i - 5.5) / 5.5, x = f * 0.84, z = hz + 1.86 - f * f * 0.55, L = 0.42 + ((i * 5) % 4) * 0.1 + (Math.abs(f) > 0.5 && Math.abs(f) < 0.7 ? 0.5 : 0); K.horn([x, hy - 0.45 + f * f * 0.12, z], [f * 0.1, -1, 0.08], L, 0.085, 0.14); K.horn([x * 0.8, hy - 1.95 + f * f * 0.3, z - 0.08], [f * 0.15, 1, 0.12], L * 0.85, 0.08, 0.12); } for (const s of [-1, 1]) K.horn([s * 0.72, hy - 1.75, hz + 1.55], [s * 0.45, 1, 0.4], 1.7, 0.17, 0.4, [-s * 0.5, 0.2, 0]);
  B.mat(M.horn); for (const s of [-1, 1]) { K.horn([s * 0.35, hy + 1.35, hz + 1.25], [s * 0.15, 1, 0.45], 1.1, 0.17, 0.35); K.horn([s * 1.3, hy + 1.0, hz + 0.75], [s, 0.55, 0.1], 1.2, 0.18, 0.4, [0, 1, 0]); }
  B.pop();
  for (const s of [-1, 1]) { B.mat(M.horn); B.sweep([[s * 0.8, hy + 1.35, hz + 0.45], [s * 1.35, hy + 2.3, hz + 0.65], [s * 1.6, hy + 3.2, hz + 1.1], [s * 1.35, hy + 4.0, hz + 1.8]], t => 0.42 * (1 - t) * (1 + 0.07 * Math.sin(t * 60)) + 0.01, { sub: 6, wear: 1 }); B.mat(M.gold); B.push().t(s * 0.86, hy + 1.5, hz + 0.48).rz(-s * 0.5).torus(0.42, 0.09).pop(); B.push().t(s * 1.72, hy - 0.42, hz + 0.05).rz(PI / 2).torus(0.4, 0.09).pop(); B.mat(M.hair); B.sweep([[s * 0.18, hy + 0.78, hz + 1.72], [s * 0.65, hy + 1.05, hz + 1.68], [s * 1.35, hy + 1.65, hz + 1.2]], [0.1, 0.22, 0.02], { sub: 4, n: 7 }); }
  // the mane: long locks blown up and back like a flame, in five tufts that sway
  B.mat(M.hair); B.sculpt([{ b: [[0, hy + 0.75, hz - 0.65], [1.6, 1.35, 1.25]] }], { cell: 0.3 });
  for (let i = 0; i < 34; i++) { const g = Math.floor(i / 7); if (i % 7 === 0) swingT(B, 0, hy, hz - 0.5, 0, 1, 0, 0.05, 1.6 + g * 0.5, g % 2); const lay = i % 2, a = -2.15 + (i / 33) * 4.3, s = Math.sin(a), c = Math.cos(a), L = 3.3 + ((i * 5) % 6) * 0.42 - lay * 0.7, x = s * 1.35, y = hy + 0.65 + c * 1.1, z = hz - 0.35 - lay * 0.4; B.mat(M.hair); B.sweep([[x * 0.75, y - c * 0.3, z + 0.35], [x + s * L * 0.28, y + (c * 0.5 + 0.3) * L * 0.35, z - L * 0.2], [x + s * L * 0.42, y + (c * 0.5 + 0.35) * L * 0.6, z - L * 0.55], [x + s * L * 0.62, y + (c * 0.55 + 0.6) * L * 0.9, z - L * 0.85]], [0.3, 0.46, 0.3, 0.02], { sub: 4, n: 7, wear: 0.1 }); if (i % 7 === 6 || i === 33) B.nospin(); }
  // ---- the storm shows through its skin; round its neck the heads of those who cursed it
  for (const s of [-1, 1]) { K.gash([[s * 0.5, 14.9, 3.05], [s * 1.0, 14.2, 3.35], [s * 0.7, 13.3, 3.45], [s * 1.2, 12.4, 3.2], [s * 0.9, 11.4, 3.3]], 0.07, M.volt, 20 + s); K.gash([[s * 2.5, 15.9, 1.6], [s * 2.1, 15.2, 2.3], [s * 2.3, 14.4, 2.6]], 0.06, M.volt, 24 + s); }
  for (let i = 0; i < 9; i++) { const a = (i - 4) * 0.33, c = Math.cos(a); K.skullet([Math.sin(a) * 2.35, 14.75 - c * 1.05 + 0.4, 1.35 + c * 2.3], i === 4 ? 0.62 : 0.46, a, 0.1, ['#9d8f72', 0.6, 0, 0], { cell: 0.19, hole: M.hole, eye: i % 2 ? null : M.volt }); }
  // ======== the drum ring
  const D = new MB(), KD = kitFor(D), R = 7.6;
  D.mat(M.gold); D.push().rx(PI / 2).torus(R, 0.3).pop(); D.mat(M.wood); D.push().rx(PI / 2).torus(R - 0.55, 0.17).pop();
  for (let i = 0; i < 8; i++) {
    const a = (i / 8) * TAU + PI / 8, x = Math.cos(a) * R, y = Math.sin(a) * R; D.push().t(x, y, 0).rx(PI / 2);
    D.mat(M.drum); D.revolve(HD.fillet([[0, -0.8], [1.18, -0.8], [1.3, -0.68], [1.62, 0], [1.3, 0.68], [1.18, 0.8], [0, 0.8]], 0.1, 3), 30, { angle: 40 });
    for (const s of [-1, 1]) { D.mat(M.drumF); D.push().t(0, s * 0.79, 0); D.revolve(s > 0 ? [[1.2, 0], [1.1, 0.09], [0, 0.13]] : [[0, -0.13], [1.1, -0.09], [1.2, 0]], 26, { open: true, wear: 0.2 }); D.pop(); D.mat(M.gold); D.push().t(0, s * 0.66, 0).torus(1.36, 0.1).pop(); }
    for (let j = 0; j < 14; j++) { const b = j / 14 * TAU, c = Math.cos(b), s = Math.sin(b); D.rivet([c * 1.42, 0.5, s * 1.42], [c * 9, 1.2, s * 9], 0.09); }
    // three commas chasing each other on the skin
    D.mat(M.tomoe); for (let j = 0; j < 3; j++) { const b0 = j / 3 * TAU + i, p = []; for (let q = 0; q <= 6; q++) { const t = q / 6, b = b0 + t * 2.1, r = 0.42 + t * 0.42; p.push([Math.cos(b) * r, 0.9 - t * 0.02, Math.sin(b) * r]); } D.sweep(p, t => 0.29 * Math.pow(1 - t, 0.8) + 0.01, { sub: 2, n: 8, flat: [0.2, 1], up: [0, 1, 0], wear: 0 }); }
    D.pop();
    // a gold flame plate outside each drum, a short bracket inside
    D.mat(M.gold); for (const f of [-0.16, 0, 0.16]) { const g = a + f, L = f ? 1.2 : 1.9; KD.horn([Math.cos(g) * (R + 1.35), Math.sin(g) * (R + 1.35), 0], [Math.cos(g), Math.sin(g), 0], L, 0.3, f ? 0.4 : 0.12, [-Math.sin(g) * Math.sign(f || 1), Math.cos(g) * Math.sign(f || 1), 0]); }
  }
  // lightning running between the drums
  D.mat(M.volt); for (let i = 0; i < 8; i++) { const a = (i / 8) * TAU, p = []; for (let j = 0; j <= 6; j++) { const b = a - 0.24 + j * 0.08, r = R + (j % 2 ? 0.55 : -0.5) * (j === 0 || j === 6 ? 0.2 : 1); p.push([Math.cos(b) * r, Math.sin(b) * r, 0.34]); } D.sweep(p, [0.03, 0.12, 0.12, 0.13, 0.12, 0.12, 0.03], { sub: 1, n: 5, wear: 0 }); }
  // ======== the arms
  const arm = s => {
    const A = new MB(), Q = kitFor(A), E = [s * 2.6, -2.0, 1.6], H = [s * 3.2, -1.2, 4.6], dn = HD.V(s * 0.4, 3.9, 2.25).normalize(), at = (t, o = 0) => [H[0] + dn.x * t, H[1] + dn.y * t, H[2] + dn.z * t + o];
    A.mat(M.skin); A.sculpt([
      { b: [[0, 0, 0], [1.5, 1.4, 1.45]] }, { s: [[0, 0, 0], E, 1.12, 0.78], k: 0.4 }, { b: [[s * 1.15, -0.65, 1.15], [1.2, 0.85, 0.85], [0, 0, -s * 0.65]], k: 0.3, m: M.skinL }, { b: [E, [0.82, 0.8, 0.82]], k: 0.25 }, { s: [E, [H[0], H[1], H[2] - 0.5], 0.86, 0.56], k: 0.3 }, { b: [gLerp3(E, H, 0.3), [0.9, 0.85, 1.15], [0.15, 0, 0]], k: 0.35 },
      { b: [H, [0.72, 0.72, 0.8]], k: 0.25 }, ...[0, 1, 2, 3].map(i => { const c = at(-0.55 + i * 0.38); return { s: [[c[0] + s * 0.42, c[1], c[2] + 0.15], [c[0] - s * 0.35, c[1], c[2] + 0.62], 0.25, 0.23], k: 0.07 }; }), { s: [[H[0] - s * 0.55, H[1], H[2] - 0.2], [H[0] - s * 0.5, H[1] + 0.75, H[2] + 0.45], 0.27, 0.2], k: 0.1 },
    ], { cell: 0.2, base: true });
    A.mat(M.gold); for (const [f, r] of [[0.6, 0.74], [0.7, 0.72]]) { const p = gLerp3(E, H, f), q = gLerp3(E, H, f + 0.045); Q.seg(p, q, r + 0.06); } { const p = gLerp3([0, 0, 0], E, 0.35); A.push().t(...p); A.m.multiply(new X.THREE.Matrix4().makeRotationFromQuaternion(new X.THREE.Quaternion().setFromUnitVectors(HD.V(0, 1, 0), HD.V(...E).normalize()))); A.torus(1.2, 0.15); A.pop(); }
    A.mat(M.wood); A.sweep([at(-1.25), at(0), at(1.4), at(2.9)], [0.26, 0.28, 0.32, 0.38], { sub: 2 });
    A.mat(M.gold); Q.ball(...at(-1.35), 0.38); Q.seg(at(2.0), at(2.15), 0.42); Q.ball(...at(3.2), 0.62); A.mat(M.volt); for (let i = 0; i < 4; i++) { const g = i / 4 * TAU + 0.4, p = at(3.4), d = [Math.cos(g), 0.9, Math.sin(g)], k = 0.55; A.sweep([p, [p[0] + d[0] * k, p[1] + d[1] * k, p[2] + d[2] * k + 0.18], [p[0] + d[0] * k * 1.5 - 0.2, p[1] + d[1] * k * 1.7, p[2] + d[2] * k * 1.5], [p[0] + d[0] * k * 2.4, p[1] + d[1] * k * 2.4, p[2] + d[2] * k * 2.4]], [0.12, 0.09, 0.08, 0.01], { sub: 1, n: 5, wear: 0 }); }
    return A;
  };
  return { body: B, parts: { drums: [D, [0, 13.4, -3.6]], arm1: [arm(1), [3.0, 14.8, 1.0]], arm2: [arm(-1), [-3.0, 14.8, 1.0]] } };
}
