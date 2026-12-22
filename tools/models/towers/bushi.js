// Troops: a warlord's great helmet over a snarling iron half-mask with burning eyes: ribbed bowl, laced neck guard flaring in five lames, turned-back
// wings, gold hoe-shaped horns with a cog between them, two great swords crossed behind.
(c, TW) => {
  const { M, head: B, out } = c, X = window.__ksx, { TAU, lerp } = X, K = window.__ks.B16.towerKit(B, M), T = TW.shapes(B), A = TW.files.lib_arms(B, TW), H2 = Math.PI / 2, D = Math.PI / 180, lac = TW.like(M.lac, { k: 0.8, r: 0.34 }), Y = 1.28, R = 0.74; HD.tol *= 1.25;
  T.turntable(1.06, 0.2, K.dark, K.brass, { studs: 16, sr: 0.034 });
  // the armour stand under it: a collar of lames
  B.mat(K.iron); B.revolve(HD.fillet([[0, 0.18], [0.74, 0.18], [0.6, 0.34], [0.42, 0.44], [0.36, 0.9], [0, 0.9]], 0.05), 26, { angle: 44 }); B.mat(K.brass); B.push().t(0, 0.31, 0).torus(0.65, 0.03).pop();
  // the bowl: sixteen plates, each seam a raised rib running to the crown
  const bowl = (t) => [Math.pow(Math.cos(t * H2), 0.72) * R, Math.sin(t * H2) * 0.66];
  B.mat(K.iron); { const n = 64, rows = []; for (let j = 0; j <= 12; j++) { const [r, y] = bowl(j / 12); rows.push(Array.from({ length: n }, (_, i) => { const a = i / n * TAU, k = 1 + 0.018 * Math.abs(Math.sin(a * 8)); return [Math.sin(a) * r * k, Y + y, Math.cos(a) * r * 1.08 * k]; })); } B.surf(rows.reverse(), { close: true, open: true, angle: 60 }); }
  B.mat(K.brass); for (let i = 0; i < 16; i++) { const a = i / 16 * TAU, P = [0.02, 0.25, 0.5, 0.72, 0.9].map(t => { const [r, y] = bowl(t); return [Math.sin(a) * (r + 0.012), Y + y + 0.006, Math.cos(a) * (r + 0.012) * 1.08]; }); B.sweep(P, [0.022, 0.02, 0.018, 0.014, 0.01], { sub: 2, n: 5 }); if (i % 2 === 0) for (const t of [0.16, 0.36, 0.55]) { const [r, y] = bowl(t), b = a + TAU / 32; B.rivet([Math.sin(b) * r * 1.01, Y + y, Math.cos(b) * r * 1.09], [Math.sin(b) * 3, Y + y + t * 2, Math.cos(b) * 3], 0.026); } }
  B.push().t(0, Y + 0.66, 0); B.revolve(HD.fillet([[0.2, -0.04], [0.2, 0.01], [0.13, 0.05], [0.12, 0.1], [0.07, 0.12], [0.05, 0.06], [0, 0.05]], 0.015), 18, { open: true, angle: 45 }); B.pop();
  B.mat(K.brass); { const P = []; for (let i = 0; i < 28; i++) { const a = i / 28 * TAU; P.push([Math.sin(a) * (R + 0.02), Y - 0.01, Math.cos(a) * (R + 0.02) * 1.08]); } B.sweep(P, 0.036, { loop: true, sub: 1, n: 7 }); }
  // the neck guard: five lames, each wider and lower, tied with rows of cord
  for (let j = 0; j < 5; j++) { const y1 = Y - 0.02 - j * 0.115, y0 = y1 - 0.165, r1 = R + 0.03 + j * 0.075, f = (y) => r1 + (y1 - y) * 0.62, a0 = 62 - j * 2, a1 = 298 + j * 2; B.mat(j % 2 ? lac : K.plate); B.wrap(f, a0, a1, y0, y1, 0.03, { rim: 0.6, nv: 2 });
    B.mat(j === 4 ? K.brass : M.cloth); const n = 17; for (let i = 0; i < n; i++) { const a = lerp(a0 + 6, a1 - 6, i / (n - 1)) * D, q = (y, h) => [Math.sin(a) * (f(y) + h), y, Math.cos(a) * (f(y) + h)]; if (j < 4) B.sweep([q(y0 + 0.075, 0.035), q(y0 + 0.03, 0.05), q(y0 - 0.02, 0.062)], 0.017, { sub: 1, n: 5, flat: [1.5, 0.7], wear: 0 }); else B.rivet(q(y0 + 0.07, 0.03), q(y0 + 0.07, 1), 0.026); } }
  // the turned-back wings with their crests
  for (const s of [-1, 1]) { B.mat(lac); B.bent((u, v) => { const a = lerp(58, 34, u) * D, r = R * 1.06 + 0.06 + u * 0.36 + 0.05 * Math.sin(u * 3); return [s * (Math.sin(a) * r + u * 0.22), Y - 0.26 + v * 0.36 + u * 0.08 * v, Math.cos(a) * r * 0.98 - u * 0.14]; }, 6, 4, 0.035, { rim: 0.8, c: [s * 0.5, Y - 0.1, -3] }); B.mat(K.brass); B.push().t(s * 0.76, Y - 0.06, 0.8).ry(s * 0.35).rx(H2); B.revolve(HD.fillet([[0.12, 0], [0.12, 0.03], [0.085, 0.045], [0, 0.05]], 0.012), 16, { open: true }); A.tomoe(0.09, K.dark, 0.055); B.pop(); }
  // the visor
  B.mat(lac); B.bent((u, v) => { const a = lerp(-62, 62, u) * D, r = R + 0.02 + v * 0.3 * Math.pow(Math.cos(a), 0.6); return [Math.sin(a) * r, Y + 0.03 - v * 0.07 + 0.05 * Math.sin(v * 3.1), Math.cos(a) * r * 1.08]; }, 12, 3, 0.03, { rim: 0.9, c: [0, Y - 1, 0] });
  B.mat(K.brass); B.sweep(Array.from({ length: 11 }, (_, i) => { const a = lerp(-62, 62, i / 10) * D, r = R + 0.32 * Math.pow(Math.cos(a), 0.6); return [Math.sin(a) * r, Y - 0.028, Math.cos(a) * r * 1.08]; }), 0.026, { sub: 1, n: 6 });
  // the face: black behind the mask, eyes, an iron half-mask with a hooked nose, a snarl of teeth, a moustache
  B.mat(TW.own('#0c0908', 0.9, 0, 0, 'plain')); B.push().t(0, Y - 0.2, 0.02).s(1, 0.7, 1).sphere(0.57).pop();
  B.mat(K.rust); B.sculpt([{ b: [[0, Y - 0.5, 0.4], [0.42, 0.24, 0.36]] }, { b: [[0, Y - 0.68, 0.6], [0.2, 0.13, 0.18]], k: 0.1 }, { s: [[0, Y - 0.2, 0.68], [0, Y - 0.38, 0.86], 0.05, 0.085], k: 0.07 }, { b: [[0.25, Y - 0.34, 0.6], [0.14, 0.09, 0.12]], k: 0.07, mir: true }, { s: [[0.1, Y - 0.14, 0.7], [0.36, Y - 0.06, 0.52], 0.045, 0.035], k: 0.04, mir: true }, { b: [[0, Y - 0.55, 0.82], [0.2, 0.07, 0.16]], cut: true, k: 0.03 }], { cell: 0.038, base: true });
  B.mat(TW.like(K.eye, { e: K.eye[3] * 1.1 })); for (const s of [-1, 1]) B.push().t(s * 0.19, Y - 0.235, 0.62).rz(s * 0.28).s(1.6, 0.7, 0.8).sphere(0.078).pop();
  B.mat(K.spike); for (const [x, u, l] of [[0.15, -1, 0.1], [0.07, 1, 0.055], [0.0, 1, 0.05], [0.13, 1, 0.055]]) for (const s of x ? [-1, 1] : [1]) B.push().t(s * x, Y - 0.55 + (u > 0 ? 0.055 : -0.04), 0.745 - x * 0.35).thorn(0.026, l, u > 0).pop();
  B.mat(TW.H.straw); for (const s of [-1, 1]) for (const k of [0, 1, 2]) B.sweep([[s * 0.06, Y - 0.455, 0.84], [s * (0.2 + k * 0.03), Y - 0.45 - k * 0.03, 0.8], [s * (0.36 + k * 0.02), Y - 0.54 - k * 0.07, 0.68]], [0.03, 0.026, 0.004], { sub: 3, n: 5, wear: 0 });
  // horns and the cog
  const g = A.gold; for (const s of [-1, 1]) { const P = [[0.1, 0.12, 0.86], [0.3, 0.34, 0.95], [0.5, 0.72, 0.97], [0.64, 1.12, 0.92], [0.62, 1.42, 0.86]].map(([x, y, z]) => [s * x, Y + y, z]); B.mat(g); B.sweep(P, [0.075, 0.1, 0.105, 0.12, 0.02], { sub: 4, n: 8, flat: [1, 0.26], up: [0, 0, 1] }); B.sweep([[s * 0.655, Y + 1.0, 0.94], [s * 0.76, Y + 1.12, 0.93], [s * 0.78, Y + 1.27, 0.9]], [0.05, 0.04, 0.004], { sub: 3, n: 6, flat: [1, 0.3], up: [0, 0, 1] }); }
  B.mat(K.dark); B.sweep([[0, Y - 0.02, 0.78], [0, Y + 0.12, 0.86], [0, Y + 0.2, 0.87]], 0.06, { sub: 2, n: 8 }); K.tgear(0, Y + 0.22, 0.95, 0.21, 'z', 0.35, g, 0.06, false); B.mat(K.fire); B.push().t(0, Y + 0.22, 0.985).s(1, 1, 0.6).sphere(0.075).pop();
  // the swords
  for (const s of [-1, 1]) { B.push().t(-s * 0.36, 1.0, -0.98 - (s > 0 ? 0.07 : 0)).rz(-s * 0.62); if (s < 0) B.ry(Math.PI); A.katana(1.85, 0.125, { grip: 0.55, curve: 0.12, guard: 0.15, tassel: M.cloth }); B.pop(); }
  B.mat(K.dark); T.beam([0, 0.1, -0.86], [0, 1.45, -0.94], 0.12, 0.1); B.mat(K.brass); B.push().t(0, 1.62, -1.08).rx(-H2).cyl(0.1, 0.12, 0.06, 14).pop();
  out.static = true;
}
