// Mochi, the clockwork lamb of the opening story: cream wool over walnut and brass, a big butterfly key in his back, a red ribbon with a
// bell. Metres, +Z his front, ground at 0. His eyes are not here: scripts/game/story_cast.gd puts them on so they can change colour.
(() => {
  const H = window.HERO, { lerp, clamp, mulberry32, TAU } = window.__ksx, ss = HD.smooth, m = H.mat, PI = Math.PI;
  H.STORY = H.STORY || {};
  H.STORY.lamb = () => {
    const bones = { body: [0, 0.36, 0], head: [0, 0.5, 0.2], earL: [0.088, 0.585, 0.235], earR: [-0.088, 0.585, 0.235], legFL: [0.085, 0.27, 0.13], legFR: [-0.085, 0.27, 0.13], legBL: [0.085, 0.27, -0.14], legBR: [-0.085, 0.27, -0.14], tail: [0, 0.4, -0.235], key: [0, 0.545, -0.05], bell: [0, 0.385, 0.262] };
    const parent = { head: 'body', earL: 'head', earR: 'head', legFL: 'body', legFR: 'body', legBL: 'body', legBR: 'body', tail: 'body', key: 'body', bell: 'body' };
    const S = new H.Skin(bones, Object.keys(bones)), rnd = mulberry32(5);
    const wool = '#f1e4cc', wool2 = '#d9c3a0', face = '#6b4229', dark = '#4a2c1c', brass = '#d79a3c';
    // curls: a golden-angle scatter of lumps on an ellipsoid, melted together a little
    const curls = (F, c, r, n, s, keep, o = {}) => { for (let i = 0; i < n; i++) { const y = 1 - (i + 0.5) / n * 2, q = Math.sqrt(1 - y * y), a = i * 2.39996, d = [Math.cos(a) * q, y, Math.sin(a) * q]; if (keep && !keep(d)) continue; const k = s * (0.85 + 0.35 * rnd()); F.ell([c[0] + d[0] * r[0], c[1] + d[1] * r[1], c[2] + d[2] * r[2]], [k, k, k], null, { k: 0.012, asym: true, ...o }); } };
    const woolly = (p, n) => { const w = clamp(0.5 + 0.5 * n[1], 0, 1); return m.cloth(H.mix(H.hex(wool2), H.hex(wool), 0.35 + 0.65 * w)); };
    { const F = new H.Field(0.03); F.ell([0, 0.375, -0.005], [0.15, 0.142, 0.215], null, { asym: true }); curls(F, [0, 0.38, -0.005], [0.15, 0.142, 0.215], 92, 0.045);
      S.sculpt(F.mesh(0.0075, [-0.25, 0.16, -0.3], [0.25, 0.6, 0.3]), () => [['body', 1]], woolly, { hide: false }); }
    { const F = new H.Field(0.02); curls(F, [0, 0.41, -0.255], [0.03, 0.035, 0.035], 12, 0.028); S.sculpt(F.mesh(0.007, [-0.1, 0.3, -0.36], [0.1, 0.52, -0.17]), () => [['tail', 1]], woolly, { hide: false }); }
    // the head: a smooth walnut face with a paler muzzle, a cap of curls
    { const F = new H.Field(0.035); F.ell([0, 0.53, 0.275], [0.092, 0.092, 0.098]); F.ell([0, 0.492, 0.352], [0.058, 0.05, 0.056]); F.ell([0.05, 0.5, 0.315], [0.04, 0.036, 0.036]);
      F.cap([0.012, 0.487, 0.409], [0.022, 0.478, 0.402], 0.003, 0.003, { cut: true, k: 0.004 });
      const blush = (p) => Math.exp(-((Math.hypot(Math.abs(p[0]) - 0.068, p[1] - 0.497, p[2] - 0.328) / 0.02) ** 2));
      S.sculpt(F.mesh(0.0055, [-0.13, 0.4, 0.15], [0.13, 0.66, 0.44]), () => [['head', 1]], (p) => { let c = H.mix(H.hex(face), H.hex('#a87a52'), ss(0.33, 0.385, p[2]) * (1 - ss(0.52, 0.55, p[1]))); c = H.mix(c, H.hex('#c25a45'), 0.6 * blush(p)); return [c, 0.5, 0, 0, H.K.plain]; }, { hide: false }); }
    { const F = new H.Field(0.02); curls(F, [0, 0.585, 0.235], [0.084, 0.062, 0.078], 40, 0.034, d => d[1] > -0.35 && !(d[2] > 0.72 && d[1] < 0.45)); S.sculpt(F.mesh(0.0065, [-0.17, 0.46, 0.09], [0.17, 0.72, 0.38]), () => [['head', 1]], woolly, { hide: false }); }
    // nose, brows of brass, horn buds
    { const B = H.mb(); B.use(m.plain('#2c1811', 0.35)); B.push().t(0, 0.51, 0.404).s(1.25, 0.85, 0.7); B.sphere(0.0165, 3); B.pop();
      for (const s of [-1, 1]) { B.use(m.gold(brass)); B.push().t(s * 0.05, 0.545, 0.362).ry(s * 0.5).rx(PI / 2 - 0.1).torus(0.031, 0.006, 30, 8).pop();
        B.use(m.gold('#c98f34', 0.32)); const P = []; for (let i = 0; i <= 12; i++) { const a = -0.4 + i / 12 * 4.3, r = 0.034 * (1 - i / 12 * 0.5); P.push([s * (0.092 + 0.02 * i / 12), 0.622 + Math.sin(a) * r, 0.225 - Math.cos(a) * r + 0.03]); } B.sweep(P, P.map((_, i) => 0.0135 * (1 - i / 14)), { n: 9, sub: 2 }); }
      S.kit(B, 'head', { at: [0, 0, 0] }); }
    for (const s of [1, -1]) { const n = s > 0 ? 'earL' : 'earR', b = bones[n], F = new H.Field(0.012); F.ell([b[0] + s * 0.05, b[1] - 0.02, b[2] - 0.005], [0.06, 0.019, 0.031], [0.15, 0, -s * 0.42], { asym: true }); F.ell([b[0] + s * 0.052, b[1] - 0.012, b[2] + 0.022], [0.042, 0.01, 0.016], [0.15, 0, -s * 0.42], { asym: true, cut: true, k: 0.01 });
      S.sculpt(F.mesh(0.0045, [Math.min(b[0], b[0] + s * 0.13) - 0.01, b[1] - 0.09, b[2] - 0.06], [Math.max(b[0], b[0] + s * 0.13) + 0.01, b[1] + 0.06, b[2] + 0.06]), () => [[n, 1]], (p, q) => [H.mix(H.hex(face), H.hex('#d08a72'), q[2] > 0.3 ? 0.55 : 0), 0.7, 0, 0, H.K.leather], { hide: false }); }
    // turned legs with brass knees and little hooves
    for (const n of ['legFL', 'legFR', 'legBL', 'legBR']) { const b = bones[n], B = H.mb(); B.push().t(b[0], 0, b[2]);
      B.use([face, 0.55, 0, 0, H.K.plain]); B.revolve([[0.026, 0.05], [0.0225, 0.075], [0.021, 0.1], [0.0265, 0.128], [0.027, 0.15], [0.035, 0.2], [0.043, 0.25], [0.03, 0.29]], 20, { open: true, angle: 60 });
      B.use(m.gold(brass)); B.push().t(0, 0.128, 0).torus(0.0265, 0.006, 22, 8).pop(); B.push().t(0, 0.054, 0).torus(0.0275, 0.005, 22, 8).pop();
      B.use(m.plain(dark, 0.4)); B.revolve([[0, 0.001], [0.034, 0.001], [0.0365, 0.008], [0.034, 0.03], [0.028, 0.05], [0, 0.052]], 22, { angle: 40 }); B.pop(); S.kit(B, n, { at: [0, 0, 0] }); }
    // the key: a brass post out of a gear plate, two round wings with open middles
    { const B = H.mb(), k = bones.key; B.push().t(k[0], k[1], k[2]).rx(-0.22); B.use(m.gold('#a8702a', 0.4)); B.push().t(0, 0.005, 0); B.gear(0.058, 0.048, 14, 0.014); B.pop();
      B.use(m.gold(brass)); B.revolve([[0.018, 0.0], [0.015, 0.02], [0.0095, 0.028], [0.0095, 0.085], [0.016, 0.092], [0.016, 0.104], [0, 0.108]], 18, { open: true, angle: 40 });
      for (const s of [-1, 1]) { const L = []; for (let i = 0; i < 26; i++) { const a = i / 26 * TAU, r = 0.041; L.push([s * (0.05 + Math.cos(a) * r), 0.143 + Math.sin(a) * r * 1.12 + 0.012 * Math.cos(a), 0]); } B.sweep(L, 0.0092, { loop: true, n: 10, sub: 2 }); }
      B.sweep([[0, 0.09, 0], [0, 0.125, 0], [0, 0.15, 0]], [0.012, 0.014, 0.006], { n: 10 }); B.pop(); S.kit(B, 'key', { at: [0, 0, 0] }); }
    // the works: a round window in each flank with gears behind it, brass seams, rivets on the brow
    { const B = H.mb(); for (const s of [-1, 1]) { B.push().t(s * 0.168, 0.385, -0.02).rz(-s * PI / 2); B.use(m.plain('#2a1a10', 0.7)); B.revolve([[0, 0.004], [0.052, 0.004]].reverse(), 28, { open: true }); B.use(m.gold(brass)); B.push().t(0, 0.012, 0).torus(0.055, 0.0095, 36, 10).pop(); for (let i = 0; i < 8; i++) { const a = i / 8 * TAU; B.push().t(Math.cos(a) * 0.056, 0.021, Math.sin(a) * 0.056); B.sphere(0.0036, 1); B.pop(); } B.use(m.gold('#b9812f', 0.35)); B.push().t(0.012, 0.012, 0.006); B.gear(0.03, 0.024, 12, 0.007, 0.007); B.pop(); B.use(m.iron('#8d8578', 0.3)); B.push().t(-0.024, 0.009, -0.016); B.gear(0.021, 0.0165, 10, 0.006, 0.005); B.pop(); B.pop(); } S.kit(B, 'body', { at: [0, 0, 0] }); }
    // belly band and ribbon
    { const B = H.mb(); B.use(m.silk('#c2271f')); const L = []; for (let i = 0; i < 40; i++) { const a = i / 40 * TAU; L.push([Math.sin(a) * 0.112, 0.455 - Math.cos(a) * 0.045, 0.185 + Math.cos(a) * 0.075]); } B.sweep(L, 0.0125, { loop: true, n: 8, sub: 2 });
      for (const s of [-1, 1]) { const at = [0, 0.415, 0.262]; B.sweep([at, [s * 0.032, 0.438, 0.278], [s * 0.066, 0.436, 0.262], [s * 0.06, 0.41, 0.268], [s * 0.028, 0.408, 0.276], at], [0.006, 0.011, 0.012, 0.011, 0.009, 0.006], { n: 8, sub: 4 }); B.sweep([at, [s * 0.03, 0.385, 0.274], [s * 0.05, 0.345, 0.268]], [0.007, 0.01, 0.0085], { n: 6, sub: 3 }); }
      S.kit(B, 'body', { at: [0, 0, 0] }); }
    H.STORY.bell(S, 'bell', bones.bell);
    return H.STORY.pack(S, bones, parent, { rays: 24, ao: (p, v) => { const b = bones.bell, d = Math.hypot(p[0] - b[0], p[1] - b[1] + 0.035, (p[2] - b[2]) * 0.7) / 0.06; return Math.max(v, 0.85 * Math.max(0, Math.min(1, (1.6 - d) / 0.6))); } });
  };
  // the bell, hung from its top at `at`; Suzu carries the same one
  H.STORY.bell = (S, bone, at, k = 1) => { const B = H.mb(); B.push().t(...at).s(k, k, k); B.use(m.gold('#f0b84a', 0.22)); B.revolve([[0, 0.002], [0.012, 0], [0.026, -0.012], [0.0335, -0.03], [0.0335, -0.036], [0.036, -0.038], [0.036, -0.043], [0.0335, -0.045], [0.032, -0.056], [0.02, -0.068], [0, -0.072]].slice().reverse(), 28, { angle: 35 }); B.use(m.plain('#23150c')); B.push().t(0, -0.058, 0.027).rx(-0.7).s(1.6, 0.4, 0.5); B.sphere(0.008, 2); B.pop(); B.use(m.gold('#c98f34')); B.push().t(0, 0.004, 0).rx(PI / 2).torus(0.008, 0.0028, 14, 6).pop(); B.pop(); S.kit(B, bone, { at: [0, 0, 0] }); };
  // bones + skin -> one skinned model (same export as the captain's)
  H.STORY.pack = (S, bones, parent, o = {}) => {
    const { THREE } = window.__ksx, names = Object.keys(bones), g = new THREE.Group(); g.name = 'g'; const by = {};
    for (const n of names) { const b = new THREE.Object3D(); b.name = n; const q = parent[n] ? bones[parent[n]] : [0, 0, 0]; b.position.set(bones[n][0] - q[0], bones[n][1] - q[1], bones[n][2] - q[2]); (parent[n] ? by[parent[n]] : g).add(b); by[n] = b; }
    const geo = S.finish({ rays: o.rays, err: o.err, dist: o.dist, ao: o.ao }); g.updateMatrixWorld(true);
    const inv = names.map(n => new THREE.Matrix4().makeTranslation(...bones[n]).invert()), sm = new THREE.SkinnedMesh(geo, new THREE.MeshStandardMaterial()); sm.name = 'skin'; g.add(sm); g.updateMatrixWorld(true); sm.bind(new THREE.Skeleton(names.map(n => by[n]), inv), new THREE.Matrix4());
    return { obj: KX.conv(g), meta: { hd: 1, bones }, tris: geo.index.count / 3, cut: geo.userData.cut };
  };
})();
