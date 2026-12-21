// Giant Spiked Octopus: a siege engine in the shape of an octopus. A wide mantle under lapped plates, stacks burning on its crown, two crane
// arms that swing logs, a banded battering ram for a beak, and six huge armoured arms.
(B, K, HD) => {
  const u = K.u, by = u * 1.25, TAU = Math.PI * 2, { swingW, swingT } = window.__ksx, P = (x, y, z) => [x * u, by + y * u, z * u], c = P(0, 0.5, -0.25), r = [u * 1.05, u * 0.8, u * 1.1];
  B.mat(K.iron); B.sculpt([
    { b: [c, r] }, { b: [P(0, 0.72, -0.5), [u * 0.8, u * 0.62, u * 0.82]], k: u * 0.25 },
    { b: [P(0, -0.02, -0.02), [u * 0.72, u * 0.42, u * 0.76]], k: u * 0.25, m: K.dark },
    { b: [P(0, 0.34, 0.56), [u * 0.6, u * 0.46, u * 0.34]], k: u * 0.16 },
    { b: [P(0.42, 0.62, 0.6), [u * 0.2, u * 0.14, u * 0.18]], mir: true, k: u * 0.1 },
    { b: [P(0, -0.38, -0.02), [u * 0.38, u * 0.2, u * 0.38]], k: u * 0.16, m: K.dark },
  ].map(p => ({ m: K.iron, ...p })), { cell: u * 0.1 });
  for (let i = 0; i < 8; i++) { const a = 58 + i * 34.9; B.mat(i % 2 ? K.iron : K.plate); B.shell(c, r, a - 20, a + 20, -24, 26, u * 0.05, { axis: 'y', out: u * 0.02, rim: 0.7, rivets: [2, 2], riv: K.brass, rr: u * 0.028 }); }
  // a crown of petals: bent plates that puff out, round at the hem, each lapping the next
  { const D = Math.PI / 180, C = P(0, 0.58, -0.32), r1 = [u * 1.02, u * 0.8, u * 1.08], n = 7; for (let i = 0; i < n; i++) { const a0 = i / n * 360 + 0; B.mat(K.rust); const f = (p, v) => { const e = p * 2 - 1, el = (80 - v * (70 - 30 * e * e)) * D, az = (a0 + e * 29 * (0.72 + 0.28 * Math.sin(Math.min(1, v * 1.25) * Math.PI / 2))) * D, k = 1.03 + (i % 2) * 0.035 + 0.085 * (1 - e * e) * Math.sin(v * 2.4); return [C[0] + Math.sin(az) * Math.cos(el) * r1[0] * k, C[1] + Math.sin(el) * r1[1] * k, C[2] + Math.cos(az) * Math.cos(el) * r1[2] * k]; };
    B.bent(f, 9, 8, u * 0.05, { c: C, rim: 0.8 }); B.mat(K.brass); for (const e of [0.14, 0.5, 0.86]) { const p = f(e, 0.9), q = f(e, 0.9).map((x, k) => x * 2 - C[k]); B.rivet(p.map((x, k) => x + (q[k] - x) * 0.05), q, u * 0.032); } } }
  B.mat(K.spike); const D = Math.PI / 180, thorn = (az, el, L) => { const d = [Math.cos(el * D) * Math.sin(az * D), Math.sin(el * D), Math.cos(el * D) * Math.cos(az * D)]; K.horn([0, 1, 2].map(k => c[k] + d[k] * r[k] * 1.04), [d[0], d[1] + 0.15, d[2]], u * L, u * 0.085, 0.2, [0, 1, 0]); };
  for (let i = 0; i < 8; i++) thorn(58 + i * 34.9, 2, 0.36); for (let i = 0; i < 7; i++) thorn(i * 51.4, 46, 0.44);
  K.gear(u * 1.08, by + u * 0.5, -u * 0.3, u * 0.33, 'x', 12).gear(-u * 1.08, by + u * 0.42, -u * 0.1, u * 0.27, 'x', 10);
  B.mat(K.dark); B.push().t(...P(0, 1.33, -0.42)); B.revolve([[u * 0.62, -u * 0.08], [u * 0.52, u * 0.05], [u * 0.3, u * 0.1], [0, u * 0.11]], 26, { open: true }); B.pop();
  K.stack(-u * 0.32, by + u * 1.18, -u * 0.6, u * 0.13, u * 0.72).stack(u * 0.08, by + u * 1.2, -u * 0.74, u * 0.145, u * 1.0).stack(u * 0.42, by + u * 1.12, -u * 0.52, u * 0.12, u * 0.62);
  B.mat(K.brass); for (const s of [-1, 1]) B.sweep([P(s * 0.34, 1.36, -0.72), P(s * 0.66, 1.4, -0.98), P(s * 0.92, 1.0, -1.12), P(s * 0.9, 0.5, -1.02)], u * 0.05, { sub: 4 });
  // the ram: a furnace collar, a banded log, a thorned iron block
  const X = (z, f) => { B.push().t(0, by + u * 0.15, z * u).rx(Math.PI / 2 + 0.04); f(); B.pop(); };
  B.mat(K.iron); X(0.78, () => B.revolve(HD.fillet([[u * 0.3, -u * 0.3], [u * 0.52, -u * 0.2], [u * 0.47, u * 0.12], [u * 0.5, u * 0.2], [u * 0.5, u * 0.3], [u * 0.36, u * 0.32], [u * 0.3, u * 0.18]], u * 0.04, 2), 30, { open: true })); B.mat(K.fire); X(0.98, () => B.revolve([[u * 0.36, 0], [u * 0.2, u * 0.001]], 26, { open: true, wear: 0 }));
  B.mat(K.brass); for (let i = 0; i < 10; i++) { const a = i / 10 * TAU; B.rivet(P(Math.cos(a) * 0.43, 0.13 + Math.sin(a) * 0.43, 1.09), P(Math.cos(a) * 0.43, 0.13 + Math.sin(a) * 0.43, 2), u * 0.03); }
  B.mat(K.wood); B.sweep([P(0, 0.16, 0.8), P(0, 0.13, 1.4), P(0, 0.1, 1.95)], [u * 0.22, u * 0.225, u * 0.215], { sub: 2 }); B.mat(K.woodD); for (let i = 0; i < 9; i++) { const a = i / 9 * TAU; B.sweep([P(Math.cos(a) * 0.222, 0.15 + Math.sin(a) * 0.222, 1.0), P(Math.cos(a + 0.12) * 0.225, 0.11 + Math.sin(a + 0.12) * 0.225, 1.85)], u * 0.015, { n: 4 }); }
  B.mat(K.iron); for (const z of [1.24, 1.6]) X(z, () => B.tube(u * 0.265, u * 0.2, u * 0.11));
  B.mat(K.dark); K.box(0, by + u * 0.1, u * 2.0, u * 0.62, u * 0.62, u * 0.32); B.mat(K.rust); B.push().t(...P(0, 0.1, 2.0)).box(u * 0.68, u * 0.2, u * 0.24).box(u * 0.2, u * 0.68, u * 0.24).pop();
  B.mat(K.spike); for (let i = 0; i < 9; i++) K.spk(P(((i % 3) - 1) * 0.19, 0.1 + (Math.floor(i / 3) - 1) * 0.19, 2.12), [((i % 3) - 1) * 0.12, (Math.floor(i / 3) - 1) * 0.12, 1], u * (i === 4 ? 0.36 : 0.24), u * 0.062);
  // two bent crane arms, each with a log on its chain
  for (const s of [-1, 1]) {
    B.mat(K.woodD); B.sweep([P(s * 0.42, 1.0, -0.24), P(s * 0.62, 1.5, -0.1), P(s * 0.74, 1.86, 0.2), P(s * 0.74, 1.9, 0.56)], [u * 0.085, u * 0.075, u * 0.065, u * 0.05], { sub: 4 }); B.mat(K.iron); B.sweep([P(s * 0.5, 0.96, 0.18), P(s * 0.64, 1.46, 0.02)], u * 0.035); B.mat(K.brass); K.ball(...P(s * 0.62, 1.5, -0.1), u * 0.1); K.ball(...P(s * 0.74, 1.9, 0.54), u * 0.075);
    swingT(B, s * u * 0.7, by + u * 1.9, u * 0.5, 1, 0, 0, 0.2, 1.5, s > 0);
    B.mat(K.dark); K.chain(P(s * 0.74, 1.88, 0.54), P(s * 0.75, 1.27, 0.6), 6, u * 0.03);
    B.mat(K.wood); B.sweep([P(s * 0.75, 1.1, 0.22), P(s * 0.75, 1.1, 0.98)], u * 0.15); B.mat(K.iron); for (const z of [0.36, 0.6, 0.84]) B.push().t(...P(s * 0.75, 1.1, z)).rx(Math.PI / 2).tube(u * 0.18, u * 0.13, u * 0.07).pop(); B.mat(K.spike); K.spk(P(s * 0.75, 1.1, 1.0), [0, 0, 1], u * 0.2, u * 0.08); B.nospin();
  }
  // the arms
  for (let i = 0; i < 8; i++) {
    const a = (i / 8) * TAU + TAU / 16, dx = Math.sin(a), dz = Math.cos(a); if (dz > 0.85) continue; const p = [[dx * u * 0.5, by - u * 0.1, dz * u * 0.5]];
    swingW(B, ...p[0], 0, 1, 0, 0.34, 1.1 + (i % 3) * 0.25, i % 2, u * 2.2);
    for (let j = 1; j <= 6; j++) { const f = j / 6, R = u * (0.5 + f * 1.7), w = Math.sin(f * 4.5) * u * 0.35; p.push([dx * R + Math.sin(a + 1.5) * w, Math.max(u * (0.15 - 0.05 * f), by - u * 0.1 - by * 1.5 * f + u * 0.7 * f * f), dz * R + Math.cos(a + 1.5) * w]); }
    K.tentacle(p, u * 0.27, u * 0.075, { n: 6, to: 0.94, suckers: 6 }); const e = p[6]; B.mat(K.steel); K.horn([e[0] - dx * u * 0.06, e[1], e[2] - dz * u * 0.06], [dx, 0.35, dz], u * 0.42, u * 0.085, 0.45, [0, -1, 0]); B.nospin();
  }
  K.lens(u * 0.44, by + u * 0.55, u * 0.76, u * 0.1, [0.5, 0.15, 1], { lid: 0.5 });
  K.banner(-u * 0.6, by + u * 0.8, -u * 0.8, u * 1.5, u * 0.5);
  K.regen(0, by + u * 0.42, -u * 1.36, u * 0.3);
  return { key: [0, by + u * 1.25, -u * 0.05], ks: u * 0.5, center: by, regen: 1, box: [0, by + u * 0.4, -u * 0.2, u * 1.0, u * 0.8, u * 1.05] };
}
