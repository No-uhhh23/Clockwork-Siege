// The bosses' own projectiles (assets/models/boss_shots/<id>.glb), one per kind of shot in scripts/bosses/boss_shots.gd. +Z = the way it flies,
// about 1 m in radius (the game scales them by the boss). The boulder is not here: it is the very rock in the scorpion's bucket.
// Also the Blade Storm's flying blades (assets/models/projectiles/shard*.glb) and the castle's ward spires (assets/castle/ward.scn, packed by
// tools/models/pack_ward.gd): both were crystals until Noah asked for none in the game (Dec 30, 2026). Built only when named: `blades` or `ward`.
// usage: V62=~/v62.html node tools/models/build_boss_shots.js <outDir> [ids]
const fs = require('fs'), path = require('path'); const { open } = require('../extract/lib');
const SRC = process.env.V62 || path.join(process.env.HOME, 'v62.html'), OUT = process.argv[2], ONLY = (process.argv[3] || '').split(',').filter(Boolean);
const NAMES = ['MB', 'THREE', 'MOBS', 'ENEMY_DEFS', 'SIZE', 'mulberry32', 'lerp', 'clamp', 'TAU', 'mixHex', 'vividHex', 'swingD', 'swingT', 'swingW', 'mobRing', 'buildRam', 'FIN', 'glow', 'BOSS_MODELS', 'BOSS_DEFS', 'mobKit', 'mobKey', 'shrineRoof', 'gCrv', 'gLerp3', 'gAdd', 'gFlame', 'gPine', 'KAGE_MAT', 'KAGE_ARM', 'GASHA_M', 'DAIDA_M', 'NIO_M', 'RAI_M', 'KAG_M', 'KAR_M', 'USH_M', 'MUK_M', 'OZ_M', 'WAN_M'];
const SHOTS = {
  // the Crow King: a quill of black iron, barbs lapped along it, a steel point
  feather: (B, K) => {
    const blk = ['#17171d', 0.36, 0.85, 0], edge = ['#3a3a46', 0.3, 0.95, 0], steel = ['#c9ccd2', 0.22, 1, 0];
    B.mat(blk); B.sweep([[0, 0, -1.9], [0, 0.07, -0.6], [0, 0.05, 0.7], [0, 0, 1.5]], [0.05, 0.075, 0.07, 0.05], { sub: 4 });
    for (let i = 0; i < 9; i++) for (const s of [-1, 1]) { const t = i / 8, z = 1.0 - t * 2.5, L = 1.05 - t * 0.1; B.mat(i % 3 === 1 ? edge : blk); K.leaf([0, 0.05 - t * 0.02, z], [s * (0.42 + t * 0.06), 0.03, -1], [0, 1, s * 0.12], L, 0.34, 0.035, 0.05, { n: 8 }); }
    B.mat(steel); K.leaf([0, 0.01, 0.75], [0, 0, 1], [0, 1, 0], 1.35, 0.42, 0.09, 0, { n: 10 }); B.mat(['#ff5a2a', 0.5, 0, 1.4]); K.ball(0, 0.09, 0.78, 0.075);
  },
  // the Burning Wheel: a cart wheel like the one it rolls on, torn off and alight
  wheel: (B, K, HD, X) => {
    const TAU = Math.PI * 2, wood = ['#3a2416', 0.8, 0, 0], iron = ['#3b3632', 0.45, 0.9, 0], em = ['#ff6a1a', 0.6, 0, 2.2], hot = ['#ffd27a', 0.5, 0, 3.0], sp = ['#8b8479', 0.32, 1, 0];
    B.push().rz(-Math.PI / 2); B.mat(wood); B.revolve(HD.fillet([[0.74, -0.15], [0.95, -0.16], [0.95, 0.16], [0.74, 0.15], [0.74, -0.15]], 0.03, 2), 48, { open: true }); B.mat(iron); B.revolve(HD.fillet([[0.93, -0.19], [1.04, -0.17], [1.04, 0.17], [0.93, 0.19]], 0.03, 2), 48, { open: true });
    B.revolve(HD.fillet([[0, -0.26], [0.2, -0.24], [0.27, 0], [0.2, 0.24], [0, 0.26]], 0.05, 2), 24); B.mat(em); B.push().t(0, 0.17, 0).torus(0.84, 0.03).pop(); B.push().t(0, -0.17, 0).torus(0.84, 0.03).pop(); B.push().t(0, 0.25, 0).torus(0.13, 0.03).pop(); B.push().t(0, -0.25, 0).torus(0.13, 0.03).pop(); B.pop();
    for (let i = 0; i < 8; i++) { const a = i / 8 * TAU, c = Math.cos(a), s = Math.sin(a); B.mat(wood); B.sweep([[0, c * 0.2, s * 0.2], [0, c * 0.5, s * 0.5], [0, c * 0.78, s * 0.78]], [0.085, 0.06, 0.085], { sub: 3 }); B.mat(sp); K.horn([0, c * 1.02, s * 1.02], [0, c, s], 0.22, 0.07, 0.1, [0, -s, c]); }
    for (let i = 0; i < 12; i++) { const a = (i + 0.5) / 12 * TAU, c = Math.cos(a), s = Math.sin(a); K.flame([(i % 2 ? 1 : -1) * 0.07, c * 0.98, s * 0.98], [0, c * 0.7 + s * 0.75, s * 0.7 - c * 0.75], 0.62 + (i % 3) * 0.16, 0.13, em, hot, i % 2 ? 1 : -1); }
  },
  // the Bull-Demon: a stretched clot of venom, bubbles in it, strings and drops torn off behind
  venom: (B, K) => {
    const v = ['#7fe02a', 0.18, 0, 0.9], d = ['#3f8f12', 0.25, 0, 0.35], y = ['#e6ff6a', 0.15, 0, 2.0];
    B.mat(v); B.sculpt([{ b: [[0, 0, 0.25], [0.8, 0.76, 0.86]] }, { b: [[0.34, 0.24, -0.3], [0.52, 0.48, 0.66]], k: 0.25 }, { b: [[-0.36, -0.12, -0.36], [0.48, 0.5, 0.7]], k: 0.25, m: d }, { s: [[0.2, 0.1, -0.6], [0.32, 0.26, -1.75], 0.3, 0.05], k: 0.25 }, { s: [[-0.25, -0.1, -0.6], [-0.46, -0.3, -1.45], 0.26, 0.05], k: 0.22, m: d }, { s: [[0, 0.3, -0.5], [-0.1, 0.62, -1.3], 0.2, 0.04], k: 0.2 }], { cell: 0.085, base: true });
    for (const [x, q, z, r] of [[0.45, 0.42, 0.55, 0.17], [-0.5, 0.36, 0.3, 0.2], [0.1, -0.55, 0.55, 0.18], [-0.2, 0.62, 0.6, 0.12], [0.62, -0.2, 0.35, 0.13], [0, 0.1, 1.05, 0.14]]) { B.mat(y); K.ball(x, q, z, r); }
    B.mat(v); K.ball(0.36, 0.3, -2.05, 0.12, 1, 1, 1.5); K.ball(-0.52, -0.36, -1.75, 0.1, 1, 1, 1.5); K.ball(-0.14, 0.72, -1.6, 0.08, 1, 1, 1.5);
  },
  // the Thunder Drummer: a drumbeat of storm: three commas of lightning turning round a white heart, caged in zigzag
  thunder: (B, K, HD, X) => {
    const TAU = Math.PI * 2, w = ['#eaf6ff', 0.3, 0, 3.4], b = ['#5ab4ff', 0.3, 0, 2.2], n = ['#22305a', 0.4, 0.3, 0.35], g = ['#c8a040', 0.3, 1, 0], r = X.mulberry32(5);
    B.mat(w); K.ball(0, 0, 0, 0.42);
    for (let i = 0; i < 3; i++) { const a = i / 3 * TAU, p = (t, k) => [Math.cos(a + t) * k, Math.sin(a + t) * k, 0]; B.mat(b); B.sweep([p(0, 0.72), p(0.5, 0.78), p(1.0, 0.76), p(1.5, 0.66), p(1.9, 0.52)], [0.26, 0.24, 0.17, 0.09, 0.01], { sub: 4 }); B.mat(w); K.ball(Math.cos(a) * 0.74, Math.sin(a) * 0.74, 0.13, 0.12); K.ball(Math.cos(a) * 0.74, Math.sin(a) * 0.74, -0.13, 0.12); }
    B.mat(g); B.torus(1.02, 0.07); B.mat(n); B.torus(1.02, 0.045);
    for (let q = 0; q < 3; q++) { B.push().ry(0.5 + q * 1.05).rx(q * 0.8); B.mat(w); const pts = []; for (let i = 0; i <= 18; i++) { const a = i / 18 * TAU, k = 1.05 + (i % 2 ? 0.17 : -0.1) + (i % 18 ? (r() - 0.5) * 0.12 : 0); pts.push([Math.cos(a) * k, Math.sin(a) * k, 0]); } B.sweep(pts, 0.03, { sub: 1, n: 5, caps: 'none' }); B.pop(); }
    for (let i = 0; i < 8; i++) { const a = i / 8 * TAU; B.mat(g); K.horn([Math.cos(a) * 1.05, Math.sin(a) * 1.05, 0], [Math.cos(a), Math.sin(a), 0], 0.3, 0.075, 0.1); }
  },
  // the Starving Bones: a screaming skull wrapped in corpse fire
  skull: (B, K) => {
    const bone = ['#d6caa8', 0.55, 0, 0.12], dk = ['#0c1a14', 0.8, 0, 0], g = ['#3ddc8a', 0.4, 0, 1.7], w = ['#c8ffe0', 0.3, 0, 3.2], bd = ['#8f8468', 0.7, 0, 0];
    B.mat(bone); B.sculpt([{ b: [[0, 0.2, -0.12], [0.72, 0.7, 0.8]] }, { b: [[0, -0.12, 0.42], [0.46, 0.42, 0.36]], k: 0.2 }, { b: [[0.46, -0.08, 0.32], [0.2, 0.14, 0.3]], mir: true, k: 0.1 }, { b: [[0.3, 0.34, 0.55], [0.3, 0.09, 0.14], [0, 0, 0.3]], mir: true, k: 0.08 }, { b: [[0.28, 0.12, 0.68], [0.2, 0.21, 0.3]], mir: true, cut: true, k: 0.05, m: dk }, { b: [[0, -0.14, 0.82], [0.085, 0.13, 0.16]], cut: true, k: 0.03, m: dk }, { s: [[0.2, 0.86, -0.1], [0.5, 0.5, 0.45], 0.022, 0.02], cut: true, k: 0.03, m: bd }], { cell: 0.07, base: true });
    B.sculpt([{ s: [[0.44, -0.42, 0.05], [0.4, -0.86, 0.42], 0.1, 0.12], mir: true }, { s: [[0.4, -0.86, 0.42], [0, -0.95, 0.68], 0.12, 0.16], mir: true, k: 0.1 }], { cell: 0.06 });
    for (let i = 0; i < 8; i++) { const x = (i - 3.5) * 0.095, z = 0.76 - x * x * 1.1; B.mat(bone); K.horn([x, -0.38, z], [0, -1, 0], i === 1 || i === 6 ? 0.26 : 0.16, 0.05, 0.05); K.horn([x, -0.84, z - 0.02], [0, 1, 0], i === 2 || i === 5 ? 0.24 : 0.14, 0.046, 0.05); }
    B.mat(w); for (const s of [-1, 1]) K.ball(s * 0.28, 0.12, 0.56, 0.1); B.mat(g); K.ball(0, -0.55, 0.12, 0.24, 1.1, 0.8, 1);
    for (let i = 0; i < 11; i++) { const a = i / 11 * Math.PI * 2, c = Math.cos(a), s = Math.sin(a); K.flame([c * 0.5, 0.12 + s * 0.52, -0.45], [c * 0.32, s * 0.32 + 0.12, -1], 1.25 + (i % 3) * 0.32, 0.24, g, w, i % 2 ? 1 : -1); }
  },
  // the Furnace Titan: a gob of melt, its crust cracked into plates, dripping behind
  slag: (B, K, HD) => {
    const hot = ['#ffb43a', 0.5, 0, 2.8], or = ['#ff6a1a', 0.55, 0, 2.0], cr = ['#241a16', 0.9, 0.1, 0], w = ['#fff0b0', 0.4, 0, 3.6];
    B.mat(hot); B.sculpt([{ b: [[0, 0, 0.1], [0.82, 0.78, 0.86]] }, { s: [[0.1, 0.1, -0.5], [0.24, 0.3, -1.6], 0.42, 0.05], k: 0.25, m: or }, { s: [[-0.2, -0.1, -0.5], [-0.4, -0.16, -1.35], 0.34, 0.05], k: 0.25, m: or }], { cell: 0.1, base: true });
    let k = 0; for (const el of [-52, -8, 36]) for (let i = 0; i < 5; i++) { const a = i * 72 + (k++ % 2) * 24 + el; B.mat(cr); B.shell([0, 0, 0.1], [0.86, 0.82, 0.9], a + 5, a + 62 - (i % 3) * 9, el + 2, el + 38 - (i % 2) * 7, 0.09, { rim: 0.8 }); }
    B.mat(w); K.ball(0, 0.05, 0.92, 0.17); B.mat(hot); K.ball(0.28, 0.36, -1.9, 0.13, 1, 1, 1.5); K.ball(-0.46, -0.18, -1.62, 0.1, 1, 1, 1.4);
    for (let i = 0; i < 6; i++) { const a = i / 6 * Math.PI * 2 + 0.4; K.flame([Math.cos(a) * 0.55, Math.sin(a) * 0.55, -0.4], [Math.cos(a) * 0.4, Math.sin(a) * 0.4 + 0.2, -1], 1.0 + (i % 2) * 0.35, 0.2, or, hot, i % 2 ? 1 : -1); }
  },
  // the Hollow Shogun: the cut itself, a standing crescent of cold blue fire
  crescent: (B, K) => {
    const w = ['#eafaff', 0.3, 0, 3.4], b = ['#4fb8ff', 0.3, 0, 2.2], d = ['#1f5fc0', 0.4, 0, 1.3];
    const cr = (R, th, dep, m, off) => { B.mat(m); const rows = []; for (let j = 0; j <= 28; j++) { const t = j / 28 * 2 - 1, a = t * 1.32, k = Math.pow(Math.max(0, 1 - Math.pow(Math.abs(t), 2.2)), 0.8) + 0.004, c = Math.cos(a), s = Math.sin(a), at = (r, x) => [x, s * r * 1.25, c * r - 0.55 + off]; rows.push([at(R, 0), at(R - dep * k * 0.45, th * k), at(R - dep * k, 0), at(R - dep * k * 0.45, -th * k)]); } B.surf(rows, { angle: 40 }); };
    cr(1.0, 0.13, 0.4, w, 0.06); cr(0.98, 0.2, 0.75, b, -0.1); cr(0.9, 0.12, 1.05, d, -0.2);
    for (let i = 0; i < 9; i++) { const a = (i / 8 * 2 - 1) * 1.1; K.flame([0, Math.sin(a) * 0.95, Math.cos(a) * 0.55 - 0.6], [0, Math.sin(a) * 0.5 + 0.12, -1], 0.75 + (i % 3) * 0.28 - Math.abs(i - 4) * 0.06, 0.14, d, b, i % 2 ? 1 : -1); }
  },
  // the Iron Ankylosaur: one of the spikes off its back, with the riveted scute it stood on
  spike: (B, K, HD) => {
    const sp = ['#a59d90', 0.28, 1, 0], ru = ['#6a3a22', 0.7, 0.6, 0], dk = ['#2f2a27', 0.5, 0.9, 0], br = ['#94703c', 0.36, 1, 0], em = ['#ff7a2a', 0.5, 0, 2.2];
    B.push().rx(Math.PI / 2); B.mat(sp); B.revolve(HD.fillet([[0.46, -0.55], [0.4, -0.1], [0.27, 0.7], [0.12, 1.45], [0, 1.95]], 0.06, 3), 26, { open: true }); B.mat(ru); B.revolve(HD.fillet([[0, -0.86], [0.55, -0.8], [0.74, -0.62], [0.62, -0.48], [0.46, -0.42]], 0.05, 2), 8, { open: true, angle: 35 }); B.mat(dk); B.push().t(0, -0.36, 0).torus(0.45, 0.075).pop(); B.push().t(0, 0.35, 0).torus(0.345, 0.045).pop();
    B.mat(br); for (let i = 0; i < 8; i++) { const a = (i + 0.5) / 8 * Math.PI * 2; K.ball(Math.cos(a) * 0.58, -0.56, Math.sin(a) * 0.58, 0.065); } B.mat(em); B.push().t(0, -0.87, 0).cyl(0.3, 0.3, 0.04).pop(); B.pop();
  },
  // the Walking Keep: a siege shell cast as a demon's face, fuse burning
  shell: (B, K, HD) => {
    const ir = ['#36322f', 0.42, 0.95, 0], br = ['#a07a3c', 0.34, 1, 0], lac = ['#8a1f18', 0.4, 0.3, 0], sp = ['#c9c0ae', 0.35, 0.8, 0], em = ['#ff8a2a', 0.5, 0, 2.6], hot = ['#ffe08a', 0.5, 0, 3.2];
    B.push().rx(Math.PI / 2); B.mat(ir); B.revolve(HD.fillet([[0, -1.1], [0.55, -1.08], [0.66, -0.9], [0.68, 0.2], [0.6, 0.75], [0.36, 1.2], [0, 1.42]], 0.07, 3), 34); B.mat(br); for (const y of [-0.82, -0.05]) B.push().t(0, y, 0).torus(0.69, 0.06).pop(); B.mat(lac); B.push().t(0, -0.44, 0); B.revolve(HD.fillet([[0.67, -0.24], [0.73, -0.2], [0.73, 0.2], [0.67, 0.24]], 0.03, 2), 34, { open: true }); B.pop(); B.mat(em); B.push().t(0, -1.12, 0).cyl(0.34, 0.34, 0.05).pop(); B.pop();
    for (const s of [-1, 1]) { B.mat(em); B.push().t(s * 0.37, 0.36, 0.82).ry(s * 0.6).rz(s * 0.45).s(1.7, 0.75, 0.8).sphere(0.15).pop(); B.mat(br); B.sweep([[s * 0.1, 0.42, 1.02], [s * 0.36, 0.58, 0.82], [s * 0.62, 0.62, 0.42]], [0.06, 0.11, 0.03], { sub: 3 }); B.mat(sp); K.horn([s * 0.42, 0.52, 0.35], [s * 0.5, 0.8, 0.55], 0.62, 0.12, 0.3); K.horn([s * 0.3, -0.42, 0.86], [s * 0.1, 0.55, 0.75], 0.5, 0.09, 0.3, [0, 1, 0]); K.horn([s * 0.12, -0.3, 1.06], [0, -0.7, 0.6], 0.26, 0.06, 0.2); }
    B.mat(em); B.sweep([[-0.5, -0.12, 0.8], [-0.28, -0.36, 0.97], [0, -0.3, 1.1], [0.28, -0.36, 0.97], [0.5, -0.12, 0.8]], [0.03, 0.11, 0.12, 0.11, 0.03], { sub: 4 });
    for (let i = 0; i < 7; i++) { const a = i / 7 * Math.PI * 2; K.flame([Math.cos(a) * 0.2, Math.sin(a) * 0.2, -1.1], [Math.cos(a) * 0.22, Math.sin(a) * 0.22, -1], 0.85 + (i % 3) * 0.25, 0.16, em, hot, i % 2 ? 1 : -1); }
  },
  // the Tesso-Breaker: a white-hot ball in an iron cage, a rat's chisel teeth round its nose
  breaker: (B, K, HD) => {
    const ir = ['#3b322c', 0.45, 0.95, 0], ru = ['#7a3a1e', 0.65, 0.6, 0], hot = ['#ffb03a', 0.5, 0, 3.0], sp = ['#b8b0a2', 0.3, 1, 0];
    B.mat(hot); K.ball(0, 0, 0, 0.72); B.mat(ir); for (const r of [0, 1, 2]) { B.push().rz(r * Math.PI / 3).ry(Math.PI / 2).torus(0.78, 0.1).pop(); } B.torus(0.78, 0.11); B.mat(ru); B.push().t(0, 0, 0.5).torus(0.6, 0.12).pop();
    for (let i = 0; i < 6; i++) { const a = i / 6 * Math.PI * 2, c = Math.cos(a), s = Math.sin(a); B.mat(sp); K.horn([c * 0.58, s * 0.58, 0.55], [c * -0.12, s * -0.12, 1], 0.7, 0.15, 0.1, [-c, -s, 0]); K.horn([c * 0.82, s * 0.82, 0], [c, s, -0.5], 0.42, 0.12, 0.2); }
  },
};
// a flat two-edged blade along the points P (they lie in the plane whose normal is up), w wide at each point, th thick; edge: the material of its ground edges
const BLADE = `const blade = (P0, w0, th, up, m, edge) => { const n = P0.length, P = [], w = []; for (let i = 0; i < n - 1; i++) for (let k = 0; k < (i < n - 2 ? 3 : 4); k++) { const f = k / 3, a = P0[Math.max(0, i - 1)], b = P0[i], d = P0[i + 1], g = P0[Math.min(n - 1, i + 2)], c = (a, b, d, g) => 0.5 * (2 * b + (d - a) * f + (2 * a - 5 * b + 4 * d - g) * f * f + (3 * b - a - 3 * d + g) * f * f * f); P.push([0, 1, 2].map(j => c(a[j], b[j], d[j], g[j]))); w.push(Math.max(0.002, c(w0[Math.max(0, i - 1)], w0[i], w0[i + 1], w0[Math.min(n - 1, i + 2)]))); } const V = (a) => new THREE.Vector3(...a), rows = P.map((p, i) => { const a = V(P[Math.max(0, i - 1)]), b = V(P[Math.min(P.length - 1, i + 1)]), d = b.sub(a).normalize(), y = V(up), x = new THREE.Vector3().crossVectors(y, d).normalize(), q = (u, v) => [0, 1, 2].map(k => p[k] + x.getComponent(k) * u + y.getComponent(k) * v), h = w[i] / 2, t = th * Math.min(1, w[i] / Math.max(...w) + 0.1) / 2; return [q(h, 0), q(h * 0.55, t * 0.55), q(0, t), q(-h * 0.55, t * 0.55), q(-h, 0), q(-h * 0.55, -t * 0.55), q(0, -t), q(h * 0.55, -t * 0.55)]; }); const c = rows[0].map(() => P[0]); B.mat(m); B.surf([c, ...rows], { close: true, angle: 26, col: (i) => (i % 8 === 0 || i % 8 === 4) ? edge : null }); };`;
const sickle = (m, edge, core, k) => `(B, K, HD, X) => { const THREE = X.THREE; ${BLADE} for (const s of [1, -1]) blade([[0, 0, s * 0.02 * ${k}], [s * 0.07 * ${k}, 0, s * 0.14 * ${k}], [s * 0.06 * ${k}, 0, s * 0.26 * ${k}], [-s * 0.02 * ${k}, 0, s * 0.36 * ${k}]], [0.09 * ${k}, 0.11 * ${k}, 0.075 * ${k}, 0.003], 0.035, [0, 1, 0], ${JSON.stringify(m)}, ${JSON.stringify(edge)}); B.mat(${JSON.stringify(core)}); B.push().s(1, 0.7, 1).sphere(0.036 * ${k}, 0).pop(); }`;
const BLADES = { shard: sickle(['#7d8c99', 0.24, 1, 0.15], ['#dff6ff', 0.2, 0.4, 1.6], ['#bfeaff', 0.3, 0, 3], 1), shardFrost: sickle(['#9fc4d6', 0.22, 0.9, 0.3], ['#f2fdff', 0.2, 0.3, 2.2], ['#dff8ff', 0.3, 0, 3.4], 1.12), shardObs: sickle(['#1c1114', 0.3, 0.8, 0.05], ['#ff3a22', 0.3, 0.2, 2.6], ['#ff2a1a', 0.3, 0, 4], 1.12), shardStar: sickle(['#a88432', 0.24, 1, 0.4], ['#fff0a8', 0.2, 0.4, 3], ['#fff0a8', 0.3, 0, 4.2], 1.08) };
// a ward spire, one of four heights: a great jade-edged blade standing in an iron claw on a stone foot. The strands of light meet it at up * 0.75 + 0.62
const ward = (wl) => `(B, K, HD, X) => { const THREE = X.THREE, TAU = Math.PI * 2; HD.tol = 0.0016; ${BLADE} const up = 0.9 + 0.085 * ${wl}, H = 0.62 + up * 1.35, y1 = 0.62 + up * 0.75, st = ['#6b655b', 0.9, 0, 0], ir = ['#201d22', 0.36, 0.85, 0], ir2 = ['#3a3336', 0.42, 0.85, 0], ed = ['#8f989f', 0.25, 1, 0.02], jade = ['#4fe9d0', 0.4, 0, 1.3], br = ['#9a6f2c', 0.32, 1, 0];
  B.mat(st); B.revolve(HD.fillet([[0, -0.12], [0.52, -0.12], [0.5, 0.12], [0.4, 0.18], [0.38, 0.3], [0, 0.3]], 0.03), 8, { angle: 30 }); B.mat(ir); B.revolve(HD.fillet([[0, 0.3], [0.28, 0.3], [0.24, 0.4], [0.14, 0.48], [0.14, 0.58], [0, 0.6]], 0.02), 18, { angle: 42 }); B.mat(br); for (const [y, r] of [[0.33, 0.28], [0.52, 0.15]]) B.push().t(0, y, 0).torus(r, 0.022).pop();
  blade([[0, 0.5, 0], [0, 0.5 + (H - 0.5) * 0.3, 0], [0, 0.5 + (H - 0.5) * 0.65, 0], [0, H, 0]], [0.17, 0.3, 0.24, 0.004], 0.13, [1, 0, 0], ir2, jade);
  for (let i = 0; i < 4; i++) { const a = (i + 0.5) / 4 * TAU, s = Math.sin(a), c = Math.cos(a), q = (r, y) => [s * r, y, c * r]; blade([q(0.2, 0.36), q(0.4, 0.62), q(0.44, y1 * 0.72), q(0.3, y1 * 0.98), q(0.17, y1 * 1.1)], [0.12, 0.17, 0.15, 0.08, 0.003], 0.06, [c, 0, -s], i % 2 ? ir : ir2, ed); }
  B.mat(jade); B.push().t(0, y1, 0).torus(0.17, 0.028).pop(); for (let i = 0; i < 3; i++) for (const s of [-1, 1]) B.push().t(s * 0.075, 0.72 + i * 0.13, 0).s(0.3, 1.4, 1).sphere(0.03, 0).pop(); }`;
for (const k of Object.keys(BLADES)) if (ONLY.includes('blades')) { SHOTS[k] = BLADES[k]; ONLY.push(k); }
if (ONLY.includes('ward')) for (const w of [1, 4, 7, 10]) { SHOTS['ward_' + w] = ward(w); ONLY.push('ward_' + w); }
(async () => {
  let html = fs.readFileSync(SRC, 'utf8'); html = html.replace('window.__ks = {', `window.__ksx = { ${NAMES.join(', ')} };\nwindow.__ks = {`);
  const tmp = `/tmp/v62_shots_${process.pid}.html`; fs.writeFileSync(tmp, html); const { b, p } = await open({ html: tmp, exporter: true }); let bad = 0;
  try {
    await p.addScriptTag({ path: path.join(__dirname, '../extract/conv.js') }); await p.addScriptTag({ path: path.join(__dirname, 'kit.js') }); fs.mkdirSync(OUT, { recursive: true });
    for (const id of Object.keys(SHOTS).filter(i => !ONLY.length || ONLY.includes(i))) try {
      const r = await p.evaluate(async ([id, src]) => {
        const X = window.__ksx, T = X.THREE; HD.u = 0.3; HD.tol = 0.006; HD.stats = {}; HD.enable(true); const B = new X.MB();
        try { eval('(' + src + ')')(B, HD.kit(B, X.mobKit(X.BOSS_DEFS.kikkosha, X.SIZE.BOSS, 1, B)), HD, X); } finally { HD.enable(false); }
        const g = B.geometry(true); HD.bakeAO(g); const root = new T.Object3D(); root.name = id; root.add(KX.fromGeo(g, id)); return { glb: await KX.glb(root), tris: g.attributes.position.count / 3 };
      }, [id, SHOTS[id].toString()]);
      const buf = Buffer.from(r.glb, 'base64'); fs.writeFileSync(`${OUT}/${id}.glb`, buf); console.log(`${id}: ${r.tris} tris, ${(buf.length / 1e6).toFixed(2)} MB`);
    } catch (e) { bad++; console.log('FAIL', id, String(e).slice(0, 500)); }
  } finally { await b.close(); fs.unlinkSync(tmp); }
  process.exitCode = bad ? 1 : 0;
})();
