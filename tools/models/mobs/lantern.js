// Scrying Lantern: glowing ribbed paper in a bent iron cage, one great lidded brass eye, a flared iron roof with hooked eaves, and two maces
// swinging on chains.
(B, K, HD) => {
  const u = K.u * 1.15, R = u * 0.62, TAU = Math.PI * 2, { swingT } = window.__ksx;
  K.lanternSkin(R * 0.99, R * 1.08, 8, { paper: ['#b89a64', 0.9, 0, 0.24], hot: ['#cfae74', 0.9, 0, 0.34], shade: ['#7a5a34', 0.9, 0, 0.12], rib: ['#4a3018', 0.8, 0, 0], burn: [[2.3, -0.35, 0.3], [-1.9, 0.4, 0.22], [0.95, 0.5, 0.17]] });
  // the cage: six bars that stand off the paper and hook outward at the foot
  B.mat(K.dark); for (let i = 0; i < 6; i++) { const a = (i + 0.5) / 6 * TAU, p = (r, y) => [Math.sin(a) * r * R, y * R, Math.cos(a) * r * R]; B.sweep([p(0.34, 1.06), p(0.72, 0.82), p(1.05, 0.3), p(1.07, -0.25), p(0.76, -0.8), p(0.36, -1.07)], R * 0.036, { sub: 4, n: 8 }); B.mat(K.brass); K.ball(...p(1.075, 0.03), R * 0.055); B.mat(K.spike); K.horn(p(1.08, 0.03), [Math.sin(a), 0.1, Math.cos(a)], R * 0.36, R * 0.062, 0.3, [0, 1, 0]); B.mat(K.dark); }
  B.mat(K.iron); B.push().t(0, R * 0.03, 0).torus(R * 1.045, R * 0.034).pop();
  // roof and foot
  B.mat(K.iron); B.push().t(0, R * 0.98, 0); B.revolve(HD.fillet([[R * 0.3, -R * 0.06], [R * 0.62, -R * 0.09], [R * 0.66, -R * 0.03], [R * 0.44, R * 0.07], [R * 0.3, R * 0.17], [R * 0.24, R * 0.26], [0, R * 0.28]], R * 0.03, 2), 28, { open: true }); B.pop();
  B.mat(K.brass); B.push().t(0, R * 1.15, 0).torus(R * 0.3, R * 0.03).pop(); B.mat(K.dark); for (let i = 0; i < 6; i++) { const a = (i + 0.5) / 6 * TAU, s = Math.sin(a), c = Math.cos(a); B.sweep([[s * R * 0.3, R * 1.14, c * R * 0.3], [s * R * 0.52, R * 1.01, c * R * 0.52], [s * R * 0.72, R * 0.97, c * R * 0.72], [s * R * 0.84, R * 1.1, c * R * 0.84]], [R * 0.03, R * 0.036, R * 0.032, R * 0.006], { sub: 3, n: 7 }); }
  B.mat(K.iron); B.push().t(0, -R * 1.04, 0); B.revolve(HD.fillet([[0, -R * 0.2], [R * 0.16, -R * 0.17], [R * 0.3, -R * 0.06], [R * 0.42, R * 0.03], [R * 0.44, R * 0.09], [R * 0.3, R * 0.12]], R * 0.03, 2), 26, { open: true }); B.pop();
  B.mat(K.fire); for (let i = 0; i < 3; i++) K.ball(Math.sin(i * 2.09) * R * 0.15, -R * 1.2, Math.cos(i * 2.09) * R * 0.15, R * 0.045);
  // the eye: a toothed brass ring, a dished socket, a slit pupil, heavy lids
  B.mat(K.brass); B.push().t(0, R * 0.05, R * 0.93).rx(Math.PI / 2).gear(R * 0.47, R * 0.39, 14, R * 0.12).pop();
  B.mat(K.iron); B.push().t(0, R * 0.05, R * 0.98).rx(Math.PI / 2).torus(R * 0.34, R * 0.06).pop(); B.mat(K.dark); B.push().t(0, R * 0.05, R * 0.98).s(1, 1, 0.35).sphere(R * 0.33).pop();
  B.mat(K.eye); B.push().t(0, R * 0.05, R * 1.0).s(1, 1, 0.62).sphere(R * 0.235).pop(); B.mat(['#1a0c06', 0.35, 0, 0]); B.push().t(0, R * 0.05, R * 1.125).s(0.26, 1, 0.3).sphere(R * 0.17).pop();
  B.mat(K.rust); for (const s of [1, -1]) { B.push().t(0, R * 0.05, R * 0.97).rx(s > 0 ? 0 : Math.PI).rz(0.12); B.shell([0, 0, 0], [R * 0.33, R * 0.33, R * 0.24], -84, 84, s > 0 ? -4 : -62, s > 0 ? 62 : 4, R * 0.04, { rim: 0.6 }); B.pop(); }
  B.mat(K.brass); for (let i = 0; i < 8; i++) { const a = (i + 0.5) / 8 * TAU; B.rivet([Math.sin(a) * R * 0.36, R * 0.05 + Math.cos(a) * R * 0.36, R * 1.03], [Math.sin(a) * R * 0.36, R * 0.05 + Math.cos(a) * R * 0.36, R * 2], R * 0.028); }
  for (const sx of [-1, 1]) { swingT(B, sx * R * 0.3, -R * 1.1, 0, 0, 0, 1, 0.25, 1.8, sx > 0); B.mat(K.dark); K.chain([sx * R * 0.3, -R * 1.06, 0], [sx * R * 0.4, -R * 1.98, 0], 6, R * 0.045); K.mace(sx * R * 0.4, -R * 2.15, 0, R * 0.19, 11); B.nospin(); }
  K.tags(0, -R * 0.9, R * 0.5, 3, R * 0.3, R * 0.6);
  return { key: [0, R * 1.15, -R * 0.1], ks: R * 0.55, center: 0, ward: 1, box: [0, 0, 0, R, R, R] };
}
