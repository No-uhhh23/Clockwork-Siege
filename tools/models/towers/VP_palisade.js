// A fence of sharpened logs leaning out, tied to two rails with rope. o: n, r, h, gap (open toward +z)
(TW, B, M, o = {}) => {
  const n = o.n || 22, r = o.r || 2.9, h = o.h || 1.3, T = TW.shapes(B), C = Math.cos, S = Math.sin, TAU = Math.PI * 2, gap = (a) => o.gap && Math.abs(window.__ksx.angDiff(a, Math.PI / 2)) < 0.4;
  let prev = null; for (let i = 0; i <= n; i++) { const a = i / n * TAU, on = !gap(a); if (on && i < n) { B.push().t(C(a) * r, 0, S(a) * r).ry(-a).rz(-0.15); const k = 1.08 + 0.12 * ((i * 7) % 5 - 2) / 2; B.mat(TW.dim(M.wood, 0.88 + 0.22 * ((i * 3) % 4) / 3)); T.log([0, -0.05, 0], [0, h * k + 0.2, 0], 0.125, 0.11, { n: 8, pt: 0.34, end: TW.H.end }); B.pop(); }
    // the rail behind, one piece a span, with a lashing at each log. It is built from the log it starts at, so it follows where the ring is set
    if (on && prev !== null && !gap((prev + a) / 2)) { const b = a - prev, L = 2 * r * S(b / 2); B.push().t(C(prev) * r, 0, S(prev) * r).ry(-(prev + b / 2)); B.mat(TW.dim(M.wood, 0.7)); T.log([-0.09, h * 0.66, 0], [-0.09, h * 0.66, L * 1.35], 0.05, 0.05, { n: 6 }); B.mat(TW.H.rope); B.push().t(-0.0, h * 0.66, 0).rz(Math.PI / 2 + 0.5).torus(0.155, 0.024).pop(); B.pop(); } prev = on ? a : null; }
}
