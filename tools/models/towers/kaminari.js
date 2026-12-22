// The Thunder Rail: the thunder god's drums turn round the generator, lightning forks from the coils.
(k, TW) => {
  const X = window.__ksx, VP = X.VP, { M, head: B } = k, Q = TW.files.barracks_kit(TW, B, M), { K, T, H } = Q, own = TW.own, TAU = Math.PI * 2, H2 = Math.PI / 2; HD.tol *= 1.4; void [VP, T, H, own, TAU, H2, K];
  B.push().t(0, 0.72, 0).s(0.52); VP.drumRing(B, M, { n: 7, r: 2.35, rate: 0.5 }); B.pop(); B.push().t(0, 1.38, 0.05).rx(-0.78).t(0, 0, 1.0); VP.arcs(B, M, { n: 6, r: 0.75, seed: 3 }); B.pop();
}
