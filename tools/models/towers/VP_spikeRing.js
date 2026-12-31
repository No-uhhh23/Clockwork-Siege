// A collar of forged spikes: each a curved, four-ridged fang in a socket. o: n, r, len, tilt (V6.2's), mat
(TW, B, M, o = {}) => {
  const n = o.n || 12, r = o.r || 2, len = o.len || 0.8, tilt = o.tilt ?? 0.9, w = len * 0.12;
  if (B.det && B.m.elements[13] < 1.6) {   // round a tower's foot: clutches of hooked fangs breaking out of the ground (lone short ones looked like party hats)
    const rn = window.__ksx.mulberry32(n * 7 + 3), mat = o.mat && o.mat[0] === '#e8dccc' ? TW.own('#b3a184', 0.55, 0, 0, 'plain') : o.mat || M.iron, fang = (x, z, ln, lean, side, wd) => { B.push().t(x, -len * 0.75, z).rx(side).rz(-lean); B.mat(mat); B.sweep([[0, 0, 0], [0.05 * ln, ln * 0.4, 0], [0.02 * ln, ln * 0.74, 0], [-0.17 * ln, ln, 0]], [wd * 1.1, wd, wd * 0.6, wd * 0.03], { sub: 3, n: 8, angle: 40, flat: [1.25, 0.8], wear: 0.9 }); B.pop(); };
    for (let i = 0; i < n; i++) { const a = (i + rn() * 0.4) / n * Math.PI * 2, l = len * (1.35 + 0.5 * rn()); B.push().t(Math.cos(a) * r, 0, Math.sin(a) * r).ry(-a);
      fang(0, 0, l, tilt * 0.8, 0, len * 0.125); fang(0.1 * len, 0.2 * len, l * 0.72, tilt * 1.2, 0.3, len * 0.085); fang(0.04 * len, -0.19 * len, l * 0.6, tilt, -0.36, len * 0.075); B.pop(); }
    return;
  }
  for (let i = 0; i < n; i++) { const a = i / n * Math.PI * 2, l = len * (i % 2 ? 0.86 : 1.06); B.push().t(Math.cos(a) * r, 0, Math.sin(a) * r).ry(-a).rz(-tilt);
    B.mat(o.mat || M.iron); B.sweep([[0, -len * 0.5, 0], [0.02 * len, -len * 0.5 + l * 0.4, 0], [-0.02 * len, -len * 0.5 + l * 0.75, 0], [-0.12 * len, -len * 0.5 + l, 0]], [w * 1.05, w * 0.9, w * 0.5, w * 0.04], { sub: 2, n: 6, angle: 40, flat: [1.15, 0.8], wear: 0.9 });
    B.mat(M.metal); B.push().t(0, -len * 0.42, 0); B.revolve([[w * 0.9, -w * 0.7], [w * 1.7, -w * 0.5], [w * 1.7, 0], [w * 1.25, w * 0.5], [w * 0.9, w * 0.5]], 8, { open: true, angle: 45 }); B.pop(); B.pop(); }
}
