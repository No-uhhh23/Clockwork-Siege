// Ape Automaton: a white great ape hunched over iron gauntlets. One heavy body under rows of lapped fur, a riveted breastplate with a drive
// gear in its porthole, lapped pauldrons, a bucket great helm with a cross-shaped slit.
(B, K, HD) => {
  const u = K.u, hipY = u * 0.9, chY = u * 1.6, om = K.om(u * 1.1), { swingD, mulberry32, lerp } = window.__ksx, r = mulberry32(111), D = Math.PI / 180;
  const fur = ['#a39d92', 0.95, 0, 0], furD = ['#78726a', 0.95, 0, 0], furL = ['#b5afa3', 0.95, 0, 0], tones = [fur, furL, fur, furD];
  // a lock of fur: flat, curved, pointed; n = the way out of the skin
  const lock = (p, d, n, len, w, m) => { B.mat(m); const q = (t, o) => [0, 1, 2].map(c => p[c] + d[c] * len * t + n[c] * len * o); B.sweep([q(-0.15, -0.06), q(0.35, 0.1), q(0.72, 0.09), q(1, 0.0)], [w * 0.8, w, w * 0.62, w * 0.04], { sub: 1, n: 5, flat: [1, 0.38], up: n, wear: 0 }); };
  // fur over an ellipsoid: rows from the top down, each row over the next one's roots; keep(az, el) says where
  const coat = (c, R, els, per, len, w, keep) => els.forEach((el, k) => { const n = Math.max(3, Math.round(per * Math.cos(el * D))); for (let i = 0; i < n; i++) { const az = (i + (k % 2) * 0.5 + (r() - 0.5) * 0.3) / n * 360 - 180; if (keep && !keep(az, el)) continue; const a = az * D, e = el * D, x = Math.cos(e) * Math.sin(a), y = Math.sin(e), z = Math.cos(e) * Math.cos(a); let g = [x / R[0], y / R[1], z / R[2]]; const l = Math.hypot(...g); g = g.map(v => v / l); let d = [Math.sin(e) * Math.sin(a) * R[0] * 0.8, -Math.cos(e) * R[1], Math.sin(e) * Math.cos(a) * R[2] * 0.8 - R[2] * 0.25]; const m = Math.hypot(...d); d = d.map(v => v / m); lock([c[0] + x * R[0], c[1] + y * R[1], c[2] + z * R[2]], d, g, len * (0.85 + r() * 0.35), w, tones[Math.floor(r() * 4)]); } });
  // short bowed legs, furred thighs, iron boots
  for (const sx of [-1, 1]) {
    const hip = [sx * u * 0.32, hipY, -u * 0.35]; K.leg(hip, [sx * u * 0.42, hipY * 0.5, -u * 0.15], [sx * u * 0.38, u * 0.1, -u * 0.35], u * 0.15, om, sx > 0, 0.4, [1, 0, 0], false);
    swingD(B, ...hip, 1, 0, 0, 0.4, om, sx > 0);
    B.mat(fur); B.sculpt([{ s: [[sx * u * 0.31, hipY + u * 0.02, -u * 0.36], [sx * u * 0.4, hipY * 0.6, -u * 0.22], u * 0.29, u * 0.2] }], { cell: u * 0.1 });
    coat([sx * u * 0.38, hipY * 0.76, -u * 0.28], [u * 0.25, u * 0.24, u * 0.26], [12, -25], 9, u * 0.24, u * 0.085);
    B.mat(K.dark); B.sculpt([{ q: [[sx * u * 0.4, u * 0.08, -u * 0.22], [u * 0.16, u * 0.08, u * 0.24], u * 0.07] }, { b: [[sx * u * 0.39, u * 0.17, -u * 0.33], [u * 0.13, u * 0.14, u * 0.14]], k: u * 0.08 }], { cell: u * 0.06 });
    B.mat(K.rust); B.shell([sx * u * 0.4, u * 0.05, -u * 0.16], [u * 0.175, u * 0.14, u * 0.21], -80, 80, 0, 66, u * 0.026, { rim: 0.6, rivets: [3, 2], riv: K.brass, rr: u * 0.02 }); B.nospin();
  }
  // one body: barrel chest, hump, belly, haunches, bull neck
  B.mat(fur); B.sculpt([
    { b: [[0, chY - u * 0.02, u * 0.02], [u * 0.68, u * 0.56, u * 0.58]] },
    { b: [[0, chY + u * 0.28, -u * 0.12], [u * 0.56, u * 0.36, u * 0.42]], k: u * 0.22 },
    { b: [[0, hipY + u * 0.2, -u * 0.32], [u * 0.48, u * 0.42, u * 0.44]], k: u * 0.25 },
    { b: [[u * 0.56, chY + u * 0.22, u * 0.04], [u * 0.26, u * 0.26, u * 0.28]], mir: true, k: u * 0.16 },
    { s: [[0, chY + u * 0.3, u * 0.12], [0, chY + u * 0.5, u * 0.38], u * 0.32, u * 0.24], k: u * 0.16 },
  ], { cell: u * 0.1 });
  coat([0, chY + u * 0.02, -u * 0.04], [u * 0.68, u * 0.6, u * 0.56], [48, 20, -8, -36], 16, u * 0.4, u * 0.145, (az, el) => Math.abs(az) > 62 || el < -40);
  coat([0, hipY + u * 0.2, -u * 0.32], [u * 0.47, u * 0.42, u * 0.44], [0, -28], 13, u * 0.28, u * 0.1);
  // mane round the neck
  for (let i = 0; i < 13; i++) { const a = -2.4 + i * 0.4, n = [Math.sin(a), Math.cos(a) * 0.8, -0.35 * Math.cos(a)]; lock([n[0] * u * 0.29, chY + u * 0.42 + n[1] * u * 0.27, u * 0.3 + n[2] * u * 0.2], [n[0] * 0.75, n[1] * 0.55 - 0.3, -0.45], n, u * 0.32, u * 0.11, tones[i % 4]); }
  // the breastplate: porthole with a turning gear
  B.mat(K.rust); B.shell([0, chY + u * 0.0, u * 0.05], [u * 0.62, u * 0.55, u * 0.6], -58, 58, -40, 34, u * 0.045, { axis: 'y', out: u * 0.02, rim: 0.7, rivets: [5, 3], riv: K.brass, rr: u * 0.03 });
  B.push().t(0, chY + u * 0.02, u * 0.67).rx(Math.PI / 2); B.mat(K.iron); B.tube(u * 0.31, u * 0.23, u * 0.12); B.mat(K.ember); B.push().t(0, -u * 0.02, 0).cyl(u * 0.24, u * 0.24, u * 0.03).pop(); B.mat(K.brass); for (let i = 0; i < 8; i++) { const a = i / 8 * Math.PI * 2; B.rivet([Math.cos(a) * u * 0.27, u * 0.055, Math.sin(a) * u * 0.27], [Math.cos(a) * u * 0.27, u, Math.sin(a) * u * 0.27], u * 0.025); } B.pop();
  K.gear(0, chY + u * 0.02, u * 0.71, u * 0.19, 'z', 10, null, K.brass, 0);
  B.mat(K.rope); for (const o of [0, 0.055]) B.sweep([[-u * 0.6, chY + u * (0.45 + o), u * 0.18], [-u * 0.36, chY + u * (0.36 + o), u * 0.56], [u * 0.1, chY + u * (0.38 + o * 0.6), u * 0.66], [u * 0.42, chY + u * (0.42 + o), u * 0.5], [u * 0.62, chY + u * (0.46 + o), u * 0.1]], u * 0.032, { sub: 3, n: 6 });
  // armour that chips off as its plates are broken: flanks, back, brow of the breastplate
  for (const p of [0, 1]) { B.setPart(p); for (const sx of [-1, 1]) { const a = p ? [104, 142] : [62, 98]; B.mat(p ? K.plate : K.rust); B.shell([0, chY - u * 0.16, 0], [u * 0.74, u * 0.56, u * 0.62], sx > 0 ? a[0] : -a[1], sx > 0 ? a[1] : -a[0], -34, 30, u * 0.05, { axis: 'y', out: u * 0.06, rim: 0.7, rivets: [3, 3], riv: K.brass, rr: u * 0.03 }); } }
  B.setPart(2); for (const [e0, e1, m] of [[-44, -6, K.rust], [-2, 34, K.plate]]) { B.mat(m); B.shell([0, chY + u * 0.1, -u * 0.12], [u * 0.6, u * 0.56, u * 0.5], -40, 40, e0, e1, u * 0.045, { out: u * 0.06, rim: 0.7, rivets: [5, 2], riv: K.brass, rr: u * 0.028 }); }
  B.setPart(3); B.mat(K.plate); B.shell([0, chY - u * 0.02, u * 0.05], [u * 0.62, u * 0.55, u * 0.6], -34, 34, -58, -30, u * 0.045, { axis: 'y', out: u * 0.075, rim: 0.7, rivets: [5, 2], riv: K.brass, rr: u * 0.028 });
  B.setPart(-1);
  // pauldrons: three lapped plates, thorns on the outer one
  for (const sx of [-1, 1]) { B.push().t(sx * u * 0.64, chY + u * 0.24, u * 0.05).rz(-sx * 0.55); for (const [k, m] of [[0, K.iron], [1, K.rust], [2, K.iron]]) { B.mat(m); const a = 34 - k * 40; B.shell([0, 0, 0], [u * 0.33, u * 0.31, u * 0.36], sx > 0 ? 14 - 60 + k * 44 : -(14 - 60 + k * 44 + 52), sx > 0 ? 14 - 60 + k * 44 + 52 : -(14 - 60 + k * 44), -62, 62, u * 0.035, { out: u * (0.05 - k * 0.016), rim: 0.6, rivets: [2, 4], riv: K.brass, rr: u * 0.024 }); } for (const z of [-0.16, 0.02, 0.2]) { B.mat(K.spike); K.horn([sx * u * 0.1, u * 0.33, z * u], [sx * 0.4, 1, 0], u * 0.2, u * 0.05, 0.25, [0, 0, -1]); } B.pop(); }
  // arms to the ground: furred upper arm, iron gauntlet, closed fist
  for (const sx of [-1, 1]) {
    swingD(B, sx * u * 0.7, chY + u * 0.2, u * 0.1, 1, 0, 0, 0.5, om, sx < 0);
    B.mat(fur); B.sculpt([{ s: [[sx * u * 0.7, chY + u * 0.18, u * 0.08], [sx * u * 0.86, chY - u * 0.45, u * 0.32], u * 0.25, u * 0.215] }, { s: [[sx * u * 0.86, chY - u * 0.45, u * 0.32], [sx * u * 0.82, u * 0.5, u * 0.45], u * 0.22, u * 0.18], k: u * 0.1 }], { cell: u * 0.1 });
    for (const [t, len, w] of [[0.12, 0.3, 0.11], [0.42, 0.32, 0.11], [0.74, 0.32, 0.12], [1.02, 0.3, 0.1]]) for (let i = 0; i < 6; i++) { const a = (i + (t * 10 % 1)) / 6 * Math.PI * 2, n = [Math.cos(a), 0.1, Math.sin(a)], c = [sx * u * lerp(0.71, 0.86, t), chY + u * lerp(0.16, -0.46, t), u * lerp(0.08, 0.33, t)]; if (t < 0.2 && n[0] * sx < -0.2) continue; lock([c[0] + n[0] * u * 0.2, c[1], c[2] + n[2] * u * 0.2], [sx * 0.12 + n[0] * 0.12, -0.95, 0.15 + n[2] * 0.12], n, u * len, u * w, tones[Math.floor(r() * 4)]); }
    const W = [sx * u * 0.82, u * 0.16, u * 0.5];
    B.push().t(sx * u * 0.82, u * 0.5, u * 0.45).rx(-0.12); B.mat(K.iron); B.revolve(HD.fillet([[0, -0.32], [0.2, -0.32], [0.215, -0.1], [0.24, 0.12], [0.31, 0.26], [0.29, 0.28], [0.2, 0.16], [0, 0.16]].map(p => [p[0] * u, p[1] * u]), u * 0.02), 22); B.mat(K.brass); B.push().t(0, u * 0.25, 0).torus(u * 0.302, u * 0.022).pop().push().t(0, -u * 0.2, 0).torus(u * 0.215, u * 0.024).pop();
    B.mat(K.rust); B.shell([0, 0, 0], [u * 0.245, u * 0.33, u * 0.245], -62, 62, -30, 38, u * 0.03, { axis: 'y', out: u * 0.006, rim: 0.7, rivets: [3, 3], riv: K.brass, rr: u * 0.024 }); B.pop();
    B.mat(K.dark); B.sculpt([{ b: [[W[0], W[1] + u * 0.05, W[2] - u * 0.0], [u * 0.22, u * 0.18, u * 0.21]] }, ...[-1.5, -0.5, 0.5, 1.5].map(f => ({ s: [[W[0] + f * u * 0.105, W[1] + u * 0.07, W[2] + u * 0.13], [W[0] + f * u * 0.105, W[1] - u * 0.07, W[2] + u * 0.2], u * 0.066, u * 0.062], k: u * 0.03 })), { s: [[W[0] - sx * u * 0.2, W[1] + u * 0.06, W[2] + u * 0.02], [W[0] - sx * u * 0.17, W[1] - u * 0.04, W[2] + u * 0.2], u * 0.07, u * 0.06], k: u * 0.03 }], { cell: u * 0.062 });
    for (let k = 0; k < 4; k++) { B.mat(K.spike); K.horn([W[0] + (k - 1.5) * u * 0.105, W[1] + u * 0.08, W[2] + u * 0.17], [0, 0.35, 1], u * 0.17, u * 0.042, 0.2, [0, -1, 0]); }
    B.nospin();
  }
  // the great helm
  swingD(B, 0, chY + u * 0.4, u * 0.3, 1, 0, 0, 0.05, om * 2, 0);
  B.push().t(0, chY + u * 0.76, u * 0.42);
  B.mat(K.plate); B.revolve(HD.fillet([[0.2, -0.33], [0.345, -0.33], [0.33, -0.02], [0.315, 0.2], [0.26, 0.3], [0.12, 0.345], [0, 0.35]].map(p => [p[0] * u, p[1] * u]), u * 0.05, 3), 32, { open: true });
  B.mat(K.iron); for (const [y, q, t] of [[-0.31, 0.345, 0.032], [0.21, 0.312, 0.024]]) B.push().t(0, y * u, 0).torus(q * u, t * u).pop();
  // brass cross on the face, the slit burning behind it
  const face = (y, a, o) => { const q = (y > 0.2 ? 0.31 : 0.333 - y * 0.04) + o; return [Math.sin(a) * q * u, y * u, Math.cos(a) * q * u]; };
  B.mat(K.dark); B.sweep([-0.82, -0.4, 0, 0.4, 0.82].map(a => face(0.06, a, 0.0)), u * 0.05, { flat: [0.45, 1], sub: 3 });
  B.mat(K.eye); for (const s of [-1, 1]) B.sweep([0.14, 0.38, 0.6].map(a => face(0.06, s * a, 0.013)), [u * 0.024, u * 0.03, u * 0.01], { flat: [0.5, 1], sub: 3 });
  B.mat(K.brass); for (const y of [0.125, -0.005]) B.sweep([-0.9, -0.45, 0, 0.45, 0.9].map(a => face(y, a, 0.012)), u * 0.024, { sub: 3, n: 7 }); B.sweep([face(0.28, 0, -0.01), face(0.1, 0, 0.028), face(-0.12, 0, 0.026), face(-0.31, 0, 0.02)], u * 0.034, { flat: [1.2, 0.7], sub: 2 });
  for (const s of [-1, 1]) for (let i = 0; i < 3; i++) for (let j = 0; j < 2; j++) { B.mat(K.dark); const p = face(-0.1 - j * 0.085, s * (0.28 + i * 0.2), 0.0); B.push().t(...p).s(1, 1, 1).sphere(u * 0.021).pop(); }
  B.mat(K.iron); B.sweep([[0, u * 0.29, u * 0.24], [0, u * 0.385, 0], [0, u * 0.27, -u * 0.27], [0, 0, -u * 0.335], [0, -u * 0.3, -u * 0.345]], u * 0.036, { sub: 4, flat: [1, 0.7] });
  B.mat(K.brass); for (let i = 0; i < 12; i++) { const a = 1.1 + i * 0.37; B.rivet(face(0.16, a, 0), face(0.16, a, 1), u * 0.022); }
  B.pop(); B.nospin();
  return { key: [0, chY + u * 0.5, -u * 0.45], ks: u * 0.5, keyTilt: -0.5, center: chY - u * 0.3, plates: 1, box: [0, chY - u * 0.2, 0, u * 0.65, u * 0.6, u * 0.55] };
}
