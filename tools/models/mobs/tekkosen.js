// The Walking Keep: an enemy castle marching on four plated piston legs. A flared stone base laid in courses, black plastered tiers with
// burning lattice windows and upswept tiled roofs, cannons, war banners. The top tier (part `turret`) turns its great gun.
(MB, kitFor, HD, X) => {
  const B = new MB(), T = new MB(), K = kitFor(B), Q = kitFor(T), om = K.om(6.5), { swingD, mobKey } = X, TAU = Math.PI * 2, PI = Math.PI, lerp = X.lerp, rnd = X.mulberry32(41);
  const stone = ['#55504a', 0.95, 0, 0], stoneB = ['#4a4540', 0.95, 0, 0], stoneC = ['#615a51', 0.95, 0, 0], joint = ['#1f1c1a', 0.98, 0, 0], plaster = ['#2a2624', 0.85, 0, 0], tile = ['#1e2226', 0.55, 0.4, 0], gold = ['#c79a45', 0.26, 1, 0.1];
  // ---- a hipped roof with upswept corners: slab, round tile ribs, ridges with horned ends (w: eave half-width, t: top half-width)
  const roof = (D, KD, y, w, t, h, ribs) => {
    const at = (s, v, up) => { const r = lerp(w, t, v), e = Math.pow(Math.abs(s), 3) * (1 - v) * (1 - v); return [s * r * (1 + e * 0.05), y + h * Math.pow(v, 1.45) + e * h * 0.34 + up, r * (1 + e * 0.05)]; };
    for (let f = 0; f < 4; f++) {
      D.push().ry(f * PI / 2); D.mat(tile);
      const n = 10, m = 4, rows = []; for (let j = 0; j <= m; j++) { const r = []; for (let i = 0; i <= n; i++) r.push(at(i / n * 2 - 1, j / m, 0.04)); for (let i = n; i >= 0; i--) r.push(at(i / n * 2 - 1, j / m, -0.14)); rows.push(r); } D.surf(rows, { close: true, open: true, angle: 50 });
      for (let i = 0; i <= ribs; i++) { const s = (i / ribs * 2 - 1) * 0.94; D.sweep([0.0, 0.3, 0.65, 1].map(v => at(s, v, 0.07)), 0.085, { sub: 1, n: 5, caps: 'none', flat: [-1, 1] }); }
      D.mat(KD.iron); D.sweep([-1, -0.6, 0, 0.6, 1].map(s => at(s, 0, -0.06)), 0.13, { sub: 3, n: 8 }); D.sweep([0, 0.33, 0.66, 1].map(v => at(1, v, 0.1)), 0.15, { sub: 2, n: 8 });
      const c = at(1, 0, 0.12); D.mat(gold); KD.horn(c, [0.7, 0.75, 0.7], w * 0.13, 0.13, 0.5, [0, 1, 0]); D.pop();
    }
  };
  // ---- a wall tier: rounded timber corner posts, sills, lattice windows burning behind bars
  const tier = (D, KD, y, w, h, nWin) => {
    D.mat(plaster); D.push().t(0, y + h / 2, 0).box(w, h, w, 0.12).pop();
    D.mat(KD.iron); D.push().t(0, y + 0.22, 0).box(w + 0.2, 0.44, w + 0.2, 0.08).pop(); D.push().t(0, y + h * 0.9, 0).box(w + 0.16, 0.24, w + 0.16, 0.06).pop();
    for (let f = 0; f < 4; f++) { D.push().ry(f * PI / 2);
      D.mat(KD.woodD); D.sweep([[w / 2, y, w / 2], [w / 2, y + h, w / 2]], 0.17, { sub: 1, n: 10 });
      for (let i = 0; i < nWin; i++) { const x = (i - (nWin - 1) / 2) * w / nWin, ww = w / nWin * 0.5, hh = h * 0.36, yy = y + h * 0.56, z = w / 2;
        D.mat(KD.fire); D.push().t(x, yy, z + 0.02).box(ww, hh, 0.05).pop(); D.mat(KD.dark); const bar = (a, b, r) => D.sweep([a, b], r, { sub: 1, n: 5, caps: 'none', flat: [-1, 1] });
        for (const s of [-1, 1]) { bar([x + s * ww * 0.54, yy - hh * 0.62, z + 0.05], [x + s * ww * 0.54, yy + hh * 0.62, z + 0.05], 0.1); bar([x - ww * 0.64, yy + s * hh * 0.56, z + 0.06], [x + ww * 0.64, yy + s * hh * 0.56, z + 0.06], 0.1); bar([x + s * 0.2 * ww, yy - hh / 2, z + 0.08], [x + s * 0.2 * ww, yy + hh / 2, z + 0.08], 0.045); } bar([x - ww / 2, yy, z + 0.08], [x + ww / 2, yy, z + 0.08], 0.045); }
      D.pop(); }
  };
  // ---- the legs: a fat hip cylinder, a geared brass knee, a plated shin on a piston, broad clawed feet
  for (const [sx, sz, ph] of [[1, 1, 0], [-1, 1, 1], [1, -1, 1], [-1, -1, 0]]) {
    const hip = [sx * 3.2, 7.4, sz * 3.0], knee = [sx * 5.4, 6.0, sz * 4.4], foot = [sx * 4.8, 0.5, sz * 4.2], at = (a, b, f) => [0, 1, 2].map(c => lerp(a[c], b[c], f));
    swingD(B, hip[0], hip[1], hip[2], 1, 0, 0, 0.16, om, ph);
    B.mat(K.iron); B.sweep([hip, at(hip, knee, 0.5), knee], [1.0, 1.12, 0.86], { sub: 3 }); B.mat(K.steel); B.sweep([at(hip, knee, 0.62), at(hip, knee, 0.8)], 1.09, { sub: 1 });
    B.mat(K.brass); B.push().t(...knee).rz(PI / 2); B.revolve(HD.fillet([[0, -1.05], [0.75, -1.02], [1.06, -0.6], [1.06, 0.6], [0.75, 1.02], [0, 1.05]], 0.16, 2), 28); B.pop(); K.gear(knee[0] + sx * 1.0, knee[1], knee[2], 0.85, 'x', 12, 0.25, K.brass, 0);
    B.mat(K.dark); B.sweep([knee, at(knee, foot, 0.5), foot], [0.72, 0.62, 0.58], { sub: 2 });
    B.mat(K.rust); const g = at(knee, foot, 0.5); B.push().t(...g); B.m.multiply(new X.THREE.Matrix4().makeRotationFromQuaternion(new X.THREE.Quaternion().setFromUnitVectors(HD.V(0, 1, 0), HD.V(knee[0] - foot[0], knee[1] - foot[1], knee[2] - foot[2]).normalize())));
    B.revolve(HD.fillet([[0.78, -1.5], [1.06, -1.55], [1.2, -1.2], [1.02, 0.2], [1.24, 1.2], [1.12, 1.45], [0.8, 1.4]], 0.1, 2), 28, { angle: 45 }); B.mat(K.dark); for (const y of [-0.7, 0.45]) B.push().t(0, y, 0).torus(1.12 + (y < 0 ? 0.02 : 0), 0.12).pop(); B.mat(K.brass); for (const y of [-1.3, 1.28]) for (let i = 0; i < 10; i++) { const a = i / 10 * TAU; B.rivet([Math.cos(a) * 1.18, y, Math.sin(a) * 1.18], [Math.cos(a) * 3, y, Math.sin(a) * 3], 0.09); } B.pop();
    B.mat(K.steel); K.seg([knee[0] - sx * 0.2, knee[1] - 0.6, knee[2] - sz * 1.25], [foot[0], foot[1] + 0.9, foot[2] - sz * 0.95], 0.17); B.mat(K.brass); K.seg([lerp(knee[0], foot[0], 0.35), 3.6, lerp(knee[2], foot[2], 0.35) - sz * 1.15], [foot[0], 1.4, foot[2] - sz * 1.0], 0.27);
    B.mat(K.spike); K.horn([knee[0], knee[1] + 0.95, knee[2]], [sx * 0.5, 1, sz * 0.4], 1.3, 0.28, 0.25, [sx, 0, 0]);
    B.mat(K.dark); B.sculpt([{ q: [[foot[0], 0.34, foot[2] + sz * 0.1], [1.05, 0.34, 1.15], 0.3] }, { b: [[foot[0], 0.75, foot[2]], [0.95, 0.65, 0.95]], k: 0.3 }], { cell: 0.2, base: true });
    B.mat(K.spike); for (const f of [-1, 0, 1]) K.horn([foot[0] + f * 0.68, 0.36, foot[2] + sz * 1.15], [f * 0.3, 0.1, sz], 0.95, 0.27, 0.4, [0, -1, 0]);
    B.nospin();
  }
  // ---- the stone base: a flared plinth of dressed blocks in staggered courses
  const wAt = (y) => { const v = (y - 7.0) / 3.2; return lerp(4.85, 4.12, 1 - Math.pow(1 - v, 1.6)); };
  B.mat(joint); { const rows = []; for (let j = 0; j <= 8; j++) { const y = 7.0 + j * 0.4, w = wAt(y) - 0.12; rows.push([[-w, y, -w], [w, y, -w], [w, y, w], [-w, y, w]]); } B.surf(rows, { close: true, open: true, angle: 30, wear: 0 }); }
  for (let f = 0; f < 4; f++) { B.push().ry(f * PI / 2); for (let r = 0; r < 4; r++) { const y0 = 7.05 + r * 0.78, y = y0 + 0.39, w = wAt(y), tilt = Math.atan2(wAt(y0 + 0.78) - wAt(y0), 0.78), n = 5; let x = -w - (r % 2) * 0.0; const cuts = [0]; for (let i = 1; i < n; i++) cuts.push((i + (r % 2 ? 0.28 : -0.12) + (rnd() - 0.5) * 0.3) / n); cuts.push(1);
      for (let i = 0; i < n; i++) { const x0 = -w + cuts[i] * 2 * w, x1 = -w + cuts[i + 1] * 2 * w; B.mat([stone, stoneB, stoneC][Math.floor(rnd() * 3)]); B.push().t((x0 + x1) / 2, y, w - 0.14 + rnd() * 0.07).rx(-tilt * -1).box(x1 - x0 - 0.06, 0.73, 0.5, 0.045).pop(); } } B.pop(); }
  B.mat(K.iron); B.push().t(0, 7.0, 0).box(10.1, 0.55, 10.1, 0.18).pop(); B.push().t(0, 10.2, 0).box(8.7, 0.3, 8.7, 0.1).pop(); B.mat(K.brass); for (let f = 0; f < 4; f++) { B.push().ry(f * PI / 2); for (let i = 0; i < 12; i++) { const x = -4.6 + i * 9.2 / 11; B.rivet([x, 7.0, 5.04], [x, 7.0, 9], 0.12); } B.pop(); }
  B.mat(K.fire); B.push().t(0, 6.72, 0).box(4.0, 0.1, 4.0).pop();
  // the gate is a mouth: the stones have torn open from corner to corner over the furnace, and two windows of fire have become eyes
  const hole = ['#0a0706', 0.9, 0, 0], bn = ['#a39474', 0.55, 0, 0], hot = ['#ff6a1a', 0.5, 0, 4.4];
  B.mat(hole); B.sculpt([{ b: [[0, 8.05, 4.45], [2.9, 0.95, 0.75]] }, { s: [[2.2, 8.2, 4.5], [3.7, 9.0, 4.2], 0.5, 0.12], mir: true, k: 0.2 }], { cell: 0.16, base: true });
  B.mat(hot); B.sculpt([{ b: [[0, 7.95, 4.72], [2.25, 0.62, 0.62]] }, { s: [[1.8, 8.15, 4.75], [2.9, 8.65, 4.52], 0.34, 0.08], mir: true, k: 0.15 }], { cell: 0.15, base: true });
  B.mat(K.iron); B.sculpt([{ s: [[0.0, 8.95, 5.15], [2.1, 9.1, 4.95], 0.3, 0.26], mir: true }, { s: [[2.1, 9.1, 4.95], [3.9, 9.75, 4.4], 0.26, 0.12], mir: true, k: 0.1 }, { s: [[0.0, 7.05, 5.45], [2.4, 7.25, 5.2], 0.34, 0.28], mir: true, k: 0.1 }, { s: [[2.4, 7.25, 5.2], [3.9, 8.5, 4.65], 0.28, 0.12], mir: true, k: 0.1 }, { s: [[0.35, 9.45, 4.95], [2.75, 10.45, 4.35], 0.3, 0.28], mir: true, k: 0.1 }], { cell: 0.15, base: true });
  B.mat(bn); for (let i = 0; i < 15; i++) { const f = (i - 7) / 7, x = f * 2.75, L = 0.8 + ((i * 5) % 4) * 0.16 + (Math.abs(i - 7) === 4 ? 0.6 : 0); K.horn([x, 8.9 + f * f * 0.3, 5.25 - f * f * 0.35], [f * 0.08, -1, 0.1], L, 0.17, 0.12); K.horn([x, 7.2 + f * f * 0.45, 5.5 - f * f * 0.4], [f * 0.1, 1, 0.05], L * 0.8, 0.16, 0.12); } for (const s of [-1, 1]) K.horn([s * 2.6, 7.3, 5.4], [s * 0.5, 0.9, 0.5], 2.5, 0.34, 0.4, [0, 1, 0]);
  B.mat(['#ffd070', 0.3, 0, 7]); for (const s of [-1, 1]) B.push().t(s * 1.75, 9.62, 4.55).rz(s * 0.4).s(2.6, 0.72, 0.9).sphere(0.3).pop();
  for (let f = 0; f < 4; f++) { B.push().ry(f * PI / 2); for (const s of [-1, 1]) K.gash([[s * 3.9, 9.9, 4.3], [s * 3.5, 9.3, 4.55], [s * 3.95, 8.6, 4.72], [s * 3.6, 7.8, 4.95]], 0.08, hot, f * 3 + s); B.pop(); }
  // its garrison: heads on the corner spikes and along the eaves, cages under the roofs
  for (let f = 0; f < 4; f++) { B.push().ry(f * PI / 2); for (let i = 0; i < 6; i++) K.skullet([(i - 2.5) * 0.95, 10.62, 4.32], 0.42, (i - 2.5) * 0.06, 0.1, i % 2 ? bn : ['#62543f', 0.7, 0, 0], { cell: 0.24, hole, eye: f === 0 && i % 5 === 0 ? hot : null }); K.gibbet([4.3, 12.9, 4.3], 1.5 + (f % 2) * 0.9, 0.62, { chain: K.iron, iron: K.dark, bone: bn, hole, ry: 0.7, eye: f % 2 ? hot : null }); B.pop(); }
  for (const [x, y, z, d, L] of [[2.6, 13.6, 2.6, [0.6, 1, 0.5], 3.2], [-3.0, 13.3, 1.2, [-0.8, 1, 0.3], 3.6], [1.0, 13.7, -3.0, [0.3, 1, -0.8], 3.4], [-4.3, 9.0, 3.0, [-1, 0.35, 0.3], 2.8]]) K.stuck([x, y, z], d, L, 0.085);
  B.mat(K.spike); for (const sx of [-1, 1]) for (const sz of [-1, 1]) for (let k = 0; k < 3; k++) { const w = wAt(7.5 + k * 0.95); K.horn([sx * w, 7.5 + k * 0.95, sz * w], [sx, 0.15, sz], 1.45 - k * 0.22, 0.28, 0.3, [0, 1, 0]); }
  K.stack(-3.55, 10.2, -3.55, 0.52, 4.6).stack(3.55, 10.2, -3.55, 0.46, 3.9);
  // ---- the two lower tiers
  tier(B, K, 10.3, 7.2, 2.75, 4); roof(B, K, 12.75, 4.85, 2.6, 1.55, 11);
  tier(B, K, 14.2, 5.2, 2.2, 3); roof(B, K, 16.05, 3.6, 1.9, 1.1, 8);
  // cannons through the lower walls, muzzles ringed and flared
  const gun = (a, d, l) => { B.push().t(...a); B.m.multiply(new X.THREE.Matrix4().makeRotationFromQuaternion(new X.THREE.Quaternion().setFromUnitVectors(HD.V(0, 1, 0), HD.V(...d).normalize()))); B.mat(K.dark); B.revolve(HD.fillet([[0.36, 0], [0.32, l * 0.6], [0.28, l * 0.82], [0.42, l], [0.36, l * 1.04], [0.2, l * 0.98], [0, l * 0.8]], 0.05, 2), 18, { open: true, angle: 50 }); B.mat(K.brass); for (const f of [0.35, 0.68]) B.push().t(0, l * f, 0).torus(0.35, 0.065).pop(); B.pop(); };
  for (const s of [-1, 1]) for (const z of [-1.8, 1.8]) gun([s * 3.5, 11.45, z], [s, 0.04, 0.08 * Math.sign(z)], 1.95); for (const x of [-1.8, 0, 1.8]) gun([x, 11.45, 3.5], [0, 0.04, 1], 1.8);
  for (const sx of [-1, 1]) for (const sz of [-1, 1]) K.banner(sx * 4.4, 10.2, sz * 4.4, 9.0, 1.8, (sx + sz) % 4 ? K.cloth : K.clothD);
  K.gear(4.98, 8.5, 1.5, 1.2, 'x', 14, 0.3).gear(-4.98, 8.5, -1.2, 1.0, 'x', 12, 0.3);
  mobKey(B, 0, 17.0, -2.2, 2.2, -0.6);
  // ---- the turret: the top tier, its roof with a gable ridge and golden dolphins, and the great gun
  tier(T, Q, 0, 3.7, 2.2, 1); roof(T, Q, 2.05, 2.85, 0.75, 1.75, 6);
  T.mat(Q.iron); T.sweep([[-1.25, 3.95, 0], [0, 3.82, 0], [1.25, 3.95, 0]], 0.24, { sub: 4 });
  T.mat(gold); for (const s of [-1, 1]) { T.sweep([[s * 0.95, 4.1, 0], [s * 1.2, 4.5, 0], [s * 1.05, 5.05, 0], [s * 0.62, 5.35, 0]], [0.3, 0.27, 0.15, 0.06], { sub: 4, flat: [0.8, 1] }); for (const z of [-1, 1]) T.sweep([[s * 0.72, 5.25, 0], [s * 0.42, 5.55, z * 0.16], [s * 0.35, 5.8, z * 0.34]], [0.1, 0.09, 0.02], { sub: 2 }); for (let i = 0; i < 3; i++) Q.horn([s * (1.38 - i * 0.05), 4.4 + i * 0.25, 0], [s, 0.5, 0], 0.32, 0.09, 0.3, [0, 1, 0]); }
  T.push().t(0, 1.0, 1.7).rx(PI / 2 - 0.057); T.mat(Q.rust); T.revolve(HD.fillet([[0.95, 0], [0.92, 0.6], [0.78, 0.75], [0.74, 2.0], [0.62, 2.3], [0.6, 3.6], [0.72, 3.9], [0.95, 4.3], [0.93, 4.5], [0.55, 4.42], [0.46, 3.8], [0, 3.7]], 0.09, 2), 32, { open: true, angle: 45 });
  T.mat(Q.dark); for (const [y, r] of [[0.95, 0.8], [1.95, 0.77], [2.9, 0.65]]) T.push().t(0, y, 0).torus(r, 0.14).pop(); T.mat(Q.fire); T.push().t(0, 4.05, 0).cyl(0.5, 0.5, 0.05).pop(); T.mat(Q.spike); for (let i = 0; i < 8; i++) { const a = i / 8 * TAU; Q.horn([Math.cos(a) * 0.88, 4.4, Math.sin(a) * 0.88], [Math.cos(a) * 0.7, 1, Math.sin(a) * 0.7], 0.5, 0.14, 0.2, [0, 1, 0]); } T.pop();
  T.mat(Q.cloth); T.sheet(4, 5, (u, v) => [Math.sin(v * 3 + u * 4) * 0.08, 4.3 - v * 2.2, -1.1 - u * 1.1 - v * 0.25]);
  return { body: B, parts: { turret: [T, [0, 16.9, 0]] } };
}
