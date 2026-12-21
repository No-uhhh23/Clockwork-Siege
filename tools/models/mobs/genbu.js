// Genbu, the Black Tortoise: a tortoise the size of a house. Black scutes over a furnace that glows in the seams, a bed of thorns, a two-roofed
// shrine with swept eaves on its back, a living serpent for a tail, and a horned dragon-turtle skull with whiskers (the head tucks).
(B, K, HD) => {
  const u = K.u, by = u * 0.62, om = K.om(u * 0.9), { swingW, swingT } = window.__ksx, cy = by * 0.86, TAU = Math.PI * 2;
  const skin = ['#2a2628', 0.45, 0.7, 0], black = ['#1e1a1c', 0.4, 0.75, 0], plateM = ['#302b2e', 0.36, 0.85, 0], M2 = ['#1c1716', 0.4, 0.3, 0], GD = ['#b98f3c', 0.28, 1, 0.05], RED = ['#8a2a1e', 0.5, 0, 0], SEAM = ['#8a2408', 0.7, 0, 0.55], STONE = ['#6a645a', 0.9, 0, 0];
  for (const [sx, sz, ph] of [[1, 1, 0], [-1, 1, 1], [1, -1, 1], [-1, -1, 0]]) K.stump([sx * u * 0.56, by * 0.84, sz * u * 0.53], [sx * u * 0.82, 0, sz * u * 0.64], u * 0.2, om, ph, 0.22, { skin, claws: 5, clawL: 0.62, knee: 0.35, clawM: K.spike });
  B.mat(K.dark); K.ball(0, by * 0.8, 0, 1, u * 0.84, u * 0.24, u * 0.96);
  K.tortoise([0, cy, 0], [u * 0.88, u * 0.5, u * 0.98], { rim: 26, t: u * 0.045, peak: 2.3, flare: 0.11, gap: 0.02, base: SEAM, parts: true, mat: (k, i) => k === 'v' ? plateM : k === 'm' ? (i % 2 ? skin : K.rust) : i % 2 ? K.rust : plateM,
    horn: (k, i) => k === 'c' ? [u * 0.34, u * 0.066] : k === 'v' ? (i === 0 || i === 4 ? [u * 0.34, u * 0.066] : null) : (i > 1 && i < 25 && i !== 13 && i !== 12 && i !== 14) ? [u * 0.17, u * 0.042] : null });
  // the thorn bed between the great scutes
  B.mat(K.spike); for (let i = 0; i < 10; i++) { const a = (i + 0.5) / 10 * TAU, e = 0.5, n = [Math.sin(a) * Math.cos(e), Math.sin(e), Math.cos(a) * Math.cos(e)]; K.horn([n[0] * u * 0.9, cy + n[1] * u * 0.52, n[2] * u * 1.0], [n[0], n[1] * 1.6, n[2] - 0.2], u * (0.17 + (i % 3) * 0.04), u * 0.04, 0.25); }
  // the shrine: a stepped stone base, red posts and rails, a lit hall, two roofs with swept eaves
  const sy = cy + u * 0.48, z0 = -u * 0.05;
  B.push().t(0, 0, z0);
  B.mat(STONE); B.push().t(0, sy - u * 0.02, 0).box(u * 0.7, u * 0.12, u * 0.7, u * 0.025).pop(); B.push().t(0, sy + u * 0.06, 0).box(u * 0.58, u * 0.07, u * 0.58, u * 0.018).pop();
  B.mat(RED); for (const sx of [-1, 1]) for (const sz of [-1, 1]) { K.seg([sx * u * 0.21, sy + u * 0.08, sz * u * 0.21], [sx * u * 0.21, sy + u * 0.4, sz * u * 0.21], u * 0.027); }
  for (const a of [0, 1, 2, 3]) { B.push().ry(a * Math.PI / 2); B.mat(RED); for (const y of [0.13, 0.36]) K.seg([-u * 0.23, sy + u * y, u * 0.21], [u * 0.23, sy + u * y, u * 0.21], u * 0.014); B.mat(K.woodD); for (const x of [-0.09, 0, 0.09]) K.seg([x * u, sy + u * 0.09, u * 0.158], [x * u, sy + u * 0.36, u * 0.158], u * 0.009); K.seg([-u * 0.15, sy + u * 0.24, u * 0.158], [u * 0.15, sy + u * 0.24, u * 0.158], u * 0.009); B.pop(); }
  B.mat(K.ember); B.push().t(0, sy + u * 0.23, 0).box(u * 0.3, u * 0.3, u * 0.3, u * 0.02).pop();
  const roof = (y, w, h, top) => {   // a square roof: hollow slopes, corners that sweep up, tiles ribbed along the slope
    const n = 9, rows = [], ring = (k, yy, lift) => { const a = []; for (let s = 0; s < 4; s++) for (let i = 0; i < n - 1; i++) { const f = i / (n - 1) * 2 - 1, q = [f, 1], c = Math.cos(s * Math.PI / 2), d = Math.sin(s * Math.PI / 2), l = lift * Math.pow(Math.abs(f), 3), e = 1 + 0.06 * l / (h || 1); a.push([(q[0] * c + q[1] * d) * w * k * e, yy + l, (q[1] * c - q[0] * d) * w * k * e]); } return a; };
    rows.push(ring(0.6, y + h * 0.05, 0), ring(0.98, y - h * 0.1, h * 0.5), ring(1, y, h * 0.55)); for (const f of [0.25, 0.5, 0.75, 1]) rows.push(ring(1 - (1 - top) * f, y + h * Math.pow(f, 1.6), h * 0.55 * Math.pow(1 - f, 2)));
    rows.push(ring(0.001, y + h, 0)); B.mat(M2); B.surf(rows, { close: true, open: false, angle: 40, wear: 0.8 });
    B.mat(GD); for (let s = 0; s < 4; s++) { B.push().ry(s * Math.PI / 2 + Math.PI / 4); const g = w * 1.4142, p = [1.04, 0.8, 0.55, 0.3, 0].map(q => { const f = (1 - q); const F = f / (1 - top); return F <= 1 ? [0, y + h * Math.pow(Math.max(0, F), 1.6) + h * 0.55 * Math.pow(Math.max(0, 1 - F), 2) + h * 0.05, q * g] : [0, y + h * 1.03, top * g]; }); p[4] = [0, y + h * 1.03, top * g]; B.sweep(p.slice(0, 4).concat([p[4]]), w * 0.032, { sub: 2, n: 6 }); K.ball(...p[0], w * 0.05); B.pop(); }
  };
  roof(sy + u * 0.4, u * 0.36, u * 0.17, 0.36);
  B.mat(RED); B.push().t(0, sy + u * 0.61, 0).box(u * 0.24, u * 0.13, u * 0.24, u * 0.015).pop(); B.mat(K.ember); for (const a of [0, 1, 2, 3]) B.push().ry(a * Math.PI / 2).t(0, sy + u * 0.61, u * 0.115).box(u * 0.13, u * 0.06, u * 0.02, u * 0.008).pop();
  roof(sy + u * 0.68, u * 0.25, u * 0.16, 0.12);
  B.mat(GD); B.push().t(0, sy + u * 0.83, 0); B.revolve([[u * 0.05, 0], [u * 0.045, u * 0.025], [u * 0.02, u * 0.04], [u * 0.038, u * 0.075], [u * 0.018, u * 0.105], [u * 0.022, u * 0.125], [0, u * 0.23]], 12, { open: true, angle: 60 }); B.pop();
  // stone lanterns at the corners
  for (const sx of [-1, 1]) for (const sz of [-1, 1]) { B.push().t(sx * u * 0.42, cy + u * 0.37, sz * u * 0.42); B.mat(K.dark); B.revolve([[u * 0.05, -u * 0.05], [u * 0.022, u * 0.02], [u * 0.022, u * 0.1], [u * 0.05, u * 0.125], [0, u * 0.13]], 10, { open: true }); B.mat(K.fire); B.push().t(0, u * 0.175, 0).s(1, 1.15, 1).sphere(u * 0.042).pop(); B.mat(M2); B.push().t(0, u * 0.215, 0); B.revolve([[0, -u * 0.005], [u * 0.075, u * 0.005], [u * 0.04, u * 0.03], [0, u * 0.075]], 10, {}); B.pop(); B.pop(); }
  B.pop();
  K.banner(-u * 0.5, cy + u * 0.3, -u * 0.55, u * 1.3, u * 0.4).banner(u * 0.5, cy + u * 0.3, -u * 0.55, u * 1.2, u * 0.36, K.clothD);
  // the serpent: one long body with a crest of scales, its head raised
  const sy0 = by * 0.75, sz0 = -u * 0.95; swingW(B, 0, sy0, sz0, 0, 1, 0.2, 0.5, 1.6, 0, u * 1.3);
  { const S = (f) => [0, sy0 + u * (0.04 + 0.34 * Math.sin(f * 3.3) + f * f * 0.12), sz0 + u * 0.22 - u * f * 1.42], R = (f) => u * (0.165 - f * 0.085), pts = [0, 0.16, 0.32, 0.48, 0.64, 0.8, 0.92].map(S); B.mat(black); B.sweep(pts, (t) => R(t * 0.92), { sub: 4, n: 14 });
    B.mat(K.rust); B.sweep(pts.map((p, i) => [0, p[1] - R(i / 6 * 0.92) * 0.32, p[2]]), (t) => R(t * 0.92) * 0.78, { sub: 4, n: 10 });
    for (let i = 0; i < 13; i++) { const f = 0.13 + i * 0.06, p = S(f), q = S(f + 0.05), d = [0, q[1] - p[1], q[2] - p[2]], n = [0, -d[2], d[1]], l = Math.hypot(...n), r = R(f), N = n.map(x => x / l); B.mat(i % 2 ? plateM : K.plate); for (const s of [-1, 0, 1]) { const a = s * 0.85, nn = [Math.sin(a), N[1] * Math.cos(a), N[2] * Math.cos(a)]; K.petal([nn[0] * r * 0.96, p[1] + nn[1] * r * 0.96, p[2] + nn[2] * r * 0.96], d.map((x, c) => x + nn[c] * u * 0.012), nn, u * 0.13, r * 1.0, u * 0.014, { nv: 4, cup: 0.25 }); }
      if (i % 2) { B.mat(K.spike); K.horn([0, p[1] + N[1] * r, p[2] + N[2] * r], [0, N[1] + d[1], N[2] + d[2] * 3], r * 0.8, r * 0.17); } }
    const h = S(0.98), hy = h[1], hz = h[2]; B.mat(black); B.sculpt([{ b: [[0, hy + u * 0.02, hz - u * 0.03], [u * 0.105, u * 0.075, u * 0.13]] }, { b: [[0, hy + u * 0.02, hz - u * 0.17], [u * 0.07, u * 0.045, u * 0.11]], k: u * 0.05 }, { b: [[u * 0.055, hy + u * 0.075, hz - u * 0.06], [u * 0.035, u * 0.025, u * 0.07]], mir: true, k: u * 0.03 }], { cell: u * 0.022 });
    B.mat(K.rust); B.sculpt([{ b: [[0, hy - u * 0.075, hz - u * 0.12], [u * 0.06, u * 0.022, u * 0.13], [-0.3, 0, 0]] }, { b: [[0, hy - u * 0.03, hz - u * 0.0], [u * 0.075, u * 0.05, u * 0.07]], k: u * 0.03 }], { cell: u * 0.024 });
    K.eyes([[u * 0.085, hy + u * 0.055, hz - u * 0.095]], u * 0.022); B.mat(K.bone); for (const s of [-1, 1]) { K.horn([s * u * 0.04, hy - u * 0.005, hz - u * 0.24], [0, -1, 0.1], u * 0.085, u * 0.014, 0.25, [0, 0, 1]); K.horn([s * u * 0.06, hy + u * 0.08, hz + u * 0.0], [s * 0.4, 0.7, 1], u * 0.14, u * 0.02, 0.3); }
    B.mat(K.gum); for (const s of [-1, 1]) B.sweep([[0, hy - u * 0.05, hz - u * 0.18], [0, hy - u * 0.06, hz - u * 0.3], [s * u * 0.03, hy - u * 0.04, hz - u * 0.38]], [u * 0.012, u * 0.009, u * 0.003], { sub: 2, n: 5 }); }
  B.nospin();
  // the head
  K.tuck(u * 0.62); const hy = by * 1.04, hz = u * 1.3;
  B.mat(skin); B.sweep([[0, by * 0.8, u * 0.62], [0, by * 0.83, u * 0.9], [0, by * 0.98, u * 1.2]], [u * 0.31, u * 0.28, u * 0.24], { sub: 4 });
  for (let k = 0; k < 4; k++) { const f = k / 3; B.mat(k % 2 ? plateM : K.rust); B.push().t(0, by * (0.83 + f * 0.1), u * (0.86 + f * 0.22)).rx(-0.25 - f * 0.2); B.shell([0, 0, 0], [u * (0.295 - f * 0.03), u * (0.29 - f * 0.03), u * 0.2], -88, 88, -30, 30, u * 0.026, { rim: 0.6, rivets: [5, 1], riv: K.brass, rr: u * 0.016 }); B.pop(); }
  B.mat(black); B.sculpt([
    { b: [[0, hy, hz], [u * 0.28, u * 0.2, u * 0.28]], m: black },
    { q: [[0, hy - u * 0.0, hz + u * 0.27], [u * 0.17, u * 0.105, u * 0.2], u * 0.085], k: u * 0.12, m: black },
    { b: [[u * 0.09, hy + u * 0.08, hz + u * 0.43], [u * 0.06, u * 0.05, u * 0.07]], mir: true, k: u * 0.05, m: black },
    { b: [[u * 0.16, hy + u * 0.14, hz + u * 0.1], [u * 0.09, u * 0.06, u * 0.17], [0.25, 0, -0.35]], mir: true, k: u * 0.05, m: black },
    { b: [[u * 0.22, hy - u * 0.05, hz - u * 0.03], [u * 0.12, u * 0.16, u * 0.17]], mir: true, k: u * 0.07, m: black },
    { b: [[0, hy - u * 0.16, hz + u * 0.24], [u * 0.2, u * 0.085, u * 0.32]], cut: true, k: u * 0.03, m: K.gum },
  ], { cell: u * 0.036 });
  B.sculpt([{ b: [[0, hy - u * 0.24, hz + u * 0.06], [u * 0.22, u * 0.07, u * 0.24]], m: black }, { q: [[0, hy - u * 0.25, hz + u * 0.27], [u * 0.135, u * 0.045, u * 0.18], u * 0.04, [0.08, 0, 0]], k: u * 0.07, m: black }, { b: [[0, hy - u * 0.165, hz + u * 0.2], [u * 0.12, u * 0.06, u * 0.26]], cut: true, k: u * 0.02, m: K.gum }], { cell: u * 0.04 });
  B.mat(K.fire); B.push().t(0, hy - u * 0.14, hz + u * 0.02).s(1.25, 0.6, 1).sphere(u * 0.11).pop();
  B.mat(K.bone); for (const s of [-1, 1]) {
    for (let i = 0; i < 5; i++) { K.horn([s * u * (0.075 + i * 0.022), hy - u * 0.075, hz + u * (0.44 - i * 0.075)], [s * 0.1, -1, 0.1], u * (i === 1 ? 0.15 : 0.08), u * (i === 1 ? 0.028 : 0.02), 0.2); if (i < 4) K.horn([s * u * (0.085 + i * 0.022), hy - u * 0.225, hz + u * (0.39 - i * 0.08)], [s * 0.1, 1, 0.1], u * (i ? 0.06 : 0.11), u * 0.02, 0.2); }
    // great swept horns, a second pair below, and a frill of thorns
    B.sweep([[s * u * 0.13, hy + u * 0.13, hz - u * 0.06], [s * u * 0.25, hy + u * 0.27, hz - u * 0.18], [s * u * 0.36, hy + u * 0.36, hz - u * 0.36], [s * u * 0.36, hy + u * 0.52, hz - u * 0.52]], [u * 0.066, u * 0.056, u * 0.036, u * 0.004], { sub: 4, n: 12 });
    K.horn([s * u * 0.25, hy + u * 0.02, hz - u * 0.12], [s, 0.15, -0.7], u * 0.27, u * 0.045, 0.3, [0, 1, 0]); K.horn([s * u * 0.26, hy - u * 0.14, hz - u * 0.08], [s, -0.25, -0.6], u * 0.19, u * 0.036, 0.3, [0, 1, 0]);
    B.mat(K.brass); B.push().t(s * u * 0.175, hy + u * 0.185, hz - u * 0.1).rz(-s * 0.8).rx(-0.5).torus(u * 0.068, u * 0.014).pop();
    swingT(B, s * u * 0.13, hy + u * 0.02, hz + u * 0.45, 0, 1, 0.3, 0.16, 2.0, s > 0); B.mat(GD); B.sweep([[s * u * 0.13, hy + u * 0.02, hz + u * 0.45], [s * u * 0.26, hy + u * 0.05, hz + u * 0.5], [s * u * 0.36, hy - u * 0.08, hz + u * 0.42], [s * u * 0.42, hy - u * 0.26, hz + u * 0.32]], [u * 0.02, u * 0.017, u * 0.012, u * 0.003], { sub: 4, n: 7 }); B.nospin(); B.mat(K.bone);
  }
  B.mat(plateM); B.shell([0, hy, hz - u * 0.02], [u * 0.28, u * 0.21, u * 0.28], -50, 50, -50, 34, u * 0.03, { out: u * 0.012, rim: 0.6, rivets: [5, 3], riv: K.brass, rr: u * 0.016 });
  B.mat(K.rust); K.petal([0, hy + u * 0.17, hz + u * 0.1], [0, -0.32, 1], [0, 1, 0.32], u * 0.34, u * 0.17, u * 0.04, { two: false });
  K.lens(u * 0.2, hy + u * 0.085, hz + u * 0.265, u * 0.058, [0.65, 0.2, 0.95], { lid: 0.5, lidM: plateM }); K.eyes([[u * 0.13, hy + u * 0.13, hz + u * 0.36]], u * 0.026);
  B.setPart(-1);
  return { key: [u * 0.42, cy + u * 0.4, u * 0.3], ks: u * 0.3, center: by, box: [0, by * 0.93, 0, u * 0.99, u * 0.55, u * 1.07], plates: true, radK: 0.95 };
}
