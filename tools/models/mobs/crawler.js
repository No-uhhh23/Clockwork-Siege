// Clockwork Crawler: a crab with a great gear turning on its back. One wide, low carapace with a toothed front edge, eyes on stalks, two fat
// pincers, a cleaver on one side and a winding wheel (for its friends' keys) on the other.
(B, K, HD) => {
  const u = K.u, by = u * 0.8, om = K.om(u * 0.7), { swingT } = window.__ksx, { at: on, out } = HD, v = (x, y, z) => [x * u, by + y * u, z * u], R = (...a) => a.map(x => x * u);
  for (const sx of [-1, 1]) for (let k = 0; k < 3; k++) K.bugLeg(sx, [sx * u * 0.5, by - u * 0.05, u * (0.2 - k * 0.3)], u * 0.95, u * 0.4, u * (0.1 - k * 0.28), u * 0.08, om, (k + (sx > 0)) % 2, 0.4);
  B.mat(K.dark); B.sculpt([
    { b: [v(0, -0.03, -0.02), R(0.78, 0.3, 0.6)] },
    { b: [v(0, -0.1, 0.3), R(0.42, 0.18, 0.3)], k: u * 0.12 },
    { b: [v(0.46, 0.02, 0.36), R(0.17, 0.14, 0.16)], mir: true, k: u * 0.1 },
  ], { cell: u * 0.07 });
  // the carapace: one broad shield, a second plate riveted over its crown, teeth along the brow
  const c = v(0, 0, -0.02), r = R(0.84, 0.39, 0.62);
  B.mat(K.rust); B.shell(c, r, -94, 94, -88, 56, u * 0.055, { rim: 0.9, rivets: [11, 2], riv: K.brass, rr: u * 0.026 });
  B.mat(K.dark); K.ball(...v(0, 0, -0.66), u * 0.09, 1.6, 1, 0.8);
  B.mat(K.iron); B.shell(c, r, -46, 46, -58, 30, u * 0.045, { out: u * 0.05, rim: 0.7, rivets: [5, 4], riv: K.brass, rr: u * 0.026, edge: (t) => 0.1 * (1 - Math.sin(t * Math.PI)) });
  B.mat(K.spike); for (const a of [-72, -52, 52, 72]) K.horn(on(c, r, a, 50, u * 0.02), [a / 90, 0.35, 1], u * 0.17, u * 0.045, 0.2, [0, 1, 0]);
  for (const sx of [-1, 1]) for (const [a, e, l] of [[80, 24, 0.24], [80, -6, 0.22], [76, -36, 0.19]]) K.horn(on(c, r, sx * a, e, u * 0.01), [sx, 0.4, e / 90], u * l, u * 0.055, 0.3);
  // the great gear, held between two brackets
  B.spin(0, by + u * 0.75, -u * 0.15, 1, 0, 0, 0, 1.6);
  B.mat(K.brass); B.push().t(0, by + u * 0.75, -u * 0.15).rz(Math.PI / 2).gear(u * 0.55, u * 0.44, 12, u * 0.12, u * 0.15).pop();
  B.mat(K.dark); B.push().t(0, by + u * 0.75, -u * 0.15).rz(Math.PI / 2).tube(u * 0.31, u * 0.24, u * 0.15).pop();
  B.mat(K.steel); for (const sx of [-1, 1]) for (let i = 0; i < 6; i++) { const a = i / 6 * Math.PI * 2; B.rivet([sx * u * 0.07, by + u * 0.75 + Math.cos(a) * u * 0.275, -u * 0.15 + Math.sin(a) * u * 0.275], [sx * u, by + u * 0.75 + Math.cos(a) * u * 0.275, -u * 0.15 + Math.sin(a) * u * 0.275], u * 0.03); }
  B.nospin();
  for (const sx of [-1, 1]) { B.mat(K.iron); for (const z of [-0.2, 0.2]) B.sweep([v(sx * 0.26, 0.34, -0.15 + z), v(sx * 0.2, 0.52, -0.15 + z * 0.75), v(sx * 0.14, 0.75, -0.15)], [u * 0.06, u * 0.05, u * 0.055], { sub: 3 }); B.mat(K.dark); B.push().t(sx * u * 0.15, by + u * 0.75, -u * 0.15).rz(Math.PI / 2).cyl(u * 0.1, u * 0.1, u * 0.08).pop(); }
  // eyes on stalks, a grinning mouth of plates
  for (const sx of [-1, 1]) { B.mat(K.dark); B.sweep([v(sx * 0.17, 0.12, 0.46), v(sx * 0.19, 0.26, 0.56), v(sx * 0.2, 0.35, 0.58)], [u * 0.07, u * 0.05, u * 0.075], { sub: 3 }); B.mat(K.iron); K.ball(sx * u * 0.2, by + u * 0.38, u * 0.57, u * 0.115); }
  K.lens(u * 0.205, by + u * 0.39, u * 0.655, u * 0.088, [0.15, 0.05, 1], { lid: 0.3 });
  B.mat(K.gum); B.push().t(0, by - u * 0.03, u * 0.555).s(1, 0.5, 0.4).sphere(u * 0.22).pop(); K.fangs(-u * 0.15, u * 0.15, by + u * 0.03, u * 0.62, 5, u * 0.09, -1); K.fangs(-u * 0.11, u * 0.11, by - u * 0.11, u * 0.62, 4, u * 0.08, 1);
  // pincers: a fat palm under a bent plate, a hooked thumb and finger with teeth
  for (const sx of [-1, 1]) {
    swingT(B, sx * u * 0.45, by, u * 0.45, 0, 1, 0, 0.18, 2.5, sx > 0);
    B.mat(K.dark); B.sweep([v(sx * 0.45, 0, 0.42), v(sx * 0.63, 0.06, 0.58), v(sx * 0.6, 0.1, 0.8)], [u * 0.1, u * 0.095, u * 0.08], { sub: 3 }); B.mat(K.brass); K.ball(sx * u * 0.64, by + u * 0.065, u * 0.62, u * 0.105);
    const pc = v(sx * 0.56, 0.12, 0.97), pr = R(0.185, 0.175, 0.26);
    B.mat(K.iron); B.push().t(...pc).s(1, 0.95, 1.4).sphere(u * 0.18).pop();
    B.mat(K.rust); B.shell(pc, pr, sx > 0 ? -50 : -130, sx > 0 ? 130 : 50, -58, 48, u * 0.04, { out: u * 0.01, rim: 0.7, rivets: [4, 2], riv: K.brass, rr: u * 0.022 });
    B.mat(K.spike); B.sweep([v(sx * 0.6, 0.2, 1.08), v(sx * 0.66, 0.25, 1.28), v(sx * 0.57, 0.21, 1.46), v(sx * 0.42, 0.13, 1.54)], [u * 0.09, u * 0.085, u * 0.055, u * 0.008], { sub: 3, flat: [0.8, 1] });
    B.sweep([v(sx * 0.52, 0.03, 1.08), v(sx * 0.52, -0.03, 1.24), v(sx * 0.47, -0.01, 1.38), v(sx * 0.4, 0.06, 1.46)], [u * 0.075, u * 0.068, u * 0.045, u * 0.007], { sub: 3, flat: [0.8, 1] });
    for (const [z, h] of [[1.2, 0.18], [1.32, 0.17]]) K.horn(v(sx * 0.6, h, z), [-sx * 0.3, -1, 0], u * 0.07, u * 0.026, 0);
    B.nospin();
  }
  // the cleaver on its bent arm
  B.mat(K.dark); B.sweep([v(-0.6, 0.18, 0.08), v(-0.82, 0.42, 0.12), v(-0.8, 0.6, 0.3)], [u * 0.06, u * 0.045, u * 0.04], { sub: 3 }); B.mat(K.brass); K.ball(...v(-0.82, 0.43, 0.13), u * 0.065);
  B.mat(K.steel); B.push().t(...v(-0.8, 0.62, 0.42)).ry(-Math.PI / 2 - 0.12).rz(0.35).extrude([[-0.16, -0.05], [-0.13, -0.13], [0.0, -0.2], [0.2, -0.22], [0.38, -0.16], [0.42, -0.02], [0.36, 0.08], [0.1, 0.09], [-0.12, 0.07]].map(p => [p[0] * u, p[1] * u]), u * 0.045).pop();
  // the winding wheel for its friends' keys
  B.mat(K.brass); B.sweep([v(0.62, 0.18, -0.02), v(0.8, 0.36, 0.04), v(0.68, 0.56, 0.1)], [u * 0.06, u * 0.045, u * 0.04], { sub: 3 }); B.mat(K.dark); K.ball(...v(0.8, 0.37, 0.04), u * 0.065);
  B.spin(u * 0.675, by + u * 0.56, u * 0.12, 0, 0, 1, 0, 4); B.mat(['#ffd27a', 0.3, 1, 0.6]); B.push().t(u * 0.675, by + u * 0.56, u * 0.12).rx(Math.PI / 2).gear(u * 0.2, u * 0.14, 6, u * 0.07).pop(); B.nospin();
  return { key: [u * 0.35, by + u * 0.32, -u * 0.35], ks: u * 0.36, center: by, mech: 1, box: [0, by, 0, u * 0.75, u * 0.35, u * 0.6] };
}
