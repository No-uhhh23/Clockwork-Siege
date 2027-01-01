// The Long Shadow: a starved black iron giant, hunched, a furnace heart in an open ribcage, a pale-ash mask with a burning crack, a hanging
// jaw, horns swept back. Parts: skull, armA / armB (shoulder), foreA / foreB (elbow, with the mallet).
(MB, kitFor, HD, X) => {
  const B = new MB(), K = kitFor(B), M = X.KAGE_MAT, { swingD, swingT, mobKey, KAGE_ARM, lerp } = X, TAU = Math.PI * 2, PI = Math.PI, om = PI / 6.6;
  const ash0 = ['#7d7468', 0.62, 0.15, 0];
  // ---- legs: wasted thighs, bare knee joints, a tendon rod behind the shin, long clawed feet
  for (const s of [-1, 1]) {
    const hip = [s * 1.05, 10.5, -0.2], kn = [s * 1.32, 5.6, 1.05], an = [s * 1.22, 1.15, -0.55];
    swingD(B, ...hip, 1, 0, 0, 0.3, om, s > 0 ? 1 : 0);
    B.mat(M.black); B.sweep([hip, [s * 1.35, 8.6, 0.55], [s * 1.36, 6.8, 0.95], kn], [0.42, 0.52, 0.33, 0.27], { sub: 4 }); B.sweep([kn, [s * 1.35, 4.2, 0.35], [s * 1.28, 2.6, -0.25], an], [0.27, 0.38, 0.23, 0.17], { sub: 4 });
    B.mat(M.iron); B.push().t(...kn).rz(PI / 2); B.revolve(HD.fillet([[0, -0.5], [0.3, -0.48], [0.46, -0.24], [0.46, 0.24], [0.3, 0.48], [0, 0.5]], 0.06, 2), 18); B.pop(); K.ball(...an, 0.27);
    K.seg([kn[0], kn[1] - 0.3, kn[2] - 0.5], [an[0], an[1] + 0.3, an[2] - 0.32], 0.07); B.mat(M.spike); K.horn([kn[0], kn[1] + 0.1, kn[2] + 0.3], [0, 0.55, 1], 1.15, 0.16, 0.35, [0, 1, 0]);
    B.mat(M.soot); B.shell([s * 1.36, 8.2, 0.55], [0.62, 1.7, 0.62], s > 0 ? 15 : -150, s > 0 ? 150 : -15, -58, 58, 0.07, { axis: 'y', rim: 0.8, rivets: [2, 5], riv: M.spike, rr: 0.05 });
    B.mat(M.spike); B.sweep([[s * 1.34, 3.7, -0.15], [s * 1.36, 2.9, -0.75], [s * 1.36, 2.2, -1.45]], [0.13, 0.1, 0.01], { sub: 3, flat: [0.5, 1.4] });
    B.mat(M.iron); B.sculpt([{ s: [[an[0], 0.75, an[2] - 0.2], [an[0], 0.36, an[2] + 1.3], 0.32, 0.27] }, { b: [[an[0], 0.3, an[2] + 1.35], [0.48, 0.24, 0.45]], k: 0.15 }], { cell: 0.11, base: true });
    B.mat(M.spike); for (const f of [-1, 0, 1]) K.horn([an[0] + f * 0.3, 0.32, an[2] + 1.6], [f * 0.22, 0.05, 1], 1.15, 0.14, 0.3, [0, -1, 0]); K.horn([an[0], 0.5, an[2] - 0.35], [0, -0.1, -1], 0.75, 0.12, 0.5, [0, -1, 0]);
    B.nospin();
  }
  // ---- the pelvis, one bent bone of iron, with hip gears and a ragged loin-cloth
  B.mat(M.black); B.sculpt([{ b: [[0, 10.75, -0.25], [0.95, 0.5, 0.6]] }, { b: [[0.95, 10.85, -0.25], [0.5, 0.72, 0.42], [0, 0, -0.35]], mir: true, k: 0.25 }, { s: [[0, 10.6, 0.1], [0, 10.0, 0.25], 0.35, 0.16], k: 0.2 }], { cell: 0.13, base: true });
  K.gear(1.32, 10.5, -0.2, 0.46, 'x', 9, 0.14, M.brass, 0).gear(-1.32, 10.5, -0.2, 0.46, 'x', 9, 0.14, M.brass, 0);
  for (let i = 0; i < 6; i++) { const f = i < 3, x = f ? (i - 1) * 0.55 : (i - 4) * 0.6, z = f ? 0.42 : -0.85; swingT(B, x, 10.5, z, 1, 0, 0, 0.16, 1.1 + i * 0.13, i % 2); K.strip(x, 10.6, z, 0.62, 3.0 + ((i * 37) % 5) * 0.35, i % 3 ? M.cloth : M.clothB, { out: [0, f ? 0.25 : -0.4] }); B.nospin(); }
  // ---- the spine: hooked vertebrae with long blades
  const sp = t => [0, 10.9 + 7.4 * t, -0.3 - 0.5 * Math.sin(PI * t) + 1.4 * t * t * t];
  B.mat(M.black); B.sweep([0, 0.2, 0.4, 0.6, 0.8, 1].map(sp), 0.25, { sub: 4 });
  for (let i = 1; i < 12; i++) { const a = sp(i / 12); B.mat(M.iron); B.push().t(...a); B.revolve(HD.fillet([[0, -0.2], [0.3, -0.2], [0.42, 0], [0.3, 0.2], [0, 0.2]], 0.05, 1), 14); B.pop(); B.mat(M.spike); K.horn([0, a[1], a[2] - 0.28], [0, 0.4, -1], 0.85 + Math.sin(i / 11 * PI) * 1.15, 0.13, 0.3, [0, 1, 0]); for (const s of [-1, 1]) K.horn([s * 0.3, a[1], a[2] - 0.1], [s, 0.1, -0.4], 0.4, 0.07, 0.2); }
  // ---- the ribs: single bent bars, each hooked at its end, round the burning heart
  for (let r = 0; r < 7; r++) { const s0 = sp(0.36 + r * 0.075), y = s0[1], q = Math.sin((r + 1) / 8 * PI), rx = 1.25 + q * 0.55, rz = 0.95 + q * 0.35, zc = s0[2] + rz; for (const s of [-1, 1]) { const p = []; for (let k = 0; k <= 6; k++) { const ph = k / 6 * PI * 0.88; p.push([s * Math.sin(ph) * rx, y - 0.5 * ph / PI - 0.18 * Math.sin(ph), zc - Math.cos(ph) * rz]); } B.mat(M.rib); B.sweep(p, [0.09, 0.14, 0.15, 0.13, 0.05], { sub: 3, flat: [0.75, 1.35] }); } }
  { const a = sp(0.42), b = sp(0.86); B.mat(M.iron); B.sweep([[0, a[1] - 0.9, a[2] + 2.0], [0, (a[1] + b[1]) / 2, a[2] + 2.42], [0, b[1] - 0.2, b[2] + 1.65]], [0.05, 0.16, 0.17], { sub: 4, flat: [1.5, 0.7] }); }
  { const c = sp(0.6); B.mat(M.heat); B.sculpt([{ b: [[0, c[1], c[2] + 0.95], [0.85, 1.05, 0.72]] }, { b: [[0.35, c[1] + 0.55, c[2] + 0.85], [0.5, 0.55, 0.5]], mir: true, k: 0.15 }], { cell: 0.17, base: true }); B.mat(M.ember); K.ball(0, c[1] + 0.1, c[2] + 1.15, 0.6); B.mat(M.eye); K.ball(0, c[1] + 0.15, c[2] + 1.42, 0.3); B.mat(M.iron);
    for (let i = 0; i < 6; i++) { const a = i / 6 * TAU + 0.3, A = Math.cos(a), S = Math.sin(a); B.sweep([[A * 0.5, c[1] + S * 0.6, c[2] + 0.25], [A * 1.0, c[1] + S * 1.18, c[2] + 0.9], [A * 0.65, c[1] + S * 0.75, c[2] + 1.55], [A * 0.12, c[1] + 0.1 + S * 0.14, c[2] + 1.8]], 0.055, { sub: 3, n: 6 }); } }
  B.mat(M.iron); { const c = sp(0.5); K.chain([0.3, c[1] - 0.1, c[2] + 1.35], [0.3, c[1] - 2.2, c[2] + 1.2], 7, 0.08); }
  // ---- shoulders: a bent yoke, three lapped plates a side, a crest of long thorns, the cloak
  const sh = [1.95, 18.0, 0.7];
  B.mat(M.black); B.sweep([[-1.95, 18.05, 0.7], [-1.1, 18.55, 0.45], [0, 18.25, 0.35], [1.1, 18.55, 0.45], [1.95, 18.05, 0.7]], [0.26, 0.3, 0.34, 0.3, 0.26], { sub: 4 });
  for (const s of [-1, 1]) {
    for (let l = 0; l < 4; l++) { B.mat(l % 2 ? M.iron : M.soot); B.push().t(s * (1.95 + l * 0.2), 18.3 - l * 0.42, 0.65).rz(-s * l * 0.13); B.shell([0, 0, 0], [1.05 + l * 0.06, 0.92, 1.12 + l * 0.05], s > 0 ? -28 + l * 14 : -44 - l * 14, s > 0 ? 44 + l * 14 : 28 - l * 14, -62, 62, 0.075, { rim: 1, rivets: [2, 7], riv: M.spike, rr: 0.045 }); B.pop(); }
    B.mat(M.spike); for (let k = 0; k < 5; k++) K.horn([s * (1.45 + k * 0.33), 19.15 - k * 0.2, 0.65 + (k % 2 ? 0.45 : -0.35)], [s * (0.15 + k * 0.28), 1, -0.15], 2.7 - k * 0.38, 0.16, 0.22, [s * 0.4, 0, -1]);
    for (let i = 0; i < 4; i++) { const x = s * (0.35 + i * 0.5), L = 5.8 + ((i * 29 + (s > 0 ? 7 : 0)) % 5) * 0.85; swingT(B, x, 18.3, -0.75, 1, 0, 0.2 * s, 0.12, 0.8 + i * 0.17, (i + (s > 0 ? 1 : 0)) % 2); K.strip(x, 18.45 - i * 0.1, -0.5, 0.95, L, i % 2 ? M.clothB : M.cloth, { out: [s * 0.35, -0.9] }); B.nospin(); }
  }
  B.mat(M.black); B.sweep([[0, 18.2, 0.6], [0, 18.9, 1.0], [0, 19.75, 2.05]], [0.3, 0.22, 0.22], { sub: 4 }); B.mat(M.iron); for (let i = 1; i < 5; i++) { B.push().t(0, 18.25 + i * 0.32, 0.65 + i * i * 0.055 + i * 0.05).rx(0.6).torus(0.24, 0.085).pop(); }
  mobKey(B, 0, 16.4, -1.1, 1.7, -PI / 2 - 0.35);
  // ---- fire shows through the cracks in its iron; its dead hang from its shoulders; old spears stand in its back
  for (const s of [-1, 1]) {
    K.gash([[s * 1.36, 5.05, 1.3], [s * 1.42, 4.3, 0.74], [s * 1.28, 3.5, 0.42], [s * 1.34, 2.7, 0.0]], 0.075, M.ember, 3 + s);
    K.gash([[s * 1.3, 9.9, 0.42], [s * 1.52, 9.2, 0.82], [s * 1.34, 8.5, 1.22], [s * 1.5, 7.6, 1.28]], 0.07, M.ember, 8 + s);
    K.gash([[s * 0.35, 18.5, 0.78], [s * 0.95, 18.35, 0.82], [s * 1.5, 18.1, 1.0]], 0.06, M.ember, 12 + s);
    K.gibbet([s * 3.0, 17.3, -0.3], 1.5, 0.62, { chain: M.iron, iron: M.spike, bone: ash0, hole: M.black, ry: s * 0.6, eye: M.ember }); K.gibbet([s * 2.2, 17.4, -1.1], 3.6, 0.55, { chain: M.iron, iron: M.spike, bone: ash0, hole: M.black, ry: s * 2.2 });
  }
  for (const [x, y, d, L] of [[0.9, 17.6, [0.5, 1, -0.9], 4.4], [-1.2, 17.2, [-0.6, 0.9, -0.8], 5.0], [0.3, 14.6, [0.25, 0.6, -1], 3.8], [-0.5, 13.0, [-0.5, 0.4, -1], 3.2], [1.3, 16.0, [0.9, 0.5, -0.8], 3.4]]) K.stuck([x, y, -0.7], d, L, 0.075, M.rope, M.cloth);
  for (let i = 0; i < 7; i++) { const a = (i - 3) * 0.5; K.skullet([Math.sin(a) * 1.02, 10.15 - Math.cos(a) * 0.15, 0.1 + Math.cos(a) * 0.62], 0.29, a, 0.1, ash0, { cell: 0.24, hole: M.black, eye: i === 3 ? M.ember : null }); }
  // ======== the skull
  const S = new MB(), Q = kitFor(S); S.push().s(2.0, 2.0, 2.0);
  S.mat(M.black); S.sculpt([{ b: [[0, 0.95, 0.12], [0.58, 0.82, 0.85]] }, { b: [[0, 0.35, 0.3], [0.42, 0.5, 0.5]], k: 0.15 }], { cell: 0.075, base: true });
  // a long ash face eaten hollow: slanted sockets under a split brow, and a jaw that has dropped to its chest over a throat of fire
  const ash = ['#7d7468', 0.62, 0.15, 0];
  S.mat(ash); S.sculpt([
    { b: [[0, 0.82, 0.76], [0.52, 0.8, 0.4]] }, { s: [[0.06, 1.13, 1.16], [0.46, 1.42, 0.86], 0.11, 0.09], mir: true, k: 0.05 }, { b: [[0.37, 0.6, 0.86], [0.15, 0.12, 0.26], [0, 0, 0.35]], mir: true, k: 0.07 }, { s: [[0, 1.12, 1.14], [0, 0.62, 1.22], 0.05, 0.08], k: 0.07 }, { q: [[0, 0.3, 0.98], [0.27, 0.1, 0.16], 0.06], k: 0.1, m: M.ashD },
    { b: [[0.235, 0.9, 1.18], [0.2, 0.125, 0.3], [0, 0, 0.5]], mir: true, cut: true, k: 0.025, m: M.black }, { b: [[0.17, 1.28, 1.12], [0.085, 0.05, 0.14], [0, 0, 0.5]], mir: true, cut: true, k: 0.02, m: M.black }, { b: [[0.06, 0.5, 1.3], [0.045, 0.1, 0.13], [0, 0, 0.25]], mir: true, cut: true, k: 0.02, m: M.black },
    { b: [[0, 1.5, 1.1], [0.08, 0.06, 0.1]], cut: true, k: 0.02, m: M.black }, { b: [[0.4, 0.32, 0.88], [0.1, 0.2, 0.22], [0, 0, 0.2]], mir: true, cut: true, k: 0.03, m: M.black }, { s: [[-0.3, 1.66, 0.72], [-0.12, 1.3, 1.06], 0.035, 0.03], cut: true, k: 0.015, m: M.black },
  ], { cell: 0.038, base: true });
  S.mat(M.eye); for (const s of [-1, 1]) { S.push().t(s * 0.225, 0.88, 0.985).rz(s * 0.5).s(1.5, 0.6, 0.8).sphere(0.05).pop(); Q.ball(s * 0.165, 1.27, 1.02, 0.026); } Q.ball(0, 1.5, 1.035, 0.03);
  S.mat(M.glow); S.sweep([[-0.3, 1.66, 0.74], [-0.2, 1.48, 0.95], [-0.12, 1.3, 1.1]], 0.02, { sub: 2, n: 5, wear: 0 }); for (const s of [-1, 1]) S.sweep([[s * 0.24, 0.8, 1.1], [s * 0.29, 0.62, 1.13], [s * 0.25, 0.44, 1.13]], t => 0.024 * (1 - t) + 0.005, { sub: 2, n: 5, wear: 0 });
  S.mat(M.ember); S.sculpt([{ b: [[0, -0.2, 0.7], [0.27, 0.5, 0.24]] }, { b: [[0, -0.5, 0.82], [0.2, 0.2, 0.2]], k: 0.1 }], { cell: 0.08, base: true });
  S.mat(M.black); S.sculpt([{ s: [[0.4, 0.3, 0.5], [0.27, -0.85, 0.98], 0.12, 0.1], mir: true }, { b: [[0, -0.98, 1.05], [0.3, 0.16, 0.19]], k: 0.1 }, { s: [[0, -1.0, 1.1], [0, -1.5, 1.28], 0.13, 0.02], k: 0.08 }], { cell: 0.05, base: true });
  S.mat(M.ashD); for (const s of [-1, 1]) for (let i = 0; i < 4; i++) { const t = (i + 0.5) / 4; S.sweep([[s * (0.4 - t * 0.1), 0.25, 0.62 + t * 0.3], [s * (0.42 - t * 0.12), -0.2, 0.7 + t * 0.28], [s * (0.36 - t * 0.08), -0.6 - t * 0.15, 0.76 + t * 0.2]], 0.022, { sub: 2, n: 5, wear: 0 }); }
  S.mat(M.spike); for (let i = 0; i < 11; i++) { const f = (i - 5) / 5, x = f * 0.27, z = 1.1 - f * f * 0.14, L = 0.4 + ((i * 5) % 4) * 0.07 + (Math.abs(i - 5) === 3 ? 0.2 : 0); Q.horn([x, 0.24, z], [f * 0.1, -1, 0.1], L, 0.03, 0.15); Q.horn([x * 0.95, -0.9, z + 0.02], [f * 0.15, 1, 0.12], L * 0.85, 0.028, 0.12); }
  S.mat(M.black); for (const s of [-1, 1]) { const pts = [[0.3, 1.4, 0.3], [0.78, 2.1, -0.2], [1.12, 3.0, -0.95], [1.15, 3.95, -1.95], [0.9, 4.5, -2.9], [0.5, 4.6, -3.7]].map(p => [s * p[0], p[1], p[2]]); S.sweep(pts, t => 0.27 * (1 - t) * (1 + 0.06 * Math.sin(t * 90)) + 0.012, { sub: 7, wear: 0.9 }); }
  S.mat(M.spike); for (let i = 0; i < 5; i++) { const a = (i - 2) * 0.32; Q.horn([Math.sin(a) * 0.4, 1.62, 0.1 - Math.abs(a) * 0.2], [Math.sin(a) * 0.5, 1, -0.3], 0.95 - Math.abs(i - 2) * 0.18, 0.07, 0.35); }
  S.mat(M.clothB); for (let i = 0; i < 11; i++) { const a = (i - 5) * 0.2, L = 2.4 + ((i * 7) % 4) * 0.5, x = Math.sin(a); S.sweep([[x * 0.42, 1.3, -0.35], [x * 0.62, 0.7, -0.85], [x * 0.6, 1.15 - L * 0.65, -0.8], [x * 0.78, 1.15 - L, -1.0 - Math.cos(a) * 0.2]], [0.08, 0.1, 0.07, 0.01], { sub: 3, n: 5 }); }
  S.pop();
  // ======== the arms
  const E = KAGE_ARM.elbow, arm = () => {
    const A = new MB(), KA = kitFor(A); A.mat(M.iron); KA.ball(0, 0, 0, 0.56); A.push().rz(PI / 2).torus(0.52, 0.11).pop();
    A.mat(M.black); A.sweep([[0, 0, 0], [0, -1.6, 0.12], [0, -3.4, 0.1], E], [0.36, 0.46, 0.27, 0.23], { sub: 4 });
    A.mat(M.soot); A.shell([0, -1.7, 0.08], [0.52, 1.5, 0.52], -160, 160, -52, 52, 0.06, { axis: 'y', rim: 0.9, rivets: [6, 2], riv: M.spike, rr: 0.05 }); A.mat(M.iron); for (const y of [-3.3, -4.1]) A.push().t(0, y, 0.12).torus(0.27, 0.075).pop();
    A.push().t(...E).rz(PI / 2); A.revolve(HD.fillet([[0, -0.44], [0.3, -0.42], [0.42, -0.2], [0.42, 0.2], [0.3, 0.42], [0, 0.44]], 0.06, 2), 18); A.pop();
    A.mat(M.spike); KA.horn([0, E[1] + 0.1, E[2] - 0.3], [0, -0.1, -1], 1.35, 0.17, 0.35, [0, 1, 0]); KA.horn([0, -1.0, -0.4], [0, 0.4, -1], 0.75, 0.12, 0.3, [0, 1, 0]); return A;
  };
  const fore = () => {
    const F = new MB(), KF = kitFor(F), m = KAGE_ARM.mallet, w = [0, m[1] + 1.05, m[2]];
    F.mat(M.black); F.sweep([[0, 0, 0], [0, -1.4, 0.12], [0, -3.4, 0.12], w], [0.24, 0.4, 0.3, 0.38], { sub: 4 }); F.mat(M.soot); F.shell([0, -2.3, 0.08], [0.48, 1.6, 0.48], -165, 165, -58, 50, 0.07, { axis: 'y', rim: 1, rivets: [6, 2], riv: M.spike, rr: 0.05 });
    F.mat(M.spike); for (const y of [-1.7, -2.9]) for (const a of [0.6, 2.2, 3.8, 5.4]) KF.horn([Math.cos(a) * 0.5, y, 0.08 + Math.sin(a) * 0.5], [Math.cos(a), 0.2, Math.sin(a)], 0.5, 0.08, 0.3, [0, 1, 0]);
    F.mat(M.iron); F.sculpt([{ b: [[0, w[1] - 0.05, w[2]], [0.58, 0.45, 0.6]] }, ...[-0.36, -0.12, 0.12, 0.36].map(z => ({ s: [[0.4, w[1] + 0.12, w[2] + z], [0.52, w[1] - 0.38, w[2] + z], 0.14, 0.13], k: 0.05 })), { s: [[-0.45, w[1] + 0.05, w[2]], [-0.45, w[1] - 0.4, w[2] + 0.25], 0.18, 0.14], k: 0.08 }], { cell: 0.105, base: true });
    F.mat(M.spike); for (const z of [-0.36, -0.12, 0.12, 0.36]) KF.horn([0.5, w[1] + 0.14, w[2] + z], [1, 0.35, 0], 0.4, 0.075, 0.2, [0, 1, 0]);
    F.mat(M.rope); for (const z of [-1, 1]) for (const q of [0, 0.14]) F.sweep([[-0.3 + q, w[1] + 0.2, w[2] + z * 0.3], [0.1 + q, w[1] - 0.05, w[2] + z * 0.75], [q, m[1] + 1.36, m[2] + z * 1.05]], 0.085, { sub: 3, n: 6 });
    F.push().t(...m).rx(PI / 2); F.mat(M.soot); F.revolve(HD.fillet([[0, -1.72], [1.16, -1.72], [1.3, -1.5], [1.18, 0], [1.3, 1.5], [1.16, 1.72], [0, 1.72]], 0.1, 3), 36, { angle: 50 });
    F.mat(M.iron); for (const y of [-1.42, 0, 1.42]) { F.push().t(0, y, 0); F.revolve(HD.fillet([[1.1, -0.2], [1.38, -0.2], [1.44, 0], [1.38, 0.2], [1.1, 0.2]], 0.05, 1), 36, { angle: 45 }); F.pop(); } F.mat(M.heat); for (const y of [-0.72, 0.72]) F.push().t(0, y, 0).torus(1.24, 0.06).pop(); F.mat(M.spike); for (const y of [-1.42, 1.42]) for (let i = 0; i < 12; i++) { const a = i / 12 * TAU; F.rivet([Math.cos(a) * 1.41, y, Math.sin(a) * 1.41], [Math.cos(a) * 3, y, Math.sin(a) * 3], 0.075); } F.pop();
    F.mat(M.spike); for (const z of [-1, 1]) { KF.horn([0, m[1], m[2] + z * 1.68], [0, 0, z], 0.95, 0.27, 0); for (let i = 0; i < 6; i++) { const a = i / 6 * TAU + 0.3; KF.horn([Math.cos(a) * 0.76, m[1] + Math.sin(a) * 0.76, m[2] + z * 1.68], [Math.cos(a) * 0.35, Math.sin(a) * 0.35, z], 0.62, 0.16, 0.05); } } for (let i = 0; i < 8; i++) { const a = i / 8 * TAU; KF.horn([Math.cos(a) * 1.4, m[1] + Math.sin(a) * 1.4, m[2]], [Math.cos(a), Math.sin(a), 0], 0.72, 0.15, 0.1); }
    KF.gash([[0.1, -0.2, 0.34], [-0.1, -0.7, 0.5], [0.12, -1.15, 0.56]], 0.06, M.ember, 5);
    return F;
  };
  return { body: B, parts: { skull: [S, [0, 19.75, 2.05]], armA: [arm(), [...sh]], armB: [arm(), [-sh[0], sh[1], sh[2]]], foreA: [fore(), [sh[0] + E[0], sh[1] + E[1], sh[2] + E[2]]], foreB: [fore(), [-sh[0] + E[0], sh[1] + E[1], sh[2] + E[2]]] } };
}
