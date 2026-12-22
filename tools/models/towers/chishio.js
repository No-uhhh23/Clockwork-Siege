// The Blood Pact: crimson lances lean out from the circle, red drops hang from a crescent.
(k, TW) => {
  const X = window.__ksx, VP = X.VP, { M, head: B } = k, Q = TW.files.barracks_kit(TW, B, M), { K, T, H } = Q, own = TW.own, TAU = Math.PI * 2, H2 = Math.PI / 2; HD.tol *= 1.4; void [VP, T, H, own, TAU, H2, K];
  VP.pikeForest(B, M, { n: 9, r: 1.32, h: 1.9, tip: K.fire }); B.push().t(0, 2.1, -0.5); VP.crest(B, M, { kind: 'moon', r: 0.95, mat: K.ember }); B.pop(); B.mat(K.fire); for (let i = 0; i < 6; i++) { const a = i / 6 * TAU + 0.5, r = 0.5 + (i % 2) * 0.16, y = 1.35 - (i % 3) * 0.13; B.push().t(Math.cos(a) * r, y, Math.sin(a) * r); B.revolve([[0, -0.06], [0.035, -0.045], [0.045, -0.01], [0.022, 0.05], [0, 0.13]], 8, { angle: 80, wear: 0 }); B.pop(); }
}
