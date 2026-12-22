// The yard and the wall's small things: trees, lanterns, shrine, torii, well, banners, watchtowers, palisade, fence, storehouse, bell, pagoda.
// Same places, sizes and colours as V6.2's CB pieces; each is a shared piece (CK.piece), so its detail is stored once.
(() => {
  const X = window.__ksx, { CB, FIN, lerp, clamp, TAU, mulberry32, KitB } = X, HD = window.HD, CK = window.CK, PI = Math.PI, sin = Math.sin, cos = Math.cos, hyp = Math.hypot;
  const ORIG = {}; for (const k in CB) ORIG[k] = CB[k];
  const tone = (b, k) => { b.cur = { ...b.cur, c: b.cur.c.map(v => v * k) }; return b; };
  // smooth lumps on the unit sphere: a few waves, -1..1
  const waves = (seed, f = 3) => { const R = mulberry32(seed), W = Array.from({ length: 7 }, () => { const z = R() * 2 - 1, a = R() * TAU, r = Math.sqrt(1 - z * z), k = f * (0.7 + R() * 1.1); return [cos(a) * r * k, z * k, sin(a) * r * k, R() * TAU]; }); return (x, y, z) => { let s = 0; for (const w of W) s += sin(x * w[0] + y * w[1] + z * w[2] + w[3]); return s / 4; }; };

  // ------------------------------------------------ wood, rope, straw
  // a log standing on the ground: bark ridges, a hewn point of pale wood
  CK.log = (b, r, h, tip, seed, bark, pale) => {
    const R = mulberry32(seed), n = 12, lean = (R() - 0.5) * 0.05, rows = [], pts = [[0, 1.12], [0.12, 1.02], [0.45, 0.98], [0.8, 0.95], [1, 0.9]], amp = Array.from({ length: n }, () => (R() - 0.5) * 0.13);
    const ring = (y, k, w) => Array.from({ length: n }, (_, i) => { const a = i / n * TAU, q = r * k * (1 + amp[i] * w + 0.02 * sin(y * 5 + i * 2)); return [cos(a) * q + lean * y, y, sin(a) * q + lean * 0.6 * y]; });
    b.mat(bark); for (const [t, k] of pts) rows.push(ring(h * t, k, 1)); b.surf(rows, { close: true, open: true, angle: 60 });
    b.mat(pale || ['#7a5230', 0.76, 0, 0]); b.surf([ring(h + tip, 0.02, 0), ring(h + tip * 0.55, 0.42, 0.4), ring(h + tip * 0.06, 0.88, 0.8), ring(h - 0.02, 0.93, 1)].reverse(), { close: true, open: true, angle: 40 });
  };
  // a rope wound n times round radius r at height y
  CK.lash = (b, x, y, z, r, n, t, rope) => { b.mat(rope || ['#b89c62', 0.95, 0, 0]); for (let i = 0; i < n; i++) b.push().t(x, y + (i - (n - 1) / 2) * t * 1.9, z).rz(0.06 * (i % 2 ? 1 : -1)).torus(r, t, 10, 4).pop(); };
  // a hipped thatch roof: a shaggy pillow with a straw knot on top
  CK.thatchHat = (b, w, h, y, fin, seed) => {
    const R = mulberry32(seed), n = 40, sq = a => { const c = Math.abs(cos(a)), s = Math.abs(sin(a)); return 1 / Math.pow(Math.pow(c, 5) + Math.pow(s, 5), 1 / 5); }, jit = Array.from({ length: n }, () => R());
    const ring = (k, yy, fr) => Array.from({ length: n }, (_, i) => { const a = i / n * TAU, q = w * k * lerp(1, sq(a), 0.85) * (1 + (jit[i] - 0.5) * 0.05); return [cos(a) * q, yy - fr * jit[(i * 7) % n], sin(a) * q]; });
    b.mat(fin); b.surf([ring(0.05, y + h, 0), ring(0.13, y + h * 0.93, 0), ring(0.34, y + h * 0.7, 0.03), ring(0.62, y + h * 0.42, 0.04), ring(0.88, y + h * 0.17, 0.05), ring(1.0, y + 0.02, 0.05), ring(1.0, y - 0.13, 0.16)].reverse(), { close: true, open: true, angle: 50 });
    tone(b.mat(fin), 0.5); b.surf([ring(0.98, y - 0.12, 0.14), ring(0.6, y + 0.02, 0), ring(0.1, y + h * 0.3, 0)].reverse(), { close: true, open: true, angle: 60 });
    // straw laid down the slope in tufts, and a fringe
    for (let i = 0; i < 90; i++) { const a = R() * TAU, k0 = 0.2 + 0.72 * Math.sqrt(R()), k1 = Math.min(1.03, k0 + 0.2 + 0.1 * R()), Y = k => y + h * (1 - k) * (1 - 0.12 * sin(k * PI)) + 0.05, q = sq(a) * 0.85 + 0.15, da = 0.035 + 0.03 * R(); tone(b.mat(fin), 0.75 + 0.6 * R());
      b.sheet(1, 1, (u, v) => { const kk = lerp(k0, k1, v), aa = a + (u - 0.5) * da * (1.4 - v * 0.6); return [cos(aa) * w * kk * q, Y(kk), sin(aa) * w * kk * q]; }, { two: false, open: true }); }
    b.mat(['#b89c62', 0.95, 0, 0]); b.push().t(0, y + h * 0.95, 0).revolve([[0.16 * w, -0.1], [0.1 * w, 0], [0.13 * w, 0.12], [0.05 * w, 0.26], [0, 0.3]], 12, { open: true, angle: 70 }).pop(); CK.lash(b, 0, y + h * 0.95 + 0.02, 0, 0.1 * w, 2, 0.02);
  };

  // ------------------------------------------------ trees
  const pad = (b, x, y, z, rx, ry, seed, col, under, lump = 0.12) => {   // a clipped cloud of needles or blossom
    const f = waves(seed, 5), g = waves(seed + 9, 12), nu = 18, nv = 9, rows = [];
    for (let j = 0; j <= nv; j++) { const el = lerp(PI / 2, -PI / 2, j / nv), row = []; for (let i = 0; i < nu; i++) { const a = i / nu * TAU, c = cos(el), n = [cos(a) * c, sin(el), sin(a) * c], k = 1 + lump * f(...n) + lump * 0.45 * g(...n); row.push([x + n[0] * rx * k, y + n[1] * ry * k * (n[1] < 0 ? 0.45 : 1), z + n[2] * rx * k]); } rows.push(row); }
    b.surf(rows, { close: true, angle: 80, wear: 0, col: (i, p) => { const t = clamp((p[1] - y) / ry, -0.5, 1), q = g((p[0] - x) / rx * 1.7, t, (p[2] - z) / rx * 1.7); return t < 0.02 ? under : q > 0.12 ? col[1] : q < -0.25 ? col[2] : col[0]; } });
  };
  CK.piece('tree', 1, (b, K, sakura) => {
    const bark = ['#4a3020', 0.9, 0, 0];
    b.mat(bark); b.sweep([[0.05, -0.1, 0], [-0.04, 0.5, 0.05], [0.12, 1.0, -0.04], [0.02, 1.5, 0.02], [0.05, 2.1, 0]], [0.3, 0.19, 0.16, 0.12, 0.05], { n: 10, sub: 3 });
    for (let i = 0; i < 5; i++) { const a = i / 5 * TAU + 0.4; b.sweep([[0, 0.12, 0], [cos(a) * 0.24, 0.05, sin(a) * 0.24], [cos(a) * 0.5, -0.06, sin(a) * 0.5]], [0.13, 0.09, 0.03], { n: 6, sub: 2 }); }
    if (sakura) {
      const C = [['#ffb3cc', 0.85, 0, 0.14], ['#ffd0df', 0.85, 0, 0.16], ['#f58fb2', 0.85, 0, 0.1]], U = ['#d9789c', 0.9, 0, 0.05];
      for (const [x, y, z] of [[0.75, 1.95, 0.3], [-0.65, 2.0, -0.4], [-0.3, 2.0, 0.6], [0.3, 2.1, -0.6]]) { b.mat(bark); b.sweep([[0.04, 1.15, 0], [x * 0.5, 1.5, z * 0.5], [x, y, z]], [0.09, 0.06, 0.03], { n: 6, sub: 2 }); }
      for (const [x, y, z, rx, ry, s] of [[0, 2.55, 0, 0.92, 0.72, 1], [0.8, 2.1, 0.32, 0.66, 0.5, 2], [-0.72, 2.18, -0.42, 0.64, 0.5, 3], [-0.36, 2.08, 0.66, 0.6, 0.45, 4], [0.34, 2.2, -0.7, 0.58, 0.46, 5]]) pad(b, x, y, z, rx, ry, s * 31, C, U, 0.15);
      const R = mulberry32(5); for (let i = 0; i < 26; i++) { const a = R() * TAU, r = 0.4 + R() * 1.1, h = 0.03; b.mat(C[i % 3]); b.push().t(cos(a) * r, h, sin(a) * r).ry(R() * 6).sheet(1, 1, (u, v) => [(u - 0.5) * 0.09, 0.01 * u, (v - 0.5) * 0.07], { open: true }).pop(); }
    } else {
      const C = [['#2f6a3a', 0.9, 0, 0], ['#478a48', 0.9, 0, 0], ['#235330', 0.9, 0, 0]], U = ['#1c4028', 0.92, 0, 0];
      const P = [[0.02, 3.0, 0, 0.5, 0.42], [0.5, 2.5, 0.18, 0.56, 0.34], [-0.5, 2.3, -0.22, 0.62, 0.36], [0.1, 1.95, 0.66, 0.6, 0.34], [0.55, 1.75, -0.5, 0.62, 0.34], [-0.78, 1.6, 0.34, 0.58, 0.32]];
      P.forEach(([x, y, z, rx, ry], i) => { if (i) { b.mat(bark); b.sweep([[0.05, y - 0.55, 0], [x * 0.55, y - 0.28, z * 0.55], [x, y - 0.06, z]], [0.1, 0.07, 0.03], { n: 6, sub: 2 }); } pad(b, x, y, z, rx, ry, i * 17 + 3, C, U); });
    }
  });

  // ------------------------------------------------ stone lantern: lotus foot, waisted post, a lit six-sided firebox, a hat with curled corners, a jewel
  const six = (r, y, curl, n = 24) => Array.from({ length: n }, (_, i) => { const a = i / n * TAU, m = Math.abs(((a / (TAU / 6)) % 1) * 2 - 1), q = cos(PI / 6) / cos((((a % (TAU / 6)) + TAU) % (TAU / 6)) - PI / 6); return [cos(a) * r * lerp(1, q * 1.08, 0.8), y + curl * Math.pow(m, 4), sin(a) * r * lerp(1, q * 1.08, 0.8)]; });
  const toro = (b, lit) => {
    b.mat('stone'); b.revolve([[0, 0], [0.38, 0], [0.38, 0.09], [0.35, 0.13], [0.24, 0.2], [0.17, 0.25], [0.125, 0.32], [0.105, 0.55], [0.13, 0.6], [0.13, 0.66], [0.105, 0.7], [0.12, 0.92], [0.2, 0.99], [0.29, 1.04], [0.31, 1.08], [0.31, 1.12], [0, 1.12]], 14, { angle: 50 });
    const f = CK.fine(b); f.mat('stone'); for (let i = 0; i < 8; i++) { const a = i / 8 * TAU; f.push().ry(a).t(0.27, 0.15, 0).rz(-0.5).s(1, 0.4, 0.75).sphere(0.1).pop(); }
    b.mat(['#ffd38a', 0.6, 0, lit ? 3.0 : 1.2]); b.surf([six(0.15, 1.12, 0, 12), six(0.15, 1.4, 0, 12)], { close: true, open: true });
    b.mat('stone'); for (let i = 0; i < 6; i++) { const a = i / 6 * TAU; b.push().t(cos(a) * 0.19, 1.26, sin(a) * 0.19).ry(-a).box(0.05, 0.3, 0.075, 0.012).pop(); }
    b.surf([[...six(0.001, 1.72, 0)], six(0.09, 1.7, 0), six(0.2, 1.58, 0.01), six(0.36, 1.47, 0.045), six(0.47, 1.42, 0.13), six(0.47, 1.37, 0.12), six(0.2, 1.4, 0)].reverse(), { close: true, open: true, angle: 38 });
    b.push().t(0, 1.72, 0).revolve([[0, -0.03], [0.1, -0.02], [0.07, 0.03], [0.115, 0.1], [0.09, 0.17], [0.03, 0.22], [0, 0.26]], 10, { angle: 70 }).pop();
  };
  const lantern0 = CB.lantern;
  CB.lantern = function (B, x, z, lit) { if (!B.kd) return lantern0.call(CB, B, x, z, lit); B.push().t(x, 0, z); CK.share(B, 'lantern|' + !!lit, 1, (K, b) => { HD.tol *= 2.2; toro(b, lit); }); B.pop(); };

  // ------------------------------------------------ torii: leaning posts on stone feet, a curved double lintel, a straw rope
  CK.piece('torii', 1, (b) => {
    for (const s of [-1, 1]) { b.mat('stone').push().t(s * 0.93, 0.07, 0).revolve([[0, -0.08], [0.21, -0.08], [0.2, 0.05], [0.15, 0.1], [0, 0.1]], 14).pop(); b.mat('urushi').push().t(s * 0.925, 0.22, 0).cyl(0.135, 0.13, 0.2).pop(); b.mat('shu').sweep([[s * 0.93, 0.1, 0], [s * 0.9, 1.1, 0], [s * 0.86, 2.2, 0]], [0.122, 0.112, 0.1], { n: 14, sub: 1 }); }
    b.mat('shu').push().t(0, 1.82, 0).box(2.24, 0.15, 0.11, 0.025).pop(); for (const s of [-1, 1]) b.push().t(s * 0.88, 1.82, 0).box(0.09, 0.2, 0.17, 0.02).pop();
    const beam = (L, h, d, y, up, mt) => { b.mat(mt); const n = 14, rows = []; for (let i = 0; i <= n; i++) { const t = -1 + 2 * i / n, x = t * L / 2, yy = y + up * t * t, q = 1 + 0.12 * t * t, sk = t * 0.05; rows.push(HD.fillet([[-d / 2, -h / 2], [d / 2, -h / 2], [d / 2 * 0.86, h / 2], [-d / 2 * 0.86, h / 2]], h * 0.12, 1, true).map(([z, v]) => [x + sk * (v / h + 0.5), yy + v * q, z])); }
      const cap = r => { const c = r.reduce((a, p) => a.map((v, j) => v + p[j] / r.length), [0, 0, 0]); return r.map(() => c); }; b.surf([cap(rows[0]), ...rows, cap(rows[n])], { close: true, angle: 40 }); };
    beam(2.5, 0.13, 0.2, 2.2, 0.1, 'shu'); beam(2.86, 0.15, 0.3, 2.34, 0.14, 'urushi');
    b.mat('urushi').push().t(0, 2.02, 0.02).box(0.2, 0.26, 0.08, 0.015).pop(); b.mat('gold').push().t(0, 2.02, 0.065).box(0.12, 0.17, 0.02, 0.006).pop();
    b.mat('rope').sweep([[-0.82, 1.72, 0.1], [-0.4, 1.58, 0.13], [0, 1.54, 0.14], [0.4, 1.58, 0.13], [0.82, 1.72, 0.1]], [0.02, 0.05, 0.06, 0.05, 0.02], { n: 8, sub: 4, twist: 14 });
    b.mat('paper'); for (const x of [-0.45, 0, 0.45]) for (let k = 0; k < 3; k++) b.push().t(x + (k % 2 ? 0.035 : -0.02), 1.45 - k * 0.09, 0.15 + 0.008 * k).sheet(1, 1, (u, v) => [(u - 0.5) * 0.09, (v - 0.5) * 0.1 + (u - 0.5) * 0.03, 0]).pop();
  });

  // ------------------------------------------------ the little shrine: a boulder plinth, a timber cell with lit lattice doors, steps, a tiled gable
  CK.piece('hokora', 1, (b, K) => {
    K.stoneBase(0.82, 0.72, 0.72, 0.62, 0, 0.62, FIN.stone, { size: 0.42, corners: false }); K.mat(FIN.stone, 0.9); K.box(0, 0.65, 0, 1.6, 0.12, 1.4);
    b.mat('stone'); for (const [y, z] of [[0.12, 0.98], [0.3, 0.84]]) b.push().t(0, y, z).box(0.7, 0.2, 0.3, 0.04).pop();
    b.mat('woodLight').push().t(0, 1.15, -0.03).box(1.0, 0.86, 0.78, 0.02).pop();
    b.mat('wood'); for (const x of [-1, 1]) for (const z of [-1, 1]) b.push().t(x * 0.5, 1.17, z * 0.4).cyl(0.055, 0.06, 0.94).pop(); for (const y of [0.76, 1.58]) { for (const z of [-0.4, 0.42]) b.push().t(0, y, z).box(1.16, 0.08, 0.08, 0.015).pop(); for (const x of [-0.5, 0.5]) b.push().t(x, y, 0).box(0.08, 0.08, 0.95, 0.015).pop(); }
    b.mat(['#ffd38a', 0.6, 0, 1.2]).push().t(0, 1.14, 0.375).box(0.62, 0.56, 0.02).pop();
    b.mat('woodDark'); for (let i = 0; i <= 6; i++) b.push().t(-0.33 + i * 0.11, 1.14, 0.4).box(0.024, 0.6, 0.03, 0.005).pop(); for (const y of [0.85, 1.0, 1.15, 1.3, 1.43]) b.push().t(0, y, 0.405).box(0.68, 0.022, 0.025, 0.005).pop();
    b.mat('gold').push().t(0, 1.15, 0.425).rx(PI / 2).cyl(0.05, 0.05, 0.03).pop();
    b.mat('rope').sweep([[-0.44, 1.53, 0.5], [0, 1.4, 0.54], [0.44, 1.53, 0.5]], [0.02, 0.045, 0.02], { n: 7, sub: 5, twist: 10 });
    K.tiled(1.7, 1.55, 0.62, 1.62, FIN.tile, { wall: 'woodLight' });
  });

  // ------------------------------------------------ the well: a ring of worn stones, a windlass with its bucket, a thatched hood
  const well0 = CB.well;
  CB.well = function (B, x, z) { if (!B.kd) return well0.call(CB, B, x, z); B.push().t(x, 0, z); CK.share(B, 'well', 1, (K, b) => {
    K.mat(FIN.stone, 1); K.rubble(TAU * 0.8, 0.86, 0.3, (u, v, o) => { const a = u / 0.8, q = 0.74 + 0.06 * (1 - v) + o, c = cos(a), s = sin(a); return [[c * q, v, s * q], [c, 0.1, s]]; }, { wrap: true });
    b.mat('stone').push().t(0, 0.44, 0).tube(0.77, 0.55, 0.88).pop().push().t(0, 0.9, 0).tube(0.86, 0.54, 0.12).pop(); b.mat(['#1d2a33', 0.1, 0.2, 0]).push().t(0, 0.6, 0).cyl(0.56, 0.56, 0.04).pop();
    b.mat('wood'); for (const s of [-1, 1]) { b.push().t(s * 0.76, 1.35, 0).box(0.13, 1.9, 0.13, 0.025).pop(); for (const q of [-1, 1]) b.sweep([[s * 0.76, 1.7, 0], [s * 0.76, 2.2, q * 0.55]], 0.04, { n: 6 }); }
    b.push().t(0, 1.72, 0).rz(PI / 2).cyl(0.075, 0.075, 1.75).pop(); b.mat('rope').push().t(0.05, 1.72, 0).rz(PI / 2).revolve([[0.08, -0.22], [0.115, -0.18], [0.125, 0], [0.115, 0.18], [0.08, 0.22]], 10, { open: true }).pop(); b.sweep([[0.05, 1.7, 0.11], [0.05, 1.36, 0.11]], 0.014, { n: 5 });
    b.mat('woodLight').push().t(0.05, 1.16, 0.11).tube(0.15, 0.125, 0.24).pop().push().t(0.05, 1.07, 0.11).cyl(0.13, 0.13, 0.03).pop(); b.mat('iron'); for (const y of [1.09, 1.23]) b.push().t(0.05, y, 0.11).torus(0.152, 0.01).pop();
    K.thatch(1.9, 1.5, 0.6, 2.2, FIN.thatch); }); B.pop(); };

  // ------------------------------------------------ a standing banner: a bamboo pole and arm, cloth that bellies in the wind, its crest and ties
  const banner0 = CB.banner;
  CB.banner = function (B, x, z, h, col) { if (!B.kd) return banner0.call(CB, B, x, z, h, col); const c0 = col || '#b8291f'; B.push().t(x, 0, z); CK.share(B, 'banner|' + h + c0, 1, (K, b) => {
    b.mat('woodDark').push().t(0, h / 2, 0).cyl(0.05, 0.075, h).pop(); for (let y = 0.6; y < h - 0.4; y += 0.85) b.push().t(0, y, 0).torus(0.068, 0.014, 8, 4).pop();
    b.sweep([[-0.06, h - 0.12, 0], [0.76, h - 0.1, 0]], 0.028, { n: 6 }); b.mat('gold').push().t(0, h, 0).revolve([[0, 0], [0.075, 0], [0.05, 0.05], [0.085, 0.14], [0.05, 0.22], [0, 0.34]], 9, { angle: 70 }).pop();
    const W = 0.66, H = 1.8, at = (u, v) => { const w = 0.35 + 0.65 * u; return [0.07 + W * u - 0.03 * v * v, h - 0.18 - H * v - 0.05 * u * sin(v * 3), (0.075 * sin(v * 5.2 + u * 2.4) + 0.05 * sin(u * 4 + v * 2)) * w * (0.3 + v)]; };
    const c = [c0, 0.9, 0, 0.05], e = ['#efe4cc', 0.8, 0, 0.12]; b.mat(c); b.sheet(9, 20, at, { angle: 85, col: (i) => { const u = (i % 10) / 9, v = Math.floor(i / 10) / 20; return v > 0.93 || v < 0.05 || u > 0.93 ? e : null; } });
    b.mat(['#efe4cc', 0.8, 0, 0.2]); for (const g of [-1, 1]) { const n = 16, o = at(0.5, 0.36), ring = (r) => Array.from({ length: n }, (_, i) => { const a = i / n * TAU * g, p = at(0.5 + cos(a) * r / W, 0.36 + sin(a) * r / H); return [p[0], p[1], p[2] + g * 0.014]; }); b.surf([ring(0.2), ring(0.12), ring(0.0001)], { close: true, open: true, nrm: null, angle: 80, wear: 0 }); }
    b.mat(c); for (let i = 0; i < 6; i++) { const p = at(0, 0.04 + i * 0.18); b.push().t(0.03, p[1], 0).rx(0).box(0.12, 0.05, 0.03, 0.008).pop(); }
  }); B.pop(); };

  // ------------------------------------------------ the timber watchtower
  const yag0 = CB.yagura;
  CB.yagura = function (B, x, z, h, s, open) { if (!B.kd) return yag0.call(CB, B, x, z, h, s, open); B.push().t(x, 0, z).s(s); CK.share(B, 'yagura|' + h.toFixed(2) + (open ? 'o' : ''), 1, (K, b) => {
    HD.tol *= 1.6; const wood = FIN.wood, dark = FIN.woodDark;
    for (const sx of [-1, 1]) for (const sz of [-1, 1]) { b.mat(wood); b.sweep([[sx * 1.12, -0.05, sz * 1.12], [sx * 1.05, h * 0.5, sz * 1.04], [sx * 0.98, h, sz * 0.98]], [0.18, 0.155, 0.13], { n: 10, sub: 2 }); b.mat('stone').push().t(sx * 1.12, 0.03, sz * 1.12).s(1, 0.5, 1).sphere(0.27).pop(); CK.lash(CK.fine(b), sx * 1.03, h * 0.62, sz * 1.03, 0.165, 3, 0.022); }
    b.mat(['#5a3a22', 0.8, 0, 0]); for (const [ry] of [[0], [1], [2], [3]]) { b.push().ry(ry * PI / 2); for (const [y0, y1] of [[0.08, 0.55], [0.55, 0.96]]) { b.sweep([[-1.02, h * y0, 1.08], [1.02, h * y1, 1.03]], 0.055, { n: 7 }); b.sweep([[1.02, h * y0, 1.14], [-1.02, h * y1, 1.09]], 0.055, { n: 7 }); } b.sweep([[-1.25, h * 0.55, 1.1], [1.25, h * 0.55, 1.1]], 0.07, { n: 8 }); b.pop(); }
    const R = mulberry32(3); for (let i = 0; i < 9; i++) { tone(b.mat(dark), 0.9 + 0.5 * R()); b.push().t(-1.26 + i * 0.315, h + 0.02 * R(), 0).box(0.3, 0.12, 2.9 + 0.1 * R(), 0.025).pop(); } b.mat(dark); for (const sz of [-1, 0, 1]) b.push().t(0, h - 0.13, sz * 1.1).box(2.9, 0.15, 0.16, 0.03).pop();
    for (let q = 0; q < 4; q++) { b.push().ry(q * PI / 2);   // the shield boards round the platform, their tops cut unevenly, a rail and iron corner straps
      for (let i = 0; i < 9; i++) { const hh = 0.78 + 0.1 * R(); tone(b.mat(dark), 0.9 + 0.6 * R()); b.push().t(-1.2 + i * 0.3, h + 0.08 + hh / 2, 1.36).box(0.28, hh, 0.07, 0.02).pop(); }
      b.mat(wood); b.push().t(0, h + 0.72, 1.43).box(2.95, 0.09, 0.07, 0.02).pop().push().t(0, h + 0.28, 1.43).box(2.95, 0.09, 0.07, 0.02).pop(); b.mat('iron').push().t(1.38, h + 0.5, 1.38).box(0.17, open ? 1.05 : 0.95, 0.17, 0.03).pop(); b.pop(); }
    if (open) return;
    for (const sx of [-1, 1]) for (const sz of [-1, 1]) { b.mat(dark).push().t(sx * 1.2, h + 1.12, sz * 1.2).cyl(0.065, 0.075, 1.3).pop(); }
    b.mat(wood); for (const g of [-1, 1]) { b.sweep([[-1.5, h + 1.72, g * 1.2], [1.5, h + 1.72, g * 1.2]], 0.06, { n: 7 }); b.sweep([[g * 1.2, h + 1.78, -1.5], [g * 1.2, h + 1.78, 1.5]], 0.06, { n: 7 }); }
    CK.thatchHat(b, 1.75, 1.35, h + 1.72, FIN.thatch, 11);
  }); B.pop(); };

  // ------------------------------------------------ palisade, fence, stakes
  const LOGS = 5, WOODS = [FIN.wood, ['#5a3a22', 0.8, 0, 0], ['#523420', 0.8, 0, 0]];
  const stake = (B, hh, r, i) => { const v = i % LOGS; CK.share(B, 'log|' + [hh.toFixed(2), r, v].join(), 1, (K, b) => { HD.tol *= 1.5; CK.log(b, r, hh, 0.52, v * 13 + 7, WOODS[v % 3]); }); };
  CB.palisade = function (B, r, h, n) { if (!B.kd) return ORIG.palisade.call(CB, B, r, h, n); r *= CB.rk; const H = [0.92, 1.04, 0.97, 1.09, 0.99];
    n *= 2;   // V6.2 left gaps you could walk through
    for (let i = 0; i < n; i++) { const a = i / n * TAU, v = (i * 7 + (i >> 2)) % LOGS; B.push().t(cos(a) * r, 0, sin(a) * r).ry(i * 1.7); stake(B, h * H[v], Math.min(0.3, +(TAU * r / n * 0.49).toFixed(3)), v); B.pop(); }
    const seg = TAU * r / 24; for (let i = 0; i < 24; i++) { const a = (i + 0.5) / 24 * TAU; B.push().t(cos(a) * (r - 0.3), h * 0.55, sin(a) * (r - 0.3)).ry(-a + PI / 2); CK.share(B, 'palrail|' + seg.toFixed(2), 1, (K, b) => { HD.tol *= 1.8; b.mat('woodDark'); b.sweep([[-seg / 2 - 0.12, 0.01, 0], [0, -0.02, 0], [seg / 2 + 0.12, 0.01, 0]], 0.085, { n: 8, sub: 2 }); b.sweep([[-seg / 2 - 0.12, -0.8, 0], [seg / 2 + 0.12, -0.8, 0]], 0.08, { n: 8 }); for (const x of [-0.33, 0.33]) for (const y of [0, -0.8]) { b.mat(['#b89c62', 0.95, 0, 0]); const f = CK.fine(b); for (const g of [-1, 1]) f.push().t(x * seg + g * 0.03, y, 0).rz(PI / 2 + g * 0.35).torus(0.1, 0.02, 9, 4).pop(); } }); B.pop(); } };
  CB.fence = function (B, r, n) { if (!B.kd) return ORIG.fence.call(CB, B, r, n); r *= CB.rk; const seg = TAU * r / n; const cane = (b, L, rr) => { b.revolve([[0, -L / 2], [rr, -L / 2], ...[0.2, 0.5, 0.8].flatMap(t => [[rr * 0.96, L * (t - 0.5) - rr * 0.35], [rr * 1.14, L * (t - 0.5)], [rr * 0.96, L * (t - 0.5) + rr * 0.35]]), [rr * 0.95, L / 2], [0, L / 2]], 8, { angle: 60 }); };
    for (let i = 0; i < n; i++) { const a = i / n * TAU; B.push().t(cos(a) * r, 0, sin(a) * r).ry(-a + PI / 2); CK.share(B, 'canefence|' + seg.toFixed(2), 1, (K, b) => {
      b.mat(['#8d7a4a', 0.8, 0, 0]).push().t(0, 0.72, 0); cane(b, 1.46, 0.085); b.pop(); b.mat(['#a2905a', 0.8, 0, 0]); for (const y of [0.5, 1.1]) { b.push().t(seg / 2, y, 0.09).rz(PI / 2 + 0.01); cane(b, seg + 0.3, 0.05); b.pop(); } for (const x of [0.25, 0.5, 0.75]) { b.push().t(seg * x, 0.66, 0.02).rz((x - 0.5) * 0.06); cane(b, 1.2, 0.034); b.pop(); }
      for (const y of [0.5, 1.1]) CK.lash(b, 0, y, 0.02, 0.1, 2, 0.016, ['#4a3a24', 0.95, 0, 0]); }); B.pop(); } };
  // the outer wall's first form: the same logs, bound to a rail
  const outer0 = CB.outerWall;
  CB.outerWall = function (B, a, r, m, ash) { if (m !== 0 || !B.kd) return outer0.call(CB, B, a, r, m, ash);
    const half = TAU / 16, n = 7, seg = 2 * half * r / n, H = [2.3, 2.45, 2.6, 2.38, 2.52];
    for (let i = 0; i < n; i++) { const aa = a - half + (i + 0.5) / n * 2 * half, x = cos(aa) * r, z = sin(aa) * r, gy = X.World.groundY(x, z) - (X.World.castleH || 0); B.push().t(x, gy, z).ry(-aa + PI / 2);
      for (let q = 0; q < 4; q++) { const v = (i * 4 + q * 3) % LOGS; B.push().t(-seg / 2 + (q + 0.5) * seg / 4, -0.05, 0).ry(i * 2.1 + q); stake(B, H[v], Math.min(0.225, seg / 7.6), v); B.pop(); }
      CK.share(B, 'outrail|' + seg.toFixed(2), 1, (K, b) => { b.mat('woodDark'); for (const y of [1.35, 0.55]) { b.sweep([[-seg / 2 - 0.08, y, -0.29], [seg / 2 + 0.08, y, -0.29]], 0.075, { n: 8 }); } b.mat(['#b89c62', 0.95, 0, 0]); for (const g of [-1, 1]) for (const y of [1.35, 0.55]) b.push().t(-seg / 8 + g * 0.03, y, -0.27).rz(PI / 2 + g * 0.35).torus(0.1, 0.02, 9, 4).pop(); });
      B.pop(); } };
  // the stakes in front of it: hewn points lashed in pairs; iron-shod from grade 1, blue steel at grade 4
  CB.spikes = function (B, a, wr, g) {   // hundreds of them stand round the wall: few sides, soft shading
    const half = TAU / 16, rows = g >= 2 ? 2 : 1, n = 11, tip = g >= 4 ? ['#bfe8ff', 0.2, 1, 1.4] : g >= 1 ? 'iron' : ['#c9a878', 0.8, 0, 0], t0 = HD.tol, o = { n: 5, sub: 1, caps: 'none' }; HD.tol = 0.05;
    for (let row = 0; row < rows; row++) { const r = wr + 0.7 + row * 0.75; for (let i = 0; i < n; i++) { const aa = a - half + (i + 0.5 + row * 0.5) / n * 2 * half; B.push().t(cos(aa) * r, 0.35, sin(aa) * r).ry(-aa + PI / 2);
      for (const off of [-0.18, 0.18]) { const R = 1 + 0.12 * sin(i * 5.1 + off * 9), x = off * 0.9; B.mat(g >= 1 ? 'woodDark' : 'woodLight').sweep([[off * 1.25, -0.52, -0.44], [x, 0.42 * R, 0.4 * R]], [0.1, 0.075], o);
        B.mat(tip).sweep([[x, 0.36 * R, 0.34 * R], [x, 0.48 * R, 0.46 * R], [x, 0.44 * R + 0.36, 0.42 * R + 0.34]], [0.1, 0.09, 0.004], o); if (g >= 3) B.mat('iron').sweep([[off, 0.1, 0.08], [off * 1.1, 0.34, -0.02]], [0.05, 0.004], o); }
      B.mat(g >= 2 ? 'iron' : ['#b89c62', 0.95, 0, 0]).sweep([[-0.32, 0.02, 0.03], [0.32, 0.02, 0.03]], 0.035, o); B.pop(); } }
    HD.tol = t0; };

  // ------------------------------------------------ the bell pavilion
  CK.piece('shoro', 0.85, (b, K) => {
    K.stoneBase(1.72, 1.72, 1.5, 1.5, 0, 0.74, FIN.stone, { size: 0.5 }); K.mat(FIN.stone, 0.85); K.box(0, 0.76, 0, 3.1, 0.1, 3.1);
    for (const sx of [-1, 1]) for (const sz of [-1, 1]) { b.mat('stone').push().t(sx * 1.13, 0.86, sz * 1.13).s(1, 0.5, 1).sphere(0.24).pop(); b.mat(['#6a2a18', 0.6, 0, 0]).sweep([[sx * 1.14, 0.85, sz * 1.14], [sx * 1.06, 3.5, sz * 1.06]], [0.16, 0.135], { n: 12 }); }
    b.mat(['#6a2a18', 0.6, 0, 0]); for (const y of [1.25, 3.05, 3.42]) for (const g of [-1, 1]) { b.push().t(0, y, g * 1.1).box(y > 3.2 ? 3.0 : 2.7, 0.16, 0.13, 0.03).pop().push().t(g * 1.1, y - 0.05, 0).box(0.13, 0.16, y > 3.2 ? 3.0 : 2.7, 0.03).pop(); } b.push().t(0, 3.5, 0).box(2.4, 0.2, 0.24, 0.04).pop();
    b.mat(['#8a5a32', 0.4, 1, 0.1]).push().t(0, 2.3, 0).revolve([[0, 1.05], [0.3, 1.02], [0.52, 0.86], [0.6, 0.6], [0.655, 0.52], [0.64, 0.46], [0.7, -0.05], [0.74, -0.12], [0.735, -0.22], [0.79, -0.6], [0.86, -0.66], [0.87, -0.76], [0.93, -0.9], [0.96, -1.0], [0.84, -1.0], [0.6, 0.4], [0, 0.6]].reverse(), 26, { open: true, angle: 45 }).pop();
    for (let j = 0; j < 3; j++) for (let i = 0; i < 16; i++) { const a = (i + 0.5) / 16 * TAU; if (i % 4 === 3) continue; const y = 2.44 + j * 0.13, r = 0.695 - j * 0.02; b.push().t(cos(a) * r, y, sin(a) * r).sphere(0.034).pop(); }
    for (const g of [-1, 1]) b.sweep([[g * 0.13, 3.3, 0], [g * 0.17, 3.44, 0], [0, 3.56, 0]], 0.05, { n: 7, sub: 3 });
    b.mat('gold').push().t(0, 1.98, 0.8).rx(PI / 2 - 0.1).cyl(0.12, 0.12, 0.05).pop();
    b.mat('woodLight').push().t(0, 1.98, 1.42).rx(PI / 2).cyl(0.1, 0.1, 0.95).pop(); b.mat('rope'); for (const z of [1.1, 1.75]) b.sweep([[0, 1.98, z], [0, 3.35, z * 0.75]], 0.02, { n: 5 });
    K.irimoya(b, { ex: 2.1, ez: 2.1, y: 3.35, h: 1.6, wx: 1.1, wz: 1.1, gx: 1.15, gz: 1.0, fin: FIN.tile, rh: 0.34, fascia: '#8a3a22', rafter: ['#6a2a18', 0.6, 0, 0], soffit: ['#b08a60', 0.9, 0, 0], wall: ['#7a5a3a', 0.85, 0, 0] });
  });

  // ------------------------------------------------ the five-storey pagoda: vermilion posts and rails, white panels, a tall ringed finial
  const pag0 = CB.pagoda;
  CB.pagoda = function (B, x, z, s, roof) { if (!B.kd) return pag0.call(CB, B, x, z, s, roof); B.push().t(x, 0, z).s(s); CK.share(B, 'pagoda|' + JSON.stringify(roof), 0.95, (K, b) => { HD.tol *= 1.8;
    const red = ['#b8291f', 0.6, 0, 0], dk = ['#7a1e16', 0.5, 0, 0]; K.stoneBase(1.5, 1.5, 1.32, 1.32, 0, 0.56, FIN.stone, { size: 0.45 }); K.mat(FIN.stone, 0.85); K.box(0, 0.58, 0, 2.7, 0.08, 2.7);
    let y = 0.62, w = 1.9;
    for (let k = 0; k < 5; k++) { const h = 1.0 - k * 0.06;
      b.mat(['#ebe6dc', 0.9, 0, 0]).push().t(0, y + h / 2, 0).box(w * 0.94, h, w * 0.94, 0.01).pop();
      for (let q = 0; q < 4; q++) { b.push().ry(q * PI / 2); b.mat(red); for (const u of [-1, -0.36, 0.36]) b.push().t(u * w / 2 * 0.97, y + h / 2, w / 2 * 0.97).box(0.11, h, 0.11, 0.03).pop(); for (const v of [0.08, 0.74, 0.93]) b.push().t(0, y + h * v, w / 2 * 0.985).box(w * 1.02, 0.075, 0.07, 0.015).pop();
        for (const u of [-0.7, 0.7]) b.mat(dk).push().t(u * w / 2, y + h * 0.42, w / 2 * 0.95).box(w * 0.18, h * 0.42, 0.03, 0.008).pop(); b.mat(dk).push().t(0, y + h * 0.41, w / 2 * 0.96).box(w * 0.32, h * 0.6, 0.04, 0.01).pop(); { const f = CK.fine(b); f.mat('gold'); for (const g of [-1, 1]) f.push().t(g * 0.05, y + h * 0.42, w / 2 * 0.985).sphere(0.025).pop(); }
        if (k) { const b0 = b, b1 = CK.fine(b0); { const b = b1; b.mat(red); for (const v of [0.12, 0.26]) b.push().t(0, y + v, w / 2 + 0.2).box(w + 0.46, 0.035, 0.035, 0.008).pop(); for (let i = 0; i <= 6; i++) b.push().t((i / 6 - 0.5) * (w + 0.4), y + 0.15, w / 2 + 0.2).box(0.035, 0.28, 0.035, 0.008).pop(); } }
        b.pop(); }
      const e = w / 2 + 0.6, t = k < 4 ? w * 0.44 : 0.1; K.at(b); K.skirt({ ex: e, ez: e, tx: t, tz: t, y: y + h - 0.02, h: k < 4 ? 0.4 : 0.7, wx: w / 2, wz: w / 2, fin: [roof, 0.5, 0.25, 0], lift: 0.2, pitch: 0.3, fascia: '#a3241b', rafter: dk, soffit: ['#c8a070', 0.9, 0, 0] });
      const fb = CK.fine(b); fb.mat('gold'); for (const gx of [-1, 1]) for (const gz of [-1, 1]) fb.push().t(gx * (e - 0.1), y + h - 0.03, gz * (e - 0.1)).revolve([[0, 0.09], [0.035, 0.07], [0.045, -0.04], [0.06, -0.07], [0, -0.07]], 8, { angle: 60 }).pop();
      y += h + 0.36; w *= 0.88; }
    b.mat('gold').push().t(0, y, 0); b.revolve([[0, 0], [0.2, 0], [0.2, 0.1], [0.15, 0.14], [0.17, 0.22], [0.07, 0.3], [0.045, 0.34], [0.03, 1.9], [0, 1.9]], 10, { angle: 50 }); for (let i = 0; i < 9; i++) { b.push().t(0, 0.44 + i * 0.125, 0).torus(0.2 - i * 0.012, 0.024, 14, 5).pop(); }
    for (let q = 0; q < 4; q++) b.push().ry(q * PI / 2).sheet(4, 5, (u, v) => { const r = 0.02 + u * 0.15 * sin(v * PI * 0.9 + 0.15) * (0.8 + 0.3 * sin(v * 12)); return [r, 1.56 + v * 0.36, 0]; }).pop();
    b.push().t(0, 1.98, 0).revolve([[0, -0.08], [0.07, -0.05], [0.08, 0.02], [0.04, 0.09], [0, 0.17]], 10, { angle: 80 }).pop(); b.pop();
  }); B.pop(); };

  // ------------------------------------------------ houses: V6.2's own kit builds them; stone feet, doors and lit windows done again, each a shared piece
  CK.piece('kura', 0.85, (b, K, gold) => {
    K.stoneBase(1.92, 1.52, 1.75, 1.35, 0, 0.62, FIN.stoneDark, { size: 0.42 }); K.wall(3.2, 2.4, 2.4, 0.6, { fin: FIN.plaster });
    for (const g of [-1, 1]) K.window(K.face(g * 1.6, 2.35, 0, g, 0), 0.6, 0.5, { shutter: true });
    K.det = true;   // the black-and-white lattice (namako) of a storehouse's foot
    b.mat(['#2a2a2c', 0.6, 0, 0]).push().t(0, 0.95, 0).box(3.26, 0.66, 2.46, 0.02).pop(); b.mat(['#e6e0d4', 0.88, 0, 0]);
    for (const g of [-1, 1]) { for (let i = 0; i < 9; i++) if (g < 0 || Math.abs(i - 4) > 1.5) for (const t of [-1, 1]) b.push().t(-1.42 + i * 0.355, 0.95, g * 1.235).rz(t * PI / 4).box(0.05, 0.62, 0.03, 0.012).pop(); for (let i = 0; i < 6; i++) for (const t of [-1, 1]) b.push().t(g * 1.635, 0.95, -0.89 + i * 0.355).rx(t * PI / 4).box(0.03, 0.62, 0.05, 0.012).pop(); }
    K.det = false;
    b.mat('stone').push().t(0, 0.3, 1.62).box(1.5, 0.3, 0.5, 0.05).pop(); b.mat(['#e6e0d4', 0.88, 0, 0]).push().t(0, 1.42, 1.24).box(1.34, 1.75, 0.16, 0.03).pop(); b.mat('woodDark').push().t(0, 1.38, 1.3).box(1.0, 1.55, 0.1, 0.02).pop(); b.mat('iron'); for (const y of [0.95, 1.4, 1.85]) b.push().t(0, y, 1.355).box(0.98, 0.07, 0.03, 0.01).pop(); b.mat('gold').push().t(0, 1.4, 1.38).rx(PI / 2).cyl(0.1, 0.1, 0.05).pop();
    for (const g of [-1, 1]) b.mat(['#e6e0d4', 0.88, 0, 0]).push().t(g * 0.98, 1.42, 1.38).ry(g * 0.75).box(0.6, 1.7, 0.12, 0.03).pop();
    K.at(b); K.tiled(4.0, 3.4, 1.2, 3.0, gold ? { lin: [0.77, 0.5, 0.09], f: [0.25, 1, 0.15] } : FIN.tile);
    b.mat(gold ? 'gold' : 'plaster'); for (const g of [-1, 1]) b.push().t(g * 1.83, 3.45, 0).rz(PI / 2).cyl(0.2, 0.2, 0.05).pop();
  });
  for (const [nm, W, w, d, h] of [['minka', 0.95, 3.1, 2.4, 0.5], ['hut', 0.88, 1.6, 1.3, 0.3]]) { const old = ORIG[nm];
    CK.piece(nm, W, (b, K, roof) => { K.stoneBase(w + 0.12, d + 0.12, w - 0.02, d - 0.02, 0, h + 0.01, nm === 'hut' ? FIN.stoneDark : FIN.stone, { size: 0.42 }); old.call(CB, b, 0, 0, 0, 0.999, roof);
      if (nm === 'minka') { b.mat('woodDark'); for (let i = 0; i < 5; i++) b.push().t(1.15 + i * 0.225, 1.6, 2.17).box(0.03, 0.62, 0.03, 0.006).pop(); for (const y of [1.45, 1.75]) b.push().t(1.6, y, 2.175).box(0.92, 0.025, 0.03, 0.006).pop();
        // life under the eaves: jars, a stack of firewood, strung persimmons
        b.mat(['#6a4630', 0.6, 0, 0]); for (const [x, s] of [[-2.3, 1], [-1.9, 0.75]]) b.push().t(x, 0.68, 2.6).s(s).revolve([[0, 0], [0.14, 0], [0.24, 0.18], [0.24, 0.32], [0.15, 0.44], [0.17, 0.5], [0, 0.5]], 14, { angle: 60 }).pop();
        const R = mulberry32(8); for (let j = 0; j < 4; j++) for (let i = 0; i < 6 - j; i++) { tone(b.mat('woodLight'), 0.7 + 0.5 * R()); b.push().t(3.12, 0.62 + j * 0.15, -1.6 + i * 0.17 + j * 0.08).rz(PI / 2).cyl(0.08, 0.075, 0.5, 7).pop(); }
        for (let i = 0; i < 3; i++) for (let k = 0; k < 4; k++) b.mat(['#e0702a', 0.5, 0, 0.05]).push().t(0.35 + i * 0.16, 2.3 - k * 0.15, 2.95).s(1, 0.85, 1).sphere(0.055).pop(); } }); }
  // sheaves of rice hung over the drying rack (V6.2: one yellow box)
  X.MB.prototype.sheaves = function (w, h) { const n = Math.round(w / 0.17), R = mulberry32(21), c = this.cur; for (let i = 0; i < n; i++) for (const g of [-1, 1]) { const x = -w / 2 + (i + 0.5) * w / n, k = 0.8 + 0.4 * R(); this.cur = { ...c, c: c.c.map(v => v * k) }; this.push().t(x, 0, 0).rz((R() - 0.5) * 0.16).sweep([[0, h * 0.52, 0], [0, h * 0.2, g * 0.12], [0, -h * (0.55 + 0.12 * R()), g * 0.2]], [0.045, 0.06, 0.12], { n: 6, sub: 2 }).pop(); } this.cur = c; return this; };

  // the great keep's stone foot: the same for every stage of a tier
  CB.base = function (B, ...a) { if (!B.kd) return ORIG.base.call(CB, B, ...a); CK.share(B, 'base|' + JSON.stringify(a), 1.15, (K, b) => ORIG.base.call(CB, b, ...a)); };
})();
