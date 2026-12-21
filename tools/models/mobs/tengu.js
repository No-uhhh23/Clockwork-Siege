// Mechanical Tengu: an iron crow with a spear for a beak. One muscled body under lapped plates, wings of overlapping blade feathers on a
// bent arm, a feather crest and small red cap, and a chained rod in its talons.
(B, K, HD) => {
  const u = K.u * 1.05, { swingT } = window.__ksx, lerp = (a, b, t) => a + (b - a) * t;
  B.mat(K.iron); B.sculpt([
    { b: [[0, 0, 0], [u * 0.4, u * 0.4, u * 0.6]], m: K.iron },
    { b: [[0, -u * 0.06, u * 0.24], [u * 0.36, u * 0.37, u * 0.36]], k: u * 0.14, m: K.iron },
    { s: [[0, u * 0.04, -u * 0.4], [0, u * 0.04, -u * 0.82], u * 0.25, u * 0.1], k: u * 0.18, m: K.dark },
    { b: [[u * 0.3, u * 0.16, u * 0.08], [u * 0.17, u * 0.17, u * 0.3]], mir: true, k: u * 0.1, m: K.iron },
    { s: [[0, u * 0.12, u * 0.4], [0, u * 0.24, u * 0.6], u * 0.25, u * 0.23], k: u * 0.12, m: K.dark },
    { b: [[0, u * 0.27, u * 0.64], [u * 0.255, u * 0.255, u * 0.3]], k: u * 0.08, m: K.iron },
    { b: [[u * 0.13, u * 0.375, u * 0.8], [u * 0.1, u * 0.05, u * 0.17], [0.25, 0.3, -0.5]], mir: true, k: u * 0.05, m: K.rust },
  ], { cell: u * 0.062 });
  // the spear beak: iron halves shut round a steel point
  B.mat(K.dark); B.sweep([[0, u * 0.25, u * 0.82], [0, u * 0.23, u * 1.1], [0, u * 0.14, u * 1.42], [0, u * 0.04, u * 1.68]], [u * 0.16, u * 0.115, u * 0.075, u * 0.035], { sub: 4, flat: [0.85, 1], n: 12 });
  B.sweep([[0, u * 0.13, u * 0.82], [0, u * 0.09, u * 1.08], [0, u * 0.04, u * 1.36]], [u * 0.11, u * 0.075, u * 0.02], { sub: 3, flat: [1, 0.75], n: 10 });
  B.mat(K.steel); K.leaf([0, u * 0.07, u * 1.55], [0, -0.17, 1], [1, 0, 0], u * 0.48, u * 0.15, u * 0.06, 0, { k: 0.25, tip: -0.22 }); B.mat(K.brass); for (const [y, z, r] of [[0.225, 0.89, 0.155], [0.075, 1.58, 0.05]]) B.push().t(0, u * y, u * z).rx(Math.PI / 2 + 0.15).torus(u * r, u * 0.022).pop();
  K.lens(u * 0.2, u * 0.31, u * 0.78, u * 0.072, [0.75, 0.15, 0.75], { lid: 0.5 });
  // a small lacquered cap with its cord, and a crest of quills
  B.mat(['#6e1a14', 0.45, 0.1, 0]); B.push().t(0, u * 0.5, u * 0.7).rx(0.3); B.revolve(HD.fillet([[u * 0.11, -u * 0.05], [u * 0.115, u * 0.02], [u * 0.07, u * 0.1], [0, u * 0.125]], u * 0.02, 2), 14, { open: true }); B.pop(); B.mat(K.rope); B.push().t(0, u * 0.475, u * 0.69).rx(0.3).torus(u * 0.115, u * 0.02).pop();
  for (let i = -2; i <= 2; i++) { B.mat(i % 2 ? K.rust : K.dark); K.leaf([i * u * 0.075, u * (0.43 - Math.abs(i) * 0.04), u * 0.52], [i * 0.28, 0.5, -1], [0, 1, 0.5], u * (0.46 - Math.abs(i) * 0.05), u * 0.11, u * 0.028, 0.14, { k: 0.5, tip: -0.1 }); }
  // back plates, breast scales over the nest of darts, furnace slits
  for (let i = 0; i < 5; i++) { const z = u * (0.34 - i * 0.2), k = 1 - 0.07 * Math.abs(i - 1.5) - (i === 4 ? 0.13 : 0); B.mat(i % 2 ? K.plate : K.rust); B.push().t(0, u * 0.015, z).rx(0.12); B.shell([0, 0, 0], [u * 0.42 * k, u * 0.42 * k, u * 0.27], -68, 68, -48, 34, u * 0.036, { out: u * 0.014, rim: 0.6, rivets: [5, 2], riv: K.brass, rr: u * 0.021 }); B.pop(); }
  for (let i = 0; i < 4; i++) { B.mat(i % 2 ? K.rust : K.plate); B.shell([0, -u * 0.05, u * (0.34 - i * 0.18)], [u * 0.39, u * 0.38, u * 0.25], 122, 238, -20, 50, u * 0.03, { out: u * 0.02, rim: 0.4 }); }
  B.mat(K.fire); for (const sx of [-1, 1]) for (let i = 0; i < 4; i++) { const z = u * (0.32 - i * 0.12); B.sweep([[sx * u * 0.36, -u * 0.17, z], [sx * u * 0.4, -u * 0.08, z], [sx * u * 0.405, u * 0.0, z - u * 0.02]], u * 0.017, { sub: 2, n: 6 }); }
  // wings: three rows of blade feathers fanned from a bent arm
  for (const sx of [-1, 1]) {
    const rt = [sx * u * 0.35, u * 0.2, u * 0.05], S = u * 1.7, C = u * 0.9; swingT(B, rt[0], rt[1], rt[2], 0, 0, sx, 0.5, 6, 0);
    const P = [[0, 0, 0], [0.24, 0.14, 0.05], [0.5, 0.29, 0.1], [0.76, 0.35, 0.03], [0.94, 0.33, -0.1]].map(([a, b, c]) => [rt[0] + sx * a * S, rt[1] + b * S, rt[2] + c * S]), at = (s) => { const x = Math.min(3.999, s * 4), i = Math.floor(x); return [0, 1, 2].map(c => lerp(P[i][c], P[i + 1][c], x - i)); };
    const fan = (f) => { const a = lerp(-0.08, 1.2, Math.pow(f, 1.25)); return [sx * Math.sin(a), lerp(-0.22, 0.12, f), -Math.cos(a)]; };
    for (let i = 0; i < 11; i++) { const f = i / 10, p = at(0.06 + f * 0.93); B.mat(i % 3 === 1 ? K.plate : K.dark); K.leaf([p[0], p[1] - u * 0.02 - (i % 2) * u * 0.012, p[2]], fan(f), [0, 1, 0], C * (0.86 + 0.42 * Math.sin(f * 2.3)), C * 0.27, u * 0.026, -0.1, { k: 0.62, tip: 0.05, st: 6 }); }
    for (let i = 0; i < 10; i++) { const f = i / 9, p = at(0.05 + f * 0.86); B.mat(i % 2 ? K.rust : K.iron); K.leaf([p[0], p[1] + u * 0.02 + (i % 2) * u * 0.01, p[2] + u * 0.01], fan(f * 0.92), [0, 1, 0], C * (0.5 + 0.18 * Math.sin(f * 2.5)), C * 0.23, u * 0.026, -0.12, { k: 0.6, st: 5 }); }
    for (let i = 0; i < 8; i++) { const f = i / 7, p = at(0.05 + f * 0.72); B.mat(i % 2 ? K.dark : K.rust); K.leaf([p[0], p[1] + u * 0.05, p[2] + u * 0.04], fan(f * 0.85), [0, 1, 0], C * 0.32, C * 0.2, u * 0.03, -0.18, { k: 0.55, st: 5 }); }
    B.mat(K.iron); B.sweep(P, [C * 0.1, C * 0.085, C * 0.075, C * 0.05, C * 0.03], { sub: 4 }); B.mat(K.brass); K.ball(...P[1], C * 0.1); K.ball(...P[2], C * 0.09); B.mat(K.dark); K.ball(...rt, C * 0.14); B.mat(K.spike); K.horn(P[2], [sx * 0.2, 0.5, 1], C * 0.32, C * 0.05, 0.4, [0, -1, 0]); K.horn(P[4], [sx, 0.2, -0.3], C * 0.3, C * 0.035, 0.2, [0, -1, 0]); B.nospin();
  }
  // tail fan
  for (let k = -3; k <= 3; k++) { B.mat(k % 2 ? K.rust : K.dark); K.leaf([k * u * 0.035, u * 0.05 + (k % 2 ? 0.014 : 0) * u, -u * 0.66], [k * 0.19, -0.04, -1], [0, 1, 0], u * (0.68 - Math.abs(k) * 0.05), u * 0.2, u * 0.026, 0.08, { k: 0.65, tip: 0.1 }); }
  // the rod in its talons, a mace on one chain and a hook on the other
  for (const sx of [-1, 1]) K.talon([sx * u * 0.16, -u * 0.28, u * 0.08], [sx * u * 0.16, -u * 0.74, u * 0.21], u * 0.058, u * 0.19);
  B.mat(K.woodD); B.sweep([[-u * 0.52, -u * 0.8, u * 0.24], [0, -u * 0.83, u * 0.24], [u * 0.52, -u * 0.8, u * 0.22]], u * 0.046, { sub: 3 }); B.mat(K.iron); for (const sx of [-1, 1]) K.seg([sx * u * 0.4, -u * 0.81, u * 0.23], [sx * u * 0.54, -u * 0.8, u * 0.23], u * 0.06); B.mat(K.rope); for (const sx of [-1, 1]) K.seg([sx * u * 0.24, -u * 0.825, u * 0.24], [sx * u * 0.34, -u * 0.815, u * 0.235], u * 0.056);
  B.mat(K.dark); K.chain([u * 0.45, -u * 0.84, u * 0.2], [u * 0.5, -u * 1.25, u * 0.2], 4, u * 0.028).chain([-u * 0.45, -u * 0.84, u * 0.25], [-u * 0.48, -u * 1.14, u * 0.25], 3, u * 0.028);
  K.mace(u * 0.5, -u * 1.38, u * 0.2, u * 0.13, 9); B.mat(K.spike); B.sweep([[-u * 0.48, -u * 1.14, u * 0.25], [-u * 0.48, -u * 1.3, u * 0.23], [-u * 0.48, -u * 1.36, u * 0.33], [-u * 0.48, -u * 1.25, u * 0.4]], [u * 0.026, u * 0.032, u * 0.026, u * 0.004], { sub: 4 });
  return { key: [0, u * 0.42, -u * 0.25], ks: u * 0.38, keyTilt: -0.4, center: 0, box: [0, 0, 0, u * 0.42, u * 0.42, u * 0.65] };
}
