// Purple Lightning: storm rods ring the circle and violet arcs jump between them.
(k, TW) => {
  const X = window.__ksx, VP = X.VP, { M, head: B } = k, Q = TW.files.barracks_kit(TW, B, M), { K, T, H } = Q, own = TW.own, TAU = Math.PI * 2, H2 = Math.PI / 2; HD.tol *= 1.4; void [VP, T, H, own, TAU, H2, K];
  VP.coils(B, M, { n: 4, r: 1.38, h: 1.25 }); B.push().t(0, 1.9, 0); VP.arcs(B, M, { n: 5, r: 1.15, seed: 5 }); B.pop();
}
