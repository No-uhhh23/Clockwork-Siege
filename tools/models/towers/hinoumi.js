// The Sea of Fire: oil jars and a ring of flame round the launcher.
(k, TW) => {
  const X = window.__ksx, VP = X.VP, { M, head: B } = k, Q = TW.files.barracks_kit(TW, B, M), { K, T, H } = Q, own = TW.own, TAU = Math.PI * 2, H2 = Math.PI / 2; HD.tol *= 1.4; void [VP, T, H, own, TAU, H2, K];
  VP.kegs(B.push().s(0.5), M, { n: 3, r: 2.62, off: 0.52, fuse: true }); B.pop(); for (let i = 0; i < 6; i++) { const a = (i + 0.5) / 6 * TAU, x = Math.sin(a) * 1.3, z = Math.cos(a) * 1.3; B.mat(K.dark); B.push().t(x, 0.02, z); B.revolve(HD.fillet([[0, 0], [0.12, 0], [0.19, 0.1], [0.17, 0.12], [0.1, 0.07], [0, 0.07]], 0.01), 14, { angle: 50 }); B.pop(); T.fire(x, 0.08, z, 0.6 + (i % 2) * 0.16, TW.like(K.fire, { e: K.fire[3] * 0.4 }), K.ember); }
}
