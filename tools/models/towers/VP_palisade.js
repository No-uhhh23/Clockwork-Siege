// A fence of sharpened logs leaning out, tied to two rails with rope. On a square body it runs round in a square. o: n, r, h, gap (open toward +z)
(TW, B, M, o = {}) => {
  const n = o.n || 22, r = o.r || 2.9, h = o.h || 1.3, T = TW.shapes(B), C = Math.cos, S = Math.sin, TAU = Math.PI * 2, P = [];   // P: [x, z, outward angle] of every log
  if (B.det) { const q = Math.max(3.35, r), k = Math.max(6, Math.round(n / 3)); for (let s = 0; s < 4; s++) for (let i = 0; i < k; i++) { const a = s * TAU / 4, u = ((i + 0.5) / k * 2 - 1) * q; P.push(o.gap && s === 1 && Math.abs(u) < 1.45 ? null : [C(a) * q - S(a) * u, S(a) * q + C(a) * u, a]); } }
  else for (let i = 0; i < n; i++) { const a = i / n * TAU; P.push(o.gap && Math.abs(window.__ksx.angDiff(a, Math.PI / 2)) < 0.4 ? null : [C(a) * r, S(a) * r, a]); }
  P.forEach((p, i) => { if (!p) return; const [x, z, a] = p, k = 1.08 + 0.12 * ((i * 7) % 5 - 2) / 2, ln = 0.15, top = h * k + 0.2; B.mat(TW.dim(M.wood, 0.88 + 0.22 * ((i * 3) % 4) / 3)); T.log([x, -0.05, z], [x + C(a) * ln * top, top, z + S(a) * ln * top], 0.125, 0.11, { n: 8, pt: 0.34, end: TW.H.end });
    // the rails run behind the logs from one to the next, with a lashing at each
    const q = P[(i + 1) % P.length], rail = (y, [X, Z, A]) => [X + C(A) * (ln * y - 0.15), y, Z + S(A) * (ln * y - 0.15)]; for (const f of [0.34, 0.74]) { const y = h * f; if (q) { B.mat(TW.dim(M.wood, 0.7)); T.log(rail(y, p), rail(y, q), 0.05, 0.05, { n: 6 }); } B.mat(TW.H.rope); const c = [x + C(a) * ln * y, y, z + S(a) * ln * y]; B.push().t(...c).rx(0.25 * C(a)).rz(0.25 * S(a) - 0.1); B.revolve([[0.12, -0.05], [0.155, -0.03], [0.142, 0], [0.155, 0.03], [0.12, 0.05]], 9, { open: true, angle: 40, wear: 0 }); B.pop(); } });
}
