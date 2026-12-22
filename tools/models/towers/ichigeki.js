// The One Shot: a red sun rises behind the marksman, one great blade beside him.
(k, TW) => {
  const X = window.__ksx, VP = X.VP, { M, head: B } = k, Q = TW.files.barracks_kit(TW, B, M), { K, T, H } = Q, own = TW.own, TAU = Math.PI * 2, H2 = Math.PI / 2; HD.tol *= 1.4; void [VP, T, H, own, TAU, H2, K];
  B.push().t(0, 3.62, -0.72); VP.disc(B, M, { r: 0.72, mat: TW.like(K.ember, { e: K.ember[3] * 0.6 }) }); B.pop(); B.push().t(-1.2, 0.3, 0.75).s(0.7).rz(0.1); VP.sword(B, M, { len: 2.4, w: 0.26 }); B.pop();
}
