// Iga: the great star of the clan turns under a watching eye.
(k, TW) => {
  const X = window.__ksx, VP = X.VP, { M, head: B } = k, Q = TW.files.barracks_kit(TW, B, M), { K, T, H } = Q, own = TW.own, TAU = Math.PI * 2, H2 = Math.PI / 2; HD.tol *= 1.4; void [VP, T, H, own, TAU, H2, K];
  // what V6.2 sets on the tower's body stays as it was; its top is new
  for (const V of ['VOW_VIS', 'VOW_PLUS']) if (X[V].iga) X[V].iga(Object.assign({}, k, { head: new X.MB() }));
  B.push().t(0, 2.72, 0); B.spin(0, 0, 0, 0, 1, 0, 0, -1.7); B.mat(K.steel); Q.star(1.2, 4, 0.05, { ring: K.brass }); B.mat(K.dark); B.push().cyl(0.17, 0.17, 0.14, 14).pop(); B.nospin(); B.pop();
  B.push().t(0, 3.55, 0); VP.eye(B, M, { r: 0.4 }); B.pop();
}
