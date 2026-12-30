// Void Weavers: hooked black iron has burst out of the stones of this circle. A hole in the world hangs over it, wrapped in a ring of violet light, and
// drags torn blades and rock round itself.
(c, TW) => {
  HD.tol *= 1.3; const { M, head: B, out } = c, Q = TW.files.barracks_kit(TW, B, M), { K, T } = Q, own = TW.own, TAU = Math.PI * 2;
  const vio = own('#7a26d8', 0.45, 0, 0.8, 'plain'), lil = own('#b04aff', 0.4, 0, 1.4, 'plain'), pink = own('#e0a8ff', 0.4, 0, 2.0, 'plain'), blk = own('#0a070e', 0.12, 0.3, 0, 'plain'), glass = own('#2a1a3c', 0.18, 0.55, 0, 'plain');
const W = TW.files._war(TW, B, K);
  Q.ritual({ glow: lil, stone: own('#5a5464', 0.92, 0, 0, 'stone'), cut: own('#221c2b', 0.7, 0.1, 0, 'stone'), kind: 'spire', seed: 11, stoneTop: (i, h) => { for (const [x, l, t] of [[-0.09, 0.5, -0.34], [0.09, 0.42, 0.36], [0, 0.72, 0.04]]) W.blade([[x, h - 0.22, 0], [x + t * 0.35, h + l * 0.3, 0.03], [x + t * 0.5, h + l * 0.7, -0.02], [x + t * 0.25, h + l, -0.16]], 0.15, [0, 0, 1], { m: x ? K.iron : K.dark, th: 0.06 }); B.mat(lil); for (const y of [0.3, 0.45, 0.6]) { B.push().t(0, h * y, 0.13); T.slab(y > 0.4 && y < 0.5 ? 0.11 : 0.06, 0.022, 0.03, 0.006); B.pop(); } } });
  // the void: a black ball, a burning rim, a disc of light pulled into spiral arms
  const y = 2.1; B.mat(blk); B.push().t(0, y, 0).sphere(0.31).pop();
  B.push().t(0, y, 0).rx(0.28).rz(0.12); B.spin(0, 0, 0, 0, 1, 0, 0, -1.4); B.mat(pink); B.push().torus(0.345, 0.026).pop();
  for (let k = 0; k < 5; k++) { const a0 = k / 5 * TAU, rows = []; for (let i = 0; i <= 12; i++) { const t = i / 12, r = 0.37 + t * 0.4, a = a0 + t * 2.1, w = 0.085 * (1 - t) + 0.004, p = (q, h) => [Math.cos(a) * q, h, Math.sin(a) * q]; rows.push([p(r - w, 0), p(r, 0.022 * (1 - t)), p(r + w, 0), p(r, -0.022 * (1 - t))]); } B.mat(k % 2 ? vio : lil); B.surf(rows, { close: true, two: false, open: true, angle: 60, wear: 0 }); B.surf(rows.slice().reverse(), { close: true, open: true, angle: 60, wear: 0 }); } B.nospin(); B.pop();
  // wisps clawing up over the ball
  B.spin(0, y, 0, 0, 1, 0, 0, 0.7); for (let i = 0; i < 5; i++) { const a = i / 5 * TAU, q = (b, r, h) => [Math.sin(a + b) * r, y + h, Math.cos(a + b) * r]; B.mat(i % 2 ? lil : vio); B.sweep([q(0, 0.12, -0.33), q(0.35, 0.31, -0.13), q(0.8, 0.32, 0.12), q(1.25, 0.2, 0.36), q(1.9, 0.12, 0.58), q(2.3, 0.04, 0.72)], [0.02, 0.05, 0.052, 0.034, 0.018, 0.002], { sub: 3, n: 6, wear: 0, flat: [1.3, 0.55] }); } B.nospin();
  Q.gimbal(y, 0.6, { m2: K.dark });
  // torn blades and rock caught in its pull
  B.spin(0, y, 0, 0, 1, 0, 0, 0.45); for (let i = 0; i < 9; i++) { const a = i / 9 * TAU + 0.3, r = 0.86 + (i % 3) * 0.1, l = 0.19 + (i * 5 % 4) * 0.05; B.push().t(Math.cos(a) * r, y + Math.sin(a * 2) * 0.24, Math.sin(a) * r).rz(a * 1.3).rx(a * 0.7); if (i % 3 === 1) { B.mat(own('#3a3442', 0.9, 0, 0, 'stone')); T.boulder(0, 0, 0, l * 0.4, 1, 0.8, 1.2, i); } else W.blade([[0, -l, 0], [l * 0.35, 0, 0], [0, l * 1.2, 0]], 0.13, [0, 0, 1], { m: i % 2 ? K.iron : K.dark, e: i % 3 ? vio : undefined, th: 0.04, st: 6 }); B.pop(); } B.nospin();
  for (const s of [-1, 1]) Q.banner(s * 1.2, -0.85, 2.7, 0.48, { torn: 0.4 });
  out.static = true;
}
