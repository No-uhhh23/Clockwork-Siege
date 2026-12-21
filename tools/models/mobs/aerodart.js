// Aero-Dart: a flying arrowhead. A teardrop hull behind a ridged steel point, lapped plates down its back, torn bat wings, a rotor on a
// mast, and a fire-pot on a chain in one claw.
(B, K, HD) => {
  const u = K.u * 1.15;
  // hull: one teardrop, its tail drawn out
  B.mat(K.iron); B.sculpt([
    { b: [[0, 0, u * 0.04], [u * 0.35, u * 0.33, u * 0.52]], m: K.iron },
    { s: [[0, u * 0.03, -u * 0.35], [0, u * 0.14, -u * 0.82], u * 0.2, u * 0.05], k: u * 0.16, m: K.iron },
    { s: [[0, 0, u * 0.42], [0, 0, u * 0.72], u * 0.24, u * 0.15], k: u * 0.12, m: K.dark },
    { b: [[u * 0.29, u * 0.1, u * 0.02], [u * 0.12, u * 0.13, u * 0.24]], mir: true, k: u * 0.09, m: K.rust },
    { b: [[0, -u * 0.24, u * 0.06], [u * 0.17, u * 0.12, u * 0.34]], k: u * 0.09, m: K.dark },
  ], { cell: u * 0.06 });
  // the arrowhead: a broad ridged blade over a long needle
  B.mat(K.steel); K.leaf([0, 0, u * 0.66], [0, 0, 1], [0, 1, 0], u * 0.86, u * 0.5, u * 0.18, 0, { k: 0.2, n: 12, st: 10, tip: -0.22 });
  K.leaf([0, 0, u * 0.64], [0, 0, 1], [1, 0, 0], u * 0.6, u * 0.3, u * 0.12, 0, { k: 0.25, n: 8 });
  B.mat(K.spike); for (const sx of [-1, 1]) K.horn([sx * u * 0.2, 0, u * 0.86], [sx, 0, -0.75], u * 0.3, u * 0.05, 0.4);
  B.mat(K.brass); for (const [z, r] of [[0.66, 0.175], [0.5, 0.228]]) B.push().t(0, 0, u * z).rx(Math.PI / 2).torus(u * r, u * 0.026).pop();
  K.lens(u * 0.2, u * 0.15, u * 0.5, u * 0.09, [0.75, 0.35, 0.75], { lid: 0.45 });
  // back plates, each biting over the next
  for (let i = 0; i < 4; i++) { const z = u * (0.3 - i * 0.215), k = 1 - 0.1 * Math.abs(i - 1) - (i === 3 ? 0.12 : 0); B.mat(i % 2 ? K.plate : K.rust); B.push().t(0, u * 0.01, z).rx(0.12); B.shell([0, 0, 0], [u * 0.36 * k, u * 0.34 * k, u * 0.24], -66, 66, -48, 36, u * 0.032, { out: u * 0.014, rim: 0.6, rivets: [4, 2], riv: K.brass, rr: u * 0.02 }); B.pop(); }
  // furnace vents in the flanks, a hot tail pipe
  for (const sx of [-1, 1]) for (let i = 0; i < 3; i++) { const z = u * (-0.2 - i * 0.085), x = sx * u * (0.33 - i * 0.035); B.mat(K.fire); B.sweep([[x * 0.9, -u * 0.15, z], [x, -u * 0.05, z], [x * 0.95, u * 0.06, z]], u * 0.018, { sub: 2, n: 6 }); }
  // tail fins
  B.mat(K.rust); for (const sx of [-1, 1]) K.leaf([sx * u * 0.04, u * 0.13, -u * 0.68], [sx * 0.6, 0.12, -1], [0, 1, 0], u * 0.42, u * 0.17, u * 0.028, 0.1, { k: 0.5 }); K.leaf([0, u * 0.15, -u * 0.66], [0, 0.75, -1], [1, 0, 0], u * 0.36, u * 0.16, u * 0.028, 0, { k: 0.5 });
  K.gear(u * 0.4, u * 0.0, u * 0.02, u * 0.17, 'x', 9, u * 0.055, K.brass, 0).gear(-u * 0.4, u * 0.0, u * 0.02, u * 0.17, 'x', 9, u * 0.055, K.brass, 0);
  K.prop(0, u * 0.62, 0, u * 0.85, 2, 30);
  for (const sx of [-1, 1]) K.batWing(sx, [sx * u * 0.3, u * 0.12, 0], u * 1.3, u * 0.8, 0.5, 8.5, K.clothD, 4, { tear: 1, m2: K.cloth });
  for (const sx of [-1, 1]) K.talon([sx * u * 0.15, -u * 0.22, u * 0.06], [sx * u * 0.2, -u * 0.68, u * 0.24], u * 0.045, u * 0.2);
  // the fire-pot: a glazed jar, banded, its mouth alight
  B.mat(K.dark); K.chain([u * 0.2, -u * 0.72, u * 0.25], [u * 0.25, -u * 1.24, u * 0.1], 5, u * 0.024);
  B.push().t(u * 0.25, -u * 1.42, u * 0.1); B.mat(['#2c2420', 0.4, 0.6, 0]); B.revolve([[0, -u * 0.17], [u * 0.08, -u * 0.165], [u * 0.15, -u * 0.09], [u * 0.175, 0], [u * 0.15, u * 0.09], [u * 0.09, u * 0.135], [u * 0.085, u * 0.16], [u * 0.11, u * 0.18], [u * 0.1, u * 0.195], [u * 0.07, u * 0.18]], 18, { open: true });
  B.mat(K.rope); B.push().torus(u * 0.176, u * 0.018).pop(); B.push().t(0, u * 0.14, 0).torus(u * 0.09, u * 0.018).pop(); B.mat(K.fire); B.push().t(0, u * 0.17, 0).s(1, 0.75, 1).sphere(u * 0.078).pop(); B.mat(K.spike); for (let i = 0; i < 5; i++) { const a = i * 1.257; K.horn([Math.cos(a) * u * 0.14, -u * 0.08, Math.sin(a) * u * 0.14], [Math.cos(a), -0.6, Math.sin(a)], u * 0.1, u * 0.024, 0); } B.pop();
  return { key: [0, u * 0.3, -u * 0.35], ks: u * 0.35, keyTilt: -0.5, center: 0, box: [0, 0, 0, u * 0.36, u * 0.32, u * 0.6] };
}
