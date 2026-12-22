// The Inferno: the whole circle burns.
(k, TW) => {
  const X = window.__ksx, VP = X.VP, { M, head: B } = k, Q = TW.files.barracks_kit(TW, B, M), { K, T, H } = Q, own = TW.own, TAU = Math.PI * 2, H2 = Math.PI / 2; HD.tol *= 1.4; void [VP, T, H, own, TAU, H2, K];
  for (let i = 0; i < 7; i++) { const a = (i + 0.5) / 7 * TAU; T.fire(Math.sin(a) * 1.32, 0.02, Math.cos(a) * 1.32, 0.62 + (i % 3) * 0.16, TW.like(K.fire, { e: K.fire[3] * 0.4 }), K.ember); } B.mat(K.dark); B.push().t(0, 0.05, 0).torus(1.33, 0.05).pop(); B.mat(K.spike); for (let i = 0; i < 14; i++) { const a = i / 14 * TAU; K.horn([Math.sin(a) * 1.34, 0.05, Math.cos(a) * 1.34], [Math.sin(a), 0.7, Math.cos(a)], 0.17, 0.03, 0.2, [0, 1, 0]); }
}
