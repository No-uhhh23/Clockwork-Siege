// Lightning: forked bolts reaching out from the middle, thick at the root and splitting. o: n, r, seed (V6.2's paths)
(TW, B, M, o = {}) => {
  const n = o.n || 4, r = o.r || 1.6, rng = window.__ksx.mulberry32(o.seed || 11), rb = window.__ksx.mulberry32((o.seed || 11) + 5), hot = TW.own('#ffffff', 0.4, 0, (M.glow[3] || 2) * 1.1);
  const jag = (A, D, w, m) => { const P = []; for (let j = 0; j <= m; j++) { const t = j / m; P.push([0, 1, 2].map(c => A[c] + (D[c] - A[c]) * t + (j && j < m ? (rb() - 0.5) * 0.16 : 0))); } B.sweep(P, (t) => w * (1 - t * 0.85), { sub: 1, n: 4, wear: 0 }); return P; };
  for (let i = 0; i < n; i++) { const a = i / n * Math.PI * 2; let p = [Math.cos(a) * r * 0.3, 0, Math.sin(a) * r * 0.3]; const P = [p]; for (let k = 0; k < 5; k++) { const q = r * (0.3 + (k + 1) * 0.16), nx = Math.cos(a) * q + (rng() - 0.5) * 0.3, ny = (rng() - 0.3) * 0.5 * (k + 1) * 0.3, nz = Math.sin(a) * q + (rng() - 0.5) * 0.3; P.push([(p[0] + nx) / 2 + (rb() - 0.5) * 0.14, (p[1] + ny) / 2 + (rb() - 0.5) * 0.14, (p[2] + nz) / 2 + (rb() - 0.5) * 0.14]); p = [nx, ny, nz]; P.push(p); }
    B.mat(M.glow); B.sweep(P, (t) => 0.05 * (1 - t * 0.8), { sub: 1, n: 5, wear: 0 }); for (const k of [3, 6, 8]) { const s = P[k], d = 0.32 + rb() * 0.25, u = a + (rb() - 0.5) * 1.8; jag(s, [s[0] + Math.cos(u) * d, s[1] + (rb() - 0.35) * 0.5, s[2] + Math.sin(u) * d], 0.026, 3); }
    B.mat(hot); B.push().t(...P[0]).sphere(0.075, 0).pop(); }
}
