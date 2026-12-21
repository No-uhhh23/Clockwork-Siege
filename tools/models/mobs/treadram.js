// Tread-Ram: the classic siege ram. A riveted boiler hull with a cupola on its back, lapped hoops of plate over a glowing furnace, war treads
// under bent mudguards, and a banded iron beam that ends in a fluted steel point.
(B, K, HD) => {
  const u = K.u, L = u * 2.4, th = u * 0.62, hy = th + u * 0.55, z0 = -u * 0.15, X = u * 0.6, TAU = Math.PI * 2;
  for (const sx of [-1, 1]) K.tread(sx * X, L, th, u * 0.38, z0);
  B.mat(K.iron); B.push().t(0, th * 0.92, -u * 0.12).box(u * 0.86, u * 0.36, L * 0.82, u * 0.12).pop();
  // mudguards, bent down over both ends of the belts, on struts
  for (const sx of [-1, 1]) {
    B.mat(K.rust); B.sweep([[0.72, 0.56], [1.14, 0.45], [1.22, 0.12], [1.22, -0.16], [1.14, -0.45], [0.74, -0.56]].map(([y, z]) => [sx * X, th * y, z0 + L * z]), u * 0.225, { flat: [1, 0.16], n: 10, sub: 2, wear: 1 });
    B.mat(K.brass); for (const z of [-0.33, -0.11, 0.11, 0.33]) B.rivet([sx * u * 0.72, th * 1.25, z0 + z * L], [sx * u * 0.72, th * 2, z0 + z * L], u * 0.03);
    B.mat(K.dark); for (const z of [-0.3, 0.3]) B.sweep([[sx * u * 0.34, th * 1.0, z0 + z * L], [sx * u * 0.46, th * 1.34, z0 + z * L], [sx * u * 0.58, th * 1.24, z0 + z * L]], u * 0.045, { sub: 3 });
  }
  // the hull: boiler, a heavy brow, and a throat for the beam; the cupola grows out of its back
  const c = [0, hy, -u * 0.15], R = [u * 0.6, u * 0.48, u * 0.86];
  B.mat(K.iron); B.sculpt([
    { b: [c, R], m: K.iron },
    { b: [[0, hy + u * 0.04, u * 0.46], [u * 0.47, u * 0.39, u * 0.34]], k: u * 0.16, m: K.iron },
    { b: [[0, hy + u * 0.46, -u * 0.42], [u * 0.34, u * 0.32, u * 0.4]], k: u * 0.14, m: K.iron },
    { s: [[0, hy - u * 0.02, u * 0.5], [0, hy - u * 0.04, u * 0.92], u * 0.36, u * 0.32], k: u * 0.12, m: K.dark },
    { s: [[0, hy - u * 0.02, u * 0.75], [0, hy - u * 0.04, u * 1.1], u * 0.255, u * 0.255], cut: true, k: u * 0.03, m: K.dark },
    { b: [[u * 0.25, hy + u * 0.27, u * 0.58], [u * 0.19, u * 0.11, u * 0.2], [0.1, 0, -0.25]], mir: true, k: u * 0.09, m: K.iron },
  ], { cell: u * 0.09 });
  // hoops of bent plate with the furnace glowing between them
  const on = (az, el, h) => { const D = Math.PI / 180, n = [Math.sin(az * D) * Math.cos(el * D), Math.cos(az * D) * Math.cos(el * D), Math.sin(el * D)]; return n.map((v, i) => c[i] + v * (R[i] + h)); };
  B.mat(K.fire); for (const e of [-34.5, -1.5]) for (const sx of [-1, 1]) B.sweep([42, 62, 84, 106].map(a => on(sx * a, e, u * 0.02)), u * 0.036, { sub: 2, n: 5, wear: 0 });
  for (const [e0, e1, o, m] of [[-72, -36, 0.02, K.rust], [-33, -3, 0.035, K.iron], [0, 32, 0.05, K.rust]]) for (const sx of [-1, 1]) { const top = e1 < 0 ? 40 : 3; B.mat(m); B.shell(c, R, sx > 0 ? top : -108, sx > 0 ? 108 : -top, e0, e1, u * 0.052, { out: u * o, rim: 0.7, rivets: [4, 2], riv: K.brass, rr: u * 0.03 }); }
  // the cupola: a domed cap in two leaves round the key, and a slit of fire below it
  B.mat(K.fire); B.push().t(0, hy + u * 0.49, -u * 0.42).s(1, 0.3, 1.16).sphere(u * 0.352).pop();
  for (const sx of [-1, 1]) { B.mat(K.rust); B.shell([0, hy + u * 0.46, -u * 0.42], [u * 0.35, u * 0.34, u * 0.42], sx > 0 ? 5 : -72, sx > 0 ? 72 : -5, -62, 62, u * 0.045, { out: u * 0.02, rim: 0.7, rivets: [2, 3], riv: K.brass, rr: u * 0.026 }); }
  // thorns raked back along the shoulders
  B.mat(K.spike); for (const [az, el, s] of [[34, 22, 1], [66, 24, 0.85], [54, -14, 1.05], [84, -12, 0.85], [56, -46, 0.95]]) for (const sx of [-1, 1]) { const a = az * Math.PI / 180, e = el * Math.PI / 180, n = [sx * Math.sin(a) * Math.cos(e), Math.cos(a) * Math.cos(e), Math.sin(e)]; K.horn([0, 1, 2].map(i => c[i] + n[i] * (R[i] + u * 0.07)), [n[0] / R[0], n[1] / R[1], n[2] / R[2] - 0.45 / u], u * 0.3 * s, u * 0.07, 0.28); }
  // the beam on its two recoil pistons, strapped with iron
  B.mat(K.dark); B.sweep([[0, hy, u * 0.2], [0, hy - u * 0.03, u * 0.9], [0, hy - u * 0.05, u * 1.42]], [u * 0.235, u * 0.225, u * 0.215], { sub: 2 });
  for (const [z, r] of [[1.1, 0.26]]) { B.mat(K.rust); B.push().t(0, hy - u * 0.04, z * u).rx(Math.PI / 2).tube(u * r, u * 0.2, u * 0.1).pop(); B.mat(K.brass); for (let i = 0; i < 5; i++) { const a = i / 5 * TAU + 0.2; B.rivet([Math.cos(a) * u * r * 0.98, hy - u * 0.04 + Math.sin(a) * u * r * 0.98, z * u], [Math.cos(a) * u, hy - u * 0.04 + Math.sin(a) * u, z * u], u * 0.024); } }
  for (const sx of [-1, 1]) { const a = [sx * u * 0.31, hy - u * 0.25, u * 0.5], b = [sx * u * 0.25, hy - u * 0.2, u * 1.34], m = (f) => a.map((v, i) => v + (b[i] - v) * f); B.mat(K.brass); K.seg(a, m(0.55), u * 0.062); B.mat(K.steel); K.seg(m(0.5), b, u * 0.036); B.mat(K.dark); K.seg(m(0.52), m(0.6), u * 0.075); }
  // the head: a flared collar with a crown of thorns, then the point, its flutes turning round it
  const hz = hy - u * 0.05, turn = () => B.push().t(0, hz, u * 1.3).rx(Math.PI / 2);
  B.mat(K.iron); turn(); B.revolve(HD.fillet([[u * 0.2, -u * 0.04], [u * 0.29, 0], [u * 0.36, u * 0.12], [u * 0.36, u * 0.24], [u * 0.31, u * 0.33], [0, u * 0.33]], u * 0.03, 2), HD.sides(u * 0.36, 16, 30), { open: true, angle: 45 }); B.pop();
  B.mat(K.brass); B.push().t(0, hz, u * 1.635).rx(Math.PI / 2).torus(u * 0.292, u * 0.032).pop();
  B.mat(K.spike); for (let i = 0; i < 8; i++) { const a = i / 8 * TAU, n = [Math.cos(a), Math.sin(a), 0.35]; K.horn([n[0] * u * 0.34, hz + n[1] * u * 0.34, u * 1.47], n, u * 0.2, u * 0.052, 0.4, [0, 0, 1]); }
  B.mat(K.steel); { const rows = [], n = 20, N = 8; for (let j = 0; j <= N; j++) { const t = j / N, r = u * 0.285 * Math.pow(1 - t, 0.82) * (1 + 0.1 * Math.sin(t * Math.PI)); rows.push(Array.from({ length: n }, (_, i) => { const a = i / n * TAU, f = 1 - 0.11 * Math.pow(0.5 + 0.5 * Math.cos(4 * (a - t * 2.6)), 2) * Math.sin(Math.min(1, t * 6) * Math.PI / 2); return [Math.cos(a) * r * f, hz + Math.sin(a) * r * f, u * (1.62 + 0.5 * t)]; })); } B.surf(rows.reverse(), { close: true, open: true, angle: 70, wear: 0.4 }); }
  // brow: eyes under heavy lids, a guard of teeth round the throat
  K.lens(u * 0.235, hy + u * 0.325, u * 0.79, u * 0.1, [0.35, 0.12, 1], { lid: -0.55 });
  B.mat(K.bone); for (const sx of [-1, 1]) for (const [a, s] of [[0.5, 1], [0.95, 0.8]]) K.horn([sx * Math.cos(a) * u * 0.33, hy - u * 0.04 - Math.sin(a) * u * 0.33, u * 0.86], [sx * 0.5, -0.3, 1], u * 0.24 * s, u * 0.05, 0.5, [0, 1, 0]);
  // steam: two stacks out of the cupola, their feed pipes, the drive gears, the war banners
  K.stack(u * 0.2, hy + u * 0.6, -u * 0.6, u * 0.1, u * 0.6).stack(-u * 0.2, hy + u * 0.55, -u * 0.7, u * 0.08, u * 0.45);
  B.mat(K.brass); for (const sx of [-1, 1]) B.sweep([[sx * u * 0.5, hy - u * 0.05, -u * 0.72], [sx * u * 0.6, hy + u * 0.18, -u * 0.74], [sx * u * 0.46, hy + u * 0.46, -u * 0.72], [sx * u * 0.24, hy + u * 0.52, -u * 0.64]], u * 0.042, { sub: 3, n: 7 });
  K.gear(u * 0.7, hy - u * 0.04, -u * 0.5, u * 0.22, 'x', 8, u * 0.075).gear(-u * 0.7, hy - u * 0.04, -u * 0.5, u * 0.22, 'x', 8, u * 0.075);
  K.banner(-u * 0.45, hy + u * 0.1, -u * 0.86, u * 1.5, u * 0.5).banner(-u * 0.2, hy + u * 0.1, -u * 0.97, u * 1.25, u * 0.4);
  return { key: [u * 0.2, hy + u * 0.75, -u * 0.25], ks: u * 0.45, center: hy * 0.8, box: [0, hy - u * 0.1, -u * 0.1, u * 0.7, u * 0.5, L * 0.48] };
}
