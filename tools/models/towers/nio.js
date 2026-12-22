// The Nio: their temple bell hangs in its own gate on the workshop's roof.
(k, TW) => {
  const X = window.__ksx, VP = X.VP, { M, head: B } = k, Q = TW.files.barracks_kit(TW, B, M), { K, T, H } = Q, own = TW.own, TAU = Math.PI * 2, H2 = Math.PI / 2; HD.tol *= 1.4; void [VP, T, H, own, TAU, H2, K];
  // what V6.2 sets on the tower's body stays as it was; its top is new
  for (const V of ['VOW_VIS', 'VOW_PLUS']) if (X[V].nio) X[V].nio(Object.assign({}, k, { head: new X.MB() }));
  B.push().t(-0.45, 1.84, 0.42); B.mat(M.lac); for (const s of [-1, 1]) T.log([s * 0.42, 0, 0], [s * 0.37, 0.98, 0], 0.045, 0.04, { n: 8, rough: 0 }); T.box(0, 0.8, 0, 0.92, 0.06, 0.06, 0.012); B.mat(K.dark); B.sweep([[-0.62, 1.05, 0], [-0.3, 0.98, 0], [0.3, 0.98, 0], [0.62, 1.05, 0]], 0.05, { sub: 3, n: 8, flat: [1.3, 0.8] });
  X.swingT(B, 0, 0.8, 0, 1, 0, 0, 0.12, 1.4, 0); B.mat(K.brass); B.push().t(0, 0.1, 0); B.revolve(HD.fillet([[0.2, 0.02], [0.27, 0], [0.275, 0.05], [0.24, 0.14], [0.215, 0.36], [0.18, 0.5], [0.09, 0.57], [0, 0.58]], 0.015), 24, { open: true, angle: 50 }); for (const y of [0.15, 0.36]) B.push().t(0, y, 0).torus(y < 0.2 ? 0.243 : 0.22, 0.012).pop(); for (let i = 0; i < 12; i++) { const a = i / 12 * TAU; B.rivet([Math.cos(a) * 0.2, 0.44, Math.sin(a) * 0.2], [Math.cos(a) * 9, 0.44, Math.sin(a) * 9], 0.02); } B.sweep([[-0.05, 0.57, 0], [-0.045, 0.68, 0], [0.045, 0.68, 0], [0.05, 0.57, 0]], 0.02, { sub: 3, n: 7 }); B.mat(own('#0c0806', 0.9, 0, 0, 'plain')); B.push().t(0, 0.03, 0).cyl(0.2, 0.2, 0.01, 16).pop(); B.pop(); B.nospin(); B.pop();
}
