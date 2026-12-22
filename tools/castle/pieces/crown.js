// What stands on top of the great castles: the phoenix, the golden spires, the orrery and the ring of jewels.
(() => {
  const X = window.__ksx, { CB, TAU, lerp } = X, HD = window.HD, CK = window.CK, PI = Math.PI, sin = Math.sin, cos = Math.cos;
  const FC = ['#ffe9a0', '#ffd27a', '#ffb84a', '#ff9a3a', '#ff7a2a', '#e2493a'];
  // a feather along +x: a curved vane with a raised quill, cupped, its edge notched
  const feather = (B, L, w, c, q) => { B.mat(c); B.sheet(9, 2, (u, v) => { const g = v * 2 - 1, k = Math.pow(sin(PI * Math.min(1, 0.08 + u * 0.95)), 0.7) * (u > 0.93 ? 0.55 : 1), nt = 1 - 0.1 * (Math.round(u * 9) % 2) * Math.abs(g); return [L * u - 0.05 * Math.abs(g), g * w * (g > 0 ? 0.62 : 0.42) * k * nt + 0.1 * L * u * u, 0.05 * (1 - g * g) * (1 - u)]; }, { angle: 80 }); B.mat(q).sweep([[0, 0, 0.03], [L * 0.5, 0.025 * L, 0.045], [L * 0.94, 0.09 * L, 0.012]], [0.032, 0.022, 0.006], { n: 3, sub: 1 }); };
  CB.phoenix = function (B, y, s) {
    const t0 = HD.tol; HD.tol = 0.04; B.push().t(0, y, 0).s(s);
    B.mat(['#ffd27a', 0.25, 1, 0.5]).sculpt([{ b: [[0, 0.95, 0.02], [0.32, 0.36, 0.58]] }, { b: [[0, 1.12, 0.36], [0.23, 0.27, 0.27]] }, { s: [[0, 1.2, 0.42], [0, 1.6, 0.62], 0.19, 0.125] }, { s: [[0, 1.6, 0.62], [0, 1.9, 0.58], 0.125, 0.13] }, { b: [[0, 1.95, 0.62], [0.16, 0.16, 0.22]] }], { cell: 0.075, k: 0.1 });
    // breast and neck feathers, lapped like scales
    for (let j = 0; j < 7; j++) for (let i = 0; i < 7; i++) { const a = (i - 3 + (j % 2) * 0.5) * 0.36, yy = 0.8 + j * 0.13, r = [0.33, 0.33, 0.3, 0.26, 0.21, 0.17, 0.15][j], z = [0.42, 0.44, 0.44, 0.45, 0.5, 0.55, 0.57][j]; B.mat([FC[1 + (i + j) % 3], 0.3, 0.8, 0.5]).push().t(sin(a) * r, yy, z + cos(a) * r - 0.12).ry(a).rx(0.35).sheet(2, 2, (u, v) => [(u - 0.5) * 0.15 * (1 - v * v * 0.8), 0.08 - v * 0.2, 0.03 * sin(v * 3)]).pop(); }
    B.mat(['#ff9a3a', 0.3, 0.6, 0.7]).sweep([[0, 1.94, 0.78], [0, 1.93, 0.95], [0, 1.83, 1.05]], [0.075, 0.045, 0.004], { n: 8, sub: 3 });
    for (const g of [-1, 1]) { B.mat(['#2a0c08', 0.3, 0, 0]).push().t(g * 0.14, 1.99, 0.72).sphere(0.04).pop(); B.mat(['#e2493a', 0.4, 0.3, 0.8]).sweep([[g * 0.1, 2.04, 0.8], [g * 0.17, 2.07, 0.7], [g * 0.15, 2.05, 0.55]], [0.01, 0.028, 0.005], { n: 5, sub: 2 }); }
    B.mat(['#ff5a2a', 0.3, 0.4, 1.2]); for (let i = -2; i <= 2; i++) { const L = 0.55 - Math.abs(i) * 0.07; B.sweep([[i * 0.03, 2.08, 0.56], [i * 0.08, 2.08 + L * 0.65, 0.4], [i * 0.13, 2.05 + L, 0.12]], [0.028, 0.02, 0.012], { n: 5, sub: 3 }); B.push().t(i * 0.13, 2.05 + L, 0.12).sphere(0.04).pop(); }
    for (const sx of [-1, 1]) {   // the wings: long flight feathers under two rows of coverts, breathing about the shoulder
      B.spin(sx * 0.32, 1.1, -0.1, 0, 0.25 * sx, sx, 2000.1, 1.05);
      const Q = ['#fff0b8', 0.3, 0.9, 0.7]; B.mat(['#ffd27a', 0.25, 1, 0.5]).sweep([[sx * 0.2, 1.12, 0.02], [sx * 0.55, 1.42, -0.06], [sx * 0.75, 1.95, -0.16]], [0.14, 0.12, 0.05], { n: 9, sub: 3 });
      const row = (n, L0, dL, w, a0, da, z, off) => { for (let i = 0; i < n; i++) { const L = L0 + i * dL; B.push().t(sx * (0.3 + i * 0.05 * off), 1.1 + i * 0.09 * off, z - i * 0.022).ry(sx > 0 ? 0.22 : PI - 0.22).rz(a0 + i * da); feather(B, L, w, [FC[Math.min(5, i)], 0.3, 0.7, 0.5 + i * 0.1], Q); B.pop(); } };
      row(8, 1.45, 0.17, 0.34, 0.12, 0.135, -0.1, 0.6); row(6, 0.8, 0.1, 0.28, 0.24, 0.17, -0.02, 0.7); row(4, 0.45, 0.05, 0.22, 0.35, 0.22, 0.05, 0.8); B.nospin();
    }
    for (let j = -2; j <= 2; j++) {   // the tail: five long streamers swaying out of step, a jade eye at each end
      B.push().t(j * 0.1, 0.85, -0.55).ry(j * 0.24).rx(0.3 - Math.abs(j) * 0.08); B.spin(0, 0, 0, 0, 1, 0, 2000.09, 0.8 + (j + 2) * 0.07 + (j % 2 ? 100 : 0));
      const P = []; { let a = 0, yy = 0, z = 0; for (let k = 0; k <= 5; k++) { P.push([yy, z]); yy += 0.44 * sin(a) * 1; z -= 0.44 * cos(a); a += 0.22; a = Math.min(a, 1.1); } P.forEach(p => { p[0] = p[0]; }); }
      const at = u => { const q = u * 5, i = Math.min(4, Math.floor(q)), t = q - i; return [lerp(P[i][0], P[i + 1][0], t), lerp(P[i][1], P[i + 1][1], t)]; };
      B.mat([FC[2], 0.3, 0.6, 0.7]).sweep(P.map(p => [0, p[0], p[1]]), [0.08, 0.055, 0.045, 0.036, 0.028, 0.016], { n: 7, sub: 2 });
      for (const g of [-1, 1]) B.mat([FC[3 + (j & 1)], 0.35, 0.5, 0.8]).sheet(10, 2, (u, v) => { const p = at(0.12 + u * 0.88); return [g * (0.03 + v * (0.07 + 0.13 * u) * (0.75 + 0.35 * (Math.round(u * 10) % 2))), p[0] - 0.05 * v, p[1] - v * 0.1]; });
      const e = P[5]; B.mat(['#ffcf5a', 0.3, 0.9, 0.7]).push().t(0, e[0], e[1]).s(1, 0.45, 1.5).sphere(0.16).pop(); B.mat(['#3ad8c8', 0.3, 0.2, 1.6]).push().t(0, e[0] + 0.05, e[1] - 0.02).s(1, 0.55, 1.4).sphere(0.095).pop(); B.nospin(); B.pop();
    }
    B.pop(); HD.tol = t0; };

  CB.spire = function (B, y, s) { B.push().t(0, y, 0).s(s); const t0 = HD.tol; HD.tol = 0.02 / Math.max(0.6, s);
    const pr = [[0, 0], [0.56, 0], [0.56, 0.1], [0.42, 0.2], [0.34, 0.42]]; for (let i = 0; i < 5; i++) { const r = 0.62 - i * 0.09, yy = 0.55 + i * 0.5; pr.push([0.26 - i * 0.03, yy - 0.12], [r, yy - 0.03], [r, yy + 0.04], [0.24 - i * 0.03, yy + 0.12]); } pr.push([0.1, 2.85], [0.12, 2.95], [0.34, 3.08], [0.46, 3.24], [0, 3.24]);
    B.mat('gold').revolve(pr, 18, { angle: 45 });
    for (let i = 0; i < 8; i++) { const a = i / 8 * TAU, c = cos(a), d = sin(a); B.sweep([[c * 0.36, 3.12, d * 0.36], [c * 0.72, 3.4, d * 0.72], [c * 0.66, 3.85, d * 0.66], [c * 0.42, 4.3 + 0.18 * (i % 2), d * 0.42]], [0.09, 0.1, 0.06, 0.004], { n: 6, sub: 3 }); }
    B.mat(['#ffdf90', 0.2, 0, 2.4]).push().t(0, 3.72, 0).revolve([[0, -0.52], [0.3, -0.44], [0.5, -0.2], [0.52, 0.06], [0.4, 0.4], [0.2, 0.72], [0.07, 0.98], [0, 1.1]], 18, { angle: 80 }).pop(); HD.tol = t0; B.pop(); };

  // rings of toothed brass with a little planet on each, round a small sun
  CB.orrery = function (B, y, s) { const t0 = HD.tol; HD.tol = 0.07; for (let i = 0; i < 3; i++) { const tilt = [0.35, -0.6, 1.05][i], R = (2.6 + i * 0.6) * s, m = i === 1 ? 'brass' : 'gold';
      B.spin(0, y, 0, sin(tilt), cos(tilt), 0, 0, [0.45, -0.32, 0.6][i]); B.push().t(0, y, 0).rz(tilt); B.mat(m).tube(R + 0.09 * s, R - 0.09 * s, 0.1 * s); B.push().torus(R, 0.055 * s, 48, 6).pop(); for (let q = 0; q < 36; q++) { const a = q / 36 * TAU; B.push().ry(a).t(R + 0.09 * s, 0, 0).box(0.09 * s, 0.07 * s, 0.13 * s, 0.015 * s).pop(); }
      B.push().t(R, 0, 0); B.mat([['#7ad0ff', '#ffb06a', '#d8c8ff'][i], 0.3, 0, 1.4]).sphere(0.24 * s); B.mat('gold').push().rz(0.4).torus(0.36 * s, 0.025 * s, 22, 5).pop(); B.pop(); B.pop(); B.nospin(); }
    B.mat(['#ffcf6a', 0.3, 0, 2.6]).push().t(0, y, 0).sphere(0.5 * s).pop(); B.mat('gold'); for (const [a, b] of [[0, 0], [PI / 2, 0], [PI / 2, PI / 2]]) B.push().t(0, y, 0).ry(b).rx(a).torus(0.6 * s, 0.03 * s, 28, 5).pop(); HD.tol = t0; };
  // the ring wall's plain cap stones: hardly rounded, there are many
  const ring0 = CB.stoneRing; CB.stoneRing = function (...a) { const t0 = HD.tol; HD.tol = 0.08; try { return ring0.apply(CB, a); } finally { HD.tol = t0; } };
  // cut jewels in gold claws, turning in a wave
  CB.halo = function (B, y, r, n, col) { B.spin(0, y, 0, 0, 1, 0, 0, 0.28); for (let i = 0; i < n; i++) { const a = i / n * TAU; B.push().t(cos(a) * r, y + sin(a * 3) * 0.35, sin(a) * r).ry(-a); B.mat([col, 0.2, 0, 2.4]).revolve([[0, -0.36], [0.17, -0.06], [0.2, 0.04], [0.12, 0.22], [0, 0.36]], 7, { angle: 10 }); B.mat('gold').push().t(0, -0.02, 0).torus(0.2, 0.022, 14, 4).pop(); for (let q = 0; q < 4; q++) { const b = q / 4 * TAU; B.sweep([[0, -0.44, 0], [cos(b) * 0.17, -0.24, sin(b) * 0.17], [cos(b) * 0.21, 0.03, sin(b) * 0.21]], [0.03, 0.02, 0.01], { n: 4, sub: 2 }); } B.pop(); } B.nospin(); };
})();
