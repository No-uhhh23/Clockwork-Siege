// Treaded Iron-Mace: a headless iron torso on war treads. A barrel chest in bent plate over a lamellar belly, a crater of fire and three stacks
// where the head should be, layered shoulder guards, and arms like cranes: one fist swings a mace, the other is a claw. Plates = parts 0-3.
(B, K, HD) => {
  const u = K.u, th = u * 0.6, L = u * 2.0, tY = th + u * 0.3, chY = tY + u * 0.75, om = K.om(u * 1.0), TAU = Math.PI * 2, D = Math.PI / 180, { swingD } = window.__ksx, S = (r, a, b) => HD.sides(r * u, a, b);
  for (const sx of [-1, 1]) K.tread(sx * u * 0.62, L, th, u * 0.4);
  // the carriage: a rounded hull between the belts, mudguards, a spiked glacis, a turntable the torso turns on
  B.mat(K.iron); B.sculpt([{ q: [[0, th * 0.95, 0], [u * 0.44, u * 0.22, u * 0.86], u * 0.14] }, { b: [[0, th * 1.05, 0], [u * 0.52, u * 0.3, u * 0.58]], k: u * 0.16 }], { cell: u * 0.085 });
  for (const sx of [-1, 1]) {
    B.mat(K.rust); B.sweep([[0.75, 0.57], [1.12, 0.46], [1.22, 0.14], [1.22, -0.14], [1.12, -0.46], [0.75, -0.57]].map(([y, z]) => [sx * u * 0.62, th * y, L * z]), u * 0.235, { flat: [1, 0.17], n: 14, sub: 3, wear: 1 });
    B.mat(K.brass); for (const z of [-0.36, -0.18, 0, 0.18, 0.36]) B.rivet([sx * u * 0.75, th * 1.25, z * L], [sx * u * 0.75, th * 2, z * L], u * 0.028);
    B.mat(K.dark); for (const z of [-0.28, 0.28]) B.sweep([[sx * u * 0.36, th * 1.05, z * L], [sx * u * 0.48, th * 1.34, z * L], [sx * u * 0.6, th * 1.25, z * L]], u * 0.045, { sub: 3 });
  }
  for (let i = -1; i <= 1; i++) { B.mat(K.spike); K.horn([i * u * 0.24, th * 0.95, u * 0.84], [i * 0.3, 0.25, 1], u * 0.3, u * 0.075, 0.25, [0, 1, 0]); }
  B.mat(K.dark); B.push().t(0, th * 1.4, 0); B.revolve(HD.fillet([[u * 0.3, -u * 0.14], [u * 0.56, -u * 0.1], [u * 0.56, 0], [u * 0.44, u * 0.06], [u * 0.36, u * 0.12], [u * 0.36, u * 0.3]], u * 0.03, 2), S(0.56, 20, 36), { open: true, angle: 45 }); B.pop();
  B.mat(K.brass); for (let i = 0; i < 14; i++) { const a = i / 14 * TAU; B.rivet([Math.cos(a) * u * 0.5, th * 1.4 + u * 0.03, Math.sin(a) * u * 0.5], [Math.cos(a) * u * 0.55, th * 3, Math.sin(a) * u * 0.55], u * 0.034); }
  // the torso in one skin: belly, barrel chest, chest muscles, shoulders, a collar round the crater
  const c = [0, chY, 0], R = [u * 0.74, u * 0.6, u * 0.57];
  B.mat(K.iron); B.sculpt([
    { b: [c, R], m: K.iron },
    { b: [[0, chY - u * 0.45, u * 0.0], [u * 0.47, u * 0.42, u * 0.4]], k: u * 0.2, m: K.iron },
    { b: [[u * 0.29, chY + u * 0.16, u * 0.34], [u * 0.34, u * 0.27, u * 0.24]], mir: true, k: u * 0.12, m: K.iron },
    { b: [[u * 0.62, chY + u * 0.28, 0], [u * 0.34, u * 0.27, u * 0.32]], mir: true, k: u * 0.16, m: K.iron },
    { s: [[0, chY + u * 0.42, u * 0.04], [0, chY + u * 0.62, u * 0.06], u * 0.4, u * 0.34], k: u * 0.12, m: K.dark },
    { s: [[0, chY + u * 0.62, u * 0.07], [0, chY + u * 0.9, u * 0.07], u * 0.27, u * 0.31], cut: true, k: u * 0.04, m: K.dark },
  ], { cell: u * 0.075 });
  // the crater: fire inside a collar of teeth
  B.mat(K.fire); B.push().t(0, chY + u * 0.64, u * 0.07).s(1, 0.35, 1).sphere(u * 0.27).pop();
  B.mat(K.iron); for (let i = 0; i < 9; i++) { const a = (i + 0.5) / 9 * TAU; K.horn([Math.cos(a) * u * 0.33, chY + u * 0.68, u * 0.07 + Math.sin(a) * u * 0.33], [Math.cos(a) * 0.7, 1, Math.sin(a) * 0.7], u * 0.25, u * 0.075, 0.45, [-Math.cos(a), 0, -Math.sin(a)]); }
  // a furnace grille in the belly, straps and lamellae round it
  K.grille(0, chY - u * 0.36, u * 0.45, u * 0.36, u * 0.24, 4, u * 0.05);
  for (let k = 0; k < 3; k++) for (const sx of [-1, 1]) { B.mat(k % 2 ? K.iron : K.rust); B.shell([0, chY - u * (0.28 + k * 0.17), 0], [u * (0.57 - k * 0.055), u * 0.24, u * (0.5 - k * 0.045)], sx > 0 ? 32 : -168, sx > 0 ? 168 : -32, -34, 26, u * 0.045, { axis: 'y', out: u * (0.035 - k * 0.012), rim: 0.7, rivets: [6, 2], riv: K.brass, rr: u * 0.024 }); }
  // embers down the seams, then the armour that breaks off: breast (3), sides (0), back halves (1), nape (2)
  const on = (az, el, h) => { const n = [Math.sin(az * D) * Math.cos(el * D), Math.sin(el * D), Math.cos(az * D) * Math.cos(el * D)]; return n.map((v, i) => c[i] + v * (R[i] + h)); };
  B.mat(K.fire); for (const a of [-118, 118, 180]) B.sweep([-20, 4, 28, 46].map(e => on(a, e, u * 0.015)), u * 0.032, { sub: 2, n: 5, wear: 0 });
  const pl = (az0, az1, e0, e1, o, riv) => { B.mat(K.plate); B.shell(c, R, Math.min(az0, az1), Math.max(az0, az1), e0, e1, u * 0.055, { axis: 'y', out: u * o, rim: 0.8, rivets: riv, riv: K.brass, rr: u * 0.034 }); };
  B.setPart(0); for (const sx of [-1, 1]) { pl(sx * 66, sx * 114, -26, 14, 0.035, [4, 3]); B.mat(K.spike); K.horn(on(sx * 90, -8, u * 0.08), [sx, 0.35, 0], u * 0.2, u * 0.065, 0.3); }
  B.setPart(1); for (const sx of [-1, 1]) pl(sx * 122, sx * 176, -26, 26, 0.03, [4, 4]);
  B.setPart(2); for (const sx of [-1, 1]) { pl(sx * 124, sx * 176, 30, 54, 0.04, [4, 2]); B.mat(K.spike); K.horn(on(sx * 140, 42, u * 0.08), [sx * 0.5, 1, -0.8], u * 0.26, u * 0.07, 0.3); }
  B.setPart(3); for (const sx of [-1, 1]) { B.mat(K.plate); B.shell([sx * u * 0.29, chY + u * 0.15, u * 0.33], [u * 0.35, u * 0.29, u * 0.26], -72, 72, -46, 52, u * 0.055, { axis: 'y', out: u * 0.02, rim: 0.8, rivets: [4, 3], riv: K.brass, rr: u * 0.034 }); }
  B.setPart(-1);
  K.stack(-u * 0.25, chY + u * 0.45, -u * 0.22, u * 0.1, u * 0.65).stack(u * 0.05, chY + u * 0.5, -u * 0.3, u * 0.11, u * 0.8).stack(u * 0.3, chY + u * 0.45, -u * 0.18, u * 0.09, u * 0.55);
  for (const sx of [-1, 1]) { B.mat(K.brass); B.sweep([[sx * u * 0.3, chY - u * 0.42, -u * 0.44], [sx * u * 0.42, chY - u * 0.1, -u * 0.64], [sx * u * 0.4, chY + u * 0.3, -u * 0.55], [sx * u * 0.28, chY + u * 0.5, -u * 0.3]], u * 0.045, { sub: 4 }); }
  K.gear(u * 0.74, chY - u * 0.3, -u * 0.12, u * 0.25, 'x', 10, u * 0.08);
  // arms: they swing with the march
  for (const sx of [-1, 1]) {
    swingD(B, sx * u * 0.85, chY + u * 0.2, 0, 1, 0, 0, 0.3, om, sx < 0);
    const sh = [sx * u * 0.85, chY + u * 0.2, 0], el = [sx * u * 1.0, chY - u * 0.35, u * 0.2], wr = [sx * u * 1.0, chY - u * 0.7, u * 0.6], at = (a, b, f, o = [0, 0, 0]) => a.map((v, i) => v + (b[i] - v) * f + o[i] * u);
    B.mat(K.dark); K.ball(...sh, u * 0.23);
    B.mat(K.iron); B.sweep([sh, at(sh, el, 0.45, [sx * 0.03, 0, 0.03]), el], [u * 0.19, u * 0.22, u * 0.14], { sub: 4 });
    B.mat(K.brass); B.push().t(...el).rz(Math.PI / 2); B.revolve(HD.fillet([[0, -u * 0.2], [u * 0.12, -u * 0.19], [u * 0.17, -u * 0.1], [u * 0.17, u * 0.1], [u * 0.12, u * 0.19], [0, u * 0.2]], u * 0.03, 1), S(0.17, 12, 20)); B.pop();
    B.mat(K.dark); B.sweep([el, at(el, wr, 0.5, [0, -0.02, 0]), wr], [u * 0.14, u * 0.17, u * 0.13], { sub: 3 });
    B.mat(K.rust); B.sweep([at(el, wr, 0.24), at(el, wr, 0.55, [0, -0.01, 0]), at(el, wr, 0.92)], [u * 0.18, u * 0.225, u * 0.175], { sub: 3, wear: 1 }); B.mat(K.brass); for (const f of [0.24, 0.92]) K.seg(at(el, wr, f - 0.04), at(el, wr, f + 0.05), u * 0.2);
    B.mat(K.spike); for (const f of [0.38, 0.58, 0.78]) K.horn(at(el, wr, f, [sx * 0.18, 0.05, 0]), [sx, 0.3, -0.3], u * 0.17, u * 0.05, 0.3);
    B.mat(K.steel); K.seg(at(sh, el, 0.35, [0, 0, -0.2]), at(el, wr, 0.2, [0, -0.16, -0.1]), u * 0.04);
    // shoulder guards: three laps, thorns on the top one
    for (let k = 2; k >= 0; k--) { B.mat(k % 2 ? K.iron : K.rust); B.push().t(sx * u * (0.8 + k * 0.045), chY + u * (0.27 - k * 0.12), 0).rz(-sx * (0.3 + k * 0.22)); B.shell([0, 0, 0], [u * 0.37, u * 0.31, u * 0.39], -78, 78, -58, 58, u * 0.05, { rim: 0.8, rivets: [5, 2], riv: K.brass, rr: u * 0.03, out: -u * 0.012 * k }); B.pop(); }
    B.mat(K.spike); for (const [x, z, s] of [[0.1, 0, 1.15], [0.24, 0.16, 0.9], [0.24, -0.16, 0.9], [-0.04, 0.2, 0.85], [-0.04, -0.2, 0.85]]) K.horn([sx * u * (0.84 + x), chY + u * (0.6 - x * 0.75 - Math.abs(z) * 0.25), z * u], [sx * (0.35 + x * 2), 1, z], u * 0.28 * s, u * 0.075, 0.25, [sx, 0, 0]);
    if (sx > 0) {   // the mace: a fist round an iron-shod haft, a head the size of a cart
      const top = [u * 1.05, chY + u * 0.6, u * 1.2], but = at(wr, top, -0.22), hd = [u * 1.05, chY + u * 0.75, u * 1.25];
      B.mat(K.woodD); K.seg(but, top, u * 0.07); B.mat(K.iron); for (const f of [-0.2, 0.3, 0.62, 0.8]) K.seg(at(wr, top, f - 0.025), at(wr, top, f + 0.025), u * 0.09); B.mat(K.spike); K.horn(but, at(but, top, -0.3).map((v, i) => v - but[i]), u * 0.2, u * 0.07, 0);
      B.mat(K.iron); K.ball(...wr, u * 0.165, 1, 1, 1.1); B.mat(K.dark); for (let f = 0; f < 4; f++) { const p = at(wr, top, -0.06 + f * 0.055); B.sweep([[p[0] + u * 0.1, p[1], p[2] - u * 0.1], [p[0] + u * 0.15, p[1] + u * 0.03, p[2] + u * 0.05], [p[0], p[1] + u * 0.02, p[2] + u * 0.14], [p[0] - u * 0.11, p[1], p[2] + u * 0.05]], u * 0.045, { sub: 3, n: 7 }); }
      K.mace(...hd, u * 0.4, 14); B.mat(K.brass); for (const [rx, rz] of [[0, 0], [Math.PI / 2, 0]]) for (let i = 0; i < 8; i++) { const a = (i + 0.5) / 8 * TAU, n = rx ? [Math.cos(a), Math.sin(a), 0] : [Math.cos(a), 0, Math.sin(a)]; B.rivet(hd.map((v, j) => v + n[j] * u * 0.42), hd.map((v, j) => v + n[j] * u), u * 0.032); }
    } else {   // the claw: three hooked talons and a thumb on a knuckled palm
      B.mat(K.iron); K.ball(wr[0], wr[1] - u * 0.02, wr[2] + u * 0.06, u * 0.17, 1.15, 0.85, 1.1);
      for (const [f, dy] of [[-1, 0.03], [0, 0.07], [1, 0.03]]) { const p = [wr[0] + f * u * 0.12, wr[1] + dy * u, wr[2] + u * 0.16]; B.mat(K.brass); K.ball(...p, u * 0.065); B.mat(K.steel); B.sweep([p, [p[0] + f * u * 0.06, p[1] + u * 0.06, p[2] + u * 0.2], [p[0] + f * u * 0.06, p[1] - u * 0.04, p[2] + u * 0.38], [p[0] + f * u * 0.02, p[1] - u * 0.2, p[2] + u * 0.45]], [u * 0.06, u * 0.06, u * 0.042, u * 0.005], { sub: 3 }); }
      B.mat(K.steel); B.sweep([[wr[0] + u * 0.12, wr[1] - u * 0.1, wr[2] + u * 0.08], [wr[0] + u * 0.14, wr[1] - u * 0.24, wr[2] + u * 0.2], [wr[0] + u * 0.06, wr[1] - u * 0.27, wr[2] + u * 0.38]], [u * 0.06, u * 0.05, u * 0.005], { sub: 3 });
    }
    B.nospin();
  }
  K.banner(-u * 0.5, chY + u * 0.1, -u * 0.62, u * 1.4, u * 0.45, K.clothD);
  return { key: [0, chY + u * 0.4, -u * 0.55], ks: u * 0.5, keyTilt: -0.7, center: tY, plates: true, box: [0, chY - u * 0.25, 0, u * 0.7, u * 0.7, u * 0.6] };
}
