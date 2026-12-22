// V6.2's hanging lantern (towers' eaves, vows): ribbed paper between lacquered caps, a hook and a tassel
(TW, B, M, s = 1) => {
  B.mat(TW.like(M.iron, { k: 0.8 })); B.sweep([[0, 0.4 * s, 0], [0, 0.12 * s, 0]], 0.022 * s, { n: 5 }); const n = 14, rows = []; for (let i = 0; i <= 12; i++) { const t = i / 12, q = s * (0.12 + 0.1 * Math.pow(Math.sin(t * Math.PI), 0.65)) * (i % 2 ? 0.95 : 1.02); rows.push(Array.from({ length: n }, (_, j) => [Math.cos(j / n * 6.2832) * q, (-0.35 + t * 0.44) * s, Math.sin(j / n * 6.2832) * q])); }
  B.mat(TW.like(M.glowSoft, { r: 0.7 })); B.surf(rows, { close: true, open: true, wear: 0, angle: 80 });
  B.mat(TW.own('#1c1411', 0.45, 0.2, 0, 'plain')); for (const y of [0.1, -0.37]) B.push().t(0, y * s, 0).cyl(0.13 * s, 0.13 * s, 0.05 * s, 12).pop(); B.mat(M.metal); B.push().t(0, 0.135 * s, 0).torus(0.075 * s, 0.018 * s).pop(); B.push().t(0, -0.42 * s, 0).sphere(0.035 * s).pop(); B.mat(M.cloth); B.push().t(0, -0.54 * s, 0); B.revolve([[0.05, -0.1], [0.036, 0.04], [0.012, 0.09]].map(([a, b]) => [a * s, b * s]), 8, { two: true, wear: 0 }); B.pop();
}
