// The Golden Lance: a great gilt lance head rides between the rails, a halo behind it.
(k, TW) => {
  const X = window.__ksx, VP = X.VP, { M, head: B } = k, Q = TW.files.barracks_kit(TW, B, M), { K, T, H } = Q, own = TW.own, TAU = Math.PI * 2, H2 = Math.PI / 2; HD.tol *= 1.4; void [VP, T, H, own, TAU, H2, K];
  B.push().t(0, 1.38, 0.05).rx(-0.78); B.mat(K.brass); { const S = [[0.95, 0.04, 0.03], [1.45, 0.05, 0.04], [1.5, 0.13, 0.05], [1.62, 0.17, 0.055], [1.95, 0.1, 0.04], [2.4, 0.002, 0.002]]; B.surf(S.map(([z, w, h]) => [[w, 0, z], [0, h, z], [-w, 0, z], [0, -h, z]]).reverse(), { close: true, angle: 18 }); } for (const s of [-1, 1]) B.sweep([[s * 0.1, 0, 1.52], [s * 0.3, 0, 1.6], [s * 0.36, 0, 1.82]], [0.045, 0.035, 0.003], { sub: 3, n: 7 }); B.mat(K.fire); B.push().t(0, 0.05, 1.6).s(1, 0.6, 1.5).sphere(0.05).pop(); B.push().t(0, 0, -0.62); VP.halo(B, M, { r: 0.72, rate: 0.4 }); B.pop(); B.pop();
}
