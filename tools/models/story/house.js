// A farmhouse of the valley for the opening story: thick thatch with rounded corners over a timber frame, plaster, a veranda and paper windows.
// Metres before scaling, +Z the front, ground at 0. The windows' paper is not here: story_set.gd puts it behind the lattices (WINDOWS), so
// every house can be lit, or go dark, on its own.
(() => {
  const H = window.HERO, m = H.mat, TAU = Math.PI * 2, { mulberry32 } = window.__ksx;
  H.STORY.house = () => {
    const S = new H.Skin({ b: [0, 0, 0] }, ['b']), rnd = mulberry32(11), HX = 2.35, HZ = 1.55, FL = 0.42, TOP = 2.35;
    const wood = m.wood('#5a3a26'), dark = m.wood('#3d271b'), deck = m.wood('#8a5f3e'), plaster = [H.hex('#efe0c4'), 0.92, 0, 0, H.K.plain], stone = (c) => [H.hex(c), 0.9, 0, 0, H.K.stone];
    const part = (f) => { const B = H.mb(); f(B); S.kit(B, 'b', { at: [0, 0, 0] }); }, box = (B, x, y, z, w, h, d) => { B.push().t(x, y, z); B.box(w, h, d); B.pop(); };
    // footing: round field stones, half in the ground
    part(B => { const ring = []; for (let x = -HX; x <= HX; x += 0.44) ring.push([x, HZ + 0.62], [x, -HZ]); for (let z = -HZ; z <= HZ + 0.6; z += 0.44) ring.push([-HX, z], [HX, z]);
      for (const [x, z] of ring) { const r = 0.2 + 0.07 * rnd(); B.use(stone(['#8d8a84', '#9a958a', '#7d7c7a'][rnd() * 3 | 0])); B.push().t(x + 0.05 * (rnd() - 0.5), 0.13, z).ry(rnd() * TAU).s(1.15, 0.85, 1); B.sphere(r, 1); B.pop(); }
      B.use(stone('#a39d90')); box(B, 0.55, 0.12, HZ + 1.05, 0.95, 0.24, 0.5); });   // the step
    // floor and veranda: boards
    part(B => { B.use(dark); box(B, 0, FL - 0.09, 0.3, HX * 2 + 0.1, 0.14, HZ * 2 + 0.75); B.use(deck); for (let i = 0; i < 4; i++) box(B, 0, FL, HZ + 0.12 + i * 0.165, HX * 2 + 0.16, 0.05, 0.15); });
    // walls: plaster over a boarded foot, the timber frame standing proud of both
    part(B => { B.use(plaster); box(B, 0, (FL + TOP) / 2 + 0.2, -HZ, HX * 2, TOP - FL - 0.4, 0.08); for (const s of [-1, 1]) box(B, s * HX, (FL + TOP) / 2 + 0.2, 0, 0.08, TOP - FL - 0.4, HZ * 2);
      box(B, 0, TOP - 0.12, HZ, HX * 2, 0.5, 0.07); box(B, 1.9, 1.35, HZ, 0.9, 1.9, 0.07);
      B.use(m.wood('#6b4730')); for (const s of [-1, 1]) for (let i = 0; i < 10; i++) box(B, s * (HX + 0.03), FL + 0.33, -HZ + 0.16 + i * 0.31, 0.05, 0.66, 0.28); for (let i = 0; i < 15; i++) box(B, -HX + 0.16 + i * 0.314, FL + 0.33, -HZ - 0.03, 0.28, 0.66, 0.05); });
    part(B => { B.use(wood); const post = (x, z, r = 0.085, y1 = TOP + 0.05) => { B.push().t(x, (FL + y1) / 2 - 0.05, z); B.box(r * 2, y1 - FL + 0.1, r * 2); B.pop(); };
      for (const x of [-HX, -0.78, 0.0, 1.12, HX]) post(x, HZ + 0.02); for (const x of [-HX, -0.8, 0.8, HX]) post(x, -HZ - 0.03); for (const s of [-1, 1]) for (const z of [-0.5, 0.5]) post(s * (HX + 0.04), z, 0.07);
      B.use(dark); for (const x of [-HX, -0.78, 1.12, HX]) post(x, HZ + 0.68, 0.07, TOP - 0.02);   // the veranda's posts
      for (const y of [FL + 0.7, TOP - 0.05]) { box(B, 0, y, -HZ - 0.03, HX * 2, 0.09, 0.13); for (const s of [-1, 1]) box(B, s * (HX + 0.03), y, 0, 0.13, 0.09, HZ * 2); }
      box(B, 0, 1.98, HZ + 0.03, HX * 2, 0.1, 0.14); box(B, 0, TOP - 0.05, HZ + 0.68, HX * 2 + 0.3, 0.12, 0.13); });
    // lattices of the windows (WINDOWS in story_set.gd: the paper just behind them)
    part(B => { const lat = (cx, cy, w, h, z, nx, ny, ry = 0, x = 0) => { B.push(); if (ry) B.t(x, 0, 0).ry(ry); B.use(dark); for (let i = 0; i <= nx; i++) box(B, cx - w / 2 + w * i / nx, cy, z, i % nx ? 0.022 : 0.06, h, 0.045); for (let j = 0; j <= ny; j++) box(B, cx, cy - h / 2 + h * j / ny, z, w, j % ny ? 0.022 : 0.06, 0.045); B.pop(); };
      lat(-1.94, 1.2, 0.72, 1.46, HZ, 3, 5); lat(-1.18, 1.2, 0.72, 1.46, HZ + 0.03, 3, 5); lat(0.56, 1.2, 1.0, 1.46, HZ - 0.02, 4, 5); lat(-0.39, 1.2, 0.7, 1.46, HZ + 0.03, 3, 5);
      for (const s of [-1, 1]) lat(0, 1.62, 0.8, 0.62, HX + 0.05, 5, 3, s * Math.PI / 2); lat(0, 1.62, 1.3, 0.62, HZ + 0.05, 8, 3, Math.PI); });
    // the roof: one thick skin of thatch, square with round corners, swelling out to its eaves; a second, shorter coat on top
    const thatch = (rows, c0, c1) => part(B => { rows.forEach((_, j) => { if (!j) return; const pr = [rows[j - 1], rows[j]].map(([y, a, b, n = 7]) => { const L = []; for (let i = 0; i < 64; i++) { const t = (i + 0.5) / 64 * TAU, c = Math.cos(t), s = Math.sin(t), q = Math.pow(Math.pow(Math.abs(c), n) + Math.pow(Math.abs(s), n), -1 / n); const sag = 0.05 * Math.sin(t * 9) * 0.35; L.push([c * q * a, y + sag * 0.4, s * q * b + 0.3]); } return L; });
        B.use(m.straw(H.mix(H.hex(c0), H.hex(c1), j / rows.length))); B.surf(pr, { close: true, angle: 180 }); }); });
    const Y = TOP - 0.02;
    thatch([[Y + 0.18, 2.2, 1.7], [Y - 0.1, 2.95, 2.32], [Y - 0.13, 3.05, 2.42], [Y + 0.0, 3.13, 2.5], [Y + 0.2, 3.1, 2.46], [Y + 0.55, 2.88, 2.14], [Y + 1.05, 2.58, 1.64], [Y + 1.55, 2.3, 1.1], [Y + 1.95, 2.1, 0.62], [Y + 2.2, 2.0, 0.3], [Y + 2.3, 1.95, 0.02]], '#957643', '#b3924f');
    thatch([[Y + 0.98, 2.55, 1.62], [Y + 0.96, 2.68, 1.8], [Y + 1.06, 2.7, 1.8], [Y + 1.2, 2.6, 1.62], [Y + 1.62, 2.36, 1.12], [Y + 2.0, 2.15, 0.66], [Y + 2.28, 2.05, 0.32], [Y + 2.38, 2.0, 0.02]], '#a58449', '#c4a45f');
    // the ridge: bundles of reed under crossed poles
    part(B => { B.use(m.straw('#8f7040')); B.sweep([[-2.2, Y + 2.36, 0.3], [0, Y + 2.33, 0.3], [2.2, Y + 2.36, 0.3]], 0.17, { n: 12, sub: 3 }); B.use(dark);
      for (let i = 0; i < 5; i++) { const x = -1.8 + i * 0.9; for (const s of [-1, 1]) B.sweep([[x + s * 0.03, Y + 1.98, 0.3 + s * 0.62], [x + s * 0.03, Y + 2.86, 0.3 - s * 0.34]], [0.055, 0.045], { n: 8 }); }
      for (const s of [-1, 1]) B.sweep([[-2.3, Y + 2.42, 0.3 + s * 0.17], [2.3, Y + 2.42, 0.3 + s * 0.17]], 0.045, { n: 8 }); });
    // what makes it somebody's: a water jar, firewood, a string of drying persimmons
    part(B => { B.use([H.hex('#8c4f35'), 0.45, 0, 0, H.K.plain]); B.push().t(1.95, FL + 0.02, HZ + 0.34); B.revolve([[0, 0], [0.13, 0], [0.2, 0.12], [0.21, 0.24], [0.15, 0.36], [0.12, 0.4], [0.145, 0.43], [0.12, 0.44], [0.1, 0.4]], 22, { open: true, angle: 50 }); B.pop();
      for (let j = 0; j < 4; j++) for (let i = 0; i < 6 - j; i++) { B.use(m.wood(['#7a5538', '#8a6242', '#6b4930'][rnd() * 3 | 0])); B.push().t(HX + 0.32, 0.1 + j * 0.155, -1.0 + i * 0.18 + j * 0.09).rz(Math.PI / 2); B.cyl(0.085, 0.085, 0.46, 10); B.pop(); }
      for (let k = 0; k < 3; k++) { const x = -1.95 + k * 0.2; B.use(m.cord('#c9b083')); B.sweep([[x, TOP - 0.1, HZ + 0.68], [x, TOP - 0.62, HZ + 0.68]], 0.008, { n: 5 }); B.use([H.hex('#e0702a'), 0.5, 0, 0, H.K.plain]); for (let i = 0; i < 4; i++) { B.push().t(x, TOP - 0.24 - i * 0.12, HZ + 0.68).s(1, 0.85, 1); B.sphere(0.05, 1); B.pop(); } } });
    return H.STORY.pack(S, { b: [0, 0, 0] }, {}, { rays: 18, dist: 0.32 });
  };
})();
