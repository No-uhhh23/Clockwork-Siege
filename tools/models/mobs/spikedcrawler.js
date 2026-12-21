// Spiked Crawler: a dome of black iron with skulls set in it, a crown of petal plates and great thorns, ten coiling jointed legs, and a low
// four-eyed face under a heavy brow.
(B, K, HD) => {
  HD.tol *= 1.08;   // many small parts: a little coarser, to stay in the triangle budget
  const u = K.u, by = u * 1.15, om = K.om(u * 1.0), { swingD } = window.__ksx, D = Math.PI / 180, v = (x, y, z) => [x * u, by + y * u, z * u], R = (...a) => a.map(x => x * u);
  // legs: five lapped joints each, curling down to a hook
  for (const sx of [-1, 1]) for (let k = 0; k < 5; k++) {
    const hz = u * (0.5 - k * 0.25), hip = [sx * u * 0.5, by - u * 0.15, hz], N = 5, P = [hip];
    for (let j = 1; j <= N; j++) { const f = j / N; P.push([hip[0] + sx * u * 1.2 * Math.sin(f * 1.6), by - u * 0.15 + u * 0.55 * Math.sin(f * Math.PI) - by * f * 0.95, hz + hz * 0.6 * f]); }
    swingD(B, hip[0], hip[1], hip[2], 0, 1, -sx * 0.5, 0.35, om * 1.6, (k + (sx > 0)) % 2);
    B.mat(K.dark); B.sweep(P, [u * 0.1, u * 0.09, u * 0.08, u * 0.066, u * 0.055, u * 0.045], { sub: 3 });
    for (let j = 0; j < N; j++) { const a = P[j], b = P[j + 1], q = (f, up = 0) => [0, 1, 2].map(c => a[c] + (b[c] - a[c]) * f + (c === 1 ? up : 0)), w = u * (0.135 - j * 0.017); B.mat(j % 2 ? K.rust : K.iron); B.sweep([q(0.1), q(0.5, w * 0.12), q(0.98)], [w * 0.8, w * 1.02, w * 1.16], { sub: 2, wear: 1 }); B.mat(K.spike); if (j < 4) K.horn(q(0.82, w * 0.8), [sx * 0.7, 1, 0], u * (0.17 - j * 0.02), u * 0.034, 0.35); }
    B.mat(K.spike); B.sweep([P[N], [P[N][0] + sx * u * 0.03, u * 0.03, P[N][2] + u * 0.05], [P[N][0] + sx * u * 0.05, -u * 0.0, P[N][2] + u * 0.17]], [u * 0.06, u * 0.045, u * 0.006], { sub: 2 });
    B.nospin();
  }
  // the dome and the head
  const c = v(0, 0.2, -0.1), r = R(0.93, 0.68, 0.98);
  const oy = (az, el, h = 0) => { const ce = Math.cos(el * D), n = [ce * Math.sin(az * D), Math.sin(el * D), ce * Math.cos(az * D)], g = n.map((q, i) => q / r[i]), l = Math.hypot(...g); return [n.map((q, i) => c[i] + q * r[i] + g[i] / l * h), g.map(q => q / l)]; };
  B.mat(K.iron); B.sculpt([{ b: [c, R(0.93, 0.66, 0.98)], m: K.iron }, { b: [v(0, -0.12, -0.1), R(0.72, 0.38, 0.8)], k: u * 0.1, m: K.dark }, { b: [v(0, -0.04, 0.78), R(0.4, 0.28, 0.3)], k: u * 0.14, m: K.dark }], { cell: u * 0.09 });
  // rim: a thick rolled edge with rivets, then petals round the crown
  B.mat(K.rust); B.sweep(Array.from({ length: 24 }, (_, i) => oy(i * 15, -4, u * 0.0)[0]), u * 0.075, { loop: true, sub: 1, wear: 1 }); B.mat(K.brass); for (let i = 0; i < 24; i++) { const [p, n] = oy(i * 15 + 7, -4, u * 0.055); B.rivet(p, p.map((q, j) => q + n[j]), u * 0.032); }
  for (let i = 0; i < 6; i++) { const a = i * 60 + 30; if (i === 1 || i === 4) B.setPart(2); B.mat(i % 2 ? K.rust : K.plate); B.shell(c, r, a - 29, a + 29, 43, 80, u * 0.06, { axis: 'y', out: u * (0.03 + (i % 2) * 0.03), rim: 0.8, rivets: [4, 3], riv: K.brass, rr: u * 0.03 }); B.setPart(-1); }
  B.mat(K.iron); { const p = oy(0, 90)[0]; B.push().t(p[0], p[1] - u * 0.02, p[2]).s(1, 0.35, 1).sphere(u * 0.3).pop(); }
  // iron skulls set into the dome, a coal in every socket
  const skull = (az, el, s) => {
    const [p, n] = oy(az, el, -s * u * 0.05); B.push().t(...p).ry(Math.atan2(n[0], n[2])).rx(-Math.asin(n[1]) * 0.55); const w = s * u, V = (x, y, z) => [x * w, y * w, z * w];
    B.mat(K.bone); B.sculpt([
      { b: [V(0, 0.12, 0), V(0.4, 0.38, 0.36)], m: K.bone }, { q: [V(0, -0.24, 0.12), V(0.21, 0.16, 0.2), w * 0.09], m: K.bone, k: w * 0.14 }, { b: [V(0.24, -0.08, 0.2), V(0.12, 0.09, 0.12)], mir: true, m: K.bone, k: w * 0.07 },
      { b: [V(0.165, 0.06, 0.38), V(0.115, 0.1, 0.17), [0, 0, 0.25]], mir: true, cut: true, k: w * 0.03, m: ['#0a0606', 0.8, 0, 0] }, { b: [V(0, -0.1, 0.38), V(0.045, 0.075, 0.12)], cut: true, k: w * 0.03, m: ['#0a0606', 0.8, 0, 0] },
    ], { cell: w * 0.08, wear: 0.2 });
    B.mat(['#0a0606', 0.8, 0, 0]); for (let i = -2; i <= 2; i++) B.sweep([V(i * 0.075, -0.2, 0.335), V(i * 0.075, -0.37, 0.31)], w * 0.012, { n: 4 });
    B.mat(K.ember); for (const sx of [-1, 1]) K.ball(sx * w * 0.165, w * 0.05, w * 0.25, w * 0.05); B.pop();
  };
  skull(0, 24, 0.52); skull(43, 17, 0.44); skull(-43, 17, 0.44); skull(152, 17, 0.46); skull(-152, 17, 0.46);
  // thorns: long on the crown, shorter round the rim, each in an iron collar
  const thorn = (az, el, L, w) => { const [p, n] = oy(az, el, u * 0.03); B.mat(K.dark); K.ball(...p, w * 1.35); B.mat(K.spike); K.horn(p, [n[0], n[1] + 0.3, n[2] - 0.12], L, w, 0.18, [n[0], 0, n[2]]); };
  for (const [a, l] of [[0, 0.46], [60, 0.42], [120, 0.46], [180, 0.5], [240, 0.46], [300, 0.42]]) thorn(a, 58, u * l, u * 0.085);
  for (const a of [22, -22, 68, -68, 118, -118, 180]) thorn(a, 36, u * 0.38, u * 0.078);
  for (const a of [64, -64, 98, -98, 128, -128]) thorn(a, 6, u * 0.36, u * 0.075);
  // the armour that chips off: flank plates and the brow
  for (const p of [0, 1]) { B.setPart(p); B.mat(K.plate); for (const sx of [-1, 1]) { const a = p ? [102, 134] : [62, 98]; B.shell(c, r, sx > 0 ? a[0] : -a[1], sx > 0 ? a[1] : -a[0], -26, 30, u * 0.065, { axis: 'y', out: u * 0.05, rim: 0.9, rivets: [4, 4], riv: K.brass, rr: u * 0.035 }); } }
  B.setPart(3); B.mat(K.plate); B.shell(v(0, -0.02, 0.76), R(0.43, 0.3, 0.32), -76, 76, -20, 44, u * 0.06, { out: u * 0.015, rim: 0.9, rivets: [7, 2], riv: K.brass, rr: u * 0.034 }); B.setPart(-1);
  // the face
  K.lens(u * 0.13, by + u * 0.03, u * 1.05, u * 0.075, [0.2, 0.15, 1], { lid: 0.3 }); K.lens(u * 0.28, by + u * 0.0, u * 0.97, u * 0.055, [0.6, 0.1, 1]);
  B.mat(K.gum); B.push().t(0, by - u * 0.19, u * 0.96).s(1, 0.55, 0.5).sphere(u * 0.2).pop(); K.fangs(-u * 0.16, u * 0.16, by - u * 0.12, u * 1.04, 6, u * 0.15, -1); K.fangs(-u * 0.12, u * 0.12, by - u * 0.29, u * 1.02, 5, u * 0.1, 1);
  B.mat(K.spike); for (const sx of [-1, 1]) B.sweep([v(sx * 0.3, -0.14, 0.86), v(sx * 0.42, -0.2, 1.1), v(sx * 0.33, -0.27, 1.32), v(sx * 0.14, -0.27, 1.4)], [u * 0.09, u * 0.085, u * 0.05, u * 0.007], { sub: 4 });
  B.mat(K.dark); K.chain([u * 0.86, by + u * 0.12, u * 0.3], [u * 0.92, by - u * 0.6, u * 0.4], 6, u * 0.04);
  K.banner(-u * 0.3, by + u * 0.75, -u * 0.5, u * 1.3, u * 0.42).banner(0, by + u * 0.8, -u * 0.6, u * 1.6, u * 0.5).banner(u * 0.3, by + u * 0.75, -u * 0.5, u * 1.2, u * 0.4, K.clothD);
  return { key: [u * 0.15, by + u * 0.85, -u * 0.15], ks: u * 0.5, center: by, plates: 1, box: [0, by + u * 0.1, -u * 0.1, u * 0.9, u * 0.6, u * 0.95] };
}
