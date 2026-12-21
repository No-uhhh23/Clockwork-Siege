// Scrap Kite: a three-eyed iron bird. A plump sparrow body in lapped plates, a hooked beak, big sails of patched paper on bamboo fingers
// and a fan of paper for a tail.
(B, K, HD) => {
  const u = K.u * 1.1, paper = ['#b8a888', 0.92, 0, 0.04], patch = ['#8a4a36', 0.95, 0, 0.03];
  B.mat(K.iron); B.sculpt([
    { b: [[0, 0, 0], [u * 0.36, u * 0.33, u * 0.5]] },
    { b: [[0, -u * 0.05, u * 0.2], [u * 0.31, u * 0.31, u * 0.3]], k: u * 0.12 },
    { s: [[0, u * 0.03, -u * 0.35], [0, u * 0.08, -u * 0.72], u * 0.2, u * 0.07], k: u * 0.16 },
    { b: [[0, u * 0.12, u * 0.55], [u * 0.245, u * 0.235, u * 0.27]], k: u * 0.13 },
    { b: [[u * 0.12, u * 0.21, u * 0.68], [u * 0.09, u * 0.05, u * 0.13], [0.3, 0.3, -0.45]], mir: true, k: u * 0.05 },
    { b: [[u * 0.27, u * 0.1, u * 0.06], [u * 0.12, u * 0.12, u * 0.24]], mir: true, k: u * 0.09 },
  ], { cell: u * 0.058 });
  // beak: a hooked upper half, a short lower one, fire between
  B.mat(K.dark); B.sweep([[0, u * 0.1, u * 0.72], [0, u * 0.1, u * 0.9], [0, u * 0.0, u * 1.07], [0, -u * 0.16, u * 1.08]], [u * 0.135, u * 0.105, u * 0.062, u * 0.006], { sub: 4, flat: [0.85, 1], n: 12 });
  B.sweep([[0, -u * 0.01, u * 0.72], [0, -u * 0.07, u * 0.86], [0, -u * 0.08, u * 0.97]], [u * 0.09, u * 0.06, u * 0.008], { sub: 3, flat: [1, 0.7], n: 10 });
  B.mat(K.brass); B.push().t(0, u * 0.075, u * 0.755).rx(Math.PI / 2 + 0.1).torus(u * 0.142, u * 0.022).pop();
  // three eyes: one a side, one in the brow
  K.lens(u * 0.17, u * 0.155, u * 0.7, u * 0.068, [0.75, 0.2, 0.75], { lid: 0.4 }); K.lens(0, u * 0.29, u * 0.7, u * 0.062, [0, 0.62, 0.8], { one: true });
  // crest of iron quills
  B.mat(K.rust); for (let i = -1; i <= 1; i++) K.leaf([i * u * 0.07, u * 0.32, u * 0.5], [i * 0.35, 0.75, -1], [0, 1, 0.7], u * (0.36 - Math.abs(i) * 0.08), u * 0.09, u * 0.03, 0.12, { k: 0.5 });
  // back and breast: scale plates
  for (let i = 0; i < 4; i++) { const z = u * (0.26 - i * 0.19), k = i === 0 ? 0.9 : i === 3 ? 0.86 : 1; B.mat(i % 2 ? K.plate : K.rust); B.push().t(0, u * 0.015, z).rx(0.13); B.shell([0, 0, 0], [u * 0.37 * k, u * 0.34 * k, u * 0.24], -70, 70, -48, 36, u * 0.032, { out: u * 0.012, rim: 0.6, edge: (v) => 0.04 + 0.03 * Math.sin(v * 8 + i * 2), rivets: [4, 2], riv: K.brass, rr: u * 0.02 }); B.pop(); }
  B.mat(K.dark); for (let i = 0; i < 3; i++) B.shell([0, -u * 0.03, u * (0.22 - i * 0.17)], [u * 0.33, u * 0.33, u * 0.22], 130, 230, -20, 48, u * 0.026, { out: u * 0.02, rim: 0.4 });
  K.ropeBand(0, 0, -u * 0.16, u * 0.385, u * 0.37);
  for (const sx of [-1, 1]) K.batWing(sx, [sx * u * 0.3, u * 0.15, u * 0.05], u * 1.6, u * 1.0, 0.55, 7.5, paper, 5, { tear: 0.9, m2: patch, patch: sx > 0 ? 2 : 3, bone: ['#7a5a34', 0.8, 0, 0] });
  // paper tail on bamboo ribs
  { const at = (a, v) => { const t = (a - 0.5) * 1.15, L = u * (0.34 + 0.28 * v - 0.05 * Math.abs(Math.sin(a * Math.PI * 4)) * v) * 1.0; const r = lerp0(u * 0.08, u * 0.62 - u * 0.06 * Math.abs(Math.sin(a * Math.PI * 4)), v); return [Math.sin(t) * r, u * (0.08 + 0.05 * v + 0.03 * Math.abs(Math.sin(a * Math.PI * 4)) * v), -u * 0.52 - Math.cos(t) * r]; }; function lerp0(a, b, t) { return a + (b - a) * t; }
    B.mat(paper); B.sheet(16, 4, at, { col: (i) => Math.floor(i / 17) === 4 ? patch : null }); B.mat(['#7a5a34', 0.8, 0, 0]); for (let i = 0; i <= 4; i++) B.sweep([at(i / 4, 0), at(i / 4, 0.5), at(i / 4, 1.05)], [u * 0.022, u * 0.018, u * 0.01], { sub: 1, n: 6 }); }
  for (const sx of [-1, 1]) K.talon([sx * u * 0.15, -u * 0.22, u * 0.05], [sx * u * 0.18, -u * 0.64, u * 0.2], u * 0.045, u * 0.19);
  return { key: [0, u * 0.32, -u * 0.3], ks: u * 0.34, keyTilt: -0.5, center: 0, box: [0, 0, 0, u * 0.36, u * 0.32, u * 0.55] };
}
