// The Dragon Fang: six fangs of steel close over the rack, bronze plates lapped behind them, fire from its vents.
(k, TW) => {
  const X = window.__ksx, VP = X.VP, { M, head: B } = k, Q = TW.files.barracks_kit(TW, B, M), { K, T, H } = Q, own = TW.own, TAU = Math.PI * 2, H2 = Math.PI / 2; HD.tol *= 1.4; void [VP, T, H, own, TAU, H2, K];
  const bz = own('#8a5a30', 0.38, 0.95, 0, 'metal'), W = TW.files._war(TW, B, K); B.push().t(0, 1.4, 0.02).rx(-0.6);
  // lapped bronze plates over the rack, a ridge of blades, and six long fangs of steel closing over the mouths of the tubes from above and below
  for (let i = 0; i < 4; i++) { const z = 0.32 - i * 0.24; B.mat(i % 2 ? bz : K.iron); B.bent((u, v) => { const x = (u - 0.5) * 1.16; return [x, 0.5 - x * x * 0.42 + v * 0.06 + (1 - v) * 0.0 + (i % 2) * 0.012, z - 0.3 * (1 - v)]; }, 8, 3, 0.035, { rim: 0.6, c: [0, -3, 0] }); }
  for (const s of [1, -1]) for (const x of [-0.42, 0, 0.42]) W.blade([[x, s * 0.42, 0.1], [x * 1.12, s * 0.72, 0.55], [x * 1.1, s * 0.66, 1.0], [x * 0.95, s * 0.36, 1.36]], 0.25, [1, 0, 0], { m: s > 0 ? K.dark : K.iron, th: 0.09 }); W.crest(4, [0, 0.5, 0.35], [0, 0.44, -0.55], 0.5, 0.22, { m: K.dark }); for (const s of [-1, 1]) for (let i = 0; i < 3; i++) W.blade([[s * 0.5, 0.2 - i * 0.2, 0.1], [s * 0.82, 0.26 - i * 0.26, -0.15], [s * 0.98, 0.4 - i * 0.34, -0.55]], 0.17, [0, 1, 0], { m: bz, th: 0.05 });
  B.mat(K.brass); for (const s of [1, -1]) for (const x of [-0.42, 0, 0.42]) B.push().t(x, s * 0.44, 0.16).sphere(0.075).pop(); for (const s of [-1, 1]) W.pipe([s * 0.5, 0.36, -0.35], [s * 0.4, 0.8, -0.5], 0.36, 0.07, 0.6); B.pop();
}
