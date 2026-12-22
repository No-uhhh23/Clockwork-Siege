// The Hawk's Eye: bronze wings spread behind the lookout under a watching eye.
(k, TW) => {
  const X = window.__ksx, VP = X.VP, { M, head: B } = k, Q = TW.files.barracks_kit(TW, B, M), { K, T, H } = Q, own = TW.own, TAU = Math.PI * 2, H2 = Math.PI / 2; HD.tol *= 1.4; void [VP, T, H, own, TAU, H2, K];
  B.push().t(0, 2.95, -0.68).s(0.62); VP.wings(B, M, { span: 2.6, n: 7 }); B.pop(); B.push().t(0, 3.98, -0.55); VP.eye(B, M, { r: 0.34 }); B.pop(); B.mat(K.brass); T.log([0, 3.42, -0.56], [0, 3.72, -0.56], 0.03, 0.03, { n: 7, rough: 0 });
}
