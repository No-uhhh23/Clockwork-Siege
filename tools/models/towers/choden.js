// Overcharge: four storm rods pour into the gun, a ball of raw charge swells at its muzzle.
(k, TW) => {
  const X = window.__ksx, VP = X.VP, { M, head: B } = k, Q = TW.files.barracks_kit(TW, B, M), { K, T, H } = Q, own = TW.own, TAU = Math.PI * 2, H2 = Math.PI / 2; HD.tol *= 1.4; void [VP, T, H, own, TAU, H2, K];
  VP.coils(B, M, { n: 4, r: 1.36, h: 1.35 }); B.push().t(0, 1.38, 0.05).rx(-0.78).t(0, 0, 1.78); B.mat(K.fire); B.push().sphere(0.17).pop(); B.mat(K.eye); for (let j = 0; j < 5; j++) { const P = []; for (let q = 0; q <= 6; q++) { const b = j * 1.3 + q * 0.6, u = -1.1 + q * 0.37, r = 0.19 + (q % 2) * 0.05; P.push([Math.cos(b) * Math.cos(u) * r, Math.sin(u) * r, Math.sin(b) * Math.cos(u) * r]); } B.sweep(P, 0.013, { sub: 1, n: 5, wear: 0, angle: 30 }); } B.pop();
}
