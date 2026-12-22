// Militia Barracks: a thatched lookout on rough posts over a great war drum, spears in a rack, a tattered flag.
(c, TW) => {
  const { M, head: B, out } = c, T = TW.shapes(B), H = TW.H, H2 = Math.PI / 2, TAU = Math.PI * 2;
  for (const sx of [-1, 1]) for (const sz of [-1, 1]) { B.mat(H.woodD); T.log([sx * 0.66, 0, sz * 0.56], [sx * 0.6, 1.76, sz * 0.52], 0.07, 0.06, { end: H.end }); T.lash([sx * 0.61, 1.6, sz * 0.52], [0, 1, 0], 0.075, 3, 0.02, H.rope); }
  B.mat(H.woodD); for (const sz of [-1, 1]) T.log([-0.86, 1.68, sz * 0.52], [0.86, 1.68, sz * 0.52], 0.05, 0.046, { end: H.end, n: 8 }); for (const sx of [-1, 1]) T.log([sx * 0.6, 1.76, -0.8], [sx * 0.6, 1.76, 0.8], 0.05, 0.046, { end: H.end, n: 8 });
  for (const sx of [-1, 1]) for (const sz of [-1, 1]) { B.mat(H.wood); T.log([sx * 0.62, 1.3, sz * 0.53], [sx * 0.3, 1.68, sz * 0.52], 0.032, 0.03, { n: 6 }); }
  // the thatch, a bundled ridge held down by crossed poles
  T.gable({ lx: 1.0, hz: 1.02, y: 1.66, h: 0.72, straw: true, fin: H.straw, fin2: H.strawD, ridge: H.strawD, fascia: H.woodD, rows: 5 });
  for (const x of [-0.72, 0, 0.72]) for (const s of [-1, 1]) { B.mat(H.woodD); T.log([x + s * 0.03, 2.2, s * -0.34], [x + s * 0.03, 2.72, s * 0.17], 0.03, 0.026, { end: H.end, n: 7 }); }
  // the war drum: a lacquered body with a swelling waist, hide laced on with two rows of brass nails, on a crossed stand
  B.push().t(0, 0.62, 0.22).rx(H2); B.mat(TW.own('#7a2f1c', 0.42, 0, 0, 'wood')); B.revolve([[0.33, -0.3], [0.4, -0.16], [0.425, 0], [0.4, 0.16], [0.33, 0.3]], 30, { open: true });
  B.mat(H.skin); for (const s of [-1, 1]) { B.push(); if (s < 0) B.rx(Math.PI); B.revolve([[0.352, 0.2], [0.345, 0.3], [0.31, 0.322], [0, 0.33]], 30, { open: true, wear: 0.4 }); B.pop(); }
  B.mat(TW.own('#94703c', 0.36, 1, 0)); for (const s of [-1, 1]) for (let i = 0; i < 18; i++) { const a = i / 18 * TAU, x = Math.cos(a), z = Math.sin(a); B.rivet([x * 0.362, s * 0.235, z * 0.362], [x * 2, s * 0.235, z * 2], 0.022); } B.mat(TW.own('#2a1a12', 0.6, 0, 0, 'plain')); B.push().t(0, 0.334, 0).torus(0.14, 0.008).pop(); B.pop();
  B.mat(H.woodD); for (const z of [0.0, 0.44]) for (const s of [-1, 1]) T.beam([s * 0.36, 0.03, z], [s * -0.27, 0.42, z], 0.06, 0.07); for (const s of [-1, 1]) T.log([s * 0.34, 0.06, -0.08], [s * 0.34, 0.06, 0.54], 0.035, 0.035, { n: 7, end: H.end });
  B.mat(H.woodL); for (const s of [-1, 1]) { B.push().t(s * 0.5, 0.05, 0.4); T.log([0, 0, 0], [s * 0.03, 0.5, 0.05], 0.018, 0.022, { n: 6 }); B.pop(); }
  // spears in their rack
  B.mat(H.woodD); for (const y of [0.35, 1.0]) T.box(-0.08, y, -0.58, 0.95, 0.06, 0.08, 0.012);
  for (let i = 0; i < 4; i++) { const x = -0.41 + i * 0.22, h = 1.36 + (i % 2) * 0.1; B.mat(H.woodL); T.log([x, 0.02, -0.64], [x + 0.03, h, -0.68], 0.02, 0.018, { n: 6, rough: 0.02 }); B.mat(H.steel); B.push().t(x + 0.03, h, -0.68); B.revolve([[0, 0], [0.026, 0.01], [0.022, 0.07], [0, 0.07]], 8); B.surf([[[0, 0.03, 0.012], [0.03, 0.03, 0], [0, 0.03, -0.012], [-0.03, 0.03, 0]], [[0, 0.1, 0.014], [0.045, 0.1, 0], [0, 0.1, -0.014], [-0.045, 0.1, 0]], [[0, 0.32, 0], [0, 0.32, 0], [0, 0.32, 0], [0, 0.32, 0]]].reverse(), { close: true, open: true, angle: 20 }); B.pop(); }
  // the militia's flag on a bamboo pole
  B.mat(H.woodL); T.log([-0.95, 0, -0.62], [-0.95, 2.62, -0.62], 0.032, 0.022, { n: 8 }); T.log([-0.95, 2.5, -0.62], [-0.44, 2.5, -0.62], 0.016, 0.014, { n: 6 }); T.cloth(-0.68, 2.49, -0.62, 0.44, 1.2, 0, TW.like(M.cloth, { k: 0.85 }), { torn: 0.28, mon: H.paper, monR: 0.32 });
  out.static = true;
}
