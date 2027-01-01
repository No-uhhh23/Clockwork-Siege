// The Furnace Titan: a walking kiln of riveted iron plates over a molten core, chimneys on its shoulders, a smith's hammer and tongs for hands.
// Part: door (the round furnace door in its chest, hinged on its left edge).
(MB, kitFor, HD, X) => {
  const B = new MB(), K = kitFor(B), M = X.KAG_M, { swingD, swingT, gLerp3, lerp } = X, TAU = Math.PI * 2, PI = Math.PI, om = PI / 5; HD.tol *= 1.5;
  const prof = [[6.0, 1.5], [6.6, 4.0], [7.6, 5.0], [8.8, 5.55], [10.2, 5.95], [11.6, 6.05], [13.0, 5.95], [14.2, 5.7], [15.4, 5.15], [16.2, 4.55], [17.0, 2.7], [17.3, 0]];
  const rad = y => { for (let i = 1; i < prof.length; i++) if (y <= prof[i][0]) return lerp(prof[i - 1][1], prof[i][1], Math.max(0, (y - prof[i - 1][0]) / (prof[i][0] - prof[i - 1][0]))); return 0; };
  // a round boss on a shaft along x
  const hub = (x, y, z, r, w, s) => { B.push().t(x, y, z).rz(-s * PI / 2); B.revolve(HD.fillet([[0, -w], [r * 0.9, -w], [r, -w * 0.7], [r, w * 0.6], [r * 0.72, w], [r * 0.5, w * 0.92], [r * 0.4, w * 1.3], [0, w * 1.35]], r * 0.08, 2), 26, { angle: 50 }); B.pop(); };
  // ---- the legs
  for (const s of [-1, 1]) {
    swingD(B, s * 3.0, 7.0, 0, 1, 0, 0, 0.24, om, s > 0 ? 1 : 0);
    B.mat(M.soot); B.sweep([[s * 2.6, 7.4, 0], [s * 3.2, 5.4, 0.45], [s * 3.3, 3.6, 0.5], [s * 3.4, 1.2, 0.1]], [1.5, 1.35, 1.1, 1.2], { sub: 4 });
    B.push().t(s * 3.1, 5.55, 0.35).rx(-0.12); B.mat(M.iron); B.shell([0, 0, 0], [1.85, 1.75, 1.95], s > 0 ? -20 : -200, s > 0 ? 200 : 20, -62, 68, 0.2, { axis: 'y', rivets: [7, 2], riv: M.rivet, rr: 0.15 }); B.pop();
    B.mat(M.molten); B.push().t(s * 3.3, 3.65, 0.55).torus(1.25, 0.2).pop();
    B.mat(M.ironL); B.sculpt([{ b: [[s * 3.32, 3.75, 1.45], [1.15, 1.2, 0.75]] }, { b: [[s * 3.32, 3.75, 2.05], [0.5, 0.55, 0.4]], k: 0.2 }], { cell: 0.22 }); B.mat(M.rivet); for (let i = 0; i < 8; i++) { const a = i / 8 * TAU, c = Math.cos(a), d = Math.sin(a); B.rivet([s * 3.32 + c * 0.85, 3.75 + d * 0.9, 1.95], [s * 3.32 + c * 1.2, 3.75 + d * 1.2, 4], 0.14); }
    B.mat(M.iron); B.push().t(s * 3.4, 0, 0.15); B.revolve(HD.fillet([[1.5, 0.9], [1.78, 1.0], [1.62, 1.35], [1.45, 2.3], [1.55, 2.95], [1.72, 3.1], [1.55, 3.2], [1.2, 3.1]], 0.1, 2), 34, { open: true, angle: 45 }); B.pop();
    B.mat(M.copper); B.push().t(s * 3.4, 2.3, 0.15).torus(1.5, 0.13).pop(); B.mat(M.iron); B.sculpt([{ q: [[s * 3.4, 0.62, 1.0], [1.55, 0.6, 2.2], 0.45] }, { b: [[s * 3.4, 0.95, 1.6], [1.35, 0.8, 1.6]], k: 0.3 }], { cell: 0.24 });
    B.mat(M.ironL); B.shell([s * 3.4, 0.5, 1.5], [1.6, 1.35, 1.95], -78, 78, 18, 82, 0.14, { rivets: [5, 2], riv: M.rivet, rr: 0.13 });
    B.mat(M.molten); for (const [dx, y, l] of [[-0.45, 3.0, 1.1], [0.1, 2.75, 1.5], [0.5, 3.05, 0.8]]) B.sweep([[s * 3.3 + dx, y, 1.62], [s * 3.3 + dx * 1.05, y - l * 0.6, 1.72], [s * 3.3 + dx * 1.05, y - l, 1.78]], [0.1, 0.1, 0.17], { sub: 2, n: 7, wear: 0 });
    B.nospin();
  }
  // ---- the kiln: a hot core, and over it three courses of bent, riveted plates with fire in the seams
  B.mat(M.soot); B.revolve(HD.fillet(prof.map(([y, r]) => [Math.max(0, r - 0.22), y]), 0.3, 2), 48, { angle: 60 });
  B.mat(M.heat); for (const [y0, y1] of [[7.0, 8.1], [9.75, 10.35], [13.0, 13.55]]) B.revolve([0, 0.5, 1].map(t => { const y = lerp(y0, y1, t); return [rad(y) - 0.1, y]; }), 48, { open: true, wear: 0 });
  const seams = [];
  const course = (n, y0, y1, a0, a1, out, m) => { const st = (a1 - a0) / n; for (let i = 0; i < n; i++) { B.mat(i % 2 ? m : M.iron); B.wrap(rad, a0 + i * st + 1.3, a0 + (i + 1) * st - 1.3, y0, y1, 0.17, { out, rivets: [4, 4], riv: M.rivet, rr: 0.13 }); if (i) seams.push([a0 + i * st, y0, y1]); } };
  course(8, 8.0, 9.9, 0, 360, -0.05, M.ironL); course(6, 10.25, 13.1, 31, 329, 0, M.ironL); course(8, 13.45, 15.5, 0, 360, 0, M.ironL); seams.push([0, 8.0, 9.9], [0, 13.6, 15.5]);
  B.mat(M.molten); for (const [a, y0, y1] of seams) { const g = a * PI / 180, k = 0.02 + (a * 7 % 5) * 0.012; B.sweep([0, 0.25, 0.5, 0.75, 1].map((t, i) => { const y = lerp(y0, y1, t), r = rad(y) + 0.02, q = g + (i % 2 ? k * 0.3 : -k * 0.3); return [Math.sin(q) * r, y, Math.cos(q) * r]; }), [0.05, 0.13, 0.09, 0.13, 0.04], { sub: 1, n: 6, wear: 0 }); }
  for (const [y, r] of [[10.08, 0.24], [13.28, 0.24], [15.62, 0.2]]) { B.mat(M.iron); B.push().t(0, y, 0); B.revolve([[rad(y) + 0.02, -0.17], [rad(y) + 0.32, -0.15], [rad(y) + 0.38, 0], [rad(y) + 0.32, 0.15], [rad(y) + 0.02, 0.17]], 48, { open: true, angle: 45, wear: 1 }); B.pop(); B.mat(M.rivet); for (let i = 0; i < 24; i++) { const a = i / 24 * TAU, c = Math.sin(a), s = Math.cos(a), R = rad(y) + 0.36; B.rivet([c * R, y, s * R], [c * 99, y, s * 99], 0.13); } }
  // the grate of vents low on the belly, and the pan under it
  for (let i = 0; i < 16; i++) { const a = (i + 0.5) / 16 * TAU, c = Math.sin(a), s = Math.cos(a), R = rad(7.55) + 0.05; B.mat(M.iron); B.sweep([[c * (rad(6.75) + 0.1), 6.75, s * (rad(6.75) + 0.1)], [c * (R + 0.18), 7.5, s * (R + 0.18)], [c * (rad(8.1) + 0.12), 8.1, s * (rad(8.1) + 0.12)]], 0.24, { sub: 3 }); }
  B.mat(M.moltenY); B.revolve([[rad(7.0) - 0.02, 7.0], [rad(7.4) - 0.02, 7.4], [rad(7.75) - 0.02, 7.75]], 48, { open: true, wear: 0 });
  // the shoulder yoke and dome on top
  B.mat(M.iron); B.push().t(0, 0, 0); B.revolve(HD.fillet([[4.75, 15.75], [4.72, 16.05], [4.0, 16.75], [2.6, 17.25], [0, 17.45]], 0.2, 3), 44, { open: true, angle: 50 }); B.pop(); B.mat(M.rivet); for (let i = 0; i < 18; i++) { const a = i / 18 * TAU, c = Math.sin(a), s = Math.cos(a); B.rivet([c * 4.3, 16.52, s * 4.3], [c * 12, 24, s * 12], 0.14); }
  // the furnace mouth: firebrick round a white-hot heart
  B.mat(M.iron); B.push().t(0, 12.0, 5.2).rx(PI / 2); B.revolve(HD.fillet([[2.5, -0.6], [3.0, 0.0], [3.02, 0.3], [2.75, 0.5], [2.5, 0.42], [2.42, -0.4]], 0.09, 2), 40, { open: true, angle: 45 }); B.pop();
  for (let i = 0; i < 14; i++) { const a = i / 14 * TAU, b = (i + 0.86) / 14 * TAU, q = [0, 0.5, 1].map(t => { const g = lerp(a, b, t); return [Math.cos(g) * 2.2, 12 + Math.sin(g) * 2.2, 5.45]; }); B.mat(M.clay); B.sweep(q, 0.27, { sub: 2, flat: [1, 1] }); }
  B.mat(M.hole); B.push().t(0, 12.0, 5.35).rx(PI / 2).s(1, 0.3, 1).sphere(2.05).pop(); B.mat(M.molten); B.push().t(0, 12.0, 5.35).s(1, 1, 0.42).sphere(1.75).pop(); B.mat(M.moltenY); B.push().t(0, 12.0, 5.6).s(1, 1, 0.42).sphere(1.15).pop();
  for (let i = 0; i < 5; i++) K.flame([(i - 2) * 0.55, 11.6, 5.75], [(i - 2) * 0.12, 1, 0.1], 1.3 + (i % 2) * 0.5, 0.3, M.molten, M.moltenY, i % 2 ? 1 : -1);
  B.mat(M.copper); for (const s of [-1, 1]) K.gear(s * 6.25, 11.6, -1.4, 1.35, 'x', 14, 0.32, M.copper, 0);
  // ---- shoulders, chimneys, arms
  for (const s of [-1, 1]) {
    B.mat(M.soot); K.ball(s * 5.5, 15.6, 0, 1.55); B.mat(M.ironL); B.shell([s * 5.35, 15.55, -0.1], [2.35, 2.0, 2.45], s > 0 ? -38 : -112, s > 0 ? 112 : 38, -68, 68, 0.24, { rivets: [6, 5], riv: M.rivet, rr: 0.17 }); B.mat(M.iron); B.shell([s * 5.6, 14.75, -0.1], [2.25, 1.9, 2.3], s > 0 ? 8 : -118, s > 0 ? 118 : -8, -62, 62, 0.2, { rivets: [4, 4], riv: M.rivet, rr: 0.14 });
    { const x = s * 4.7, z = -1.65; B.push().t(x, 16.6, z).rz(-s * 0.035).rx(-0.06); B.mat(M.iron); B.revolve(HD.fillet([[1.5, -0.6], [1.35, 0.3], [0.98, 0.8], [0.88, 2.6], [0.84, 4.6], [1.12, 5.1], [1.2, 5.5], [1.0, 5.75], [0.78, 5.5], [0.72, 4.6]], 0.12, 2), 26, { open: true, angle: 45 }); B.mat(M.copper); for (const y of [1.1, 2.7, 4.3]) B.push().t(0, y, 0).torus(0.95, 0.12).pop(); B.mat(M.rivet); for (let i = 0; i < 9; i++) { const a = i / 9 * TAU, c = Math.cos(a), d = Math.sin(a); B.rivet([c * 1.16, 5.28, d * 1.16], [c * 9, 5.6, d * 9], 0.1); } B.mat(M.molten); B.push().t(0, 4.95, 0); B.revolve([[0.78, 0], [0, 0.0001]], 18, { open: true, wear: 0 }); B.pop(); B.pop(); }
    for (let i = 0; i < 4; i++) { swingT(B, s * 4.8, 22.0, -1.9, 1, 0, 0, 0.16, 4 + i * 1.3, i % 2); K.flame([s * 4.85 + (i - 1.5) * 0.36, 21.6, -1.95 + (i % 2) * 0.3], [(i - 1.5) * 0.18, 1, -0.3], 2.0 + (i % 2) * 0.8, 0.5, M.molten, M.moltenY, i % 2 ? 1 : -1); B.nospin(); }
    swingD(B, s * 5.6, 15.2, 0, 1, 0, 0, 0.16, om, s > 0 ? 0 : 1);
    const E = [s * 7.4, 10.0, 1.0], W = [s * 7.6, 5.8, 2.15]; B.mat(M.soot); B.sweep([[s * 6.1, 15.2, 0], [s * 7.1, 12.6, 0.4], E], [1.05, 0.95, 0.8], { sub: 4 }); B.mat(M.iron); B.push().t(s * 6.95, 12.5, 0.45).rz(s * 0.22).rx(-0.2); B.revolve(HD.fillet([[1.0, -1.5], [1.25, -1.45], [1.35, 0], [1.2, 1.35], [0.95, 1.4]], 0.12, 2), 26, { open: true, angle: 45 }); B.mat(M.copper); B.push().t(0, -0.9, 0).torus(1.33, 0.12).pop(); B.pop();
    B.mat(M.ironL); hub(E[0], E[1], E[2], 1.15, 0.95, s); B.mat(M.molten); B.push().t(...E).rz(PI / 2).torus(1.16, 0.09).pop();
    B.mat(M.soot); B.sweep([E, gLerp3(E, W, 0.5), W], 0.72, { sub: 2 }); B.mat(M.iron); B.push().t(...gLerp3(E, W, 0.56)).rx(-0.27); B.revolve(HD.fillet([[0.85, -1.55], [1.15, -1.5], [1.32, -1.2], [1.12, 0.2], [1.1, 1.1], [0.8, 1.2]], 0.1, 2), 26, { open: true, angle: 45 }); B.mat(M.rivet); for (let i = 0; i < 10; i++) { const a = i / 10 * TAU, c = Math.cos(a), d = Math.sin(a); B.rivet([c * 1.28, -1.22, d * 1.28], [c * 9, -1.6, d * 9], 0.13); } B.pop();
    // a fist of iron fingers round the tool's shaft
    B.mat(M.soot); B.sculpt([{ b: [[W[0], 5.2, 2.35], [1.0, 0.9, 1.0]] }, ...[0, 1, 2, 3].map(i => ({ s: [[W[0] + s * 0.75, 5.55 - i * 0.42, 2.85], [W[0] - s * 0.55, 5.5 - i * 0.42, 3.2], 0.33, 0.28], k: 0.08 })), { s: [[W[0] - s * 0.8, 5.5, 2.2], [W[0] - s * 0.3, 4.9, 3.25], 0.36, 0.28], k: 0.12 }], { cell: 0.19 });
    if (s > 0) {
      B.mat(M.copper); B.sweep([[7.6, 6.3, 2.2], [7.6, 4, 2.55], [7.6, 0.9, 2.95]], 0.32, { sub: 1 }); B.mat(M.rope); for (let i = 0; i < 5; i++) K.seg([7.6, 3.9 - i * 0.3, 2.52 + i * 0.04], [7.6, 3.72 - i * 0.3, 2.55 + i * 0.04], 0.4);
      B.mat(M.iron); B.sculpt([{ q: [[7.6, 1.2, 3.0], [0.85, 0.75, 1.1], 0.22] }, { q: [[7.6, 1.2, 4.35], [1.12, 1.0, 0.5], 0.2], k: 0.25 }, { s: [[7.6, 1.2, 2.2], [7.6, 1.35, 0.75], 0.75, 0.22], k: 0.3 }], { cell: 0.17 }); B.mat(M.copper); B.push().t(7.6, 1.2, 3.65).rx(PI / 2).s(1, 1, 0.9).torus(1.05, 0.13).pop(); B.mat(M.heat); B.sculpt([{ q: [[7.6, 1.2, 4.85], [0.98, 0.86, 0.14], 0.1] }], { cell: 0.14 });
    } else {
      B.mat(M.ironL); for (const d of [-1, 1]) B.sweep([[-7.6 + d * 0.3, 5.9, 2.3], [-7.6 + d * 0.42, 3.9, 2.75], [-7.6 - d * 0.12, 2.75, 3.1], [-7.6 - d * 1.05, 1.9, 3.5], [-7.6 - d * 0.95, 1.05, 4.1], [-7.6 - d * 0.45, 0.8, 4.75]], [0.26, 0.24, 0.3, 0.3, 0.24, 0.17], { sub: 4, flat: [1, 0.75] }); B.mat(M.copper); B.push().t(-7.6, 2.72, 3.15).rx(PI / 2 - 0.4); B.revolve([[0, -0.45], [0.36, -0.4], [0.4, 0.4], [0, 0.5]], 16); B.pop(); B.mat(M.molten); B.sculpt([{ q: [[-7.6, 0.85, 4.3], [0.62, 0.42, 0.65], 0.2] }], { cell: 0.18 }); B.mat(M.moltenY); K.ball(-7.6, 1.1, 4.4, 0.4, 1, 0.6, 1);
    }
    B.nospin();
  }
  B.push().t(0, 18.5, 2.0).s(1.24, 1.24, 1.24).t(0, -17.0, -1.2);
  // ---- the head: a squat iron hood over a furnace grin
  B.mat(M.soot); B.push().t(0, 17.1, 1.2); B.revolve([[1.9, -0.6], [2.0, 0], [1.6, 0.8]], 28, { open: true }); B.pop();
  B.mat(M.iron); B.sculpt([
    { b: [[0, 17.85, 1.6], [2.25, 1.7, 2.1]] }, { q: [[0, 17.25, 2.75], [1.45, 0.5, 0.95], 0.35], k: 0.4 }, { s: [[0.2, 18.1, 4.05], [2.1, 19.0, 2.75], 0.42, 0.34], mir: true, k: 0.14, m: M.ironL }, { s: [[0, 18.3, 3.8], [0, 17.45, 4.15], 0.3, 0.42], k: 0.16, m: M.ironL }, { b: [[1.65, 17.45, 2.8], [0.5, 0.45, 0.85]], mir: true, k: 0.2, m: M.ironL },
    { s: [[1.75, 17.2, 1.9], [1.15, 15.35, 3.5], 0.5, 0.42], mir: true, k: 0.2 }, { b: [[0, 15.2, 3.65], [1.2, 0.5, 0.65]], k: 0.25, m: M.ironL }, { b: [[0.95, 17.95, 3.75], [0.78, 0.26, 0.85], [0, 0.2, 0.45]], mir: true, cut: true, k: 0.06, m: M.hole }, { q: [[0, 16.3, 3.6], [1.3, 0.72, 0.95], 0.3], cut: true, k: 0.08, m: M.hole }, { b: [[0.28, 17.3, 4.5], [0.12, 0.1, 0.2]], mir: true, cut: true, k: 0.03, m: M.hole },
  ], { cell: 0.13, base: true });
  B.mat(M.moltenY); for (const s of [-1, 1]) B.push().t(s * 0.95, 17.9, 3.3).rz(s * 0.45).s(2.3, 0.6, 1).sphere(0.17).pop(); B.mat(M.molten); B.push().t(0, 16.25, 3.0).s(1.15, 0.72, 0.2).sphere(1).pop();
  for (let i = 0; i < 5; i++) { const x = (i - 2) * 0.42, L = 0.9 + (i * 3 % 4) * 0.35; B.mat(M.molten); B.sweep([[x, 15.55, 4.1], [x, 15.45 - L * 0.5, 4.28], [x, 15.4 - L, 4.24]], [0.16, 0.07, 0.17], { sub: 3, n: 7, wear: 0 }); }
  B.mat(M.rivet); for (let i = 0; i < 9; i++) { const f = (i - 4) / 4, x = f * 1.15, z = 4.1 - f * f * 0.5, L = 0.75 + (i % 2) * 0.28; K.horn([x, 16.98, z], [0, -1, 0.1], L, 0.15, 0.12); K.horn([x * 0.95, 15.55, z + 0.05], [f * 0.1, 1, 0.1], L * 0.9, 0.15, 0.12); } for (const s of [-1, 1]) K.horn([s * 1.35, 15.5, 3.85], [s * 0.7, 0.6, 0.6], 2.3, 0.28, 0.45, [0, 1, 0]);
  for (const s of [-1, 1]) K.gash([[s * 1.9, 18.9, 2.6], [s * 2.15, 18.2, 2.65], [s * 1.95, 17.6, 3.2], [s * 1.75, 16.9, 3.4]], 0.07, M.molten, 5 + s);
  B.mat(M.iron); B.shell([0, 17.8, 1.6], [2.35, 1.8, 2.25], -13, 13, -80, 50, 0.24, { rivets: [2, 7], riv: M.rivet, rr: 0.13 }); for (const s of [-1, 1]) { B.mat(M.copper); B.push().t(s * 2.15, 18.0, 1.4).rz(s * PI / 2); B.revolve([[0, 0.25], [0.65, 0.2], [0.7, -0.15], [0.3, -0.35], [0, -0.35]], 20); B.pop(); B.mat(M.ironL); B.sweep([[s * 1.6, 18.9, 1.5], [s * 2.7, 19.5, 1.35], [s * 3.3, 20.7, 1.5], [s * 3.0, 21.9, 2.1]], t => 0.5 * (1 - t) * (1 + 0.06 * Math.sin(t * 60)) + 0.01, { sub: 6, wear: 1 }); }
  B.pop();
  // ---- a ridge of iron thorns on its shoulders, the burnt dead heaped between them, cages over the coals
  for (const s of [-1, 1]) { B.mat(M.rivet); for (let i = 0; i < 5; i++) { const a = 0.15 + i * 0.3; K.horn([s * (5.1 + Math.sin(a) * 1.9), 15.6 + Math.cos(a) * 1.7, 0.2 + (i % 2 ? 1.0 : -0.8)], [s * Math.sin(a), Math.cos(a), 0.1], 2.3 - i * 0.22, 0.32, 0.3); }
    for (let i = 0; i < 6; i++) K.skullet([s * (3.2 + (i % 3) * 0.62), 16.75 + (i > 2 ? 0.62 : 0) - (i % 3) * 0.1, 2.5 - (i % 3) * 0.5 - (i > 2 ? 0.3 : 0)], 0.56, s * (0.4 + i * 0.7), (i % 3 - 1) * 0.2, i % 2 ? M.clay : ['#8b7c62', 0.7, 0, 0], { cell: 0.2, hole: M.hole, eye: i % 2 ? null : M.molten });
    K.gibbet([s * 5.9, 8.9, 2.4], 0.7, 0.85, { chain: M.ironL, iron: M.iron, bone: ['#8b7c62', 0.7, 0, 0], hole: M.hole, ry: s * 0.4, eye: M.molten }); }
  // ---- the sacred rope round the waist, slag ladles on chains, paper streamers half burnt
  B.mat(M.rope); K.ropeBand(0, 6.85, 0, 4.75, 4.75, 0, 'y'); K.ropeBand(0, 6.5, 0, 4.3, 4.3, 0.1, 'y');
  for (let i = 0; i < 6; i++) { const a = [-0.95, -0.35, 0.35, 0.95, 2.5, -2.5][i], x = Math.sin(a) * 4.75, z = Math.cos(a) * 4.75; swingT(B, x, 6.8, z, 1, 0, 0, 0.12, 1.5 + i * 0.3, i % 2); B.mat(M.iron); K.chain([x, 6.8, z], [x, 4.7, z], 6, 0.12); B.mat(M.iron); B.push().t(x, 4.3, z); B.revolve(HD.fillet([[0, -0.45], [0.35, -0.42], [0.52, -0.1], [0.58, 0.25], [0.48, 0.25], [0.4, 0]], 0.05, 2), 18, { open: true, angle: 45 }); B.pop(); B.mat(M.molten); K.ball(x, 4.42, z, 0.47, 1, 0.3, 1); B.nospin(); }
  // ======== the furnace door
  const Dr = new MB(), Q = kitFor(Dr); Dr.mat(M.ironL); Dr.push().t(2.3, 0, 0).rx(PI / 2); Dr.revolve(HD.fillet([[0, -0.15], [2.5, -0.15], [2.62, 0], [2.62, 0.4], [2.45, 0.56], [2.15, 0.52], [2.05, 0.3], [0, 0.42]], 0.07, 2), 44, { angle: 40 }); Dr.pop();
  Dr.mat(M.molten); for (let i = 0; i < 5; i++) { const x = (i - 2) * 0.68, h = 1.45 - Math.abs(i - 2) * 0.3; Dr.push().t(2.3 + x, 0, 0.36).s(0.17, h, 0.1).sphere(1).pop(); } Dr.mat(M.iron); for (let i = 0; i < 6; i++) { const x = (i - 2.5) * 0.68, h = Math.sqrt(4.4 - x * x) - 0.15; Dr.sweep([[2.3 + x, -h, 0.42], [2.3 + x, 0, 0.6], [2.3 + x, h, 0.42]], 0.13, { sub: 3, n: 8 }); }
  Dr.mat(M.rivet); for (let i = 0; i < 16; i++) { const a = i / 16 * TAU; Dr.rivet([2.3 + Math.cos(a) * 2.33, Math.sin(a) * 2.33, 0.56], [2.3 + Math.cos(a) * 2.33, Math.sin(a) * 2.33, 9], 0.13); }
  Dr.mat(M.copper); for (const y of [-1.25, 1.25]) { Dr.push().t(-0.1, y, 0.2); Dr.revolve(HD.fillet([[0, -0.4], [0.3, -0.38], [0.3, 0.38], [0, 0.42]], 0.05, 2), 16); Dr.pop(); Dr.sweep([[-0.1, y, 0.42], [1.2, y * 0.98, 0.66], [2.9, y * 0.9, 0.64], [3.7, y * 0.75, 0.6]], [0.3, 0.26, 0.2, 0.05], { sub: 4, flat: [1, 0.45], up: [0, 0, 1] }); }
  Dr.mat(M.ironL); Dr.sweep([[4.35, -0.75, 0.5], [4.45, -0.55, 1.0], [4.45, 0.55, 1.0], [4.35, 0.75, 0.5]], 0.15, { sub: 4 });
  return { body: B, parts: { door: [Dr, [-2.3, 12.0, 6.0]] } };
}
