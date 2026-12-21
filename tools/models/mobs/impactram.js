// Heavy Impact Ram: a bull of riveted iron whose whole head is a spiked piston drum. High shoulders, tucked belly, haunches like boilers,
// swept horns on the brow; its back and flanks are bent plates that chip off (parts 0-3, as V6.2's mobPlates).
(B, K, HD) => {
  const u = K.u, lg = u * 0.85, by = lg + u * 0.45, bl = u * 2.2, om = K.om(lg * 1.2), TAU = Math.PI * 2, { swingT } = window.__ksx;
  for (const [sx, z, ph] of [[1, bl * 0.28, 0], [-1, bl * 0.28, 1], [1, -bl * 0.3, 1], [-1, -bl * 0.3, 0]]) K.bigLeg([sx * u * 0.5, by - u * 0.1, z], [sx * u * 0.56, by * 0.48, z - u * 0.08], [sx * u * 0.56, 0, z + u * 0.04], u * 0.18, om, ph);
  // the body in one skin: chest, shoulder hump, waist, rump, and a neck that swallows the drum's collar
  const c = [0, by + u * 0.08, u * 0.02], R = [u * 0.66, u * 0.62, u * 1.12];
  B.mat(K.iron); B.sculpt([
    { b: [[0, by + u * 0.12, bl * 0.2], [u * 0.64, u * 0.64, u * 0.62]], m: K.iron },
    { b: [[0, by + u * 0.04, -bl * 0.08], [u * 0.54, u * 0.5, u * 0.7]], k: u * 0.24, m: K.iron },
    { b: [[0, by + u * 0.08, -bl * 0.3], [u * 0.58, u * 0.54, u * 0.52]], k: u * 0.24, m: K.iron },
    { b: [[0, by + u * 0.5, bl * 0.17], [u * 0.42, u * 0.32, u * 0.5]], k: u * 0.24, m: K.iron },
    { b: [[0, by - u * 0.26, 0], [u * 0.36, u * 0.26, u * 0.8]], k: u * 0.16, m: K.dark },
    { s: [[0, by + u * 0.14, bl * 0.36], [0, by + u * 0.15, bl * 0.47], u * 0.5, u * 0.47], k: u * 0.14, m: K.dark },
    { b: [[u * 0.3, by + u * 0.52, bl * 0.41], [u * 0.2, u * 0.13, u * 0.2], [0.2, 0, -0.35]], mir: true, k: u * 0.12, m: K.iron },
  ], { cell: u * 0.088 });
  // embers in the seams between the plates
  const D = Math.PI / 180, on = (az, el, h) => { const n = [Math.sin(az * D) * Math.cos(el * D), Math.cos(az * D) * Math.cos(el * D), Math.sin(el * D)]; return n.map((v, i) => c[i] + v * (R[i] + h)); };
  B.mat(K.fire); for (const sx of [-1, 1]) { B.sweep([-46, -24, 0, 24].map(e => on(sx * 47, e, u * 0.012)), u * 0.035, { sub: 2, n: 5, wear: 0 }); B.sweep([50, 66, 84, 98].map(a => on(sx * a, 0, u * 0.012)), u * 0.032, { sub: 2, n: 5, wear: 0 }); }
  // the armour: flanks fore and aft, the saddle in three laps, the brow. Each group breaks off on its own
  const pl = (az0, az1, e0, e1, o, riv) => { B.mat(K.plate); B.shell(c, R, Math.min(az0, az1), Math.max(az0, az1), e0, e1, u * 0.055, { out: u * o, rim: 0.8, rivets: riv, riv: K.brass, rr: u * 0.036 }); };
  B.setPart(0); for (const sx of [-1, 1]) { pl(sx * 51, sx * 104, 3, 40, 0.035, [4, 3]); B.mat(K.spike); K.horn(on(sx * 62, 20, u * 0.09), [sx, 0.5, -0.3], u * 0.24, u * 0.07, 0.3); }
  B.setPart(1); for (const sx of [-1, 1]) { pl(sx * 51, sx * 104, -52, -3, 0.035, [4, 3]); B.mat(K.spike); K.horn(on(sx * 62, -28, u * 0.09), [sx, 0.5, -0.4], u * 0.24, u * 0.07, 0.3); }
  B.setPart(2); for (const [e0, e1, o] of [[-56, -27, 0.03], [-30, 0, 0.055]]) pl(-43, 43, e0, e1, o, [6, 2]); B.mat(K.spike); for (const [a, e] of [[-24, -40], [24, -40], [30, -16], [-30, -16]]) K.horn(on(a, e, u * 0.1), [a / 40, 1, -0.55], u * 0.26, u * 0.07, 0.3);
  B.setPart(3); B.mat(K.plate); B.shell([0, by + u * 0.42, bl * 0.19], [u * 0.47, u * 0.44, u * 0.62], -72, 72, -28, 52, u * 0.06, { out: u * 0.02, rim: 0.8, rivets: [7, 3], riv: K.brass, rr: u * 0.036 });
  B.setPart(-1);
  // the drum: a collar, a steel barrel with raised bands, and a dished anvil face set with thorns
  const hz = bl * 0.5, hy = by + u * 0.15, S = (r, a, b) => HD.sides(r * u, a, b);
  B.mat(K.fire); B.push().t(0, hy, hz + u * 0.02).rx(Math.PI / 2).cyl(u * 0.49, u * 0.49, u * 0.08).pop();
  B.mat(K.iron); B.push().t(0, hy, hz).rx(Math.PI / 2); B.revolve(HD.fillet([[u * 0.3, u * 0.05], [u * 0.54, u * 0.06], [u * 0.545, u * 0.3], [u * 0.57, u * 0.55], [u * 0.585, u * 0.74], [u * 0.3, u * 0.75]], u * 0.04, 2), S(0.6, 24, 40), { open: true, angle: 45 }); B.pop();
  B.mat(K.dark); for (const [z, r] of [[0.14, 0.6], [0.4, 0.615]]) B.push().t(0, hy, hz + z * u).rx(Math.PI / 2).tube(u * r, u * 0.52, u * 0.1).pop();
  B.mat(K.brass); for (const [z, r] of [[0.14, 0.6], [0.4, 0.615]]) for (let i = 0; i < 9; i++) { const a = (i + 0.5) / 9 * TAU, C = [Math.cos(a), Math.sin(a)]; B.rivet([C[0] * u * r * 0.99, hy + C[1] * u * r * 0.99, hz + z * u], [C[0] * u * 2, hy + C[1] * u * 2, hz + z * u], u * 0.032); }
  B.mat(K.steel); B.push().t(0, hy, hz).rx(Math.PI / 2); B.revolve(HD.fillet([[u * 0.5, u * 0.62], [u * 0.65, u * 0.64], [u * 0.68, u * 0.74], [u * 0.66, u * 0.9], [u * 0.58, u * 0.94], [u * 0.5, u * 0.86], [u * 0.2, u * 0.84], [u * 0.17, u * 0.93], [0, u * 0.96]], u * 0.03, 2), S(0.66, 24, 44), { open: true, angle: 45 }); B.pop();
  B.mat(K.dark); B.push().t(0, hy, hz + u * 0.855).rx(Math.PI / 2).torus(u * 0.2, u * 0.03).pop();
  B.mat(K.spike); K.horn([0, hy, hz + u * 0.92], [0, 0, 1], u * 0.3, u * 0.1, 0); for (let i = 0; i < 8; i++) { const a = (i + 0.5) / 8 * TAU, C = [Math.cos(a), Math.sin(a)]; K.horn([C[0] * u * 0.36, hy + C[1] * u * 0.36, hz + u * 0.84], [C[0] * 0.18, C[1] * 0.18, 1], u * 0.26, u * 0.075, 0); } for (let i = 0; i < 10; i++) { const a = i / 10 * TAU, C = [Math.cos(a), Math.sin(a)]; K.horn([C[0] * u * 0.64, hy + C[1] * u * 0.64, hz + u * 0.8], [C[0], C[1], 0.7], u * 0.17, u * 0.055, 0.3, [0, 0, 1]); }
  // the pistons that throw it
  for (const sx of [-1, 1]) for (const dy of [-0.5]) { const a = [sx * u * 0.36, by - u * 0.32, bl * 0.2], b = [sx * u * 0.42, hy + dy * u, hz + u * 0.5], m = (f) => a.map((v, i) => v + (b[i] - v) * f); B.mat(K.brass); K.seg(a, m(0.6), u * 0.1); B.mat(K.steel); K.seg(m(0.55), b, u * 0.06); B.mat(K.dark); K.seg(m(0.56), m(0.64), u * 0.12); K.ball(...b, u * 0.085); }
  // brow: eyes over the drum, and a bull's horns
  K.lens(u * 0.33, by + u * 0.63, bl * 0.505, u * 0.105, [0.4, 0.15, 1], { lid: -0.45 });
  for (const sx of [-1, 1]) { B.mat(K.brass); K.ball(sx * u * 0.52, by + u * 0.6, bl * 0.34, u * 0.14); B.mat(K.bone); B.sweep([[0.5, 0.6, 0.74], [0.82, 0.68, 0.76], [1.02, 0.84, 0.98], [0.98, 1.06, 1.26]].map(p => [sx * p[0] * u, by + p[1] * u, p[2] * u]), [u * 0.125, u * 0.115, u * 0.08, u * 0.01], { sub: 4 }); B.mat(K.dark); K.seg([sx * u * 0.66, by + u * 0.628, u * 0.745], [sx * u * 0.72, by + u * 0.646, u * 0.75], u * 0.135); }
  // steam and drive
  K.gear(u * 0.66, by + u * 0.36, -bl * 0.4, u * 0.28, 'x', 10, u * 0.09).gear(-u * 0.66, by + u * 0.36, -bl * 0.4, u * 0.28, 'x', 10, u * 0.09);
  for (const sx of [-1, 1]) K.stack(sx * u * 0.4, by + u * 0.42, -bl * 0.17, u * 0.09, u * 0.55);
  swingT(B, 0, by + u * 0.3, -bl * 0.52, 0, 1, 0, 0.3, 2.0, 0);
  B.mat(K.dark); B.sweep([[0, by + u * 0.3, -bl * 0.48], [0, by + u * 0.3, -bl * 0.58], [0, by - u * 0.05, -bl * 0.64], [0, by - u * 0.4, -bl * 0.62]], [u * 0.08, u * 0.06, u * 0.045, u * 0.04], { sub: 4 }); B.push().t(0, by - u * 0.46, -bl * 0.62); K.mace(0, 0, 0, u * 0.12, 6); B.pop(); B.nospin();
  return { key: [0, by + u * 0.75, -bl * 0.1], ks: u * 0.5, center: by, plates: true, box: [0, by + u * 0.1, 0, u * 0.65, u * 0.6, bl * 0.5] };
}
