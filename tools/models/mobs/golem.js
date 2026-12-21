// Furnace Golem: a walking blast furnace. A pot-bellied boiler of riveted plate whose front is a face (hot eyes under an iron brow, a barred
// mouth full of fire), its crown open and burning, spiked pauldrons, one fist a mace and the other a three-pronged grab.
(B, K, HD) => {
  const u = K.u, hipY = u * 0.85, chY = u * 1.7, om = K.om(u), { swingD, TAU } = window.__ksx, D = Math.PI / 180, hot = ['#ff5210', 0.5, 0, 2.6], core = ['#ffc45e', 0.5, 0, 3.6], y0 = chY - u * 0.75;
  const flame = (x, y, z, h, w, a, m = hot) => { const c = Math.cos(a), s = Math.sin(a); B.mat(m); B.sweep([[x, y, z], [x + c * h * 0.1, y + h * 0.3, z + s * h * 0.1], [x - c * h * 0.03, y + h * 0.66, z - s * h * 0.03], [x + c * h * 0.14, y + h, z + s * h * 0.14]], [w * 0.75, w, w * 0.55, w * 0.03], { sub: 3, n: 9, wear: 0 }); };
  // the boiler's outline: radius by height above its foot (both in u)
  const PR = [[0, 0.5], [0.15, 0.64], [0.4, 0.76], [0.75, 0.81], [1.05, 0.775], [1.3, 0.68], [1.5, 0.55], [1.62, 0.52]];
  const rad = (y) => { const t = (y - y0) / u; for (let i = 0; i < PR.length - 1; i++) if (t <= PR[i + 1][0] || i === PR.length - 2) { const f = Math.min(1, Math.max(0, (t - PR[i][0]) / (PR[i + 1][0] - PR[i][0]))), a = PR[Math.max(0, i - 1)][1], b = PR[i][1], c = PR[i + 1][1], d = PR[Math.min(PR.length - 1, i + 2)][1]; return u * 0.5 * ((2 * b) + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f * f * f); } };
  const on = (deg, y, o = 0) => { const q = rad(y) + o; return [Math.sin(deg * D) * q, y, Math.cos(deg * D) * q]; }, Y = (t) => y0 + t * u;
  // legs like bollards, great plated boots
  for (const sx of [-1, 1]) {
    const hip = [sx * u * 0.42, hipY, 0]; K.leg(hip, [sx * u * 0.5, hipY * 0.5, u * 0.12], [sx * u * 0.48, u * 0.16, 0], u * 0.21, om, sx > 0, 0.32, [1, 0, 0], false);
    swingD(B, ...hip, 1, 0, 0, 0.32, om, sx > 0);
    B.mat(K.dark); B.sculpt([{ q: [[sx * u * 0.49, u * 0.1, u * 0.13], [u * 0.26, u * 0.1, u * 0.36], u * 0.09] }, { b: [[sx * u * 0.49, u * 0.24, 0], [u * 0.22, u * 0.2, u * 0.24]], k: u * 0.12 }], { cell: u * 0.075 });
    B.mat(K.rust); B.shell([sx * u * 0.49, u * 0.07, u * 0.2], [u * 0.28, u * 0.2, u * 0.32], -80, 80, 4, 70, u * 0.035, { rim: 0.7, rivets: [4, 2], riv: K.brass, rr: u * 0.028 }); B.mat(K.iron); B.shell([sx * u * 0.49, u * 0.12, u * 0.08], [u * 0.27, u * 0.24, u * 0.3], -80, 80, -40, 8, u * 0.035, { out: u * 0.03, rim: 0.7, rivets: [4, 2], riv: K.brass, rr: u * 0.028 });
    B.mat(K.spike); for (const f of [-1, 0, 1]) K.horn([sx * u * 0.49 + f * u * 0.15, u * 0.09, u * 0.46], [f * 0.25, 0.08, 1], u * 0.2, u * 0.055, 0.35, [0, -1, 0]); K.horn([sx * u * 0.55, hipY * 0.55, u * 0.3], [sx * 0.4, 0.15, 1], u * 0.26, u * 0.07, 0.2, [0, 1, 0]);
    B.nospin();
  }
  // hips and boiler
  B.mat(K.dark); B.sculpt([{ b: [[0, hipY + u * 0.06, 0], [u * 0.52, u * 0.24, u * 0.46]] }, { b: [[u * 0.4, hipY, 0], [u * 0.26, u * 0.26, u * 0.28]], mir: true, k: u * 0.12 }], { cell: u * 0.1 });
  B.mat(K.iron); { const pr = [[0, y0]]; for (let i = 0; i <= 20; i++) pr.push([rad(Y(i / 20 * 1.6)), Y(i / 20 * 1.6)]); pr.push([u * 0.6, Y(1.66)], [u * 0.62, Y(1.74)], [u * 0.56, Y(1.78)], [u * 0.47, Y(1.72)], [u * 0.45, Y(1.5)], [0, Y(1.45)]); B.revolve(pr, 40, { angle: 60 }); }
  // hoops with bolts; the crown wall is cut into teeth
  for (const [t, m] of [[0.1, K.rust], [0.42, K.dark], [1.13, K.dark], [1.5, K.rust]]) { const y = Y(t), q = rad(y); B.mat(m); B.push().t(0, y, 0).tube(q + u * 0.045, q - u * 0.04, u * 0.1).pop(); B.mat(K.brass); for (let i = 0; i < 16; i++) B.rivet(on((i + 0.5) * 22.5, y, u * 0.042), on((i + 0.5) * 22.5, y, u), u * 0.026); }
  for (let i = 0; i < 9; i++) { const a = i / 9 * TAU + 0.35; B.mat(K.spike); K.horn([Math.sin(a) * u * 0.57, Y(1.72), Math.cos(a) * u * 0.57], [Math.sin(a) * 0.5, 1, Math.cos(a) * 0.5], u * 0.24, u * 0.065, 0.3, [-Math.sin(a), 0, -Math.cos(a)]); }
  // vertical seams on the back
  B.mat(K.dark); for (const a of [150, 180, 210]) B.sweep([0.18, 0.5, 0.85, 1.1].map(t => on(a, Y(t), u * 0.006)), u * 0.03, { sub: 2, n: 7 });
  // the fire in the crown
  B.mat(core); B.push().t(0, Y(1.62), 0).s(1, 0.3, 1).sphere(u * 0.45).pop();
  for (let i = 0; i < 8; i++) { const a = i / 8 * TAU + 0.2, q = i % 2 ? 0.34 : 0.24; flame(Math.cos(a) * q * u, Y(1.6), Math.sin(a) * q * u, u * (i % 2 ? 0.46 : 0.68), u * (i % 2 ? 0.11 : 0.15), a + 0.6); } flame(0, Y(1.6), 0, u * 0.86, u * 0.2, 0.5); flame(u * 0.05, Y(1.66), u * 0.24, u * 0.56, u * 0.1, 1.8, core); flame(-u * 0.2, Y(1.66), u * 0.1, u * 0.48, u * 0.09, 3.6, core);
  B.mat(['#1a100c', 0.95, 0, 0]); for (let i = 0; i < 9; i++) { const a = i * 0.72; B.push().t(Math.cos(a) * u * 0.38, Y(1.72), Math.sin(a) * u * 0.38).ry(a).rx(a * 2).s(1, 0.75, 0.9).sphere(u * 0.085).pop(); }
  // the face: mouth of bars, eyes, brow, a gutter of slag
  const g0 = Y(0.5), g1 = Y(0.95);
  B.mat(hot); B.wrap(rad, -31, 31, g0, g1, u * 0.02, { rim: 0 }); B.mat(core); B.wrap(rad, -24, 24, g0 + u * 0.02, g0 + u * 0.2, u * 0.03, { rim: 0 });
  B.mat(K.dark); for (let i = -2; i <= 2; i++) B.sweep([[0.46, 0.03], [0.6, 0.1], [0.84, 0.1], [0.99, 0.03]].map(([t, o]) => on(i * 12, Y(t), u * o)), u * 0.04, { sub: 3, n: 9 });
  B.mat(K.rust); B.sweep([on(-36, Y(0.47), u * 0.03), on(-37, Y(0.72), u * 0.04), on(-33, Y(0.98), u * 0.03), on(-15, Y(1.01), u * 0.05), on(0, Y(1.0), u * 0.055), on(15, Y(1.01), u * 0.05), on(33, Y(0.98), u * 0.03), on(37, Y(0.72), u * 0.04), on(36, Y(0.47), u * 0.03), on(15, Y(0.44), u * 0.055), on(0, Y(0.435), u * 0.06), on(-15, Y(0.44), u * 0.055)], u * 0.062, { loop: true, sub: 3, n: 10 });
  B.mat(K.bone); for (let i = -2; i <= 2; i++) { K.horn(on(i * 12 + 6, Y(0.97), u * 0.05), [0, -1, 0.15], u * 0.15, u * 0.042, 0.1); if (i < 2) K.horn(on(i * 12 + 6, Y(0.48), u * 0.06), [0, 1, 0.1], u * 0.12, u * 0.038, 0.1); }
  { const e = on(17, Y(1.26), u * 0.02); K.lens(e[0], e[1], e[2], u * 0.1, [0.3, 0.05, 1], { rim: K.dark }); }
  B.mat(K.iron); for (const s of [-1, 1]) B.sweep([on(s * 3, Y(1.3), u * 0.1), on(s * 18, Y(1.42), u * 0.13), on(s * 36, Y(1.46), u * 0.07)], [u * 0.085, u * 0.09, u * 0.035], { sub: 3, flat: [1, 0.75], wear: 1 });
  B.mat(K.dark); B.sweep([on(-24, Y(0.3), u * 0.05), on(-12, Y(0.27), u * 0.09), on(0, Y(0.26), u * 0.1), on(12, Y(0.27), u * 0.09), on(24, Y(0.3), u * 0.05)], u * 0.05, { sub: 2 }); B.mat(hot); for (let i = -1; i <= 1; i++) B.sweep([on(i * 9, Y(0.3), u * 0.06), on(i * 9, Y(0.22), u * 0.13), on(i * 9, Y(0.08), u * 0.14)], [u * 0.03, u * 0.035, u * 0.008], { sub: 2, n: 7 });
  // armour that chips off: two plates a flank, a lapped back, an apron under the mouth
  for (const p of [0, 1]) { B.setPart(p); for (const s of [-1, 1]) { const [a, b] = p ? [98, 140] : [50, 92]; for (const [t0, t1, o, m] of [[0.5, 1.07, 0.02, p ? K.rust : K.plate], [0.14, 0.56, 0.055, p ? K.plate : K.rust]]) { B.mat(m); B.wrap(rad, s > 0 ? a : -b, s > 0 ? b : -a, Y(t0), Y(t1), u * 0.05, { out: u * o, rim: 0.7, rivets: [3, t1 > 1 ? 4 : 2], riv: K.brass, rr: u * 0.032 }); } } }
  B.setPart(2); for (const [t0, t1, o, m] of [[1.0, 1.44, 0.03, K.rust], [0.56, 1.06, 0.06, K.plate]]) { B.mat(m); B.wrap(rad, 146, 214, Y(t0), Y(t1), u * 0.05, { out: u * o, rim: 0.7, rivets: [5, 3], riv: K.brass, rr: u * 0.032 }); }
  B.setPart(3); B.mat(K.plate); B.wrap(rad, -46, 46, Y(-0.0), Y(0.24), u * 0.045, { out: u * 0.075, rim: 0.7, rivets: [6, 2], riv: K.brass, rr: u * 0.03 });
  B.setPart(-1);
  // pipes, stacks and turning gears
  K.stack(u * 0.5, Y(1.25), -u * 0.42, u * 0.1, u * 0.72); K.stack(-u * 0.48, Y(1.25), -u * 0.46, u * 0.085, u * 0.6);
  B.mat(K.brass); for (const s of [-1, 1]) B.sweep([on(s * 145, Y(0.2), u * 0.02), on(s * 144, Y(0.3), u * 0.16), on(s * 144, Y(0.75), u * 0.17), on(s * 145, Y(1.05), u * 0.14), on(s * 146, Y(1.22), u * 0.02)], u * 0.055, { sub: 4 });
  K.gear(-u * 0.9, chY - u * 0.1, -u * 0.1, u * 0.3, 'x', 11).gear(u * 0.9, chY - u * 0.3, -u * 0.2, u * 0.22, 'x', 9);
  for (const s of [-1, 1]) { B.mat(K.iron); B.sweep([on(s * 155, Y(0.35), -u * 0.04), on(s * 158, Y(0.4), u * 0.18), on(s * 158, Y(0.55), u * 0.42)], [u * 0.1, u * 0.1, u * 0.15], { sub: 3, caps: 'none', flat: [-1, 1] }); B.mat(hot); const p = on(s * 158, Y(0.53), u * 0.35); K.ball(...p, u * 0.095); }
  // shoulders and arms
  for (const s of [-1, 1]) {
    B.mat(K.dark); B.sweep([[s * u * 0.5, chY + u * 0.38, 0], [s * u * 0.92, chY + u * 0.36, 0]], [u * 0.24, u * 0.24], {});
    B.push().t(s * u * 0.88, chY + u * 0.36, 0).rz(-s * 0.45); for (const [k, m] of [[2, K.iron], [1, K.rust], [0, K.plate]]) { const a = -62 + k * 44, b = a + 54; B.mat(m); B.shell([0, 0, 0], [u * 0.38, u * 0.36, u * 0.42], s > 0 ? a : -b, s > 0 ? b : -a, -66, 66, u * 0.045, { out: u * (0.07 - k * 0.022), rim: 0.7, rivets: [2, 5], riv: K.brass, rr: u * 0.032 }); }
    for (const [a, e, L] of [[-0.35, 0, 0.36], [0.05, 0.55, 0.3], [0.05, -0.55, 0.3], [0.5, 0.25, 0.3], [0.5, -0.3, 0.3]]) { const n = [s * Math.sin(a) * Math.cos(e), Math.cos(a) * Math.cos(e), Math.sin(e)]; B.mat(K.dark); K.ball(n[0] * u * 0.44, n[1] * u * 0.42, n[2] * u * 0.48, u * 0.085, 1, 1, 1); B.mat(K.spike); K.horn([n[0] * u * 0.44, n[1] * u * 0.42, n[2] * u * 0.48], n, u * L, u * 0.075, 0.2, [0, 0, -1]); } B.pop();
    swingD(B, s * u * 0.9, chY + u * 0.3, 0, 1, 0, 0, 0.35, om, s < 0);
    const sh = [s * u * 0.92, chY + u * 0.3, 0], el = [s * u * 1.07, chY - u * 0.3, u * 0.13], wr = [s * u * 1.05, chY - u * 0.82, u * 0.34];
    B.mat(K.iron); B.sweep([sh, [s * u * 1.06, chY + u * 0.0, u * 0.03], el], [u * 0.21, u * 0.22, u * 0.15], { sub: 3 });
    B.mat(K.brass); B.push().t(...el).rz(Math.PI / 2).cyl(u * 0.19, u * 0.19, u * 0.44).pop(); B.mat(K.dark); B.push().t(...el).rz(Math.PI / 2).cyl(u * 0.1, u * 0.1, u * 0.5).pop();
    B.push().t(s * u * 1.06, chY - u * 0.58, u * 0.24).rx(-0.38); B.mat(K.dark); B.revolve(HD.fillet([[0, 0.24], [0.17, 0.24], [0.27, 0.12], [0.255, -0.1], [0.2, -0.27], [0, -0.27]].map(p => [p[0] * u, p[1] * u]), u * 0.05), 24);
    for (const [a, m] of [[s * 90, K.rust], [s * 90 + 180, K.iron]]) { B.mat(m); B.wrap((y) => u * (0.262 + 0.05 * y / u), a - 78, a + 78, -u * 0.22, u * 0.14, u * 0.03, { out: u * 0.012, rim: 0.7, rivets: [4, 3], riv: K.brass, rr: u * 0.026 }); } B.mat(K.brass); B.push().t(0, -u * 0.25, 0).torus(u * 0.21, u * 0.035).pop(); B.pop();
    if (s < 0) { const m = [wr[0], wr[1] - u * 0.17, wr[2] + u * 0.1]; K.mace(...m, u * 0.33, 16); }
    else {
      B.mat(K.dark); K.ball(...wr, u * 0.2); B.mat(K.iron); B.push().t(wr[0], wr[1] - u * 0.06, wr[2] + u * 0.03).rx(-0.38).cyl(u * 0.22, u * 0.24, u * 0.12).pop();
      for (let f = 0; f < 3; f++) { const a = f / 3 * TAU + 0.5, c = Math.cos(a), q = Math.sin(a), p = (d, r) => [wr[0] + c * r * u, wr[1] - d * u + q * r * u * 0.35, wr[2] + d * 0.4 * u + q * r * u * 0.9]; B.mat(K.dark); B.sweep([p(0.06, 0.12), p(0.14, 0.29), p(0.32, 0.31)], [u * 0.075, u * 0.075, u * 0.06], { sub: 3 }); B.mat(K.brass); K.ball(...p(0.31, 0.31), u * 0.08); B.mat(K.spike); B.sweep([p(0.29, 0.31), p(0.46, 0.27), p(0.62, 0.08)], [u * 0.075, u * 0.062, u * 0.006], { sub: 4 }); }
    }
    B.nospin();
  }
  return { key: [0, chY + u * 0.55, -u * 0.62], ks: u * 0.5, keyTilt: -0.6, center: chY - u * 0.3, burst: 1, plates: 1, box: [0, chY - u * 0.1, 0, u * 0.78, u * 0.8, u * 0.75] };
}
