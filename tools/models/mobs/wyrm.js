// Rotary Wyrm: a sky-dragon under two rotors. A long horned skull with a fire in its jaws, a body of lapped scale rings that sway one after
// another over a glowing core, webbed fins, small claws and a spinning gear-blade for a tail.
(B, K, HD) => {
  const u = K.u * 0.9, segL = u * 0.55, n = 8, { swingT } = window.__ksx, Y = (i) => -Math.sin(i / (n - 1) * Math.PI * 0.9) * u * 0.7, R = (i) => u * 0.42 * (1 - i / (n - 1) * 0.55);
  for (let i = 0; i < n; i++) {
    const z = -i * segL, y = Y(i), r = R(i), pitch = -Math.atan2(Y(Math.max(0, i - 0.5)) - Y(i + 0.5), segL * (i ? 1 : 0.5));
    swingT(B, 0, y, z + segL * 0.5, 0, 1, 0.3, 0.04 + i * 0.02, 2.0, 0);
    B.push().t(0, y, z).rx(pitch);
    B.mat(K.dark); B.push().s(0.84, 0.84, (segL * 0.86) / r).sphere(r).pop();
    B.mat(K.fire); B.push().t(0, 0, segL * 0.36).rx(Math.PI / 2).torus(r * 0.79, r * 0.05).pop();
    // two lapped rings of scale: the front one bites over the back one, and both over the next segment
    const o = { rim: 0.7, rivets: i < 5 ? [4, 2] : null, riv: K.brass, rr: r * 0.06 };
    B.mat(i % 2 ? K.iron : K.rust); B.shell([0, 0, -segL * 0.02], [r * 0.95, r * 0.95, segL * 0.92], -118, 118, -46, 12, r * 0.09, { ...o, out: r * 0.02, edge: (v) => 0.05 * Math.sin(v * Math.PI) });
    B.mat(i % 2 ? K.rust : K.plate); B.shell([0, 0, segL * 0.12], [r * 0.99, r * 0.99, segL * 0.72], -104, 104, -30, 30, r * 0.09, { ...o, out: r * 0.07, rivets: null });
    B.mat(K.bone); for (const zz of [0.2, -0.14]) B.shell([0, 0, segL * zz], [r * 0.93, r * 0.93, segL * 0.7], 124, 236, -24, 18, r * 0.07, { rim: 0.4, out: r * 0.02 });
    // the ridge: a tall raked fin and a small one
    B.mat(K.spike); K.horn([0, r * 1.0, segL * 0.12], [0, 1, -0.5], r * 0.85, r * 0.13, 0.4); if (i < 5) K.horn([0, r * 0.95, -segL * 0.28], [0, 1, -0.7], r * 0.5, r * 0.09, 0.4);
    B.pop();
    if (i > 0 && i < 5) for (const sx of [-1, 1]) {   // webbed fins on three quills
      const at = (a, v) => { const L = u * (0.66 - 0.2 * a) * (1 - 0.16 * Math.abs(Math.sin(a * Math.PI * 2)) * v), an = 0.25 + a * 0.85; return [sx * (r * 0.8 + Math.cos(an) * L * v), y - r * 0.12 - u * 0.12 * v * v + u * 0.06 * Math.sin(v * 3), z + segL * (0.22 - a * 0.5) - Math.sin(an) * L * v]; };
      B.mat(K.clothD); B.sheet(8, 4, at, { col: (k) => Math.floor(k / 9) === 4 ? K.cloth : null }); B.mat(K.iron); for (const a of [0, 0.5, 1]) B.sweep([at(a, 0), at(a, 0.5), at(a, 1.08)], [u * 0.032, u * 0.024, u * 0.006], { sub: 2, n: 6 });
    }
    if (i === 1 || i === 4) for (const sx of [-1, 1]) K.talon([sx * r * 0.7, y - r * 0.5, z], [sx * r * 0.95, y - r * 0.5 - u * 0.34, z + u * 0.12], u * 0.055, u * 0.17);
    if (i === n - 1) { B.mat(K.iron); for (const sx of [-1, 1]) B.sweep([[sx * r * 0.5, y + r * 0.2, z - segL * 0.2], [sx * r * 0.6, y + u * 0.12, z - segL * 0.45], [sx * u * 0.075, y + u * 0.25, z - segL * 0.6]], [r * 0.3, r * 0.25, r * 0.2], { sub: 3 }); }
    B.nospin();
  }
  // the gear-blade
  { const t = [0, Y(n - 1) + u * 0.25, -(n - 1) * segL - segL * 0.6]; B.spin(t[0], t[1], t[2], 1, 0, 0, 0, 6); B.mat(K.steel); B.push().t(...t).rz(Math.PI / 2).gear(u * 0.4, u * 0.31, 12, u * 0.055).pop(); B.mat(K.spike); for (let i = 0; i < 8; i++) { const a = i / 8 * Math.PI * 2, c = Math.cos(a), s = Math.sin(a); K.leaf([t[0], t[1] + c * u * 0.33, t[2] + s * u * 0.33], [0, c + s * 0.5, s - c * 0.5], [1, 0, 0], u * 0.27, u * 0.13, u * 0.035, 0, { k: 0.3, tip: -0.2 }); } B.mat(K.brass); B.push().t(...t).rz(Math.PI / 2).cyl(u * 0.09, u * 0.09, u * 0.2).pop(); B.nospin(); }
  // the skull
  B.mat(K.iron); B.sculpt([
    { b: [[0, u * 0.13, u * 0.42], [u * 0.37, u * 0.31, u * 0.46]], m: K.iron },
    { q: [[0, u * 0.13, u * 0.98], [u * 0.2, u * 0.105, u * 0.4], u * 0.1, [0.08, 0, 0]], k: u * 0.16, m: K.iron },
    { b: [[0, u * 0.17, u * 1.33], [u * 0.17, u * 0.12, u * 0.13]], k: u * 0.07, m: K.rust },
    { b: [[u * 0.1, u * 0.25, u * 1.33], [u * 0.06, u * 0.05, u * 0.09]], mir: true, k: u * 0.04, m: K.rust },
    { b: [[u * 0.2, u * 0.33, u * 0.66], [u * 0.12, u * 0.07, u * 0.26], [0.22, 0.2, -0.4]], mir: true, k: u * 0.07, m: K.rust },
    { b: [[u * 0.29, u * 0.02, u * 0.45], [u * 0.12, u * 0.17, u * 0.25]], mir: true, k: u * 0.08, m: K.rust },
  ], { cell: u * 0.058 });
  B.mat(K.dark); B.sculpt([{ q: [[0, -u * 0.27, u * 0.86], [u * 0.17, u * 0.06, u * 0.42], u * 0.055, [0.3, 0, 0]], m: K.dark }, { b: [[0, -u * 0.36, u * 1.2], [u * 0.14, u * 0.09, u * 0.12]], k: u * 0.07, m: K.rust }, { b: [[u * 0.22, -u * 0.1, u * 0.46], [u * 0.09, u * 0.16, u * 0.17]], mir: true, k: u * 0.09, m: K.dark }], { cell: u * 0.06 });
  B.mat(K.fire); B.push().t(0, -u * 0.08, u * 0.72).rx(0.16).box(u * 0.3, u * 0.13, u * 0.6, u * 0.06).pop(); for (const sx of [-1, 1]) K.ball(sx * u * 0.1, u * 0.265, u * 1.41, u * 0.026);
  B.mat(K.bone); for (const sx of [-1, 1]) { for (let i = 0; i < 7; i++) K.horn([sx * u * (0.13 + i * 0.012), u * 0.065, u * (1.33 - i * 0.105)], [sx * 0.1, -1, 0.1], u * (i === 0 ? 0.24 : i === 3 ? 0.17 : 0.12), u * 0.036, 0.15); for (let i = 0; i < 5; i++) K.horn([sx * u * (0.105 + i * 0.012), -u * (0.33 - i * 0.035), u * (1.2 - i * 0.12)], [sx * 0.1, 1, 0.1], u * (i === 0 ? 0.21 : 0.12), u * 0.034, 0.15); }
  K.lens(u * 0.255, u * 0.24, u * 0.74, u * 0.092, [0.85, 0.2, 0.6], { lid: 0.45 });
  B.mat(K.plate); for (let i = 0; i < 3; i++) B.shell([0, u * 0.11, u * (0.5 - i * 0.16)], [u * 0.36, u * 0.33, u * 0.36], -62, 62, -30, 32, u * 0.035, { out: u * (0.015 + i * 0.012), rim: 0.6, rivets: [4, 2], riv: K.brass, rr: u * 0.022 });
  // antlers, cheek spines, a mane of iron quills, long brass whiskers
  for (const sx of [-1, 1]) {
    B.mat(K.spike); B.sweep([[sx * u * 0.2, u * 0.36, u * 0.42], [sx * u * 0.32, u * 0.6, u * 0.22], [sx * u * 0.38, u * 0.74, -u * 0.1], [sx * u * 0.5, u * 1.0, -u * 0.3]], [u * 0.075, u * 0.06, u * 0.045, u * 0.005], { sub: 5, wear: 0.3 }); K.horn([sx * u * 0.34, u * 0.64, u * 0.14], [sx * 0.7, 0.9, 0.3], u * 0.26, u * 0.042, 0.35, [0, 1, 0]);
    K.horn([sx * u * 0.36, u * 0.0, u * 0.42], [sx, -0.2, -0.6], u * 0.38, u * 0.055, 0.3, [0, 1, 0]);
    for (let i = 0; i < 5; i++) { const a = 0.35 + i * 0.42; B.mat(i % 2 ? K.rust : K.dark); K.leaf([sx * Math.sin(a) * u * 0.34, u * 0.1 + Math.cos(a) * u * 0.32, u * 0.16], [sx * Math.sin(a) * 0.75, Math.cos(a) * 0.75, -1], [sx * Math.sin(a), Math.cos(a), 0], u * (0.55 - i * 0.04), u * 0.15, u * 0.035, 0.18, { k: 0.45, tip: -0.15 }); }
    B.mat(K.brass); B.sweep([[sx * u * 0.17, u * 0.12, u * 1.3], [sx * u * 0.42, u * 0.08, u * 1.35], [sx * u * 0.62, u * 0.2, u * 1.05], [sx * u * 0.72, u * 0.05, u * 0.65], [sx * u * 0.9, u * 0.16, u * 0.3]], [u * 0.034, u * 0.028, u * 0.022, u * 0.016, u * 0.004], { sub: 4, n: 7 });
  }
  // masts that stand on the spine, a saddle for the key
  K.prop(0, u * 0.75, -segL * 0.8, u * 0.95, 3, 28, { mast: 0.72 }).prop(0, u * 0.35, -segL * 4.0, u * 0.85, 3, -28, { mast: 0.98 });
  const foot = (z, y0, y1, r0, r1) => { B.mat(K.dark); B.push().t(0, 0, z); B.revolve(HD.fillet([[0, y0], [r0, y0], [r0 * 0.75, y0 + (y1 - y0) * 0.25], [r1, y0 + (y1 - y0) * 0.6], [r1 * 1.15, y1], [0, y1]], u * 0.02, 1), 14, {}); B.pop(); };
  foot(-segL * 0.8, -u * 0.05, u * 0.4, u * 0.17, u * 0.08); foot(-segL * 4, -u * 0.52, -u * 0.05, u * 0.15, u * 0.075); foot(-segL * 2, -u * 0.32, u * 0.4, u * 0.16, u * 0.085);
  B.mat(K.steel); for (const sx of [-1, 1]) K.seg([sx * u * 0.2, -u * 0.28, -segL * 2 + u * 0.12], [sx * u * 0.05, u * 0.3, -segL * 2], u * 0.024).seg([sx * u * 0.2, -u * 0.28, -segL * 2 - u * 0.12], [sx * u * 0.05, u * 0.3, -segL * 2], u * 0.024);
  return { key: [0, u * 0.4, -segL * 2], ks: u * 0.42, center: 0, box: [0, -u * 0.2, -segL * 3, u * 0.42, u * 0.45, segL * 4] };
}
