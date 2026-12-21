// Carp-Ghoul: a great iron carp walking on four spider legs. A scaled barrel of a body, a bent gill plate over glowing slits, a round gaping
// maw full of needles, whiskers, and fins of thin iron on ribs.
(B, K, HD) => {
  const u = K.u, by = u * 1.05, bl = u * 2.4, om = K.om(u * 0.9), { swingT, lerp } = window.__ksx, P = (x, y, z) => [x * u, by + y * u, z * u], fin = ['#3a3230', 0.6, 0.6, 0];
  for (const [sx, z, ph] of [[1, bl * 0.18, 0], [-1, bl * 0.18, 1], [1, -bl * 0.18, 1], [-1, -bl * 0.18, 0]]) K.bugLeg(sx, [sx * u * 0.4, by - u * 0.3, z], u * 0.9, u * 0.1, z * 0.25, u * 0.1, om, ph, 0.35);
  // the body's outline: [z, half width, half height, centre] in u; at(z, a) = a point on it, a from the top
  const S = [[-1.3, 0.09, 0.2, 0.02], [-1.0, 0.2, 0.33, 0.03], [-0.6, 0.42, 0.55, 0.06], [-0.1, 0.56, 0.69, 0.08], [0.4, 0.61, 0.72, 0.07], [0.8, 0.6, 0.68, 0.04]];
  const ring = (z) => { let i = 0; while (i < S.length - 2 && z > S[i + 1][0]) i++; const a = S[Math.max(0, i - 1)], b = S[i], c = S[i + 1], d = S[Math.min(S.length - 1, i + 2)], t = Math.min(1, Math.max(0, (z - b[0]) / (c[0] - b[0]))); return [1, 2, 3].map(k => 0.5 * (2 * b[k] + (c[k] - a[k]) * t + (2 * a[k] - 5 * b[k] + 4 * c[k] - d[k]) * t * t + (3 * b[k] - a[k] - 3 * c[k] + d[k]) * t * t * t)); };
  const at = (z, a, o = 0) => { const [w, h, c] = ring(z); return P(Math.sin(a) * (w + o), c + Math.cos(a) * (h + o), z); };
  B.mat(K.iron); { const rows = []; for (let i = 0; i <= 18; i++) { const z = -1.3 + i / 18 * 2.1, r = []; for (let j = 0; j < 26; j++) r.push(at(z, j / 26 * Math.PI * 2)); rows.push(r); } B.surf(rows, { close: true, open: true, angle: 80 }); }
  // scales: rounded plates in staggered rows, each lifting off the one behind it
  const rnd = window.__ksx.mulberry32(9); for (let i = 9; i >= 0; i--) { const z = -1.0 + i * 0.135, m = 6; for (const s of [-1, 1]) for (let j = 0; j < m; j++) { const a = 0.42 + (j + (i % 2 ? 0.5 : 0)) * 0.375, q = rnd(); B.mat(q < 0.16 ? K.rust : q < 0.4 ? K.iron : K.plate);
    B.bent((p, v) => { const e = p * 2 - 1, d = 0.115 * Math.sqrt(Math.max(0, 1 - Math.pow(Math.max(0, v - 0.45) / 0.56, 2))) + 0.004; return at(z + 0.1 - v * 0.235, s * (a + e * d * 1.95), 0.006 + v * 0.045); }, 3, 5, u * 0.018, { c: P(0, 0, z), thin: true }); } }
  // the head: brow, cheeks and two heavy jaws round an open throat
  B.mat(K.rust); B.sculpt([
    { b: [P(0, 0.05, 0.72), [u * 0.63, u * 0.7, u * 0.5]], m: K.iron },
    { b: [P(0, 0.36, 1.02), [u * 0.55, u * 0.32, u * 0.46], [0.12, 0, 0]], k: u * 0.14, m: K.rust },
    { b: [P(0, -0.38, 1.02), [u * 0.52, u * 0.25, u * 0.48], [-0.12, 0, 0]], k: u * 0.14, m: K.iron },
    { b: [P(0.36, 0.52, 0.92), [u * 0.17, u * 0.13, u * 0.24]], mir: true, k: u * 0.12, m: K.rust },
    { b: [P(0, -0.02, 1.42), [u * 0.43, u * 0.33, u * 0.66]], cut: true, k: u * 0.07, m: K.gum.slice(0, 3).concat(0.2) },
  ], { cell: u * 0.075 });
  B.mat(K.fire); B.push().t(...P(0, -0.02, 0.98)).rx(Math.PI / 2).s(1.1, 1, 0.9); B.revolve([[u * 0.27, -u * 0.12], [u * 0.19, u * 0.06], [0, u * 0.12]], 14, { open: true, wear: 0 }); B.pop();
  { const L = [], z = (a) => 1.36 + 0.05 * Math.cos(a * 2); for (let i = 0; i < 14; i++) { const a = i / 14 * Math.PI * 2; L.push(P(Math.sin(a) * 0.46, -0.01 + Math.cos(a) * 0.38, z(a))); } B.mat(K.dark); B.sweep(L, u * 0.075, { loop: true, sub: 2, n: 8 }); }
  B.mat(K.bone); for (const [m, s, L] of [[10, 1, 0.3], [9, -1, 0.25]]) for (let i = 0; i < m; i++) { const f = (i / (m - 1)) * 2 - 1, a = f * 1.15, l = L * (Math.abs(f) > 0.95 ? 0.7 : i % 2 ? 0.8 : 1.1); K.horn(P(Math.sin(a) * 0.42, -0.01 + s * Math.cos(a) * 0.35, 1.4), [-Math.sin(a) * 0.25, -s, 0.3], u * l, u * 0.032, 0.3); }
  K.lens(u * 0.485, by + u * 0.44, u * 1.1, u * 0.15, [0.85, 0.2, 0.75], { lid: 0.3 });
  // the skull plate, a ridge of thorns down its middle, nostrils
  B.mat(K.iron); B.shell(P(0, 0.33, 0.9), [u * 0.55, u * 0.4, u * 0.56], -44, 44, -34, 48, u * 0.045, { out: u * 0.02, rim: 0.8, rivets: [4, 4], riv: K.brass, rr: u * 0.026 });
  B.mat(K.spike); for (let i = 0; i < 3; i++) K.horn(P(0, 0.73 - i * i * 0.035, 0.72 + i * 0.22), [0, 1, -0.6], u * (0.3 - i * 0.05), u * 0.06, 0.4);
  B.mat(K.dark); for (const s of [-1, 1]) B.push().t(...P(s * 0.15, 0.43, 1.42)).rx(1.1).torus(u * 0.045, u * 0.02).pop();
  // gills: a bent plate over glowing slits
  for (const s of [-1, 1]) { B.mat(K.ember); for (let i = 0; i < 3; i++) B.sweep([0.95, 1.45, 1.95].map((a, k) => at(0.36 - i * 0.075 - (k === 1 ? 0.07 : 0), s * a, 0.035)), u * 0.02, { sub: 1, n: 4, caps: 'none', flip: true });
    B.mat(K.plate); B.bent((p, v) => at(0.74 - v * (0.2 + 0.24 * Math.sin(p * Math.PI)), s * (0.7 + p * 1.5), 0.03 + 0.05 * v), 9, 5, u * 0.035, { c: P(0, 0, 0.6), rim: 0.8 }); B.mat(K.brass); for (let i = 0; i < 5; i++) { const p = at(0.66, s * (0.86 + i * 0.29), 0.075), q = at(0.66, s * (0.86 + i * 0.29), 1); B.rivet(p, q, u * 0.026); }
    // whiskers
    B.mat(K.dark); B.sweep([P(s * 0.4, 0.2, 1.38), P(s * 0.6, 0.12, 1.56), P(s * 0.74, -0.16, 1.6), P(s * 0.7, -0.46, 1.5)], [u * 0.034, u * 0.028, u * 0.02, u * 0.006], { sub: 4, n: 7 }); B.sweep([P(s * 0.32, -0.36, 1.4), P(s * 0.4, -0.52, 1.52), P(s * 0.36, -0.74, 1.52)], [u * 0.028, u * 0.02, u * 0.005], { sub: 4, n: 6 }); }
  // clockwork on the right flank
  B.mat(K.dark); B.sweep([at(-0.6, 0.72, 0.09), at(-0.1, 0.95, 0.11), at(0.3, 0.8, 0.1), at(0.5, 0.36, 0.07)], u * 0.042, { sub: 4 }); K.gear(u * 0.61, by + u * 0.25, -bl * 0.05, u * 0.2, 'x', 10).gear(u * 0.56, by + u * 0.42, bl * 0.08, u * 0.14, 'x', 8);
  // fins: iron sheets hung between ribs. f(rib t) -> [root, tip]
  const sail = (m, f, bow) => { const g = (t, v) => { const [a, b] = f(t), k = v * (1 - 0.13 * Math.pow(Math.abs(Math.sin(t * m * Math.PI)), 1.0)); return [0, 1, 2].map(c => lerp(a[c], b[c], k) + bow[c] * u * Math.sin(v * 2.2)); }; B.mat(fin); B.sheet(m * 2, 3, g); B.mat(K.dark); for (let i = 0; i <= m; i++) { const t = i / m; B.sweep([g(t, 0), g(t, 0.5), g(t, 1.06)], [u * 0.034, u * 0.026, u * 0.006], { sub: 1, n: 5 }); } };
  sail(6, (t) => { const z = 0.42 - t * 1.25; return [at(z, 0, -0.02), P(0, ring(z)[1] + ring(z)[2] + 0.1 + 0.4 * Math.sin(Math.PI * (0.18 + 0.72 * t)), z - 0.34)]; }, [0, 0, 0]);
  for (const s of [-1, 1]) sail(4, (t) => [at(0.2 - t * 0.12, s * (2.05 + t * 0.12), 0.0), P(s * (0.92 - t * 0.12), -0.5 - t * 0.2, 0.02 - t * 0.42)], [0, 0.05, 0]);
  swingT(B, 0, by, -bl * 0.45, 0, 1, 0, 0.35, 2.2, 0);
  sail(8, (t) => { const a = (t * 2 - 1) * 1.12; return [P(0, Math.sin(a) * 0.17 + 0.02, -1.2), P(0, Math.sin(a) * 0.84 + 0.02, -1.3 - Math.cos(a) * 0.36 - Math.abs(t * 2 - 1) * 0.3)]; }, [0.03, 0, 0]);
  B.mat(K.iron); B.push().t(0, by + u * 0.02, -u * 1.24).rx(Math.PI / 2).s(0.5, 1, 1).torus(u * 0.21, u * 0.045).pop(); B.nospin();
  K.regen(0, by + u * 0.03, -bl * 0.5 - u * 0.02, u * 0.26);
  return { key: [0, by + u * 0.72, bl * 0.05], ks: u * 0.45, center: by, regen: 1, box: [0, by + u * 0.05, 0, u * 0.55, u * 0.6, bl * 0.5] };
}
