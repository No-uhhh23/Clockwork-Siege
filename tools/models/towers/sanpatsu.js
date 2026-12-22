// Scatter Bombard, the lion-dog: a seated shrine guardian with a mane of gilt curls and one horn, a paw on its brass ball, roaring a blunderbuss.
(c, TW) => {
  const { M, head: B, gun: G, out } = c, X = window.__ks.B16, U = TW.files._guns(TW), K = X.towerKit(B, M), L = X.towerKit(G, M), H2 = Math.PI / 2, TAU = Math.PI * 2; HD.tol *= 1.4;
  const hide = (k) => TW.like(k.plate, { k: 1.5, r: 0.36, m: 0.55, cls: 'metal' }), gilt = (k) => k.brass;
  const y = U.deck(B, K, 0.92, 0.24, { ks: 0.4 });
  // ---- the body, sitting up (small enough for the jaw to dip over it)
  B.push().t(0, y, 0).s(0.84).t(0, -y, 0);
  B.mat(hide(K)); B.sculpt([{ b: [[0, y + 0.32, -0.02], [0.3, 0.38, 0.32], [-0.3, 0, 0]] }, { b: [[0, y + 0.24, -0.36], [0.34, 0.26, 0.3]], k: 0.16 }, { b: [[0.32, y + 0.22, -0.32], [0.16, 0.24, 0.27]], mir: true, k: 0.08 }, { b: [[0.36, y + 0.06, -0.08], [0.11, 0.075, 0.18]], mir: true, k: 0.05 }, { b: [[0.25, y + 0.42, 0.18], [0.15, 0.22, 0.18]], mir: true, k: 0.1 },
    { s: [[-0.28, y + 0.36, 0.26], [-0.3, y + 0.1, 0.42], 0.11, 0.085], k: 0.07 }, { b: [[-0.3, y + 0.06, 0.5], [0.12, 0.08, 0.14]], k: 0.05 }, { s: [[0.28, y + 0.4, 0.28], [0.32, y + 0.3, 0.5], 0.11, 0.09], k: 0.07 }, { b: [[0.32, y + 0.31, 0.57], [0.12, 0.07, 0.12]], k: 0.05 }], { cell: 0.085 });
  B.mat(K.spike); for (const [px, py, pz] of [[-0.3, 0.06, 0.61], [0.32, 0.31, 0.66]]) for (const f of [-1, 0, 1]) K.horn([px + f * 0.065, y + py, pz], [f * 0.2, 0.05, 1], 0.1, 0.026, 0.45, [0, -1, 0]);
  B.mat(K.brass); B.push().t(0.32, y + 0.12, 0.58).sphere(0.135).pop(); B.mat(K.rust); for (const [a, b] of [[0, 0], [H2, 0], [0, H2]]) B.push().t(0.32, y + 0.12, 0.58).rx(a + 0.4).rz(b).torus(0.133, 0.012).pop();
  // curls on the shoulders and hips, a cord with a bell, the tail's flames
  for (const s of [-1, 1]) { U.snail(B, gilt(K), [s * 0.4, y + 0.46, 0.14], [s, 0.25, 0.2], 0.12, s); U.snail(B, gilt(K), [s * 0.465, y + 0.24, -0.34], [s, 0.2, 0], 0.13, -s); U.snail(B, gilt(K), [s * 0.4, y + 0.42, -0.46], [s, 0.6, -0.5], 0.09, s); }
  for (let i = 0; i < 7; i++) { const t = (i - 3) * 0.36; U.lock(B, i % 2 ? K.rust : gilt(K), [Math.sin(t) * 0.09, y + 0.34, -0.6], [Math.sin(t) * 0.8, 1, -0.55], [Math.sign(t) || 1, 0.1, 0], 0.62 - Math.abs(i - 3) * 0.07, 0.085, 1.9, { flat: [1, 0.7] }); }
  B.mat(K.cloth); B.push().t(0, y + 0.54, 0.09).rx(0.45).torus(0.285, 0.036).pop(); B.mat(K.brass); B.push().t(0, y + 0.4, 0.37); B.revolve(HD.fillet([[0, -0.07], [0.075, -0.05], [0.085, 0.0], [0.05, 0.06], [0, 0.075]], 0.012), 14, { angle: 50 }); B.mat(U.black); B.push().t(0, -0.045, 0.045).s(1.5, 0.35, 1).sphere(0.03).pop(); B.pop(); U.collar(B, K, [0, y + 0.72, 0.08], [0, 1, 0.4], 0.2);
  B.pop();
  // ---- the blunderbuss: a ribbed iron barrel swelling into a wide bronze bell
  G.push().rx(H2); G.mat(L.iron); G.revolve(HD.fillet([[0, -0.16], [0.17, -0.14], [0.185, 0.0], [0.165, 0.1], [0.158, 0.6], [0.172, 0.95], [0.2, 1.1]], 0.02), 22, { open: true, angle: 44 });
  G.mat(L.brass); G.revolve(HD.fillet([[0.18, 1.02], [0.225, 1.03], [0.235, 1.1], [0.27, 1.24], [0.345, 1.42], [0.43, 1.54], [0.475, 1.585], [0.48, 1.62], [0.45, 1.645], [0.41, 1.62], [0.31, 1.46], [0.22, 1.25], [0.15, 1.1]], 0.018), 34, { open: true, angle: 44 }); G.mat(U.black); G.push().t(0, 1.12, 0); G.revolve([[0.17, 0], [0, 0.001]], 20, { open: true, wear: 0 }); G.pop(); G.mat(TW.like(L.fire, { k: 1 })); G.push().t(0, 1.17, 0).torus(0.165, 0.014).pop();
  G.mat(L.dark); for (const [q, r] of [[0.62, 0.166], [0.82, 0.172], [1.32, 0.305]]) { G.push().t(0, q, 0); G.revolve([[r * 0.97, -0.04], [r + 0.022, -0.026], [r + 0.022, 0.026], [r * (q > 1 ? 1.06 : 0.97), 0.04]], 24, { open: true, angle: 40 }); G.pop(); }
  // petals hammered into the bell, pins round its lip
  G.mat(L.rust); for (let i = 0; i < 12; i++) { const a = (i + 0.5) / 12 * TAU, s = Math.sin(a), q = Math.cos(a); G.sweep([[s * 0.255, 1.18, q * 0.255], [s * 0.32, 1.33, q * 0.32], [s * 0.425, 1.5, q * 0.425]], [0.012, 0.02, 0.006], { sub: 2, n: 5 }); G.rivet([s * 0.472, 1.6, q * 0.472], [s * 2, 1.6, q * 2], 0.02); } G.pop();
  // ---- the head: broad skull, blunt nose with wide nostrils, a frilled lip, a square roaring jaw
  const a0 = U.mark(G); G.mat(hide(L)); G.sculpt([{ b: [[0, 0.38, -0.2], [0.4, 0.33, 0.36]] }, { b: [[0, 0.33, 0.16], [0.28, 0.17, 0.24]], k: 0.12 }, { b: [[0.17, 0.27, 0.27], [0.15, 0.12, 0.14]], mir: true, k: 0.05 }, { b: [[0, 0.46, 0.33], [0.12, 0.09, 0.1]], k: 0.06 }, { b: [[0.1, 0.43, 0.38], [0.075, 0.06, 0.07]], mir: true, k: 0.04 }, { b: [[0.21, 0.57, 0.07], [0.15, 0.08, 0.13], [0.3, 0.2, -0.3]], mir: true, k: 0.05 },
    { b: [[0.36, 0.1, -0.16], [0.13, 0.32, 0.25]], mir: true, k: 0.1 }, { q: [[0, -0.31, 0.06], [0.29, 0.075, 0.28], 0.07, [0.1, 0, 0]], k: 0.1 }, { b: [[0, -0.33, 0.3], [0.2, 0.09, 0.1]], k: 0.07 }, { s: [[0, -0.02, -0.05], [0, 0.0, 1.0], 0.215, 0.25], cut: true, k: 0.04, m: U.mouth }], { cell: 0.062, base: true });
  G.mat(U.black); for (const s of [-1, 1]) G.push().t(s * 0.1, 0.43, 0.45).ry(s * 0.4).s(1, 0.7, 0.4).sphere(0.04).pop();
  G.mat(L.cloth); G.sweep([[-0.3, 0.12, 0.2], [-0.24, 0.19, 0.36], [0, 0.245, 0.42], [0.24, 0.19, 0.36], [0.3, 0.12, 0.2]], 0.026, { sub: 4, n: 7 }); G.sweep([[-0.3, -0.18, 0.16], [-0.22, -0.23, 0.36], [0, -0.245, 0.41], [0.22, -0.23, 0.36], [0.3, -0.18, 0.16]], 0.024, { sub: 4, n: 7 });
  U.eyes(G, L, [0.2, 0.5, 0.17], 0.088, [0.4, 0.12, 1], { round: true, rim: L.brass });
  U.teeth(G, U.ivory, [[0.235, 0.2, 0.33, -1, 0.17, 0.036], [-0.235, 0.2, 0.33, -1, 0.17, 0.036], [0.215, -0.24, 0.34, 1, 0.15, 0.032], [-0.215, -0.24, 0.34, 1, 0.15, 0.032], ...[-0.13, 0.13].flatMap(x => [[x, 0.225, 0.4, -1, 0.05, 0.026], [x, -0.24, 0.38, 1, 0.045, 0.024]])]);
  // brows of gilt fire, the horn, the ears
  for (const s of [-1, 1]) { for (let i = 0; i < 3; i++) U.lock(G, gilt(L), [s * (0.1 + i * 0.09), 0.62 - i * 0.015, 0.16 - i * 0.03], [s * (0.5 + i * 0.3), 0.75 - i * 0.12, -0.1], [s * 0.4, -0.2, -1], 0.24, 0.048, 2.3, { st: 6 });
    G.push().t(s * 0.4, 0.48, -0.16).rz(-s * 1.15).rx(-0.35); G.mat(hide(L)); G.sculpt([{ b: [[0, 0.1, 0], [0.09, 0.18, 0.05]] }, { b: [[0, 0.1, 0.055], [0.05, 0.12, 0.035]], cut: true, k: 0.02, m: L.cloth }], { cell: 0.038, base: true }); G.pop(); }
  G.mat(L.brass); G.sweep([[0, 0.66, -0.08], [0, 0.88, -0.04], [0, 1.06, -0.14], [0, 1.16, -0.32]], [0.075, 0.06, 0.036, 0.003], { sub: 4, n: 9 }); G.mat(L.dark); for (const [q, z, r] of [[0.75, -0.068, 0.072], [0.84, -0.05, 0.066]]) G.push().t(0, q, z).torus(r, 0.012).pop();
  // the mane: a dark mass, three rings of curls round the face and back over the nape, beard locks under the jaw
  G.mat(TW.like(L.brass, { k: 0.45 })); G.sculpt([{ b: [[0, 0.24, -0.42], [0.46, 0.5, 0.26]] }, { b: [[0, 0.12, -0.6], [0.36, 0.42, 0.2]], k: 0.12 }], { cell: 0.12 });
  const C = [0, 0.24, -0.42]; for (const [n, z, r, rad, lean, a1] of [[11, -0.26, 0.5, 0.15, 0.25, 2.5], [10, -0.47, 0.53, 0.175, -0.35, 2.4], [8, -0.7, 0.36, 0.17, -1.3, 2.75]]) for (let i = 0; i < n; i++) { const t = (i / (n - 1) - 0.5) * 2 * a1, s = Math.sin(t), q = Math.cos(t); U.snail(G, (i + (z < -0.4)) % 2 ? L.brass : TW.like(L.brass, { k: 0.72 }), [s * r * 0.96, C[1] + q * r * 1.02, z], [s, q, lean], rad, s >= 0 ? 1 : -1); }
  for (const [x, z] of [[-0.12, -0.02], [0.12, -0.02], [0, 0.05]]) U.snail(G, L.brass, [x, C[1] + (x ? -0.02 : 0.12), -0.83], [x, 0.1, -1], 0.16, x < 0 ? -1 : 1);
  for (let i = 0; i < 5; i++) { const x = (i - 2) * 0.11; U.lock(G, i % 2 ? TW.like(L.brass, { k: 0.72 }) : L.brass, [x, -0.37, 0.24 - Math.abs(x) * 0.3], [x * 1.5, -0.8, -0.35], [0, 0.4, -1], 0.27, 0.06, 1.9, { st: 6 }); }
  out.gunY = 0.85; out.muzzles = [[0, 0, 1.62]]; out.eye = [0, 1.3, -1.5];
}
