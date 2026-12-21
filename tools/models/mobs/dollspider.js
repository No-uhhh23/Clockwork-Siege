// Doll-Face Spider: a cracked porcelain doll's face on a banded iron spider. Sunken black eyes with a red pin in each, a stitched mouth, a
// hole broken in the brow with the works showing, lacquered hair, a pleated ruff, and eight thin legs.
(B, K, HD) => {
  HD.tol *= 1.3;   // many small parts: a little coarser, to stay in the triangle budget
  const u = K.u, by = u * 1.15, om = K.om(u * 1.0), { at: on } = HD, v = (x, y, z) => [x * u, by + y * u, z * u], R = (...a) => a.map(x => x * u), D = Math.PI / 180;
  for (const sx of [-1, 1]) for (let k = 0; k < 4; k++) K.spiderLeg(sx, [sx * u * 0.35, by, u * (0.15 - k * 0.22)], u * 1.5, u * 0.75, u * (0.45 - k * 0.38), u * 0.07, om, (k + (sx > 0)) % 2, 0.45, { thorns: [0.3, 0.55] });
  // body: a dark egg under five lapped hoops
  const c = v(0, 0.05, -0.47), r = R(0.49, 0.43, 0.58);
  B.mat(K.dark); B.sculpt([{ b: [c, R(0.47, 0.4, 0.55)] }, { b: [v(0, 0.02, 0.02), R(0.36, 0.3, 0.3)], k: u * 0.12 }, { b: [v(0, -0.02, -1.0), R(0.13, 0.12, 0.13)], k: u * 0.1 }], { cell: u * 0.08 });
  for (let i = 0; i < 5; i++) { const e = 34 - i * 24; B.mat(i % 2 ? K.iron : K.rust); B.shell(c, r, -100, 100, e - 26, e, u * 0.045, { out: u * (0.012 + 0.012 * (4 - i)), rim: 0.7, rivets: i < 4 ? [7, 2] : null, riv: K.brass, rr: u * 0.022 }); }
  B.mat(K.steel); for (const sx of [-1, 0, 1]) K.horn(v(sx * 0.07, -0.03, -1.08), [sx * 0.4, -0.25, -1], u * 0.16, u * 0.04, 0.2, [0, -1, 0]);
  for (const sx of [-1, 1]) K.stack(sx * u * 0.2, by + u * 0.4, -u * 0.62, u * 0.065, u * 0.42);
  B.mat(K.brass); B.sweep([v(-0.42, 0.1, -0.7), v(-0.24, 0.34, -0.9), v(0.24, 0.34, -0.9), v(0.42, 0.1, -0.7)], u * 0.038, { sub: 4 });
  K.gear(u * 0.52, by, -u * 0.4, u * 0.2, 'x', 9).gear(-u * 0.53, by + u * 0.1, -u * 0.2, u * 0.15, 'x', 8);
  B.mat(K.clothD); B.sheet(6, 6, (a, t) => [u * (-0.34 + a * 0.5 + 0.03 * Math.sin(t * 5)), by - u * (0.28 + t * (0.34 + 0.12 * Math.sin(a * 12))), -u * (0.62 + 0.06 * Math.sin(a * 7 + t * 3))]);
  // the ruff: a pleated ring behind the face
  const fz = u * 0.2, fy = by + u * 0.25, FR = R(0.5, 0.58, 0.49);
  B.mat(K.cloth); B.surf([[0.36, 0.02], [0.52, 0.05], [0.7, 0.0]].map(([q, z], j) => Array.from({ length: 56 }, (_, i) => { const a = i / 56 * Math.PI * 2, w = (i % 4 < 2 ? 1 : -1) * 0.035 * j; return [Math.cos(a) * q * u, fy - u * 0.02 + Math.sin(a) * q * u * 1.02, u * (0.0 + z + w)]; })), { close: true, two: true, angle: 60, wear: 0 });
  // the face: a dented egg. x, y = the direction's own coordinates
  const g = (x, y, a, b, p, q) => Math.exp(-(((x - a) / p) ** 2) - ((y - b) / q) ** 2);
  const dent = (x, y, z) => z < 0 ? 0 : (g(Math.abs(x), y, 0.37, 0.1, 0.19, 0.145) * -0.2 + g(Math.abs(x), y, 0.38, 0.33, 0.24, 0.08) * 0.03 + g(x, y, 0, -0.1, 0.075, 0.17) * 0.13 + g(Math.abs(x), y, 0.46, -0.22, 0.2, 0.16) * 0.05 + g(x, y, 0, -0.45, 0.17, 0.075) * 0.05 + g(x, y, 0, -0.74, 0.18, 0.12) * 0.06);
  const F = (az, el, h = 0) => { const ce = Math.cos(el * D), n = [ce * Math.sin(az * D), Math.sin(el * D), ce * Math.cos(az * D)], k = 1 + dent(...n), jaw = 1 - 0.22 * HD.smooth(-0.15, -0.95, n[1]); return [n[0] * (FR[0] * k * jaw + h), fy + n[1] * (FR[1] * k + h), fz + n[2] * (FR[2] * k + h)]; };
  const dir = (az, el) => [Math.cos(el * D) * Math.sin(az * D), Math.sin(el * D), Math.cos(el * D) * Math.cos(az * D)];
  const mat = (m) => { B.mat(m); return B.cur; }, mix = (a, b, t) => ({ c: a.c.map((q, i) => q + (b.c[i] - q) * t), r: a.r + (b.r - a.r) * t, m: a.m, e: a.e });
  const POR = mat(['#b9ab94', 0.3, 0, 0]), BLK = mat(['#0a0606', 0.6, 0, 0]), LIP = mat(['#7a1712', 0.35, 0, 0]), SOOT = mat(['#5a4a3c', 0.6, 0, 0]), HOLE = [37, 34];
  const nu = 50, nv = 32, vs = [], fs = [], N = [];
  for (let j = 0; j <= nv; j++) for (let i = 0; i <= nu; i++) { const s = i / nu * 2 - 1, az = 180 * (0.55 * s + 0.45 * s * s * s), el = -90 + 180 * j / nv; const da = (az - HOLE[0]) * 0.85, de = el - HOLE[1], h = Math.hypot(da, de), t = Math.atan2(de, da), k = (15 + 3.5 * Math.sin(t * 5 + 1)) / Math.max(1e-3, h), p = k > 1 ? [HOLE[0] + da * k / 0.85, HOLE[1] + de * k, 1] : [az, el, 0]; N.push(p); vs.push(F(p[0], p[1])); }   // points inside the hole move out to its broken edge
  for (let j = 0; j < nv; j++) for (let i = 0; i < nu; i++) { const a = j * (nu + 1) + i, q = [a, a + 1, a + nu + 2, a + nu + 1]; if (q.every(o => N[o][2]) || Math.abs(N[a][0]) > 150) continue; fs.push(q); }
  B.mesh(vs, fs, { open: true, angle: 60, wear: 0, col: (i) => { const [x, y, z] = dir(...N[i]); if (z < 0) return mix(POR, SOOT, 0.8); const eye = g(Math.abs(x), y, 0.37, 0.1, 0.19, 0.145), lip = g(x, y, 0, -0.45, 0.15, 0.06), blush = g(Math.abs(x), y, 0.55, -0.25, 0.2, 0.16) * 0.28, rim = HD.smooth(0.55, 0.05, z) * 0.55; let m = mix(POR, SOOT, Math.min(1, rim + HD.smooth(-0.6, -1, y) * 0.3)); m = mix(m, LIP, blush); m = mix(m, LIP, HD.smooth(0.35, 0.6, lip)); return mix(m, BLK, HD.smooth(0.22, 0.5, eye)); } });
  // behind the hole: soot, and a gear of the works
  B.mat(['#0a0606', 0.7, 0, 0]); B.push().t(0, fy, fz).s(0.9, 1.04, 0.88).sphere(u * 0.47).pop();
  { const p = F(HOLE[0], HOLE[1], -u * 0.03), d = dir(...HOLE); B.push().t(...p).ry(Math.atan2(d[0], d[2])).rx(Math.PI / 2 - Math.asin(d[1])); B.mat(K.brass); B.gear(u * 0.105, u * 0.075, 8, u * 0.05, u * 0.03); B.pop(); }
  // cracks run from the hole; a nail or two holds the rest together
  B.mat(['#241712', 0.7, 0, 0]);
  for (const L of [[[24, 30], [14, 36], [6, 30], [-4, 38], [-8, 52]], [[26, 24], [23, 16]], [[46, 22], [50, 8], [43, -6], [47, -20], [40, -30]], [[43, -6], [32, -16], [28, -26]], [[-30, 62], [-24, 48], [-32, 38], [-28, 28]], [[-32, 38], [-44, 34]], [[-56, 4], [-46, -10], [-50, -26]]]) B.sweep(L.map(p => F(p[0], p[1], u * 0.002)), (t) => u * (0.011 - 0.007 * t), { sub: 1, n: 5, wear: 0 });
  // stitched mouth
  B.sweep([[-17, -25], [-9, -27.5], [0, -26.5], [9, -27.5], [17, -25]].map(p => F(p[0], p[1], u * 0.004)), u * 0.011, { sub: 2, n: 5, wear: 0 });
  for (let i = -3; i <= 3; i++) B.sweep([F(i * 5, -22.5, u * 0.004), F(i * 5 + 0.6, -26.5, u * 0.014), F(i * 5, -31, u * 0.004)], u * 0.0075, { sub: 1, n: 5, wear: 0 });
  // eyes: glass beads deep in the sockets, a burning pin in each
  for (const sx of [-1, 1]) { const p = F(sx * 22, 5.7, 0); B.mat(['#0a0606', 0.12, 0, 0]); K.ball(p[0], p[1], p[2] - u * 0.03, u * 0.1, 1.1, 0.9, 0.85); B.mat(['#e02010', 0.4, 0, 1.3]); K.ball(p[0], p[1], p[2] + u * 0.05, u * 0.022); }
  // hair: a lacquered cap combed back to a knot, two pins through it
  B.mat(['#17110f', 0.28, 0, 0]); B.shell([0, fy, fz], R(0.5, 0.6, 0.5), -100, 100, -80, 14, u * 0.03, { out: u * 0.012, rim: 0.4, edge: (t) => 0.05 * HD.smooth(0.6, 1, t) });
  for (const a of [-75, -50, -25, 0, 25, 50, 75]) B.sweep([12, -6, -28, -50].map(e => on([0, fy, fz], R(0.5, 0.6, 0.5), a, e, u * 0.04)), [u * 0.034, u * 0.04, u * 0.03, u * 0.012], { sub: 2, n: 6, wear: 0 });
  K.ball(0, fy + u * 0.62, fz - u * 0.12, u * 0.15, 1.15, 0.85, 1); B.mat(K.brass); B.push().t(0, fy + u * 0.56, fz - u * 0.12).torus(u * 0.12, u * 0.028).pop();
  for (const sx of [-1, 1]) { B.sweep([[-sx * u * 0.2, fy + u * 0.52, fz - u * 0.12], [sx * u * 0.32, fy + u * 0.78, fz - u * 0.1]], u * 0.014, { n: 6 }); B.mat(K.ink); K.ball(sx * u * 0.33, fy + u * 0.785, fz - u * 0.1, u * 0.042); B.mat(K.brass); }
  return { key: [u * 0.1, by + u * 0.42, -u * 0.6], ks: u * 0.42, center: by, hop: 1, box: [0, by, -u * 0.15, u * 0.5, u * 0.45, u * 0.65] };
}
