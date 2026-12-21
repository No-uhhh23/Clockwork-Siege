// Spiked Octo-Siege: an iron octopus. One smooth bulb of a mantle under petals of plate, a brass porthole of an eye with a heavy lid, organ
// pipes on its crown, and eight armoured arms that taper, curl and carry suckers.
(B, K, HD) => {
  const u = K.u, by = u * 1.3, TAU = Math.PI * 2, { swingW } = window.__ksx, P = (x, y, z) => [x * u, by + y * u, z * u], c = P(0, 0.42, -0.14), r = [u * 0.84, u * 0.76, u * 0.88];
  B.mat(K.iron); B.sculpt([
    { b: [c, r] }, { b: [P(0, 0.62, -0.36), [u * 0.66, u * 0.6, u * 0.72]], k: u * 0.2 },
    { b: [P(0, -0.06, 0.06), [u * 0.6, u * 0.4, u * 0.62]], k: u * 0.22, m: K.dark },
    { b: [P(0, 0.3, 0.52), [u * 0.46, u * 0.42, u * 0.3]], k: u * 0.14 },
    { b: [P(0, -0.42, 0), [u * 0.3, u * 0.2, u * 0.3]], k: u * 0.16, m: K.dark },
  ].map(p => ({ m: K.iron, ...p })), { cell: u * 0.1 });
  // petals of plate: a crown of five over a skirt of seven, thorns between
  for (let i = 0; i < 7; i++) { const a = 51.4 + i * 42.9; B.mat(i % 2 ? K.iron : K.plate); B.shell(c, r, a - 24, a + 24, -20, 30, u * 0.045, { axis: 'y', out: u * 0.02, rim: 0.7, rivets: [2, 2], riv: K.brass, rr: u * 0.028 }); }
  // a crown of petals: bent plates that puff out, round at the hem, each lapping the next
  { const D = Math.PI / 180, C = P(0, 0.52, -0.22), r1 = [u * 0.82, u * 0.76, u * 0.86], n = 6; for (let i = 0; i < n; i++) { const a0 = i / n * 360 + 30; B.mat(K.rust); const f = (p, v) => { const e = p * 2 - 1, el = (80 - v * (72 - 30 * e * e)) * D, az = (a0 + e * 33 * (0.72 + 0.28 * Math.sin(Math.min(1, v * 1.25) * Math.PI / 2))) * D, k = 1.03 + (i % 2) * 0.035 + 0.085 * (1 - e * e) * Math.sin(v * 2.4); return [C[0] + Math.sin(az) * Math.cos(el) * r1[0] * k, C[1] + Math.sin(el) * r1[1] * k, C[2] + Math.cos(az) * Math.cos(el) * r1[2] * k]; };
    B.bent(f, 9, 8, u * 0.05, { c: C, rim: 0.8 }); B.mat(K.brass); for (const e of [0.14, 0.5, 0.86]) { const p = f(e, 0.9), q = f(e, 0.9).map((x, k) => x * 2 - C[k]); B.rivet(p.map((x, k) => x + (q[k] - x) * 0.05), q, u * 0.032); } } }
  B.mat(K.spike); const thorn = (az, el, L) => { const D = Math.PI / 180, d = [Math.cos(el * D) * Math.sin(az * D), Math.sin(el * D), Math.cos(el * D) * Math.cos(az * D)]; K.horn([0, 1, 2].map(k => c[k] + d[k] * r[k] * 1.03), [d[0], d[1] + 0.15, d[2]], u * L, u * 0.075, 0.2, [0, 1, 0]); };
  for (let i = 0; i < 7; i++) thorn(51.4 + i * 42.9, 6, 0.36); for (let i = 0; i < 6; i++) thorn(30 + i * 60, 47, 0.42);
  B.mat(K.dark); B.push().t(...P(0, 1.24, -0.24)); B.revolve([[u * 0.4, -u * 0.05], [u * 0.34, u * 0.05], [u * 0.2, u * 0.1], [0, u * 0.11]], 20, { open: true }); B.pop();
  // organ pipes
  for (let i = 0; i < 3; i++) { const x = 0.32 - i * 0.2, h = 1.62 - Math.abs(i - 1) * 0.1; B.mat(K.brass); B.push().t(...P(x, 1.0, -0.46)).rx(-0.18); B.revolve(HD.fillet([[u * 0.062, 0], [u * 0.056, u * (h - 1.1)], [u * 0.09, u * (h - 1.0)], [u * 0.07, u * (h - 0.99)], [0, u * (h - 1.08)]], u * 0.015, 1), 12, { open: true }); B.pop(); }
  // the eye: a cog-rimmed porthole, half shut
  B.mat(K.brass); B.push().t(...P(0, 0.3, 0.79)).rx(Math.PI / 2).gear(u * 0.35, u * 0.285, 12, u * 0.09).pop();
  K.lens(0, by + u * 0.3, u * 0.86, u * 0.215, [0, 0, 1], { one: true });
  B.mat(K.dark); B.push().t(...P(0, 0.3, 0.985)).s(0.55, 1, 0.3).sphere(u * 0.085).pop();
  B.mat(K.rust); B.push().t(...P(0, 0.3, 0.72)).rx(-0.12); B.shell([0, 0, 0], [u * 0.33, u * 0.33, u * 0.34], -74, 74, 4, 60, u * 0.045, { rim: 0.8, rivets: [5, 2], riv: K.brass, rr: u * 0.024 }); B.pop();
  K.gear(u * 0.44, by + u * 0.12, u * 0.66, u * 0.17, 'z', 9, null, K.rust, 0);
  // eight arms
  for (let i = 0; i < 8; i++) {
    const a = (i / 8) * TAU + TAU / 16, dx = Math.sin(a), dz = Math.cos(a), p = [[dx * u * 0.4, by - u * 0.2, dz * u * 0.4]];
    swingW(B, ...p[0], 0, 1, 0, 0.42, 1.5 + (i % 3) * 0.35, i % 2, u * 2.0);
    for (let j = 1; j <= 6; j++) { const f = j / 6, R = u * (0.4 + f * 1.5), w = Math.sin(f * 4) * u * 0.25; p.push([dx * R + Math.sin(a + 1.5) * w, Math.max(u * (0.1 - 0.04 * f), by - u * 0.2 - by * 1.6 * f + u * 0.6 * f * f), dz * R + Math.cos(a + 1.5) * w]); }
    const e = p[6], s = i % 2 ? 1 : -1; for (const [o, y, q] of [[0.17, 0.09, 0.05], [0.24, 0.24, 0.12], [0.13, 0.34, 0.15]]) p.push([e[0] + dx * u * o + dz * u * q * s, e[1] + u * y, e[2] + dz * u * o - dx * u * q * s]);
    K.tentacle(p, u * 0.19, u * 0.022, { n: 6, to: 0.72, suckers: 6 }); B.nospin();
  }
  K.tags(u * 0.5, by - u * 0.1, u * 0.55, 2, u * 0.25, u * 0.5);
  return { key: [0, by + u * 1.15, -u * 0.25], ks: u * 0.5, center: by, ward: 1, box: [0, by + u * 0.3, -u * 0.1, u * 0.85, u * 0.8, u * 0.9] };
}
