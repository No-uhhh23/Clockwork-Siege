// The Starving Bones: a giant's skeleton pinned with iron, dragging itself on its hands; ghost-fire burns in its ribs and sockets.
// Parts: skull, jaw, arm1 / arm2 (shoulder), fore1 / fore2 (elbow, with the hand).
(MB, kitFor, HD, X) => {
  const B = new MB(), K = kitFor(B), M = { ...X.GASHA_M, bone: ['#b3a27c', 0.6, 0.1, 0], boneD: ['#84755a', 0.65, 0.15, 0], boneS: ['#655740', 0.7, 0.2, 0] }, { swingT, gCrv, gLerp3, gAdd, lerp } = X, TAU = Math.PI * 2, PI = Math.PI;
  // a long bone from a to b: knuckled ends, a thin bowed shaft
  const bone = (D, a, b, r, bow = [0, 0, 0], e = 1.55) => { const m = (f, k) => [0, 1, 2].map(c => lerp(a[c], b[c], f) + bow[c] * k); D.sweep([a, m(0.1, 0.35), m(0.28, 0.85), m(0.5, 1), m(0.72, 0.85), m(0.9, 0.35), b], [r * e, r * 1.3, r * 0.88, r * 0.8, r * 0.88, r * 1.25, r * e * 0.95], { sub: 1, wear: 0.6 }); };
  const sp = gCrv([[0, 0.5, -17], [0, 1.0, -12.5], [0, 2.7, -8.2], [0, 6.0, -4.4], [0, 10.4, -1.6], [0, 14.2, 0.4], [0, 15.6, 1.6]]);
  // ---- the spine: spool-shaped vertebrae with a hooked crest and side wings, bound in iron here and there; the tail sways
  const N = 26, tailN = Math.round(0.36 * N); { const r = sp(0.36); swingT(B, r[0], r[1], r[2], 0, 1, 0, 0.1, 0.8, 0); }
  for (let i = 0; i < N; i++) {
    if (i === tailN) B.nospin();
    const t = i / N, a = sp(t), b = sp((i + 1) / N), r = lerp(0.3, 1.02, Math.pow(t, 0.75)), d = HD.V(b[0] - a[0], b[1] - a[1], b[2] - a[2]), L = d.length(), up = [0, d.z / L, -d.y / L];
    B.push().t(...a); B.m.multiply(new X.THREE.Matrix4().makeRotationFromQuaternion(new X.THREE.Quaternion().setFromUnitVectors(HD.V(0, 1, 0), d.normalize()))); B.mat(i % 4 === 2 ? M.boneS : M.bone); B.revolve(HD.fillet([[0, -0.02 * L], [r * 0.98, 0], [r * 1.02, L * 0.16], [r * 0.66, L * 0.42], [r * 0.98, L * 0.7], [r * 0.9, L * 0.86], [r * 0.4, L * 1.02], [0, L]], r * 0.1, 2), HD.sides(r, 8, 14), { angle: 70 }); B.pop();
    B.mat(M.bone); K.horn([0, a[1] + up[1] * r * 0.75, a[2] + up[2] * r * 0.75], [0, up[1], up[2] - 0.35], r * (1.35 + 0.8 * Math.sin(t * PI)), r * 0.36, 0.3, [0, -0.2, -1]);
    if (t > 0.12) for (const s of [-1, 1]) K.horn([s * r * 0.75, a[1], a[2]], [s, 0.1, -0.25], r * 1.3, r * 0.27, 0.35, [0, -1, -0.4]);
    if (i % 5 === 2 && t > 0.3) { B.push().t(...a); B.m.multiply(new X.THREE.Matrix4().makeRotationFromQuaternion(new X.THREE.Quaternion().setFromUnitVectors(HD.V(0, 1, 0), d))); B.mat(M.iron); B.push().t(0, L * 0.4, 0).tube(r * 1.12, r * 0.6, L * 0.42).pop(); B.mat(M.brass); for (let q = 0; q < 6; q++) { const g = q / 6 * TAU; B.rivet([Math.cos(g) * r * 1.1, L * 0.4, Math.sin(g) * r * 1.1], [Math.cos(g) * 9, L * 0.4, Math.sin(g) * 9], r * 0.13); } B.pop(); }
  }
  // ---- the ribs, flattened, bowed and broken at different lengths
  for (let r = 0; r < 9; r++) { const c = sp(0.6 + r * 0.04), f = Math.sin((r + 1) / 10 * PI), rx = 2.2 + 1.5 * f, ry = 2.0 + 1.1 * f; for (const s of [-1, 1]) { const p = [], end = 2.35 + 0.25 * ((r * 7 + (s > 0 ? 3 : 0)) % 3) / 2; for (let k = 0; k <= 7; k++) { const ph = 0.12 + k / 7 * end; p.push([s * Math.sin(ph) * rx, c[1] - (1 - Math.cos(ph)) * ry, c[2] + 0.35 * Math.sin(ph)]); } B.mat(r % 3 ? M.bone : M.boneD); B.sweep(p, [0.3, 0.27, 0.22, 0.24, 0.27, 0.12], { sub: 3, flat: [0.75, 1.3] }); } }
  // ---- the ghost-fire heart
  { const c = sp(0.78), y = c[1] - 2.6, z = c[2] + 0.2; B.mat(M.ghostD); B.sculpt([{ b: [[0, y, z], [1.75, 1.9, 1.7]] }, { s: [[0, y + 1.2, z], [0.3, y + 2.6, z - 0.2], 1.1, 0.2], k: 0.5 }], { cell: 0.36, base: true }); B.mat(M.ghostM); K.ball(0, y - 0.1, z + 0.75, 1.3); B.mat(M.ghost); K.ball(0, y, z + 1.55, 0.7);
    for (let i = 0; i < 8; i++) { const a = i / 8 * TAU, x = Math.cos(a) * 1.25, zz = z + Math.sin(a) * 1.1; swingT(B, x, y + 0.4, zz, 1, 0, 0.4, 0.16, 2.2 + i * 0.3, i % 2); K.flame([x, y + 0.2, zz], [x * 0.25, 1, 0.1], 2.5 + (i % 3) * 0.85, 0.52, M.ghostM, M.ghost, i % 2 ? 1 : -1); B.nospin(); }
    B.mat(M.iron); K.chain([0.4, y + 2.8, z + 1.5], [0.4, y - 0.6, z + 1.9], 8, 0.13); }
  // ---- shoulders: bowed collar bones, dished blades with a ridge, iron sockets with gears
  const S = [4.7, 14.6, 2.2];
  for (const s of [-1, 1]) {
    B.mat(M.bone); B.sweep([[0, 15.4, 1.3], [s * 1.6, 15.75, 2.1], [s * 3.3, 15.35, 2.2], [s * S[0], S[1] + 0.35, S[2]]], [0.48, 0.34, 0.33, 0.48], { sub: 4 });
    B.mat(M.boneD); B.sculpt([{ b: [[s * 2.9, 14.0, -0.2], [1.75, 2.1, 0.34], [0.5, s * 0.35, s * 0.25]] }, { b: [[s * 2.7, 14.2, 0.55], [1.2, 1.5, 0.5], [0.5, s * 0.35, s * 0.25]], cut: true, k: 0.12 }, { s: [[s * 1.7, 14.6, -0.6], [s * 4.3, 14.9, 1.4], 0.2, 0.42], k: 0.25 }], { cell: 0.2, base: true });
    K.gear(s * (S[0] + 0.6), S[1], S[2], 1.3, 'x', 12, 0.3, M.brass, 0); B.mat(M.iron); B.push().t(s * (S[0] - 0.15), S[1], S[2]).rz(s * PI / 2); B.revolve(HD.fillet([[0, 0.6], [0.75, 0.55], [1.12, 0.1], [1.12, -0.45], [0.9, -0.5]], 0.1, 2), 26, { open: true, angle: 50 }); B.pop();
  }
  for (let i = 0; i < 8; i++) { const x = (i - 3.5) * 1.15, L = 5.2 + ((i * 37) % 5) * 0.95, y = 15.7 - Math.abs(x) * 0.2, z = -0.3 - Math.abs(x) * 0.12; swingT(B, x, y, z, 1, 0, 0, 0.1, 0.9 + i * 0.13, i % 2); K.strip(x, y, z, 1.4, L, i % 3 ? M.shroud : M.shroudB, { out: [x * 0.08, -1.6] }); B.nospin(); }
  B.mat(M.boneD); B.sweep([[0, 15.5, 1.5], [0, 15.6, 2.8], [0, 14.95, 4.4]], 0.42, { sub: 4 }); B.mat(M.bone); for (let i = 0; i < 5; i++) { const t = i / 4.4; B.push().t(0, 15.55 - t * t * 0.55 + t * 0.15, lerp(1.7, 4.0, t)).rx(PI / 2 + 0.25 * t); B.revolve(HD.fillet([[0, -0.28], [0.62, -0.24], [0.7, 0], [0.6, 0.24], [0, 0.28]], 0.09, 2), 18); B.pop(); K.horn([0, 16.05 - t * 0.5, lerp(1.7, 4.0, t)], [0, 1, -0.3], 0.75, 0.17, 0.3); }
  // ---- it is made of the dead: their skulls lie heaped on its shoulders, in its ribs and along its back, some with a light still in them
  { const P = [[0.0, 1.15, 0.2, 0.62], [1.0, 0.95, 0.35, 0.55], [-0.95, 1.05, -0.1, 0.58], [0.45, 1.05, -0.85, 0.52], [-0.5, 0.95, 1.05, 0.5], [0.25, 1.9, -0.1, 0.5], [1.5, 0.3, -0.35, 0.46], [-0.35, 1.0, -1.3, 0.48]];
    for (const s of [-1, 1]) P.forEach(([x, y, z, r], i) => K.skullet([s * (S[0] + 0.1) + s * x, S[1] + y, S[2] + z], r, s * (0.5 + i * 0.9), ((i * 37) % 5 - 2) * 0.16, i % 3 ? M.bone : M.boneD, { cell: 0.2, hole: M.hole, eye: i % 3 === 0 ? M.ghostM : null })); }
  for (let i = 0; i < 9; i++) { const a = sp(0.62 + i * 0.035), s = i % 2 ? 1 : -1; K.skullet([a[0] + s * (1.25 + (i % 3) * 0.2), a[1] + 0.85, a[2] - 0.35], 0.44 + (i % 3) * 0.06, s * 0.9 + i, -0.2, i % 2 ? M.boneD : M.boneS, { cell: 0.22, hole: M.hole, eye: i % 4 === 1 ? M.ghostM : null }); }
  B.mat(M.iron); { const q = []; for (let i = 0; i <= 8; i++) { const a = (i / 8 - 0.5) * 2.5; q.push([Math.sin(a) * 2.7, 13.5 - Math.cos(a) * 1.9, 2.5 + Math.cos(a) * 1.3]); } for (let i = 0; i < 8; i++) K.chain(q[i], q[i + 1], 3, 0.1); q.slice(1, 8).forEach((p, i) => K.skullet([p[0], p[1] - 0.45, p[2] + 0.15], i === 3 ? 0.62 : 0.46, p[0] * 0.25, 0.15, M.bone, { cell: 0.19, hole: M.hole, eye: i === 3 ? M.ghostM : null })); }
  for (const [x, y, z, d, L] of [[1.5, 15.7, -0.4, [0.5, 1, -0.7], 4.2], [-2.0, 15.3, -0.5, [-0.6, 1, -0.5], 3.6], [-0.5, 13.6, -1.6, [-0.2, 0.9, -1], 3.9], [0.7, 11.0, -2.9, [0.4, 0.9, -0.9], 3.0]]) K.stuck([x, y, z], d, L, 0.1, M.rust, M.shroud);
  // ======== the skull: carved sockets and nose, cheek arches, a cracked crown in an iron band
  const Sk = new MB(), KS = kitFor(Sk);
  // a brow that hangs over deep, slanted sockets; cheeks eaten through; the crown is broken open and ghost-fire pours out of it
  Sk.mat(M.bone); Sk.sculpt([
    { b: [[0, 1.6, 1.3], [2.3, 2.05, 2.5]] }, { b: [[0, 0.95, 3.1], [1.7, 1.5, 1.35]], k: 0.5 }, { s: [[0.25, 1.72, 4.45], [1.95, 2.45, 3.3], 0.42, 0.34], mir: true, k: 0.22 }, { q: [[0, -0.35, 3.85], [0.95, 0.55, 0.62], 0.35], k: 0.35 },
    { b: [[1.55, 0.3, 3.4], [0.6, 0.36, 0.8], [0, 0.3, 0.3]], mir: true, k: 0.2 }, { s: [[1.8, 0.35, 3.0], [2.2, 0.6, 1.3], 0.24, 0.22], mir: true, k: 0.1 }, { s: [[0, 2.1, 4.0], [0, 3.6, 2.2], 0.2, 0.3], k: 0.3 },
    { b: [[0.98, 1.05, 4.25], [0.88, 0.62, 1.15], [0, 0.12, 0.42]], mir: true, cut: true, k: 0.08, m: M.hole }, { b: [[0.2, 0.12, 4.55], [0.18, 0.46, 0.6], [0, 0, 0.3]], mir: true, cut: true, k: 0.05, m: M.hole },
    { b: [[2.05, 1.25, 2.5], [0.5, 0.75, 0.75]], mir: true, cut: true, k: 0.2, m: M.boneD }, { b: [[1.2, -0.35, 3.9], [0.3, 0.42, 0.6]], mir: true, cut: true, k: 0.1, m: M.hole },
    { b: [[-1.15, 3.3, 1.9], [0.85, 0.7, 0.9], [0, 0, 0.5]], cut: true, k: 0.04, m: M.hole }, { b: [[-0.45, 3.55, 1.1], [0.5, 0.5, 0.45]], cut: true, k: 0.04, m: M.hole }, { b: [[-1.75, 2.75, 2.7], [0.35, 0.4, 0.4]], cut: true, k: 0.04, m: M.hole },
  ], { cell: 0.145, base: true });
  Sk.mat(M.ghost); for (const s of [-1, 1]) KS.ball(s * 0.98, 1.0, 3.75, 0.24); for (const s of [-1, 1]) KS.flame([s * 1.05, 1.1, 3.95], [s * 0.55, 1, -0.25], 2.1, 0.25, M.ghostM, M.ghost, s);
  for (const [x, z, L, r, b] of [[-1.2, 1.9, 2.6, 0.42, 1], [-0.7, 1.3, 2.0, 0.34, -1], [-1.5, 2.4, 1.6, 0.28, 1], [-0.95, 1.5, 3.1, 0.3, 1]]) KS.flame([x, 2.9, z], [-0.18, 1, -0.45], L, r, M.ghostM, M.ghost, b);
  // teeth: long, uneven, two of them gone, the dog-teeth like hooks
  Sk.mat(M.bone); for (let i = 0; i < 11; i++) { if (i === 3) continue; const x = (i - 5) * 0.2, c = Math.abs(i - 5), L = c === 3 ? 1.35 : 0.72 + ((i * 7) % 4) * 0.11, z = 4.42 - c * c * 0.035; Sk.sweep([[x, -0.5, z], [x, -0.5 - L * 0.5, z + 0.07], [x * 0.98, -0.5 - L, z - 0.02]], [0.11, 0.105, 0.015], { sub: 2, flat: [1, 0.8], n: 7 }); }
  Sk.mat(M.hole); for (const q of [[[0.9, 2.55, 3.95], [1.15, 2.9, 3.35], [0.85, 3.25, 2.75], [1.2, 3.5, 2.0], [1.0, 3.65, 1.3]], [[1.95, 1.9, 3.0], [2.2, 2.3, 2.3], [2.1, 2.7, 1.7]]]) Sk.sweep(q, t => 0.06 * (1 - t) + 0.015, { sub: 1, n: 5, wear: 0 });
  const band = Array.from({ length: 18 }, (_, i) => { const a = i / 18 * TAU; return [Math.cos(a) * 2.42, 2.2 - Math.sin(a) * 0.22, 1.42 + Math.sin(a) * 2.52]; }); Sk.mat(M.iron); Sk.sweep(band, 0.24, { loop: true, sub: 2, flat: [0.45, 1.2], up: [0, 1, 0] }); Sk.mat(M.brass); for (let i = 0; i < 12; i++) { const a = (i + 0.5) / 12 * TAU, c = [Math.cos(a) * 2.5, 2.2 - Math.sin(a) * 0.22, 1.42 + Math.sin(a) * 2.6]; Sk.rivet(c, [c[0] * 3, c[1], (c[2] - 1.42) * 3], 0.13); }
  Sk.mat(M.rust); for (const x of [0.45, 1.1]) KS.horn([x, 3.35 - x * x * 0.25, 1.5], [x * 0.35, 1, -0.3], 1.75 - Math.abs(x) * 0.5, 0.2, 0.3); Sk.mat(M.ghost); 
  const J = new MB(), KJ = kitFor(J); J.mat(M.bone); J.sculpt([{ s: [[1.5, 0.35, -0.3], [1.35, -0.75, 0.4], 0.3, 0.32], mir: true }, { s: [[1.35, -0.75, 0.4], [0.75, -1.25, 2.1], 0.32, 0.3], mir: true, k: 0.2 }, { b: [[0, -1.3, 2.25], [0.85, 0.36, 0.4]], k: 0.25 }, { b: [[0, -1.6, 2.35], [0.4, 0.25, 0.3]], k: 0.15 }], { cell: 0.13, base: true }); for (let i = 0; i < 9; i++) { if (i === 6) continue; const x = (i - 4) * 0.23, c = Math.abs(i - 4), L = c === 3 ? 1.15 : 0.62 + ((i * 5) % 3) * 0.12, z = 2.44 - c * c * 0.05; J.sweep([[x, -1.15, z], [x, -1.15 + L * 0.5, z + 0.05], [x, -1.15 + L, z - 0.03]], [0.115, 0.105, 0.015], { sub: 2, flat: [1, 0.8], n: 7 }); }
  J.mat(M.iron); for (const s of [-1, 1]) J.push().t(s * 1.62, 0.3, -0.3).rz(PI / 2).cyl(0.36, 0.36, 0.28).pop();
  // ======== the arms
  const arm = s => { const A = new MB(), KA = kitFor(A), E = [s * 1.5, -6.2, 2.0]; A.mat(M.bone); KA.ball(0, 0, 0, 0.88); bone(A, [0, 0, 0], E, 0.52, [s * 0.35, 0, -0.35]); A.mat(M.iron); for (const f of [0.36, 0.62]) { const p = gAdd(gLerp3([0, 0, 0], E, f), [s * 0.33, 0, -0.33]); A.push().t(...p).rx(-0.31).rz(s * 0.24).tube(0.6, 0.4, 0.55).pop(); A.mat(M.brass); for (let i = 0; i < 6; i++) { const a = i / 6 * TAU; A.rivet([p[0] + Math.cos(a) * 0.59, p[1], p[2] + Math.sin(a) * 0.59], [p[0] + Math.cos(a) * 9, p[1], p[2] + Math.sin(a) * 9], 0.075); } A.mat(M.iron); } A.mat(M.rust); KA.horn([s * 0.75, -3.0, 0.4], [s, 0.4, -0.3], 1.1, 0.17, 0.3, [0, 1, 0]); return A; };
  const fore = s => {
    const F = new MB(), KF = kitFor(F), W = [-s * 0.45, -6.9, 3.7]; F.mat(M.bone); bone(F, [s * 0.3, 0, 0.05], [W[0] + s * 0.32, W[1] + 0.1, W[2] - 0.05], 0.33, [s * 0.3, 0, 0.15]); F.mat(M.boneD); bone(F, [-s * 0.32, 0.1, -0.15], [W[0] - s * 0.28, W[1] + 0.15, W[2] - 0.1], 0.27, [-s * 0.25, 0, -0.2]);
    F.mat(M.iron); { const p = gLerp3([0, 0, 0], W, 0.55); F.push().t(...p).rx(-0.49).torus(0.62, 0.13).pop(); } KF.gear(0, 0, 0, 0.98, 'x', 10, 0.26, M.brass, 0); F.mat(M.iron); F.push().rz(PI / 2).cyl(0.42, 0.42, 1.5).pop();
    F.mat(M.boneD); F.sculpt([{ b: [[W[0], W[1], W[2]], [0.85, 0.42, 0.55]] }, { b: [[W[0] + 0.35, W[1] - 0.05, W[2] + 0.5], [0.35, 0.28, 0.35]], k: 0.12 }, { b: [[W[0] - 0.35, W[1] - 0.05, W[2] + 0.5], [0.35, 0.28, 0.35]], k: 0.12 }], { cell: 0.15, base: true });
    for (let i = 0; i < 5; i++) { const th = i === 4, lx = th ? -s * 0.95 : (i - 1.5) * 0.58, k0 = [W[0] + lx * 0.45, W[1], W[2] + 0.35], kn = [W[0] + lx, W[1] - 0.3, W[2] + (th ? 0.7 : 1.5)], m = gAdd(kn, [lx * 0.12, -0.2, th ? 0.9 : 1.25]), tip = [lx * 0.06, -0.55, th ? 0.6 : 0.85]; F.mat(M.bone); bone(F, k0, kn, 0.15, [0, 0.08, 0], 1.5); bone(F, kn, m, 0.135, [0, 0.08, 0], 1.55); F.mat(M.iron); KF.horn(m, tip, 1.3, 0.2, 0.25, [0, -1, 0]); }
    return F;
  };
  return { body: B, parts: { skull: [Sk, [0, 14.9, 4.4]], jaw: [J, [0, 14.5, 6.2]], arm1: [arm(1), [...S]], arm2: [arm(-1), [-S[0], S[1], S[2]]], fore1: [fore(1), [S[0] + 1.5, S[1] - 6.2, S[2] + 2.0]], fore2: [fore(-1), [-S[0] - 1.5, S[1] - 6.2, S[2] + 2.0]] } };
}
