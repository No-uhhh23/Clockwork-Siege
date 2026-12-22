// The castle's guns: the dragon cannon of the Castle tiers (epicCannon), the farmers' guns before it (farmCannon), and the wall's iron ports.
// Same frame, length and bore as V6.2 (built at the trunnion, barrel along +z, k = size; opt.bare = the barrel only, for a gun run out of a port).
(() => {
  const X = window.__ksx, { TAU, Castle } = X, HD = window.HD, PI = Math.PI, sin = Math.sin, cos = Math.cos;
  const glow = (c, e) => [c, 0.4, 0, e], SOOT = ['#0c0806', 0.95, 0, 0];
  const tol = (k, f, bare) => { const t = HD.tol; HD.tol = Math.max(t * 0.7, (bare ? 0.009 : 0.005) * k * CK.close); try { f(); } finally { HD.tol = t; } };
  // a spoked wheel standing in the y-z plane: felloes with an iron tyre, turned spokes, a brass hub
  const wheel = (B, x, y, z, r, w, n, wood) => { B.push().t(x, y, z).rz(PI / 2);
    B.mat(wood).tube(r * 0.95, r * 0.74, w); B.mat('iron').tube(r, r * 0.93, w * 1.12);
    for (let i = 0; i < n; i++) { const a = i / n * TAU; B.mat(wood).sweep([[cos(a) * r * 0.2, 0, sin(a) * r * 0.2], [cos(a) * r * 0.5, 0, sin(a) * r * 0.5], [cos(a) * r * 0.78, 0, sin(a) * r * 0.78]], [w * 0.36, w * 0.24, w * 0.34], { n: 6, sub: 1 }); }
    B.mat('brass').revolve([[0, -w * 0.95], [r * 0.12, -w * 0.9], [r * 0.2, -w * 0.5], [r * 0.24, 0], [r * 0.2, w * 0.5], [r * 0.12, w * 0.9], [0, w * 0.95]], 12, { angle: 60 }); B.pop(); };

  const epic = (B, k, lv, opt = {}) => tol(k, () => {
    const tilt = opt.tilt === undefined ? 0.12 : opt.tilt, bare = !!opt.bare, n = bare ? 18 : 28, barrel = lv >= 8 ? 'brass' : 'bronze', trim = lv >= 3 ? 'gold' : 'iron';
    B.push().s(k);
    if (!bare) {   // the carriage: curved lacquer cheeks edged in gold, a tail that rests on an iron roller, spoked wheels
      B.mat('urushi').push().t(0, -0.2, -0.18).box(0.42, 0.13, 0.95, 0.03).pop();
      for (const s of [-1, 1]) { const side = [[-0.68, -0.27], [-0.6, -0.31], [0.3, -0.31], [0.37, -0.2], [0.3, 0.06], [0.16, 0.13], [0.04, 0.09], [-0.12, 0.1], [-0.34, -0.03], [-0.52, -0.08], [-0.7, -0.16]].map(([z, y]) => [-z, y]);
        B.push().t(s * 0.25, 0, 0).ry(PI / 2).mat('shu').extrude(side, 0.07).pop(); B.mat('gold').sweep([[0.3, 0.06], [0.16, 0.13], [0.04, 0.09], [-0.12, 0.1], [-0.34, -0.03], [-0.52, -0.08], [-0.69, -0.16]].map(([z, y]) => [s * 0.25, y, z]), 0.018, { n: 6, sub: 2 });
        for (const z of [-0.5, -0.2, 0.2]) B.push().t(s * 0.29, -0.17, z).rz(PI / 2).cyl(0.035, 0.035, 0.02).pop();
        wheel(B, s * 0.36, -0.24, 0.12, 0.22, 0.07, 8, ['#4a2a18', 0.7, 0, 0]); B.mat('iron').push().t(s * 0.33, -0.27, -0.62).rz(PI / 2).cyl(0.1, 0.1, 0.07).pop(); }
      B.mat('iron').push().rz(PI / 2).cyl(0.06, 0.06, 0.62).pop(); B.push().t(0, -0.24, 0.12).rz(PI / 2).cyl(0.035, 0.035, 0.7).pop(); B.push().t(0, -0.27, -0.62).rz(PI / 2).cyl(0.03, 0.03, 0.62).pop();
      B.mat('brass').push().t(0, -0.13, -0.46).cyl(0.028, 0.05, 0.18).pop();   // the elevating screw
    }
    B.push().rx(PI / 2 + tilt);   // local y = along the bore, -z = up
    B.mat(barrel).revolve([[0, -0.74], [0.045, -0.725], [0.07, -0.68], [0.045, -0.62], [0.07, -0.58], [0.15, -0.555], [0.205, -0.48], [0.225, -0.38], [0.225, -0.3], [0.25, -0.285], [0.25, -0.2], [0.215, -0.185], [0.2, 0], [0.188, 0.2], [0.214, 0.215], [0.214, 0.3], [0.178, 0.32], [0.158, 0.55], [0.15, 0.74], [0.175, 0.82], [0.222, 0.92], [0.25, 1.02], [0.245, 1.08], [0.2, 1.105], [0.13, 1.09]], n, { open: true, angle: 38 });
    B.mat(SOOT).revolve([[0.13, 1.09], [0.12, 0.98], [0.115, 0.82]], 12, { open: true }); B.mat(['#3a0c04', 0.9, 0, 1.2]).revolve([[0.115, 0.82], [0.11, 0.7], [0.07, 0.64], [0, 0.62]], 12, { open: true }); B.mat(glow('#ff6a1a', 3.4)).push().t(0, 0.66, 0).sphere(0.07).pop();
    B.mat(trim); for (const [y, r] of [[-0.243, 0.252], [0.258, 0.216], [0.6, 0.156]]) B.push().t(0, y, 0).torus(r, 0.022, n, 5).pop();
    // the muzzle is a dragon's head: lips of gold, fangs, a snout with nostrils, brows, eyes, horns swept back along the barrel, a mane
    const T = lv >= 3 ? 'gold' : 'steel';
    B.mat('gold').push().t(0, 1.095, 0).torus(0.185, 0.032, n, 5).pop();
    B.mat(T); for (let q = 0; q < 8; q++) { const a = q / 8 * TAU + PI / 8, c = cos(a), s = sin(a), L = q % 2 ? 0.13 : 0.19; B.sweep([[c * 0.2, 1.09, s * 0.2], [c * 0.215, 1.09 + L * 0.5, s * 0.215], [c * 0.17, 1.09 + L, s * 0.17]], [0.034, 0.024, 0.003], { n: 5, sub: 2 }); }
    B.mat(barrel); B.sweep([[0, 0.72, -0.17], [0, 0.86, -0.25], [0, 0.99, -0.27], [0, 1.1, -0.235]], [0.05, 0.085, 0.09, 0.05], { n: 9, sub: 2, flat: [1.25, 0.7] });
    for (const g of [-1, 1]) {
      B.push().t(g * 0.055, 1.09, -0.27).sphere(0.034).pop(); B.sweep([[g * 0.05, 0.98, -0.3], [g * 0.13, 0.9, -0.275], [g * 0.2, 0.8, -0.19]], [0.02, 0.042, 0.015], { n: 6, sub: 2 });
      B.mat(glow(lv >= 5 ? '#ff7a2a' : '#ffc84a', 2.4)).push().t(g * 0.145, 0.95, -0.205).s(1, 1.2, 1).sphere(0.03).pop();
      B.mat(T).sweep([[g * 0.11, 0.8, -0.17], [g * 0.19, 0.62, -0.27], [g * 0.2, 0.42, -0.3], [g * 0.16, 0.28, -0.38]], [0.045, 0.036, 0.024, 0.004], { n: 7, sub: 3 });
      if (!bare || lv >= 8) B.mat(trim).sweep([[g * 0.2, 1.03, -0.13], [g * 0.33, 1.06, -0.17], [g * 0.37, 0.92, -0.25], [g * 0.42, 0.86, -0.18]], [0.016, 0.013, 0.01, 0.002], { n: 4, sub: 3 });
      B.mat(barrel); for (let i = 0; i < 4; i++) { const a = g * (0.75 + i * 0.5) - PI / 2, c = cos(a), s = sin(a); B.sweep([[c * 0.2, 0.9 - i * 0.015, s * 0.2], [c * 0.25, 0.76, s * 0.25], [c * 0.23, 0.6 + 0.03 * (i % 2), s * 0.23]], [0.035, 0.03, 0.004], { n: 5, sub: 2 }); }
    }
    // two dolphin handles, the touch-hole's flame, and the rune band and crest of the high levels
    B.mat(trim); for (const g of [-1, 1]) B.sweep([[g * 0.07, -0.13, -0.19], [g * 0.08, -0.06, -0.27], [g * 0.08, 0.06, -0.28], [g * 0.07, 0.13, -0.18]], [0.018, 0.024, 0.022, 0.012], { n: 6, sub: 2 });
    B.mat(glow('#ffb040', 2.2)).push().t(0, -0.42, -0.222).sphere(0.028).pop();
    if (lv >= 5) { B.mat(glow('#ff8a2a', 2.6)).push().t(0, 0.45, 0).torus(0.167, 0.01, n, 4).pop(); }
    if (lv >= 10) { B.mat('gold'); for (let q = 0; q < 5; q++) B.push().t(0, -0.2 + q * 0.19, -0.2 + q * 0.006).rx(-PI / 2 + 0.55).thorn(0.032, 0.16 - q * 0.01).pop(); }
    B.pop(); B.pop(); }, opt.bare);
  X.set('epicCannon', function (B, k, lv, opt) { epic(B, k, lv, opt); return B; });

  X.set('farmCannon', function (B, k, tier, opt = {}) { tol(k, () => {
    const tilt = opt.tilt === undefined ? 0.12 : opt.tilt, ROPE = ['#c8a860', 0.95, 0, 0]; B.push().s(k);
    if (!opt.bare) {
      if (tier <= 1) {
        for (const z of [-0.42, 0.2]) { B.mat('woodLight'); for (const s of [-1, 1]) B.sweep([[s * 0.24, -0.47, z + s * 0.02], [0, -0.14, z], [-s * 0.13, 0.06, z - s * 0.02]], [0.045, 0.04, 0.034], { n: 8, sub: 1 }); B.mat('rope'); for (const g of [-1, 1]) B.push().t(0, -0.14, z).rz(g * 0.6).torus(0.062, 0.02, 10, 5).pop(); }
        B.mat('stone'); for (const [x, y, z] of [[0.36, -0.36, 0.1], [0.51, -0.36, 0.02], [0.4, -0.36, -0.04], [0.43, -0.25, 0.04]]) B.push().t(x, y, z).sphere(0.075).pop();
      } else if (tier === 2) {
        B.mat('wood'); for (const s of [-1, 1]) B.sweep([[s * 0.2, -0.3, -0.66], [s * 0.2, -0.3, 0.2], [s * 0.2, -0.24, 0.42]], 0.052, { n: 8, sub: 2 });
        B.mat('woodLight'); for (const z of [-0.5, 0, 0.3]) B.push().t(0, -0.22, z).box(0.5, 0.07, 0.1, 0.02).pop(); B.mat('woodDark'); for (const s of [-1, 1]) B.push().t(s * 0.2, -0.12, 0.05).tbox(0.07, 0.32, 0.07, 0.12, 0.22).pop();
        B.push().t(0.45, -0.22, -0.35); B.mat('wood').revolve([[0, -0.13], [0.1, -0.13], [0.128, -0.05], [0.13, 0.03], [0.1, 0.13], [0.085, 0.13], [0.085, 0.115], [0, 0.115]], 14, { angle: 45 }); B.mat('iron'); for (const y of [-0.08, 0.08]) B.push().t(0, y, 0).torus(0.121, 0.012).pop(); B.pop();
      } else {
        B.mat('wood').push().t(0, -0.2, -0.18).box(0.42, 0.13, 0.9, 0.03).pop(); B.mat('woodDark'); for (const s of [-1, 1]) B.push().t(s * 0.24, 0, 0).ry(PI / 2).extrude([[0.55, -0.27], [-0.3, -0.27], [-0.33, 0.02], [-0.1, 0.09], [0.12, 0.05], [0.14, -0.04], [0.33, -0.06], [0.35, -0.14], [0.54, -0.16]], 0.07).pop();
        for (const s of [-1, 1]) for (const z of [0.12, -0.52]) { B.mat('wood').push().t(s * 0.33, -0.24, z).rz(PI / 2).revolve([[0, -0.035], [0.16, -0.035], [0.17, 0], [0.16, 0.035], [0, 0.035]], 16, { angle: 50 }).pop(); B.mat('iron').push().t(s * 0.33, -0.24, z).rz(PI / 2).torus(0.17, 0.014).pop().push().t(s * 0.365, -0.24, z).rz(PI / 2).cyl(0.04, 0.045, 0.05).pop(); }
        B.mat('iron').push().rz(PI / 2).cyl(0.05, 0.05, 0.56).pop();
      }
    }
    B.push().rx(PI / 2 + tilt);
    if (tier <= 1) {   // a hollowed log: ridged bark, its cut face pale, the bore charred
      const n = 18, amp = [0.5, -0.6, 0.9, -0.2, 0.7, -0.9, 0.3, -0.4, 1, -0.7, 0.1, 0.8, -0.8, 0.4, -0.3, 0.6, -1, 0.2], ring = (r, y, w) => Array.from({ length: n }, (_, i) => { const a = i / n * TAU, q = r * (1 + 0.035 * w * amp[i]); return [cos(a) * q, y, sin(a) * q]; });
      B.mat(['#5a3a22', 0.9, 0, 0]).surf([ring(0.001, -0.55, 0), ring(0.17, -0.55, 0.6), ring(0.2, -0.51, 1), ring(0.198, 0, 1), ring(0.203, 0.5, 1), ring(0.2, 0.93, 1)], { close: true, open: true, angle: 50 });
      B.mat(['#a8804e', 0.85, 0, 0]).surf([ring(0.2, 0.93, 1), ring(0.185, 0.96, 0.6), ring(0.12, 0.96, 0)], { close: true, open: true, angle: 40 }); B.mat(SOOT).revolve([[0.12, 0.96], [0.115, 0.8], [0, 0.78]], 14, { open: true });
      B.mat(ROPE); for (const y of [-0.42, -0.15, 0.2, 0.55, 0.85]) for (const d of [-0.02, 0.02]) B.push().t(0, y + d, 0).rz(d * 2).torus(0.206, 0.02, 22, 5).pop(); B.sweep([[0, -0.53, 0], [0.02, -0.62, -0.01], [0.0, -0.7, 0.02]], 0.012, { n: 5 });
    } else if (tier === 2) {
      const n = 16, ring = (r, y) => Array.from({ length: n * 2 }, (_, i) => { const a = i / n * PI, q = r * (i % 2 ? 1 : 0.965); return [cos(a) * q, y, sin(a) * q]; });   // staves, a groove between each
      B.mat(['#6a4428', 0.82, 0, 0]).surf([ring(0.001, -0.55), ring(0.17, -0.55), ring(0.21, -0.45), ring(0.2, 0.4), ring(0.2, 0.92), ring(0.21, 0.98), ring(0.13, 0.98)], { close: true, open: true, angle: 25 }); B.mat(SOOT).revolve([[0.13, 0.98], [0.12, 0.8], [0, 0.78]], 14, { open: true });
      B.mat('iron'); for (const y of [-0.45, -0.2, 0.15, 0.5, 0.8, 0.95]) B.push().t(0, y, 0).tube(0.225, 0.2, 0.055).pop(); B.mat(glow('#ffb040', 1.6)).push().t(0, -0.42, -0.21).sphere(0.025).pop();
    } else {
      B.mat(['#2e2c2a', 0.5, 0.85, 0]).revolve([[0, -0.68], [0.05, -0.665], [0.068, -0.62], [0.045, -0.56], [0.1, -0.53], [0.17, -0.5], [0.205, -0.4], [0.21, -0.22], [0.18, -0.2], [0.17, 0.2], [0.155, 0.85], [0.175, 0.89], [0.185, 0.94], [0.175, 0.98], [0.12, 0.98]], 20, { open: true, angle: 38 }); B.mat(SOOT).revolve([[0.12, 0.98], [0.115, 0.8], [0, 0.78]], 14, { open: true });
      B.mat(['#4a4744', 0.45, 0.9, 0]); for (const [y, r] of [[-0.3, 0.212], [0.25, 0.17], [0.62, 0.16]]) B.push().t(0, y, 0).torus(r, 0.018).pop(); B.mat(glow('#ffb040', 1.8)).push().t(0, -0.42, -0.21).sphere(0.028).pop();
    }
    B.pop(); B.pop(); }, opt.bare); return B; });

  // one square iron port on the wall's face: a bevelled frame with domed gold rivets; shut, a plate with a raised boss
  Castle.portFrame = function (B, c, open) { tol(c, () => { B.push().s(c); const M = ['#4a4c50', 0.45, 0.9, 0];
    if (open) { B.mat(M); for (const s of [-1, 1]) { B.push().t(0, s * 0.42, 0).box(1.0, 0.16, 0.1, 0.025).pop(); B.push().t(s * 0.42, 0, 0).box(0.16, 0.7, 0.1, 0.025).pop(); } B.mat(SOOT).push().t(0, 0, -0.03).box(0.7, 0.7, 0.03).pop(); }
    else { B.mat(M).box(1.0, 1.0, 0.08, 0.025); B.push().t(0, 0, 0.05).box(0.66, 0.66, 0.05, 0.02).pop(); B.mat('iron').push().t(0, 0, 0.08).rx(PI / 2).revolve([[0.2, -0.02], [0.18, 0.02], [0.09, 0.05], [0, 0.055]], 14, { open: true, angle: 60 }).pop(); }
    B.mat('gold'); for (const y of [-1, 1]) for (const x of [-1, 1]) B.rivet([x * 0.42, y * 0.42, 0.045], [x * 0.42, y * 0.42, 1], 0.055); B.pop(); }); };
})();
