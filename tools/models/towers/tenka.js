// Falling Stars: burning stones hang over the circle, trailing fire.
(k, TW) => {
  const X = window.__ksx, VP = X.VP, { M, head: B } = k, Q = TW.files.barracks_kit(TW, B, M), { K, T, H } = Q, own = TW.own, TAU = Math.PI * 2, H2 = Math.PI / 2; HD.tol *= 1.4; void [VP, T, H, own, TAU, H2, K];
  const star = (x, y, z, r, s) => { B.mat(own('#3a2620', 0.9, 0, 0, 'stone')); T.boulder(x, y, z, r, 1, 0.95, 1, s); TW.flame(B, [x, y - r * 0.9, z], [-0.25, 1, -0.5], r * 5.2, r * 1.5, K.fire, { lift: 0.25 }); TW.flame(B, [x + r * 0.3, y - r * 0.4, z + r * 0.3], [-0.1, 1, -0.35], r * 3.4, r * 1.0, K.fire, { lift: 0.3 }); B.mat(K.ember); for (let i = 0; i < 3; i++) { const a = i * 2.1 + s; B.sweep([[x + Math.cos(a) * r * 0.9, y + r * 0.35, z + Math.sin(a) * r * 0.9], [x + Math.cos(a + 0.4) * r * 0.99, y, z + Math.sin(a + 0.4) * r * 0.99], [x + Math.cos(a + 0.25) * r * 0.85, y - r * 0.45, z + Math.sin(a + 0.25) * r * 0.85]], r * 0.05, { sub: 1, n: 5, wear: 0 }); } };
  star(0, 3.45, 0, 0.27, 1); star(0.95, 2.75, 0.35, 0.13, 2); star(-0.8, 2.95, 0.55, 0.15, 3); star(-0.1, 2.6, -1.0, 0.12, 4);   // (they hang still: live flames can't follow a part the shader turns)
}
