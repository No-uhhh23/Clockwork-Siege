// A thicket of pikes leaning out: tapered shafts bound with cord, leaf-shaped heads. o: n, r, h, tip
(TW, B, M, o = {}) => {
  const n = o.n || 16, r = o.r || 1.6, h = o.h || 3.4, T = TW.shapes(B), C = Math.cos, S = Math.sin;
  for (let i = 0; i < n; i++) { const a = i / n * Math.PI * 2, q = r * (0.7 + (i % 3) * 0.15), k = 1 + 0.06 * ((i * 5) % 3 - 1); B.push().t(C(a) * q, 0, S(a) * q).ry(-a).rz(-0.1); B.mat(M.wood); T.log([0, 0, 0], [0, h * k, 0], 0.045, 0.03, { n: 6 }); B.mat(M.cloth); B.push().t(0, h * k - 0.12, 0); B.revolve([[0.03, -0.12], [0.075, -0.1], [0.045, 0.06], [0.03, 0.09]], 7, { open: true, wear: 0 }); B.pop();
    B.mat(o.tip || M.iron); const rows = []; for (const [y, w] of [[-0.04, 0.035], [0.1, 0.04], [0.2, 0.1], [0.36, 0.07], [0.62, 0.004]]) rows.push([[w, 0], [0, w * 0.45], [-w, 0], [0, -w * 0.45]].map(([x, z]) => [z, h * k + y, x])); B.surf(rows, { close: true, angle: 25, wear: 0.8 }); B.pop(); }
}
