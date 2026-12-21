// Swamp Marauder: an ogre the swamp has grown over. One hunched hulk of moss with hanging curtains of weed, toadstools on its back and slime
// running off it, a rusted cage bolted over its face, a log club in chains dragged along the ground.
(B, K, HD) => {
  const u = K.u, hipY = u, chY = u * 1.85, om = K.om(u * 1.1), { swingD, swingT, mulberry32, lerp, TAU } = window.__ksx, r = mulberry32(161), D = Math.PI / 180;
  const moss = ['#2f3a1b', 0.95, 0, 0], mossD = ['#1b2311', 0.95, 0, 0], mossL = ['#47532a', 0.95, 0, 0], slime = ['#4a6e22', 0.22, 0, 0.1], mud = ['#4a3a2a', 0.9, 0, 0], tones = [moss, mossD, moss, mossL];
  const lock = (p, d, n, len, w, m) => { B.mat(m); const q = (t, o) => [0, 1, 2].map(c => p[c] + d[c] * len * t + n[c] * len * o); B.sweep([q(-0.12, -0.05), q(0.35, 0.09), q(0.72, 0.07), q(1, 0.0)], [w * 0.7, w, w * 0.66, w * 0.05], { sub: 1, n: 5, flat: [1, 0.42], up: n, wear: 0 }); };
  const coat = (c, R, els, per, len, w, keep) => els.forEach((el, k) => { const n = Math.max(3, Math.round(per * Math.cos(el * D))); for (let i = 0; i < n; i++) { const az = (i + (k % 2) * 0.5 + (r() - 0.5) * 0.5) / n * 360 - 180; if (keep && !keep(az, el)) continue; const a = az * D, e = el * D, x = Math.cos(e) * Math.sin(a), y = Math.sin(e), z = Math.cos(e) * Math.cos(a); let g = [x / R[0], y / R[1], z / R[2]]; const l = Math.hypot(...g); g = g.map(v => v / l); let d = [Math.sin(e) * Math.sin(a) * R[0] * 0.8, -Math.cos(e) * R[1], Math.sin(e) * Math.cos(a) * R[2] * 0.8]; const m = Math.hypot(...d); d = d.map(v => v / m); lock([c[0] + x * R[0], c[1] + y * R[1], c[2] + z * R[2]], d, g, len * (0.75 + r() * 0.6), w * (0.8 + r() * 0.4), tones[Math.floor(r() * 4)]); } });
  // tree-stump legs sunk in moss, splayed muddy feet with root toes
  for (const sx of [-1, 1]) {
    const hip = [sx * u * 0.38, hipY, 0]; K.leg(hip, [sx * u * 0.45, hipY * 0.5, u * 0.15], [sx * u * 0.42, u * 0.1, 0], u * 0.17, om, sx > 0, 0.35, [1, 0, 0], false);
    swingD(B, ...hip, 1, 0, 0, 0.35, om, sx > 0);
    B.mat(moss); B.sculpt([{ s: [[sx * u * 0.38, hipY, 0], [sx * u * 0.45, hipY * 0.58, u * 0.1], u * 0.31, u * 0.23] }], { cell: u * 0.09 });
    coat([sx * u * 0.42, hipY * 0.72, u * 0.06], [u * 0.28, u * 0.26, u * 0.28], [5, -30], 9, u * 0.27, u * 0.09);
    B.mat(mud); B.sculpt([{ b: [[sx * u * 0.43, u * 0.12, u * 0.02], [u * 0.19, u * 0.14, u * 0.21]] }, ...[-1, 0, 1].map(f => ({ s: [[sx * u * 0.43 + f * u * 0.09, u * 0.09, u * 0.14], [sx * u * 0.43 + f * u * 0.15, u * 0.045, u * 0.36], u * 0.075, u * 0.042], k: u * 0.05 }))], { cell: u * 0.062 }); B.nospin();
  }
  // the hulk
  B.mat(mossD); B.sculpt([
    { b: [[0, chY - u * 0.2, u * 0.02], [u * 0.74, u * 0.66, u * 0.6]] },
    { b: [[0, chY + u * 0.28, -u * 0.2], [u * 0.64, u * 0.46, u * 0.5]], k: u * 0.25 },
    { b: [[u * 0.62, chY + u * 0.2, -u * 0.02], [u * 0.32, u * 0.32, u * 0.32]], mir: true, k: u * 0.18 },
    { b: [[0, hipY + u * 0.02, 0], [u * 0.52, u * 0.3, u * 0.42]], k: u * 0.2 },
    { b: [[-u * 0.2, chY - u * 0.3, u * 0.36], [u * 0.36, u * 0.34, u * 0.28]], k: u * 0.16 },
  ], { cell: u * 0.115 });
  coat([0, chY + u * 0.0, -u * 0.02], [u * 0.76, u * 0.72, u * 0.68], [62, 38, 14, -10, -34], 16, u * 0.42, u * 0.145, (az, el) => Math.abs(az) > 34 || el < 45);
  for (const sx of [-1, 1]) coat([sx * u * 0.64, chY + u * 0.2, -u * 0.02], [u * 0.33, u * 0.33, u * 0.33], [35, 0], 7, u * 0.34, u * 0.13, (az) => sx < 0 || Math.abs(az) > 100);
  // weed hanging off the belly, long and ragged; it sways
  for (let i = 0; i < 9; i++) { const a = i / 9 * TAU + 0.3, X = Math.sin(a) * u * 0.6, Z = Math.cos(a) * u * 0.48, y = hipY + u * 0.2, L = u * (0.35 + r() * 0.3); swingT(B, X, y, Z, 1, 0, 0, 0.1, 1.6 + i * 0.2, i % 2); lock([X, y, Z], [Math.sin(a) * 0.12, -1, Math.cos(a) * 0.12], [Math.sin(a), 0, Math.cos(a)], L, u * 0.12, tones[i % 4]); B.nospin(); }
  // slime: runs that swell into a drop
  B.mat(slime); for (const [a, y, L] of [[-0.5, 0.0, 0.46], [0.18, -0.12, 0.4], [0.75, 0.05, 0.36], [2.4, 0.1, 0.5], [3.5, 0.05, 0.42], [4.3, 0.15, 0.4]]) { const R = (v) => [Math.sin(a) * u * (0.81 - v * v * 0.06), chY + u * (y - v * L), Math.cos(a) * u * (0.73 - v * v * 0.02)]; B.sweep([R(0), R(0.35), R(0.7), R(0.93), R(1.0)], [u * 0.035, u * 0.05, u * 0.026, u * 0.06, u * 0.03], { sub: 2, n: 8, wear: 0 }); }
  // the healing charm turning on its back
  { const y = chY - u * 0.13, z = -u * 0.86; B.mat(K.dark); K.seg([0, y, -u * 0.5], [0, y, z], u * 0.07); B.spin(0, y, z, 0, 0, 1, 0, -3); B.mat(['#49c47c', 0.35, 0.2, 1.1]); B.push().t(0, y, z).rx(Math.PI / 2).gear(u * 0.23, u * 0.17, 8, u * 0.07).pop(); B.nospin(); }
  // toadstools
  for (const [x, y, z, s, t] of [[-0.42, 0.66, -0.34, 1, -0.4], [-0.2, 0.76, -0.42, 0.7, -0.15], [0.36, 0.7, -0.4, 0.85, 0.35], [-0.62, 0.5, -0.1, 0.65, -0.7], [0.55, 0.0, -0.52, 0.8, 0.8]]) { B.push().t(x * u, chY + y * u, z * u).rz(-t).rx(-0.3).s(s, s, s); B.mat(K.bone); B.sweep([[0, -u * 0.1, 0], [u * 0.01, u * 0.06, 0], [0, u * 0.18, 0]], [u * 0.045, u * 0.032, u * 0.036], { sub: 2, n: 7 }); B.mat(['#8a4a22', 0.5, 0, 0]); B.revolve([[0, 0.15], [0.1, 0.14], [0.16, 0.125], [0.155, 0.17], [0.11, 0.235], [0.05, 0.265], [0, 0.27]].map(p => [p[0] * u, p[1] * u]), 14, { angle: 70, wear: 0 }); B.mat(['#d0b98a', 0.8, 0, 0]); for (let i = 0; i < 4; i++) { const a = i * 1.7; K.ball(Math.cos(a) * u * 0.085, u * 0.235, Math.sin(a) * u * 0.085, u * 0.022, 1, 0.5, 1); } B.pop(); }
  // the caged face: a dark skull-like hollow with two coals, bars bent round it, tusks poking through
  swingD(B, 0, chY + u * 0.3, u * 0.2, 1, 0, 0, 0.05, om * 2, 0);
  const hy = chY + u * 0.55, hz = u * 0.36;
  B.mat(mossD); B.sculpt([{ b: [[0, hy + u * 0.02, hz - u * 0.02], [u * 0.33, u * 0.36, u * 0.3]] }, { s: [[0, hy, hz], [0, hy - u * 0.2, u * 0.05], u * 0.28, u * 0.34], k: u * 0.1 }, { b: [[0, hy - u * 0.2, hz + u * 0.13], [u * 0.2, u * 0.12, u * 0.15]], k: u * 0.08 }, { b: [[u * 0.115, hy + u * 0.07, hz + u * 0.28], [u * 0.085, u * 0.06, u * 0.09]], cut: true, mir: true, k: u * 0.05 }], { cell: u * 0.07 });
  B.mat(K.eye); for (const s of [-1, 1]) B.push().t(s * u * 0.115, hy + u * 0.065, hz + u * 0.235).s(1.25, 0.8, 0.7).sphere(u * 0.052).pop();
  B.mat(K.bone); for (const s of [-1, 1]) B.sweep([[s * u * 0.11, hy - u * 0.2, hz + u * 0.24], [s * u * 0.15, hy - u * 0.19, hz + u * 0.37], [s * u * 0.2, hy - u * 0.05, hz + u * 0.42]], [u * 0.042, u * 0.038, u * 0.004], { sub: 3, n: 8 });
  const cage = (a, y) => { const k = 1 - 0.55 * Math.pow(Math.abs((y - 0.02) / 0.4), 3); return [Math.sin(a) * u * 0.36 * k, hy + y * u, hz + Math.cos(a) * u * 0.36 * k]; };
  B.mat(K.iron); for (let i = -3; i <= 3; i++) B.sweep([-0.32, -0.18, 0, 0.18, 0.32].map(y => cage(i * 0.4, y)), u * 0.024, { sub: 2, n: 7 });
  B.mat(K.rust); for (const y of [-0.3, -0.06, 0.2, 0.32]) B.sweep([-1.75, -1.2, -0.6, 0, 0.6, 1.2, 1.75].map(a => cage(a, y)), u * 0.03, { sub: 2, n: 8, flat: [0.6, 1.25] });
  B.mat(K.brass); for (const y of [-0.06, 0.2]) for (let i = -3; i <= 3; i++) { const p = cage(i * 0.4, y); B.rivet([p[0], p[1], p[2] + u * 0.012], [p[0] + Math.sin(i * 0.4), p[1], p[2] + Math.cos(i * 0.4)], u * 0.024); }
  // a cap of moss flopping over it
  B.mat(mossD); B.sculpt([{ b: [[0, hy + u * 0.3, hz - u * 0.1], [u * 0.35, u * 0.24, u * 0.35]] }], { cell: u * 0.09 });
  coat([0, hy + u * 0.3, hz - u * 0.1], [u * 0.36, u * 0.25, u * 0.36], [66, 34], 10, u * 0.3, u * 0.115, (az, el) => el > 40 || Math.abs(az) > 50);
  for (let i = 0; i < 9; i++) { const a = 0.75 + i * 0.6, n = [Math.sin(a), 0.2, Math.cos(a)]; lock([n[0] * u * 0.35, hy + u * 0.3, hz - u * 0.1 + n[2] * u * 0.33], [n[0] * 0.25, -0.9, n[2] * 0.2], n, u * 0.42 * (0.8 + r() * 0.4), u * 0.11, tones[i % 4]); }
  B.nospin();
  // arms
  for (const sx of [-1, 1]) {
    swingD(B, sx * u * 0.7, chY + u * 0.2, 0, 1, 0, 0, 0.4, om, sx < 0);
    const sh = [sx * u * 0.75, chY + u * 0.2, 0], el = [sx * u * 0.93, chY - u * 0.45, u * 0.18], wr = [sx * u * 0.88, chY - u * 0.95, u * 0.42];
    if (sx > 0) {
      B.mat(K.iron); B.sweep([sh, [u * 0.91, chY - u * 0.12, u * 0.05], el], [u * 0.23, u * 0.225, u * 0.16], { sub: 3 }); B.sweep([el, [u * 0.94, chY - u * 0.7, u * 0.29], wr], [u * 0.17, u * 0.215, u * 0.16], { sub: 3 });
      B.mat(K.brass); B.push().t(...el).rz(Math.PI / 2).cyl(u * 0.18, u * 0.18, u * 0.38).pop();
      B.push().t(u * 0.76, chY + u * 0.22, 0).rz(-0.5); for (const [k, m] of [[0, K.rust], [1, K.iron], [2, K.rust]]) { B.mat(m); B.shell([0, 0, 0], [u * 0.36, u * 0.33, u * 0.37], -56 + k * 42, -4 + k * 42, -64, 64, u * 0.04, { out: u * (0.06 - k * 0.018), rim: 0.7, rivets: [2, 4], riv: K.brass, rr: u * 0.028 }); } B.pop();
      B.mat(K.dark); K.ball(wr[0], wr[1] - u * 0.05, wr[2] + u * 0.03, u * 0.19);
      const a = [u * 0.85, chY - u * 1.08, u * 0.1], b = [u * 0.97, u * 0.3, u * 1.5], at = (f, X = 0, Y = 0) => [lerp(a[0], b[0], f) + X, lerp(a[1], b[1], f) + Y, lerp(a[2], b[2], f)];
      B.mat(K.wood); B.sweep([a, at(0.35, u * 0.03), at(0.7, -u * 0.02), b], [u * 0.13, u * 0.17, u * 0.25, u * 0.28], { sub: 3, n: 16, caps: 'none', flat: [-1, 1] });
      B.mat(K.woodD); for (let i = 0; i < 9; i++) { const t = i / 9 * TAU, c = Math.cos(t), s = Math.sin(t); B.sweep([at(0.42, c * u * 0.185, s * u * 0.18), at(0.7, c * u * 0.24 - u * 0.02, s * u * 0.235), at(0.97, c * u * 0.272, s * u * 0.26)], [u * 0.012, u * 0.03, u * 0.018], { n: 5, sub: 1 }); }
      B.mat(['#8a6a48', 0.85, 0, 0]); B.push().t(...b).ry(0.085).rx(Math.PI / 2 + 0.3); B.revolve([[0.283, -0.02], [0.27, 0.03], [0.2, 0.04], [0.19, 0.025], [0.12, 0.045], [0.11, 0.03], [0.04, 0.05], [0, 0.04]].map(p => [p[0] * u, p[1] * u]), 16, { open: true, wear: 0, angle: 30 }); B.pop();
      B.push().t(...at(0.8)).ry(0.085).rx(Math.PI / 2 + 0.3); B.mat(K.iron); B.tube(u * 0.32, u * 0.25, u * 0.12); B.mat(K.brass); for (let i = 0; i < 8; i++) { const t = i / 8 * TAU; B.rivet([Math.cos(t) * u * 0.315, 0, Math.sin(t) * u * 0.315], [Math.cos(t) * u, 0, Math.sin(t) * u], u * 0.03); } B.pop();
      B.mat(K.spike); for (const [t, f] of [[0.1, 0.9], [1.3, 0.7], [2.6, 0.92], [3.6, 0.72]]) K.horn(at(f, Math.cos(t) * u * 0.22, Math.sin(t) * u * 0.22), [Math.cos(t), Math.sin(t), 0.25], u * 0.24, u * 0.06, 0.2);
      for (let i = 0; i < 5; i++) { const x = (i - 2) * 0.09; lock(at(0.52 + (i % 2) * 0.12, x * u, u * 0.2), [x * 2.5, -0.35, 0.9], [x * 3, 0.9, 0.3], u * 0.34, u * 0.1, tones[i % 4]); }
      B.mat(K.dark); K.chain([wr[0] + u * 0.12, wr[1] + u * 0.05, wr[2] + u * 0.1], at(0.55, u * 0.23, u * 0.1), 4, u * 0.042).chain(at(0.55, u * 0.23, u * 0.1), at(0.8, u * 0.12, u * 0.33), 4, u * 0.042); B.push().t(...wr).rx(0.5).torus(u * 0.19, u * 0.045).pop();
      for (let f = -1; f <= 1; f++) B.sweep([[u * 1.02, wr[1] - u * 0.02 - f * u * 0.03, wr[2] - u * 0.08 + f * u * 0.09], [u * 0.92, wr[1] - u * 0.24 - f * u * 0.04, wr[2] - u * 0.13 + f * u * 0.09], [u * 0.73, wr[1] - u * 0.14 - f * u * 0.04, wr[2] - u * 0.1 + f * u * 0.09]], u * 0.05, { sub: 2, n: 7 });
    } else {
      B.mat(moss); B.sculpt([{ s: [sh, el, u * 0.27, u * 0.2] }, { s: [el, wr, u * 0.2, u * 0.16], k: u * 0.08 }, { b: [[wr[0], wr[1] - u * 0.06, wr[2] + u * 0.04], [u * 0.18, u * 0.17, u * 0.17]], k: u * 0.06 }], { cell: u * 0.09 });
      for (const t of [0.1, 0.38, 0.66, 0.92]) for (let i = 0; i < 6; i++) { const a = (i + t * 5) / 6 * TAU, n = [Math.cos(a), 0.1, Math.sin(a)], c = t < 0.5 ? [0, 1, 2].map(k => lerp(sh[k], el[k], t * 2)) : [0, 1, 2].map(k => lerp(el[k], wr[k], t * 2 - 1)); lock([c[0] + n[0] * u * 0.17, c[1], c[2] + n[2] * u * 0.17], [n[0] * 0.15 - 0.05, -0.95, n[2] * 0.15 + 0.2], n, u * (0.32 + r() * 0.12), u * 0.115, tones[Math.floor(r() * 4)]); }
      B.mat(['#2a2018', 0.5, 0, 0]); for (let f = -1.5; f <= 1.5; f++) { const p = [wr[0] + f * u * 0.085, wr[1] - u * 0.14, wr[2] + u * 0.1]; B.sweep([p, [p[0] + f * u * 0.04, p[1] - u * 0.1, p[2] + u * 0.14], [p[0] + f * u * 0.04, p[1] - u * 0.3, p[2] + u * 0.16]], [u * 0.056, u * 0.05, u * 0.004], { sub: 3, n: 8 }); }
    }
    B.nospin();
  }
  return { key: [0, chY + u * 0.55, -u * 0.55], ks: u * 0.5, keyTilt: -0.6, center: chY - u * 0.3, regen: 1, box: [0, chY - u * 0.2, 0, u * 0.7, u * 0.7, u * 0.6] };
}
