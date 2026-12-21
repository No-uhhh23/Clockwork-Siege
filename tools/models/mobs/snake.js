// Giant Iron Snake: one long iron serpent on wheels. Lapped back plates over a furnace-lit body, brass veins down its flanks, chipped-off side
// armour, and a viper's skull with a gate-wide mouth, swept horns and a forked tongue of hot iron.
(B, K, HD) => {
  const u = K.u, y0 = u * 0.6, segL = u * 0.62, n = 10, { swingT } = window.__ksx, P = (x, y, z) => [x * u, y * u, z * u], R = (z) => u * 0.6 * (1 - Math.max(0, -z / segL) / 15), end = -9 * segL;
  // the body, thinning into a raised tail with a thorned tip
  B.mat(K.dark); { const pts = []; for (let i = 0; i <= 10; i++) pts.push([0, y0, u * 0.3 - (u * 0.3 - end) * i / 10]); B.sweep([...pts, [0, y0 + u * 0.03, end - u * 0.4], [0, y0 + u * 0.2, end - u * 0.85], [0, y0 + u * 0.5, end - u * 1.12]], (t) => { const s = t * 12; return s < 9.5 ? R(u * 0.3 - (u * 0.3 - end) * s / 10) * 0.92 : u * [0.3, 0.215, 0.13, 0.06][Math.min(3, Math.round((s - 9.5) / 0.83))]; }, { sub: 2, n: 22 }); }
  B.mat(K.spike); K.horn([0, y0 + u * 0.46, end - u * 1.1], [0, 1, -0.55], u * 0.42, u * 0.075, 0.35, [0, 0, 1]);
  B.mat(K.iron); for (let j = 0; j < 3; j++) { const k = 1 - j * 0.26, y = y0 + u * [0.02, 0.09, 0.25][j], z = end - u * [0.45, 0.7, 0.92][j]; B.push().t(0, y, z).rx(Math.PI / 2 + [0.1, 0.4, 0.7][j]).torus(u * 0.235 * k, u * 0.05 * k).pop(); }
  for (let i = 0; i < n; i++) {
    const z = -i * segL, r = R(z);
    B.mat(K.fire); B.push().t(0, y0, z - segL * 0.5).rx(Math.PI / 2); B.revolve([[r * 0.94, -segL * 0.09], [r * 0.94, segL * 0.09]], 10, { open: true, wear: 0 }); B.pop();
    B.mat(i % 2 ? K.dark : K.iron); K.tergite(z - segL * 0.03, y0, r, segL * 0.98, { az: [-128, 128], flare: 0.13, peak: 0.16, t: r * 0.075, nv: 2 });
    B.mat(K.spike); for (const sx of [-1, 1]) K.horn([sx * r * 0.72, y0 + r * 0.78, z - segL * 0.12], [sx * 0.8, 1, -0.4], r * 0.5, r * 0.115, 0.4);
  }
  // brass veins: a pair of pipes winding down each flank
  for (const sx of [-1, 1]) for (const q of [0, 1]) { const pts = []; for (let i = 0; i <= 18; i++) { const z = u * 0.15 + (end - u * 0.1) * i / 18, a = 1.72 + q * 0.2 + Math.sin(i * 1.05 + q * 2.4) * 0.1, r = R(z) * 1.17; pts.push([sx * Math.sin(a) * r, y0 + Math.cos(a) * r, z]); } B.mat(K.brass); B.sweep(pts, (t) => u * (q ? 0.028 : 0.042) * (1 - t * 0.4), { sub: 2, n: 7 }); }
  // the armour that chips off: flank plates, the crested spine, the brow
  for (let i = 1; i < 9; i++) { const z = -i * segL, r = R(z); B.setPart(i < 5 ? 0 : 1); B.mat(K.plate); for (const s of [-1, 1]) K.tergite(z, y0, r, segL * 0.84, { az: s > 0 ? [42, 98] : [-98, -42], out: 0.15, flare: 0.1, lobe: 0.18, t: r * 0.08, rivets: 2, rr: r * 0.05 }); }
  B.setPart(2); for (let i = 0; i < 9; i++) { const z = -i * segL - segL * 0.1, r = R(z); B.mat(K.rust); K.tergite(z, y0, r, segL * 0.86, { az: [-27, 27], out: 0.13, flare: 0.12, peak: 0.3, t: r * 0.08 }); if (i !== 1) { B.mat(K.spike); K.horn([0, y0 + r * 1.2, z - segL * 0.05], [0, 1, -0.5], r * 0.72, r * 0.13, 0.4); } }
  B.setPart(3); B.mat(K.rust); B.shell(P(0, 0.72, 0.62), P(0.54, 0.5, 0.72), -40, 40, -8, 52, u * 0.05, { out: u * 0.055, rim: 0.8, rivets: [4, 3], riv: K.brass, rr: u * 0.034 }); B.setPart(-1);
  K.wheels(n, segL, u * 0.6, 5, u * 0.3, 0.92, { bolts: 3 });
  // the skull and the dropped jaw
  B.mat(K.plate); B.sculpt([
    { b: [P(0, 0.74, 0.42), P(0.57, 0.47, 0.6)], m: K.plate },
    { q: [P(0, 0.8, 1.0), P(0.38, 0.19, 0.46), u * 0.17, [0.14, 0, 0]], k: u * 0.2, m: K.plate },
    { b: [P(0, 0.76, 1.42), P(0.32, 0.16, 0.15)], k: u * 0.1, m: K.plate },
    { b: [P(0.4, 0.66, 0.36), P(0.25, 0.33, 0.42), [0, 0.2, 0]], mir: true, k: u * 0.14, m: K.iron },
    { b: [P(0.31, 1.03, 0.78), P(0.13, 0.085, 0.34), [0.28, 0.12, -0.35]], mir: true, k: u * 0.07 },
    { b: [P(0.15, 0.88, 1.5), P(0.05, 0.045, 0.1)], mir: true, cut: true, k: u * 0.03, m: K.dark },
    { q: [P(0, 0.5, 1.12), P(0.31, 0.14, 0.62), u * 0.1, [0.06, 0, 0]], cut: true, k: u * 0.04, m: K.gum.slice(0, 3).concat(0.2) },
  ], { cell: u * 0.062 });
  B.mat(K.iron); B.sculpt([{ q: [P(0, 0.31, 0.92), P(0.33, 0.085, 0.5), u * 0.08, [0.12, 0, 0]], m: K.iron }, { b: [P(0, 0.26, 1.33), P(0.27, 0.1, 0.17)], k: u * 0.08, m: K.iron }, { b: [P(0.36, 0.44, 0.5), P(0.13, 0.24, 0.24)], mir: true, k: u * 0.1, m: K.iron }, { b: [P(0, 0.44, 1.0), P(0.22, 0.08, 0.44)], cut: true, k: u * 0.05, m: K.gum.slice(0, 3).concat(0.2) }], { cell: u * 0.066 });
  B.mat(K.fire); B.push().t(0, y0 - u * 0.09, u * 0.78).rx(Math.PI / 2).s(1.2, 1, 0.62); B.revolve([[u * 0.25, -u * 0.1], [u * 0.17, u * 0.06], [0, u * 0.12]], 14, { open: true, wear: 0 }); B.pop();
  // fangs: two sabres in front, the rest a row down each side
  B.mat(K.bone); for (const s of [-1, 1]) {
    K.horn(P(s * 0.21, 0.68, 1.4), [s * 0.1, -1, 0.3], u * 0.42, u * 0.062, 0.35);
    for (let i = 0; i < 5; i++) K.horn(P(s * (0.32 + i * 0.012), 0.63 - i * 0.004, 1.25 - i * 0.13), [s * 0.12, -1, 0.1], u * (0.2 - i * 0.015), u * 0.036, 0.25);
    K.horn(P(s * 0.17, 0.3, 1.41), [s * 0.1, 1, 0.2], u * 0.27, u * 0.045, 0.3); for (let i = 0; i < 4; i++) K.horn(P(s * 0.28, 0.33 + i * 0.016, 1.26 - i * 0.14), [s * 0.12, 1, 0.1], u * 0.16, u * 0.032, 0.25);
  }
  swingT(B, 0, y0 - u * 0.1, u * 0.9, 0, 1, 0, 0.12, 3.1, 0); B.mat(['#a01c10', 0.45, 0.1, 0.2]); B.sweep([P(0, 0.44, 0.9), P(0, 0.47, 1.3), P(0, 0.42, 1.62)], [u * 0.05, u * 0.045, u * 0.035], { sub: 3, flat: [1.5, 0.6] }); for (const s of [-1, 1]) B.sweep([P(0, 0.43, 1.58), P(s * 0.05, 0.42, 1.74), P(s * 0.15, 0.5, 1.92)], [u * 0.032, u * 0.024, u * 0.004], { sub: 3, n: 6 }); B.nospin();
  K.lens(u * 0.425, y0 + u * 0.34, u * 0.86, u * 0.095, [0.8, 0.3, 0.6], { lid: 0.45, lidM: K.rust });
  // horns: a great pair swept back, thorns down the cheeks
  for (const s of [-1, 1]) {
    B.mat(K.spike); B.sweep([P(s * 0.34, 1.02, 0.42), P(s * 0.5, 1.28, 0.2), P(s * 0.66, 1.46, -0.16), P(s * 0.7, 1.72, -0.48)], [u * 0.12, u * 0.1, u * 0.065, u * 0.006], { sub: 4, wear: 0.3 }); B.mat(K.brass); B.push().t(...P(s * 0.37, 1.08, 0.38)).rx(-0.6).rz(-s * 0.5).torus(u * 0.115, u * 0.03).pop();
    B.mat(K.spike); for (let i = 0; i < 3; i++) K.horn(P(s * 0.6, 0.86 - i * 0.17, 0.2 + i * 0.04), [s, 0.25 - i * 0.2, -0.9], u * (0.36 - i * 0.05), u * 0.062, 0.3);
  }
  // warding ropes with their tags, the spring's green gear above the tail, war banners
  for (const i of [3, 6]) { const r = R(-i * segL) * 1.3; B.mat(K.rope); K.ropeBand(0, y0, -(i + 0.52) * segL, r, r); for (const s of [-1, 1]) K.tags(s * r * 1.02, y0 + u * 0.1, -(i + 0.52) * segL, 1, 0, u * 0.4); }
  K.regen(0, y0 + u * 0.06, end - u * 0.62, u * 0.31);
  K.banner(u * 0.2, y0 + u * 0.5, -segL * 2.2, u * 1.6, u * 0.55).banner(-u * 0.2, y0 + u * 0.48, -segL * 2.6, u * 1.3, u * 0.45);
  return { key: [0, y0 + u * 0.55, -segL * 1.0], ks: u * 0.5, center: y0, ward: 1, plates: 1, regen: 1, box: [0, y0, -segL * 3.5, u * 0.62, u * 0.55, segL * 5] };
}
