// The Landmine: powder kegs stand packed round the engine, a watch-fire burns behind them.
(k, TW) => {
  const X = window.__ksx, VP = X.VP, { M, head: B } = k, Q = TW.files.barracks_kit(TW, B, M), { K, T, H } = Q, own = TW.own, TAU = Math.PI * 2, H2 = Math.PI / 2; HD.tol *= 1.4; void [VP, T, H, own, TAU, H2, K];
  // what V6.2 sets on the tower's body stays as it was; its top is new
  for (const V of ['VOW_VIS', 'VOW_PLUS']) if (X[V].jirai) X[V].jirai(Object.assign({}, k, { head: new X.MB() }));
  B.push().t(0, 0, 0).s(0.6); VP.kegs(B, M, { n: 4, r: 2.05, off: 0.62, fuse: true }); B.pop(); B.push().t(0, 0.05, -1.18).s(0.85); VP.braziers(B, M, { n: 1, r: 0 }); B.pop();
  // round mines, horned with brass fuses, laid out in front
  for (const [x, z, r] of [[-0.42, 1.14, 0.17], [0, 1.2, 0.19], [0.42, 1.14, 0.17]]) { B.mat(K.dark); B.push().t(x, r * 0.8, z).sphere(r).pop(); B.mat(K.brass); B.push().t(x, r * 0.8, z).torus(r * 1.01, 0.014).pop(); for (let i = 0; i < 5; i++) { const a = i / 5 * TAU; B.push().t(x + Math.cos(a) * r * 0.75, r * 1.4, z + Math.sin(a) * r * 0.75).cyl(0.018, 0.024, 0.06, 6).pop(); } B.mat(K.fire); B.push().t(x, r * 1.86, z).sphere(0.034).pop(); }
}
