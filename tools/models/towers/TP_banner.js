// V6.2's war banner: a lacquered pole with a spear head, a cross bar, a long torn cloth with a mark. Along z from the pole
(TW, B, M, h, w = 0.55, color) => {
  const T = TW.shapes(B); B.mat(M.wood); T.log([0, 0, 0], [0, h, 0], 0.04, 0.032, { n: 8 }); T.log([0, h - 0.06, -0.06], [0, h - 0.06, w + 0.1], 0.024, 0.02, { n: 6 }); B.mat(M.metal); B.push().t(0, h + 0.05, 0).sphere(0.055).pop(); B.push().t(0, h + 0.2, 0).s(1, 1, 0.5).thorn(0.06, 0.3).pop(); B.push().t(0, h - 0.06, w + 0.11).sphere(0.034).pop();
  const c = color ? Object.assign(color.slice(), { slot: color.slot, cls: 'cloth' }) : M.cloth; T.cloth(0, h - 0.08, w * 0.5 + 0.03, w, h * 0.62, -Math.PI / 2, c, { torn: 0.16, mon: TW.like(M.metal, { r: 0.6 }), out: 0.06 });
}
