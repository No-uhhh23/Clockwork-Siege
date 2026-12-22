// The Black Sun: rays of dark gold stand round the void, and a black corona behind it.
(k, TW) => {
  const X = window.__ksx, VP = X.VP, { M, head: B } = k, Q = TW.files.barracks_kit(TW, B, M), { K, T, H } = Q, own = TW.own, TAU = Math.PI * 2, H2 = Math.PI / 2; HD.tol *= 1.4; void [VP, T, H, own, TAU, H2, K];
  B.push().t(0, 2.1, -0.42); VP.halo(B, M, { r: 1.0, rate: 0.25 }); B.pop(); B.mat(own('#08060c', 0.3, 0.3, 0, 'plain')); B.push().t(0, 2.1, -0.46).rx(H2); B.revolve(HD.fillet([[0, -0.02], [0.8, -0.02], [0.84, 0], [0.8, 0.02], [0, 0.03]], 0.01), 32, { angle: 40 }); B.pop();
}
