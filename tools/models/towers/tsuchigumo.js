// The Tsuchigumo: eight iron legs and an armoured hull crouch over the engine, hooked on the parapet. No head.
(k, TW) => {
  const X = window.__ksx, VP = X.VP, { M, head: B } = k, Q = TW.files.barracks_kit(TW, B, M), { K, T, H } = Q, own = TW.own, TAU = Math.PI * 2, H2 = Math.PI / 2; HD.tol *= 1.4; void [VP, T, H, own, TAU, H2, K];
  // what V6.2 sets on the tower's body stays as it was; its top is new
  for (const V of ['VOW_VIS', 'VOW_PLUS']) if (X[V].tsuchigumo) X[V].tsuchigumo(Object.assign({}, k, { head: new X.MB() }));
  const y = 2.0; B.mat(K.dark); B.sculpt([{ b: [[0, y + 0.22, -0.95], [0.52, 0.42, 0.6], [0.25, 0, 0]] }, { b: [[0, y + 0.02, -0.16], [0.36, 0.17, 0.3]], k: 0.14 }], { cell: 0.075, base: true });
  // lapped plates over the abdomen, an hourglass of light on its back, bristles
  for (let i = 0; i < 4; i++) { B.mat(i % 2 ? K.plate : K.iron); B.shell([0, y + 0.22, -0.95], [0.53, 0.43, 0.62], -78, 78, 48 - i * 32, 14 + 32 - i * 32 + 6, 0.03, { rim: 0.7 }); } B.mat(K.fire); for (const s of [-1, 1]) B.surf([[[0, y + 0.72, -0.95], [0, y + 0.72, -0.95]], [[-0.13, y + 0.7, -0.95 + s * 0.24], [0.13, y + 0.7, -0.95 + s * 0.24]]], { two: true, wear: 0 }); B.mat(K.spike); for (let i = 0; i < 9; i++) { const a = -1.2 + (i % 3) * 1.2, z = -1.25 + Math.floor(i / 3) * 0.32; K.horn([Math.sin(a) * 0.47, y + 0.25 + Math.cos(a) * 0.4, z], [Math.sin(a), Math.cos(a), -0.5], 0.22, 0.032, 0.2); }
  // the legs: plated thigh up to a high knee, a thin barbed shin down to the parapet
  for (const s of [-1, 1]) for (let i = 0; i < 4; i++) { const z = 0.05 - i * 0.14, a = 0.62 - i * 0.62, d = [Math.cos(a) * s, Math.sin(a)], p = (r, h) => [d[0] * r, h, z + d[1] * r]; B.mat(K.iron); B.sweep([p(0.2, y), p(0.55, y + 0.5), p(0.95, y + 0.72)], [0.075, 0.09, 0.055], { sub: 3, n: 8 }); B.mat(K.brass); B.push().t(...p(0.95, y + 0.72)).sphere(0.08).pop(); B.mat(K.dark); B.sweep([p(0.95, y + 0.72), p(1.3, y - 0.35), p(1.45, 0.75), p(1.5, 0.28)], [0.055, 0.05, 0.034, 0.005], { sub: 3, n: 7 }); B.mat(K.spike); for (const t of [0.35, 0.65]) { const q = p(0.95 + t * 0.42, y + 0.72 - t * 1.25); K.horn(q, [d[0], 0.5, d[1]], 0.12, 0.018, 0); } }
}
