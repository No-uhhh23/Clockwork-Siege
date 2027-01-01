// The Bull-Demon: an ox-headed spider-crab under a ridged, spined shell, six armoured legs, a clockwork gear and venom stacks on its back.
// Part: ox (the head, which rears back to spit).
(MB, kitFor, HD, X) => {
  HD.tol *= 1.3; const B = new MB(), K = kitFor(B), M = { ...X.USH_M, gum: ['#2c0806', 0.5, 0.1, 0.05], hide: ['#33201a', 0.75, 0.1, 0], horn: ['#a3957a', 0.5, 0.1, 0] }, { swingD, swingT, gLerp3, lerp } = X, TAU = Math.PI * 2, PI = Math.PI, om = PI / 4.6;
  // ---- six long legs in lapped shell, brass knees, hooked claws
  for (const [z, ph, rch] of [[4.2, 0, 9.5], [0.4, 1, 10.5], [-3.8, 0, 9.0]]) for (const s of [-1, 1]) {
    const hip = [s * 4.2, 10.6, z], kn = [s * 9.6, 15.6, z * 1.3 + 0.6], ft = [s * (4.2 + rch), 0, z * 1.6 + (z > 1 ? 2.4 : z < -1 ? -2 : 0.4)], sh = (f, o, u = 0) => { const p = gLerp3(kn, ft, f); return [p[0] + s * o, p[1] + u, p[2]]; }, th = (f, u) => { const p = gLerp3(hip, kn, f); return [p[0] - s * u * 0.45, p[1] + u, p[2]]; };
    swingD(B, ...hip, 0, 1, -s * 0.5, 0.2, om, (ph + (s > 0 ? 1 : 0)) % 2);
    B.mat(M.shellD); B.sweep([hip, th(0.5, 0.25), kn], [1.05, 0.95, 0.6], { sub: 3 }); K.ball(...hip, 1.35);
    B.mat(M.shellR); B.sweep([th(0.12, 0.45), th(0.32, 0.75), th(0.55, 0.55)], [0.85, 1.22, 0.95], { sub: 4, wear: 1 }); B.mat(M.shell); B.sweep([th(0.46, 0.4), th(0.66, 0.6), th(0.9, 0.3)], [0.8, 1.05, 0.62], { sub: 4, wear: 1 });
    B.mat(M.brass); B.push().t(...kn).rx(PI / 2); B.revolve(HD.fillet([[0, -1.05], [0.6, -1.0], [1.0, -0.6], [1.0, 0.6], [0.6, 1.0], [0, 1.05]], 0.12, 2), 24, { angle: 50 }); B.pop();
    B.mat(M.shellD); B.sweep([kn, sh(0.3, 0.9), sh(0.65, 0.75), sh(0.93, 0.05)], [0.7, 0.68, 0.45, 0.3], { sub: 4 }); B.mat(M.shell); B.sweep([sh(0.08, 0.45), sh(0.25, 1.05), sh(0.46, 1.05)], [0.72, 1.0, 0.6], { sub: 4, wear: 1 }); B.mat(M.shellR); B.sweep([sh(0.42, 0.98), sh(0.56, 1.05), sh(0.74, 0.75)], [0.55, 0.75, 0.42], { sub: 4, wear: 1 });
    B.mat(M.spike); B.sweep([sh(0.88, 0.2), sh(0.96, 0.35), [ft[0] + s * 0.2, 0, ft[2] + 0.5]], [0.36, 0.3, 0.03], { sub: 4 }); K.horn([kn[0], kn[1] + 0.8, kn[2]], [s * 0.3, 1, 0], 2.3, 0.36, 0.35, [-s, 0, 0]); for (let i = 0; i < 3; i++) K.horn(sh(0.2 + i * 0.17, 1.7 - i * 0.25), [s, 0.45, 0.2], 1.25 - i * 0.2, 0.22, 0.35, [0, 1, 0]);
    // coarse hair in the joints
    B.mat(M.fur); for (let i = 0; i < 5; i++) { const a = i / 5 * TAU; K.horn([kn[0] + Math.cos(a) * 0.3, kn[1] - 0.6, kn[2] + Math.sin(a) * 0.5], [Math.cos(a) * 0.6, -1, Math.sin(a) * 0.6], 1.1, 0.16, 0.2); }
    B.nospin();
  }
  // ---- the body: a dark underside with plated belly, five great lapped back plates, a flared rim with spines
  B.mat(M.shellD); B.sculpt([{ b: [[0, 9.8, -0.6], [5.2, 2.9, 6.7]] }, { b: [[0, 10.6, 3.6], [3.4, 2.6, 2.6]], k: 0.8 }], { cell: 0.55 }); for (let i = 0; i < 6; i++) { const z = 3.4 - i * 1.65, w = 3.9 * Math.sqrt(1 - Math.pow((z + 0.6) / 7.2, 2)); B.mat(i % 2 ? M.shell : M.shellR); B.sweep([[-w, 8.15, z], [-w * 0.5, 7.15, z], [w * 0.5, 7.15, z], [w, 8.15, z]], [0.3, 0.62, 0.62, 0.3], { sub: 3, flat: [1.2, 0.5] }); }
  const C = [0, 10.3, -0.8], R = [5.75, 4.4, 7.1]; for (let i = 4; i >= 0; i--) { const e1 = 66 - i * 25, e0 = e1 - 31; B.mat(i % 2 ? M.shellR : M.shell); B.shell(C, [R[0] + (4 - i) * 0.1, R[1] + (4 - i) * 0.12, R[2]], -104, 104, e0, e1, 0.34, { rim: 0.9, edge: v => 0.02 + 0.03 * Math.sin(v * PI), rivets: [9, 2], riv: M.brass, rr: 0.15 }); }
  // the ridge down the middle and two side ridges of hooked spines
  const top = (az, el, h) => HD.at(C, R, az, el, h); for (let i = 0; i < 8; i++) { const el = 58 - i * 16.5, p = top(0, el, 0.55), n = HD.out(R, 0, el); B.mat(M.spike); K.horn(p, [0, n[1], n[2] - 0.35], 2.7 - Math.abs(i - 3) * 0.28, 0.46, 0.35, [0, 0, -1]); for (const s of [-1, 1]) if (i < 7) { const e = el - 8, q = top(s * 38, e, 0.5), m = HD.out(R, s * 38, e); K.horn(q, [m[0], m[1], m[2] - 0.3], 1.7 - Math.abs(i - 3) * 0.15, 0.32, 0.35, [0, 0, -1]); const g = top(s * 76, e, 0.4), l = HD.out(R, s * 76, e); K.horn(g, [l[0], l[1] - 0.1, l[2] - 0.2], 2.0 - Math.abs(i - 3) * 0.2, 0.36, 0.4, [0, 0, -1]); } }
  // venom glowing in blisters between the plates
  for (const [az, el] of [[20, 48], [-24, 22], [30, -4], [-46, -2], [54, 24], [-18, -28], [44, -30]]) { const p = top(az, el, 0.36); B.mat(M.shellD); B.push().t(...p).torus(0.4, 0.13).pop(); B.mat(M.venom); K.ball(...p, 0.36); }
  // brass clockwork at the tail, two venom stacks
  B.mat(M.brass); K.gear(0, 12.6, -7.0, 1.9, 'z', 16, 0.42, M.brass, 0); B.mat(M.iron); B.push().t(0, 12.6, -6.6).rx(-PI / 2); B.revolve(HD.fillet([[1.5, -0.8], [1.5, 0.1], [1.0, 0.3], [0, 0.3]], 0.1, 2), 26, { open: true }); B.pop(); B.mat(M.venomD); K.ball(0, 12.6, -7.35, 0.85, 1, 1, 0.4);
  for (const s of [-1, 1]) { B.push().t(s * 2.5, 13.2, -4.0).rx(-0.22).rz(-s * 0.12); B.mat(M.iron); B.revolve(HD.fillet([[1.05, -0.4], [0.95, 0.3], [0.66, 0.8], [0.6, 2.4], [0.88, 2.9], [0.95, 3.3], [0.75, 3.45], [0.55, 3.1]], 0.1, 2), 22, { open: true, angle: 45 }); B.mat(M.brass); for (const y of [1.0, 2.1]) B.push().t(0, y, 0).torus(0.66, 0.11).pop(); B.mat(M.venom); B.push().t(0, 3.15, 0).s(1, 0.4, 1).sphere(0.62).pop(); B.sweep([[0.6, 3.3, 0.35], [0.85, 2.7, 0.5], [0.8, 1.9, 0.48]], [0.12, 0.13, 0.19], { sub: 3, n: 7, wear: 0 }); B.pop(); }
  // ---- the neck and its mane
  B.mat(M.hide); B.sculpt([{ s: [[0, 10.4, 3.4], [0, 10.7, 6.6], 2.7, 2.1] }, { b: [[0, 12.0, 4.4], [1.9, 1.4, 2.0]], k: 0.8 }], { cell: 0.42 });
  for (let l = 0; l < 3; l++) for (let i = 0; i < 18; i++) { const a = (i + l * 0.33) / 18 * TAU, c = Math.cos(a), d = Math.sin(a), Rr = 2.25 - l * 0.1, z = 4.7 + l * 0.75, L = 2.8 + ((i * 5 + l) % 4) * 0.35 + (d < 0 ? 0.8 : 0); B.mat(M.fur); B.sweep([[c * Rr, 10.8 + d * Rr * 0.95, z], [c * (Rr + L * 0.38), 10.8 + d * (Rr + L * 0.34) + 0.1, z - L * 0.12], [c * (Rr + L * 0.6), 10.8 + d * (Rr + L * 0.5) - L * 0.28, z - L * 0.42]], [0.3, 0.44, 0.02], { sub: 3, n: 6, wear: 0.1 }); }
  // ---- what it has caught hangs in cages under its belly; venom shows in the seams of its shell; spears that did not help
  for (const [x, z, L, r] of [[1.7, 1.2, 0.8, 0.8], [-1.9, -0.8, 1.5, 0.85], [0.6, -3.2, 0.9, 0.75]]) K.gibbet([x, 7.6, z], L, r, { chain: M.iron, iron: M.iron, bone: M.hornD, hole: M.mouth, ry: x, eye: r > 0.8 ? M.venom : null });
  for (const [x, y, z, d, L] of [[2.4, 12.2, 0.6, [0.6, 1, 0.3], 3.6], [-2.8, 12.0, -1.6, [-0.8, 1, -0.2], 4.0], [1.2, 12.4, -4.0, [0.3, 1, -0.8], 3.4], [-1.0, 12.8, 1.2, [-0.2, 1, 0.5], 3.2]]) K.stuck([x, y, z], d, L, 0.1, M.hornD, M.shellR);
  // ======== the ox head
  const O = new MB(), Q = kitFor(O);
  // half of it is skull: the hide has rotted off brow and muzzle, eight eyes burn in the sockets, and the jaw splits in two
  const bn = ['#9b8c6e', 0.6, 0, 0], hole = ['#090605', 0.9, 0, 0];
  O.mat(bn); O.sculpt([
    { b: [[0, 0.75, 1.5], [2.1, 1.95, 2.3]], m: M.hide }, { s: [[0, 0.95, 2.4], [0, 0.25, 4.9], 1.45, 0.95], k: 0.5 }, { s: [[0, 0.2, 4.8], [0, 0.0, 5.5], 0.95, 0.85], k: 0.3 }, { s: [[0.35, 1.75, 3.9], [2.0, 2.35, 2.0], 0.42, 0.38], mir: true, k: 0.16 }, { s: [[0, 2.2, 1.9], [0, 1.15, 4.6], 0.36, 0.26], k: 0.3 }, { s: [[1.9, 0.4, 2.0], [1.15, -0.2, 4.1], 0.42, 0.3], mir: true, k: 0.2 },
    { s: [[1.7, 1.8, 0.8], [2.3, 2.1, 0.6], 0.95, 0.85], mir: true, k: 0.25, m: M.hide }, { b: [[0.45, 0.35, 5.75], [0.34, 0.55, 0.75], [0, 0, 0.3]], mir: true, cut: true, k: 0.06, m: hole }, { b: [[1.4, 1.25, 3.15], [0.78, 0.52, 0.8], [0, 0.4, 0.42]], mir: true, cut: true, k: 0.06, m: hole }, { b: [[1.5, 0.35, 3.0], [0.5, 0.28, 0.6], [0, 0.3, 0.2]], mir: true, cut: true, k: 0.06, m: M.gum },
    { b: [[0, -0.95, 4.3], [1.2, 0.5, 2.1]], cut: true, k: 0.1, m: M.mouth }, { s: [[-0.7, 2.5, 2.0], [-0.2, 1.4, 4.4], 0.08, 0.05], cut: true, k: 0.03, m: hole },
  ], { cell: 0.16, base: true });
  for (const s of [-1, 1]) O.sculpt([{ s: [[s * 1.5, -0.8, 1.7], [s * 1.25, -2.3, 4.2], 0.5, 0.4] }, { s: [[s * 1.25, -2.3, 4.2], [s * 0.72, -2.55, 5.5], 0.38, 0.22], k: 0.2, m: bn }, { b: [[s * 0.85, -2.0, 3.4], [0.5, 0.25, 1.3]], k: 0.25, m: M.gum }], { cell: 0.17, base: true });
  O.mat(M.venomD); O.push().t(0, -1.1, 2.4).s(1.05, 0.7, 0.5).sphere(1).pop();
  O.mat(M.horn); for (const s of [-1, 1]) { Q.horn([s * 0.72, -0.5, 5.35], [s * 0.1, -1, 0.25], 1.9, 0.22, 0.25); Q.horn([s * 0.72, -2.5, 5.35], [s * 0.25, 1, 0.5], 1.7, 0.2, 0.3); for (let i = 0; i < 7; i++) { const L = 0.62 + (i * 3 % 4) * 0.13; Q.horn([s * (0.92 + i * 0.06), -0.55, 4.9 - i * 0.4], [0, -1, 0.05], L, 0.13, 0.12); Q.horn([s * (0.95 + i * 0.05), -2.25 + i * 0.16, 4.75 - i * 0.4], [-s * 0.15, 1, 0], L, 0.12, 0.12); } } for (let i = 0; i < 5; i++) Q.horn([(i - 2) * 0.28, -0.55, 5.6], [0, -1, 0.1], 0.5 + (i % 2) * 0.2, 0.11, 0.1);
  O.mat(M.gum); O.sweep([[0, -1.45, 2.8], [0, -1.35, 4.4], [0, -2.0, 5.9], [0.2, -3.2, 6.3]], [0.46, 0.4, 0.32, 0.04], { sub: 4, flat: [1.2, 0.45] });
  O.mat(M.eye); for (const s of [-1, 1]) for (const [x, y, z, r] of [[1.38, 1.27, 2.95, 0.26], [1.72, 1.45, 2.75, 0.14], [1.05, 1.12, 3.25, 0.13], [0.62, 2.0, 3.45, 0.11]]) Q.ball(s * x, y, z, r);
  for (const s of [-1, 1]) Q.gash([[s * 0.95, 2.2, 3.0], [s * 1.3, 2.5, 2.3], [s * 1.0, 2.75, 1.6], [s * 1.4, 2.6, 0.9]], 0.06, M.venom, 3 + s);
  // ears, forelock, beard
  for (const s of [-1, 1]) { O.mat(M.hide); O.sweep([[s * 1.8, 1.0, 0.8], [s * 2.8, 0.85, 0.7], [s * 3.7, 0.2, 0.9]], [0.3, 0.62, 0.05], { sub: 4, flat: [1, 0.35] }); O.mat(M.brass); O.push().t(s * 2.9, 0.35, 0.85).torus(0.32, 0.07).pop(); }
  O.mat(M.fur); for (let i = 0; i < 13; i++) { const x = (i - 6) * 0.26, L = 1.7 - Math.abs(i - 6) * 0.12; O.sweep([[x, 2.55 - x * x * 0.1, 1.3], [x * 1.15, 2.75 - x * x * 0.1, 2.3], [x * 1.25, 2.3 - L * 0.4, 2.6 + L * 0.4]], [0.3, 0.34, 0.02], { sub: 3, n: 6, wear: 0.1 }); } for (let i = 0; i < 7; i++) Q.horn([(i - 3) * 0.24, -2.2, 4.4 - Math.abs(i - 3) * 0.2], [(i - 3) * 0.1, -1, 0.1], 1.6 - Math.abs(i - 3) * 0.2, 0.22, 0.2);
  // venom strings from the jaw
  for (let i = 0; i < 5; i++) { const x = (i - 2) * 0.42, L = 1.5 + (i * 3 % 4) * 0.45, z = 5.0 - Math.abs(i - 2) * 0.35; swingT(O, x, -1.3, 4.6, 1, 0, 0, 0.15, 2 + i * 0.4, i % 2); O.mat(M.venom); O.sweep([[x, -1.9, z], [x, -1.9 - L * 0.5, z + 0.06], [x, -1.9 - L, z + 0.08]], [0.12, 0.05, 0.17], { sub: 3, n: 7, wear: 0 }); O.nospin(); }
  // the horns: ringed at the root, one long sweep out, forward and up
  for (const s of [-1, 1]) { const p = [[1.6, 1.9, 0.75], [3.6, 2.4, 0.4], [5.6, 3.4, 0.9], [6.8, 4.8, 2.4], [6.9, 5.9, 4.4], [6.3, 6.5, 6.0]].map(q => [s * q[0], q[1], q[2]]); O.mat(M.horn); O.sweep(p, t => 0.86 * Math.pow(1 - t, 0.75) * (1 + (t < 0.55 ? 0.055 * Math.sin(t * 105) : 0)) + 0.01, { sub: 9, wear: 1 }); O.mat(M.iron); Q.seg([s * 2.75, 2.12, 0.55], [s * 3.4, 2.32, 0.42], 0.9); O.mat(M.brass); Q.seg([s * 2.68, 2.1, 0.56], [s * 2.8, 2.14, 0.54], 0.96); Q.seg([s * 3.36, 2.3, 0.43], [s * 3.48, 2.34, 0.41], 0.93); }
  return { body: B, parts: { ox: [O, [0, 10.6, 6.4]] } };
}
