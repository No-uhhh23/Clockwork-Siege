// Iron Bell-Ram: a temple bell that got up and walked. A cast bell with bosses, bands and a dragon loop, two hot eyes glaring from under its
// crown, boulder arms under spiked pauldrons, one iron fist and one bundle of ram logs, a clapper swinging between its legs.
(B, K, HD) => {
  const u = K.u, hipY = u * 0.95, bY = u * 1.65, om = K.om(u * 1.1), { swingD, swingT, mulberry32, TAU } = window.__ksx, D = Math.PI / 180, y0 = bY - u * 0.75;
  const stone = ['#5a5652', 0.92, 0, 0], stoneD = ['#3e3b38', 0.95, 0, 0], bronze = ['#6a5238', 0.42, 0.9, 0];
  const PR = [[0, 0.86], [0.07, 0.87], [0.2, 0.77], [0.45, 0.68], [0.8, 0.635], [1.1, 0.6], [1.3, 0.51], [1.44, 0.34], [1.5, 0.16]];
  const rad = (y) => { const t = (y - y0) / u; for (let i = 0; i < PR.length - 1; i++) if (t <= PR[i + 1][0] || i === PR.length - 2) { const f = Math.min(1, Math.max(0, (t - PR[i][0]) / (PR[i + 1][0] - PR[i][0]))), a = PR[Math.max(0, i - 1)][1], b = PR[i][1], c = PR[i + 1][1], d = PR[Math.min(PR.length - 1, i + 2)][1]; return u * 0.5 * ((2 * b) + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f * f * f); } };
  const Y = (t) => y0 + t * u, on = (deg, y, o = 0) => { const q = rad(y) + o; return [Math.sin(deg * D) * q, y, Math.cos(deg * D) * q]; };
  // legs of stone in iron boots
  for (const sx of [-1, 1]) {
    const hip = [sx * u * 0.4, hipY, 0]; K.leg(hip, [sx * u * 0.5, hipY * 0.5, u * 0.12], [sx * u * 0.48, u * 0.15, 0], u * 0.19, om, sx > 0, 0.35, [1, 0, 0], false);
    swingD(B, ...hip, 1, 0, 0, 0.35, om, sx > 0);
    B.mat(K.dark); B.sculpt([{ q: [[sx * u * 0.48, u * 0.09, u * 0.1], [u * 0.23, u * 0.09, u * 0.32], u * 0.08] }, { b: [[sx * u * 0.48, u * 0.21, 0], [u * 0.2, u * 0.18, u * 0.21]], k: u * 0.1 }], { cell: u * 0.075 });
    B.mat(K.rust); B.shell([sx * u * 0.48, u * 0.06, u * 0.16], [u * 0.25, u * 0.18, u * 0.29], -80, 80, 4, 70, u * 0.032, { rim: 0.7, rivets: [4, 2], riv: K.brass, rr: u * 0.026 });
    B.nospin();
  }
  // the bell, inside and out
  B.mat(K.iron); { const pr = [[0, Y(1.2)], [u * 0.5, Y(1.0)], [u * 0.62, Y(0.4)], [u * 0.76, Y(0.03)]]; for (let i = 0; i <= 22; i++) pr.push([rad(Y(i / 22 * 1.5)), Y(i / 22 * 1.5)]); pr.push([0, Y(1.52)]); B.revolve(pr, 44, { angle: 60 }); }
  B.mat(K.rust); B.push().t(0, Y(0.05), 0).tube(u * 0.915, u * 0.8, u * 0.12).pop();
  // cast bands, vertical straps, rows of bosses
  B.mat(bronze); for (const [t, w] of [[0.24, 0.028], [0.3, 0.018], [0.74, 0.03], [0.8, 0.018], [1.2, 0.03]]) B.push().t(0, Y(t), 0).torus(rad(Y(t)) + u * 0.006, u * w).pop();
  for (const a of [45, 135, 225, 315]) for (const o of [-3.5, 3.5]) B.sweep([0.3, 0.55, 0.8, 1.0, 1.2].map(t => on(a + o, Y(t), u * 0.004)), u * 0.018, { sub: 2, n: 6 });
  B.mat(K.brass); for (const c of [90, 180, 270]) for (let i = -1.5; i <= 1.5; i++) for (const t of [0.9, 1.05]) { const p = on(c + i * 19, Y(t), -u * 0.005), n = [Math.sin((c + i * 19) * D), 0.12, Math.cos((c + i * 19) * D)]; B.push().t(...p); B.m.multiply(new window.__ksx.THREE.Matrix4().makeRotationFromQuaternion(new window.__ksx.THREE.Quaternion().setFromUnitVectors(HD.V(0, 1, 0), HD.V(...n).normalize()))); B.revolve([[0.045, 0], [0.032, 0.03], [0.04, 0.055], [0.022, 0.09], [0, 0.095]].map(q => [q[0] * u, q[1] * u]), 9, { open: true, angle: 60, wear: 0 }); B.pop(); }
  // the face: a dark cleft with two eyes, a heavy cast brow; a lotus disc where the ram strikes
  B.mat(['#120c0a', 0.9, 0, 0]); B.wrap(rad, -34, 34, Y(0.93), Y(1.13), u * 0.014, { rim: 0 });
  { const e = on(15, Y(1.03), u * 0.0); K.lens(e[0], e[1], e[2], u * 0.078, [0.26, 0.05, 1], { rim: K.dark }); }
  B.mat(K.iron); for (const s of [-1, 1]) B.sweep([on(s * 2, Y(1.07), u * 0.07), on(s * 18, Y(1.17), u * 0.09), on(s * 40, Y(1.22), u * 0.03)], [u * 0.07, u * 0.075, u * 0.025], { sub: 3, flat: [1, 0.75], wear: 1 });
  B.sweep([on(-36, Y(0.9), u * 0.02), on(0, Y(0.885), u * 0.04), on(36, Y(0.9), u * 0.02)], u * 0.034, { sub: 5, n: 8 });
  { const p = on(0, Y(0.52), u * 0.01); B.push().t(...p).rx(Math.PI / 2 - 0.2); B.mat(bronze); B.revolve([[0.2, -0.02], [0.2, 0.03], [0.17, 0.05], [0.15, 0.03], [0.08, 0.035], [0.07, 0.065], [0, 0.075]].map(q => [q[0] * u, q[1] * u]), 24, { open: true, angle: 45 }); for (let i = 0; i < 8; i++) { const a = i / 8 * TAU; B.push().ry(a).t(u * 0.115, u * 0.036, 0).s(1.25, 0.5, 0.8).sphere(u * 0.036).pop(); } B.pop(); }
  // the dragon loop: two horned heads biting the crown
  B.mat(K.dark); B.sweep([[-u * 0.2, Y(1.4), 0], [-u * 0.24, Y(1.58), 0], [-u * 0.14, Y(1.76), 0], [0, Y(1.82), 0], [u * 0.14, Y(1.76), 0], [u * 0.24, Y(1.58), 0], [u * 0.2, Y(1.4), 0]], [u * 0.09, u * 0.075, u * 0.065, u * 0.07, u * 0.065, u * 0.075, u * 0.09], { sub: 3, n: 12 });
  for (const s of [-1, 1]) { B.push().t(s * u * 0.25, Y(1.5), 0).ry(s * Math.PI / 2); B.mat(K.dark); B.sculpt([{ b: [[0, 0, u * 0.0], [u * 0.1, u * 0.1, u * 0.12]] }, { b: [[0, -u * 0.05, u * 0.12], [u * 0.07, u * 0.055, u * 0.1]], k: u * 0.05 }], { cell: u * 0.05 }); B.mat(K.brass); for (const q of [-1, 1]) K.horn([q * u * 0.05, u * 0.07, -u * 0.02], [q * 0.4, 0.8, -0.7], u * 0.17, u * 0.028, 0.35, [0, 0, -1]); B.mat(K.ember); for (const q of [-1, 1]) K.ball(q * u * 0.07, u * 0.03, u * 0.07, u * 0.02); B.pop(); }
  // ropes crossed over it, knotted at the front
  for (const s of [-1, 1]) for (const o of [0, 0.05]) { B.mat(K.rope); B.sweep([[s * 78, 1.16], [s * 45, 0.84], [s * 12, 0.75], [-s * 25, 0.5], [-s * 62, 0.34], [-s * 85, 0.3]].map(([a, t]) => on(a, Y(t + o), u * 0.075)), u * 0.036, { sub: 3, n: 6 }); }
  K.gear(u * 0.4, bY - u * 0.28, u * 0.72, u * 0.16, 'z', 9, null, K.brass, 0);
  // armour that chips off: flanks, back, apron
  for (const p of [0, 1]) { B.setPart(p); for (const s of [-1, 1]) { const [a, b] = p ? [100, 142] : [56, 96]; B.mat(p ? K.rust : K.plate); B.wrap(rad, s > 0 ? a : -b, s > 0 ? b : -a, Y(0.3), Y(0.8), u * 0.05, { out: u * 0.03, rim: 0.7, rivets: [3, 3], riv: K.brass, rr: u * 0.03 }); } }
  B.setPart(2); for (const [t0, t1, o, m] of [[0.7, 1.12, 0.03, K.rust], [0.3, 0.76, 0.06, K.plate]]) { B.mat(m); B.wrap(rad, 148, 212, Y(t0), Y(t1), u * 0.048, { out: u * o, rim: 0.7, rivets: [4, 2], riv: K.brass, rr: u * 0.03 }); }
  B.setPart(3); B.mat(K.plate); B.wrap(rad, -40, 40, Y(0.07), Y(0.31), u * 0.045, { out: u * 0.055, rim: 0.7, rivets: [6, 2], riv: K.brass, rr: u * 0.028 });
  B.setPart(-1);
  // the clapper
  swingT(B, 0, bY - u * 0.2, 0, 1, 0, 0, 0.12, 2.2, 0); B.mat(K.dark); K.seg([0, bY - u * 0.2, 0], [0, bY - u * 0.92, 0], u * 0.055); B.mat(K.iron); B.push().t(0, bY - u * 0.98, 0).revolve([[0, 0.12], [0.07, 0.1], [0.13, 0], [0.15, -0.08], [0.1, -0.16], [0, -0.18]].map(q => [q[0] * u, q[1] * u]), 16).pop(); B.nospin();
  // arms: boulders strung on iron, spiked pauldrons over them
  for (const sx of [-1, 1]) {
    B.mat(stone); B.sculpt([{ q: [[sx * u * 0.82, bY + u * 0.28, 0], [u * 0.34, u * 0.32, u * 0.36], u * 0.22, [0.2, 0.4 * sx, 0.3 * sx]] }, { s: [[sx * u * 0.5, bY + u * 0.25, 0], [sx * u * 0.8, bY + u * 0.28, 0], u * 0.2, u * 0.24], k: u * 0.08 }], { cell: u * 0.09 });
    B.push().t(sx * u * 0.86, bY + u * 0.36, 0).rz(-sx * 0.42); for (const [k, m] of [[2, K.rust], [1, K.iron], [0, K.plate]]) { const a = -58 + k * 42, b = a + 52; B.mat(m); B.shell([0, 0, 0], [u * 0.38, u * 0.34, u * 0.41], sx > 0 ? a : -b, sx > 0 ? b : -a, -64, 64, u * 0.04, { out: u * (0.065 - k * 0.02), rim: 0.7, rivets: [2, 4], riv: K.brass, rr: u * 0.028 }); }
    for (const [a, e, L] of [[-0.3, 0.1, 0.32], [0.12, 0.5, 0.26], [0.12, -0.5, 0.26], [0.55, 0.05, 0.27]]) { const n = [sx * Math.sin(a) * Math.cos(e), Math.cos(a) * Math.cos(e), Math.sin(e)]; B.mat(K.spike); K.horn([n[0] * u * 0.42, n[1] * u * 0.39, n[2] * u * 0.46], n, u * L, u * 0.07, 0.2, [0, 0, -1]); } B.pop();
    swingD(B, sx * u * 0.9, bY + u * 0.25, 0, 1, 0, 0, 0.35, om, sx < 0);
    B.mat(K.dark); B.sweep([[sx * u * 0.95, bY + u * 0.2, 0], [sx * u * 1.03, bY - u * 0.3, u * 0.05], [sx * u * 1.05, bY - u * 0.7, u * 0.13]], [u * 0.14, u * 0.12, u * 0.13], { sub: 3 });
    B.mat(stone); B.sculpt([{ q: [[sx * u * 1.02, bY - u * 0.18, u * 0.03], [u * 0.25, u * 0.27, u * 0.26], u * 0.16, [0.3, sx * 0.5, 0.2]] }, { b: [[sx * u * 1.08, bY - u * 0.05, u * 0.1], [u * 0.18, u * 0.16, u * 0.17]], k: u * 0.05 }], { cell: u * 0.085 });
    B.mat(stoneD); for (const [x, y, z] of [[0.2, -0.02, 0.17], [0.05, -0.3, 0.24], [0.24, -0.28, 0.02]]) B.push().t(sx * u * (1.0 + x * 0.6), bY + y * u, z * u).ry(x * 9).rz(x * 5).s(1, 0.75, 0.8).sphere(u * 0.095).pop();
    if (sx > 0) {
      B.mat(K.brass); B.push().t(u * 1.04, bY - u * 0.55, u * 0.1).rx(-0.2).tube(u * 0.24, u * 0.15, u * 0.1).pop();
      B.mat(K.iron); B.sculpt([{ q: [[u * 1.05, bY - u * 0.8, u * 0.15], [u * 0.26, u * 0.25, u * 0.28], u * 0.21] }, ...[-1.5, -0.5, 0.5, 1.5].map(f => ({ s: [[u * 1.05 + f * u * 0.125, bY - u * 0.72, u * 0.36], [u * 1.05 + f * u * 0.125, bY - u * 0.93, u * 0.39], u * 0.078, u * 0.072], k: u * 0.03 }))], { cell: u * 0.065 });
      B.mat(K.spike); for (let k = 0; k < 4; k++) K.horn([u * 1.05 + (k - 1.5) * u * 0.125, bY - u * 0.71, u * 0.42], [0, 0.15, 1], u * 0.22, u * 0.05, 0.15, [0, 1, 0]);
    } else {
      const lg = [[-0.95, 0.12], [-1.12, 0.17], [-1.05, -0.02]];
      for (const [x, z] of lg) { const a = [x * u, bY - u * 0.36, z * u], b = [(x - 0.04) * u, bY - u * 1.22, (z + 0.13) * u]; B.mat(K.wood); B.sweep([a, [(x - 0.03) * u, bY - u * 0.8, (z + 0.05) * u], b], u * 0.098, { sub: 2, n: 12 }); B.mat(K.woodD); for (let i = 0; i < 4; i++) { const t = i * 1.57 + x * 7, c = Math.cos(t) * u * 0.096, s = Math.sin(t) * u * 0.096; B.sweep([[a[0] + c, a[1] - u * 0.05, a[2] + s], [b[0] + c, b[1] + u * 0.04, b[2] + s]], u * 0.014, { n: 5 }); }
        B.push().t(...b).rx(Math.PI - 0.15); B.mat(K.iron); B.revolve([[0.112, -0.16], [0.118, -0.02], [0.09, 0.05], [0, 0.075]].map(q => [q[0] * u, q[1] * u]), 14, { open: true }); B.pop(); }
      B.mat(K.iron); B.push().t(-u * 1.05, bY - u * 0.52, u * 0.11).rx(-0.14).s(1, 1, 0.95).tube(u * 0.25, u * 0.19, u * 0.09).pop(); K.ropeBand(-u * 1.065, bY - u * 0.8, u * 0.15, u * 0.235, u * 0.21, 0, 'y').ropeBand(-u * 1.065, bY - u * 0.85, u * 0.155, u * 0.235, u * 0.21, 0, 'y');
      B.mat(K.steel); B.sweep([[-u * 1.29, bY - u * 0.1, u * 0.2], [-u * 1.31, bY - u * 0.45, u * 0.26], [-u * 1.33, bY - u * 0.85, u * 0.36], [-u * 1.3, bY - u * 1.08, u * 0.5]], [u * 0.05, u * 0.12, u * 0.15, u * 0.01], { sub: 4, n: 10, flat: [0.2, 1], up: [0, 0, 1], wear: 1 }); B.mat(K.woodD); K.seg([-u * 1.28, bY + u * 0.16, u * 0.18], [-u * 1.29, bY - u * 0.14, u * 0.21], u * 0.035);
    }
    B.nospin();
  }
  return { key: [0, bY + u * 0.92, -u * 0.15], ks: u * 0.5, keyTilt: -0.3, center: bY - u * 0.2, plates: 1, box: [0, bY - u * 0.1, 0, u * 0.75, u * 0.75, u * 0.7] };
}
