// The Steam Titan: a boiler driven far too hard. Four smoke stacks burn at the mouth, a barred firebox roars at the foot, and four rams stand round the body
// (V6.2 had a flat yellow disc and four loose yellow posts there).
(k, TW) => {
  const X = window.__ksx, VP = X.VP, { M, head, base: B } = k, K = TW.files.barracks_kit(TW, B, M).K, W = TW.files._war(TW, B, K), TAU = Math.PI * 2, H2 = Math.PI / 2, C = Math.cos, S = Math.sin; void head;
  X.vAt(B, 0, 2.2, 0, () => { VP.stacks(B, M, { n: 4, r: 1.6, h: 3.8 }); for (let i = 0; i < 4; i++) { const a = i / 4 * TAU + 0.8, y = 3.8 * (i % 2 ? 0.92 : 1) - 0.1, r = 1.6 + 0.05 * y; TW.flame(B, [C(a) * r, y, S(a) * r], [C(a) * 0.15, 1, S(a) * 0.15], 1.05, 0.27, K.fire, { lift: 0.6 }); } });
  X.vAt(B, 0, 0.86, 2.27, () => { B.push().rx(H2); B.mat(K.dark); B.revolve(HD.fillet([[0.6, -0.12], [0.84, -0.12], [0.84, 0.06], [0.74, 0.14], [0.6, 0.14]], 0.03), 28, { angle: 40 }); B.mat(TW.own('#1c0a06', 0.9, 0, 0.1, 'plain')); B.revolve([[0.62, 0.0], [0, 0.02]], 24, { open: true, wear: 0 }); B.pop();
    B.mat(K.iron); for (let i = 0; i < 5; i++) { const x = -0.44 + i * 0.22, h = Math.sqrt(0.42 - x * x); K.seg([x, -h, 0.12], [x, h, 0.12], 0.035, 0.035); } B.mat(K.brass); for (let i = 0; i < 10; i++) { const a = i / 10 * TAU; B.push().t(C(a) * 0.76, S(a) * 0.76, 0.13).sphere(0.04, 0).pop(); }
    for (const [x, h] of [[-0.3, 0.8], [0, 1.25], [0.3, 0.9]]) TW.flame(B, [x, -0.42, 0.08], [x * 0.2, 1, 0.1], h, 0.3, K.fire, { lift: 0.5 }); });
  for (let i = 0; i < 4; i++) { const a = i / 4 * TAU + 0.4, c = C(a), s = S(a); B.mat(K.dark); B.push().t(c * 2.3, 0, s * 2.3); B.revolve(HD.fillet([[0, 0], [0.34, 0], [0.3, 0.14], [0.17, 0.24], [0, 0.24]], 0.02), 16, { angle: 42 }); B.pop(); W.piston([c * 2.3, 0.2, s * 2.3], [c * 1.4, 2.15, s * 1.4], 0.15); }
}
