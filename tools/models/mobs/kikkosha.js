// The Iron Ankylosaur: a great domed carapace of lapped, thorned plates over a furnace, on four pillar legs; a boulder of a head in an iron
// ruff that pulls back into the shell (part `head`), and a jointed tail with a mace.
(MB, kitFor, HD, X) => {
  const B = new MB(), A = new MB(), K = kitFor(B), H = kitFor(A), om = K.om(3.2), { swingD, swingT, mobKey } = X, TAU = Math.PI * 2;
  const C = [0, 3.0, -0.4], R = [3.15, 2.25, 4.45];
  // ---- the hull under the shell: belly, shoulders and hips, the throat the head slides into, the root of the tail
  B.mat(K.iron); B.sculpt([
    { b: [[0, 2.75, -0.4], [2.75, 1.35, 4.1]] },
    { b: [[2.0, 2.75, 2.5], [1.0, 1.15, 1.35]], mir: true, k: 0.5 },
    { b: [[2.05, 2.75, -2.8], [1.05, 1.2, 1.45]], mir: true, k: 0.5 },
    { s: [[0, 2.8, 2.6], [0, 2.8, 4.05], 1.6, 1.42], k: 0.4, m: K.dark },
    { s: [[0, 2.8, 3.6], [0, 2.8, 5.0], 1.12, 1.12], cut: true, k: 0.1, m: K.dark },
    { s: [[0, 3.0, -3.8], [0, 3.0, -5.0], 1.25, 0.86], k: 0.5 },
    { b: [[0, 1.75, -0.4], [1.5, 0.5, 3.2]], k: 0.4, m: K.dark },
  ], { cell: 0.27, base: true });
  // ---- the furnace burns in the gaps of the carapace
  B.mat(K.fire); B.push().t(...C).s(R[0] * 0.965, R[1] * 0.96, R[2] * 0.965).sphere(1).pop();
  // six hoops of plate, each lapping the one behind it; four plates a hoop, chipped away one by one (parts 0-3)
  const el = [-74, -50, -27, -6, 15, 37, 62]; let part = 0;
  for (let i = 0; i < 6; i++) {
    const out = 0.05 + (i % 2) * 0.1;
    for (let j = 0; j < 4; j++) {
      const a0 = -98 + j * 49, a1 = a0 + 47, am = (a0 + a1) / 2 * Math.PI / 180, em = (el[i] + el[i + 1]) / 2 * Math.PI / 180, inner = j === 1 || j === 2;
      B.setPart(part++ % 4);
      B.mat((i + j) % 3 === 0 ? K.plate : K.rust); B.shell(C, R, a0, a1, el[i] - 1.5, el[i + 1] + 2, 0.15, { out, rim: 0.9, bulge: 0.13, rivets: [4, 3], riv: K.brass, rr: 0.075 });
      // a thorn on every plate, tall along the ridge, raked back
      const n = [Math.cos(em) * Math.sin(am), Math.cos(em) * Math.cos(am), Math.sin(em)], p = [0, 1, 2].map(c => C[c] + n[c] * (R[c] + out + 0.14)), L = inner ? 1.35 : 0.95;
      B.mat(K.dark); B.push().t(...p); B.m.multiply(new X.THREE.Matrix4().makeRotationFromQuaternion(new X.THREE.Quaternion().setFromUnitVectors(HD.V(0, 1, 0), HD.V(n[0] / R[0], n[1] / R[1], n[2] / R[2]).normalize()))); B.torus(0.27, 0.085); B.pop();
      B.mat(K.spike); K.horn(p, [n[0] / R[0], n[1] / R[1], n[2] / R[2] - 0.05], L, 0.24, 0.32);
      if (inner) K.horn([p[0] * 1.55, C[1] + (p[1] - C[1]) * 0.86, p[2] + 0.28], [n[0] / R[0] * 1.6, n[1] / R[1], n[2] / R[2]], 0.5, 0.12, 0.2);
      B.setPart(-1);
    }
  }
  // the rim of the shell: a heavy rolled edge, studded, with a skirt of side thorns
  const ring = (k, y) => Array.from({ length: 20 }, (_, i) => { const a = i / 20 * TAU; return [Math.sin(a) * R[0] * k, y + Math.cos(a) * 0.12, C[2] + Math.cos(a) * R[2] * k]; });
  B.mat(K.iron); B.sweep(ring(1.02, 2.7), 0.24, { loop: true, sub: 2, wear: 1 }); B.mat(K.brass); B.sweep(ring(1.035, 2.42), 0.09, { loop: true, sub: 2, n: 6 });
  B.mat(K.spike); for (let i = 0; i < 16; i++) { const a = (i + 0.5) / 16 * TAU, d = [Math.sin(a), -0.12, Math.cos(a)]; if (Math.abs(d[0]) < 0.3) continue; K.horn([d[0] * R[0] * 1.06, 2.68, C[2] + d[2] * R[2] * 1.06], d, 0.95, 0.2, 0.35, [0, 0.35, -1]); }
  // brood hatches: glowing mouths low in the flanks under bent hoods
  for (const s of [-1, 1]) { B.mat(['#ff7a2a', 0.5, 0, 2.5]); B.push().t(s * 2.86, 2.05, -0.3).s(0.35, 1, 1).sphere(0.62).pop(); B.mat(K.dark); for (let i = -2; i <= 2; i++) B.sweep([[s * 2.72, 1.5, -0.3 + i * 0.24], [s * 3.14, 2.0, -0.3 + i * 0.26], [s * 2.95, 2.5, -0.3 + i * 0.24]], 0.055, { sub: 2, n: 5 }); B.mat(K.rust); B.shell([s * 2.7, 2.1, -0.3], [0.62, 0.7, 0.98], s > 0 ? 0 : -78, s > 0 ? 78 : 0, -66, 66, 0.09, { rim: 0.6 }); }
  // ---- legs: pillars in lapped greaves with round shoulder plates, broad hoofed feet that walk
  for (const [sx, z, ph] of [[1, 2.6, 0], [-1, 2.6, 1], [1, -2.8, 1], [-1, -2.8, 0]]) {
    const x = sx * 2.55; swingD(B, sx * 2.3, 2.9, z, 1, 0, 0, 0.22, om, ph);
    B.mat(K.iron); B.sweep([[sx * 2.3, 2.8, z], [x, 1.9, z + 0.18], [sx * 2.72, 1.0, z + 0.08], [sx * 2.72, 0.35, z]], [1.0, 0.98, 0.74, 0.86], { sub: 3 });
    B.mat(K.rust); B.shell([x - sx * 0.1, 2.35, z + 0.1], [1.12, 1.15, 1.14], sx > 0 ? 12 : -140, sx > 0 ? 140 : -12, -60, 60, 0.12, { out: 0.05, rim: 0.8, rivets: [5, 4], riv: K.brass, rr: 0.075 });
    B.mat(K.spike); K.horn([sx * 3.6, 2.75, z + 0.1], [sx, 0.55, 0], 0.8, 0.2, 0.3, [0, 1, 0]);
    B.mat(K.dark); for (const [y, r] of [[1.3, 0.87], [0.98, 0.84]]) B.push().t(sx * 2.7, y, z + 0.08).torus(r, 0.1).pop();
    B.mat(K.dark); B.push().t(sx * 2.72, 0, z + 0.1); B.revolve(HD.fillet([[0, 0], [1.12, 0], [1.1, 0.34], [0.86, 0.62], [0, 0.66]], 0.1, 2), 22); B.pop();
    B.mat(K.brass); B.push().t(sx * 2.72, 0.5, z + 0.1).torus(0.95, 0.07).pop();
    B.mat(K.spike); for (const f of [-1, 0, 1]) K.horn([sx * 2.72 + f * 0.5, 0.26, z + 1.02 - Math.abs(f) * 0.16], [f * 0.35, 0.1, 1], 0.62, 0.23, 0.4, [0, -1, 0]);
    B.nospin();
  }
  K.gear(3.18, 1.75, 1.25, 0.72, 'x', 12, 0.24).gear(-3.18, 1.75, -1.55, 0.66, 'x', 12, 0.24);
  // ---- the tail: four lapped sleeves with a thorn each, then the mace
  swingT(B, 0, 3.0, -4.4, 0, 1, 0, 0.22, 1.1, 0);
  B.mat(K.dark); B.sweep([[0, 3.0, -4.5], [0, 2.9, -6.0], [0, 2.7, -7.6], [0, 2.6, -9.0]], [0.7, 0.55, 0.42, 0.34], { sub: 4 });
  for (let i = 0; i < 5; i++) { const t = i / 5, z = -4.7 - i * 0.78, y = 3.0 - 0.36 * t, r = 0.98 - t * 0.42; B.mat(i % 2 ? K.iron : K.rust); B.push().t(0, y, z).rx(-Math.PI / 2 - 0.08); B.revolve(HD.fillet([[r * 1.12, -0.12], [r * 1.16, 0.02], [r * 0.95, 0.4], [r * 0.78, 0.8], [r * 0.66, 0.8]], 0.05, 1), 22, { open: true, angle: 45 }); B.pop();
    B.mat(K.spike); K.horn([0, y + r * 0.98, z - 0.2], [0, 1, -0.35], 0.85 - t * 0.2, 0.17); for (const s of [-1, 1]) K.horn([s * r * 0.95, y + 0.1, z - 0.2], [s, 0.25, -0.35], 0.62 - t * 0.15, 0.14); }
  K.mace(0, 2.6, -9.4, 0.95, 16);
  B.nospin();
  K.banner(-1.6, 4.7, -2.4, 4.8, 1.5).banner(1.6, 4.7, -2.4, 4.8, 1.5).banner(0, 5.1, -3.2, 5.8, 1.8, K.clothD);
  mobKey(B, 0, 5.35, -0.6, 1.6, -0.2);
  // ---- what its shell has walked through: skulls on its banner poles and hooks, spears broken off between the plates, fire in the seams
  for (const [x, y, z] of [[-1.6, 9.6, -2.4], [1.6, 9.6, -2.4], [0, 11.0, -3.2]]) K.skullet([x, y, z + 0.05], 0.46, x * 0.3, 0.1, K.bone, { cell: 0.19, eye: x ? null : ['#ff6a1a', 0.5, 0, 4] });
  for (const s of [-1, 1]) for (let i = 0; i < 3; i++) { const z = 2.1 - i * 2.2; B.mat(K.dark); K.chain([s * 3.05, 3.3, z], [s * 3.25, 2.1, z + 0.1], 4, 0.07); K.skullet([s * 3.28, 1.72, z + 0.1], 0.4, s * 1.2, 0.1, K.bone, { cell: 0.21 }); }
  for (const [x, z, d, L] of [[1.5, 0.9, [0.7, 1, 0.2], 2.8], [-1.9, -0.6, [-0.9, 1, -0.1], 3.1], [0.9, -3.2, [0.5, 1, -0.7], 2.6], [-0.8, 2.2, [-0.5, 1, 0.4], 2.3], [2.2, -1.9, [1, 0.8, -0.3], 2.5]]) { const nx = x / R[0], nz = (z - C[2]) / R[2]; K.stuck([x, C[1] + R[1] * Math.sqrt(Math.max(0.05, 1 - nx * nx - nz * nz)), z], d, L, 0.07); }
  // ---- the head: a weathered boulder with a brow, a beak and cracks of fire, set in an iron ruff
  const st = ['#5f584f', 0.95, 0, 0], stD = ['#443f39', 0.95, 0, 0];
  // a dragon's skull of rock and iron: a wedge of a brow driven down over slit eyes, a split snout, jaws hanging open on a furnace
  const ember = ['#ff4a1a', 0.4, 0, 3], maw = ['#ff5a14', 0.5, 0, 2.6], dk = ['#15110f', 0.9, 0, 0];
  A.mat(st); A.sculpt([
    { b: [[0, 0.2, 0.35], [1.4, 1.12, 1.3]] }, { q: [[0, 0.42, 1.75], [0.72, 0.36, 0.95], 0.26, [0.14, 0, 0]], k: 0.3 }, { s: [[0.16, 0.72, 2.15], [1.22, 1.12, 0.75], 0.27, 0.24], mir: true, k: 0.12 }, { b: [[1.02, 0.0, 0.95], [0.34, 0.3, 0.75], [0, 0.15, 0.25]], mir: true, k: 0.16 },
    { s: [[0, 0.75, 2.3], [0, 1.25, 0.4], 0.16, 0.26], k: 0.16, m: stD }, { s: [[0, 0.42, 2.55], [0, -0.12, 2.98], 0.34, 0.06], k: 0.16, m: stD }, { b: [[0.42, 0.45, 2.55], [0.2, 0.17, 0.2]], mir: true, k: 0.1 },
    { b: [[0.68, 0.46, 1.62], [0.4, 0.15, 0.5], [0, 0.2, 0.42]], mir: true, cut: true, k: 0.05, m: dk }, { b: [[0.3, 0.55, 2.78], [0.1, 0.07, 0.16], [0, 0, 0.4]], mir: true, cut: true, k: 0.03, m: dk }, { b: [[0, -0.32, 1.9], [0.62, 0.3, 1.25]], cut: true, k: 0.06, m: dk },
    { s: [[0.35, 1.3, 0.9], [0.75, 1.05, 0.1], 0.05, 0.05], cut: true, k: 0.02, m: dk }, { s: [[1.35, 0.5, 0.6], [1.5, 0.0, 0.1], 0.06, 0.05], mir: true, cut: true, k: 0.02, m: dk },
  ], { cell: 0.095, base: true });
  A.mat(H.iron); A.sculpt([{ s: [[1.02, -0.25, 0.35], [0.62, -0.98, 1.75], 0.3, 0.24], mir: true }, { b: [[0, -1.0, 2.0], [0.66, 0.24, 0.42]], k: 0.2 }, { b: [[0, -0.95, 1.1], [0.7, 0.18, 0.9]], k: 0.2, m: dk }, { s: [[0, -1.05, 2.25], [0, -0.85, 2.75], 0.22, 0.04], k: 0.1 }], { cell: 0.11, base: true });
  A.mat(maw); A.push().t(0, -0.38, 0.95).s(0.82, 0.42, 0.75).sphere(1).pop(); H.flame([0.18, -0.6, 1.3], [0.1, 0.5, 1], 0.9, 0.13, ember, maw, 1).flame([-0.22, -0.62, 1.2], [-0.1, 0.4, 1], 0.75, 0.12, ember, maw, -1);
  A.mat(H.spike); for (const s of [-1, 1]) for (let i = 0; i < 6; i++) { const t = i / 5, L = i === 1 ? 0.82 : 0.34 + ((i * 3) % 4) * 0.07; H.horn([s * (0.3 + t * 0.42), 0.02 - t * 0.02, 2.55 - t * 1.3], [s * 0.1, -1, 0.08], L, i === 1 ? 0.11 : 0.085, 0.12); H.horn([s * (0.24 + t * 0.44), -0.9 + t * 0.18, 2.28 - t * 1.25], [s * 0.18, 1, 0.1], L * 0.92, i === 1 ? 0.1 : 0.08, 0.12); }
  A.mat(['#ffd070', 0.3, 0, 7]); for (const s of [-1, 1]) A.push().t(s * 0.7, 0.45, 1.52).rz(s * 0.42).s(1.9, 0.62, 0.9).sphere(0.11).pop();
  for (const s of [-1, 1]) { H.gash([[s * 0.25, 1.3, 1.0], [s * 0.5, 1.34, 0.6], [s * 0.36, 1.36, 0.25], [s * 0.66, 1.2, -0.1]], 0.05, ember, 2 + s); H.gash([[s * 1.22, 0.42, 1.15], [s * 1.42, 0.25, 0.8], [s * 1.46, 0.0, 0.4]], 0.045, ember, 6 + s); }
  // a crown of raked horns, a tusk at each corner of the jaw
  A.mat(H.spike); for (const s of [-1, 1]) { H.horn([s * 0.5, 1.22, 0.55], [s * 0.35, 0.8, -0.25], 1.7, 0.25, 0.45); H.horn([s * 1.02, 0.95, 0.5], [s * 0.9, 0.6, -0.1], 1.35, 0.2, 0.4); H.horn([s * 0.86, -0.72, 1.3], [s * 0.7, -0.1, 0.9], 1.25, 0.17, 0.45, [0, 1, 0.2]); } H.horn([0, 0.72, 2.45], [0, 1, 0.35], 0.85, 0.16, 0.45);
  for (const s of [-1, 1]) { A.mat(H.spike); H.horn([s * 0.85, 0.75, 0.85], [s * 0.8, 0.75, 0.1], 0.95, 0.24, 0.4); H.horn([s * 1.22, -0.3, 0.75], [s, -0.2, 0.2], 0.7, 0.2, 0.4); }
  A.mat(H.iron); A.push().t(0, 0, -0.5).rx(Math.PI / 2); A.revolve(HD.fillet([[1.12, -0.42], [1.42, -0.42], [1.74, 0.2], [1.62, 0.36], [1.26, 0.2], [1.12, -0.42]], 0.07, 2), 34, { angle: 45 }); A.pop();
  A.mat(H.brass); for (let i = 0; i < 14; i++) { const a = (i + 0.5) / 14 * TAU; A.rivet([Math.cos(a) * 1.6, Math.sin(a) * 1.6, -0.5], [Math.cos(a) * 3, Math.sin(a) * 3, -0.9], 0.085); }
  A.mat(H.spike); for (let i = 0; i < 14; i++) { const a = i / 14 * TAU, d = [Math.cos(a), Math.sin(a), 0.5]; H.horn([d[0] * 1.62, d[1] * 1.62, -0.28], d, i % 2 ? 0.6 : 0.85, 0.15, 0.25); }
  return { body: B, parts: { head: [A, [0, 2.8, 4.4]] } };
}
