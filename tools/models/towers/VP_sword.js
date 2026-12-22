// A great blade standing on its hilt: a curved, ridged katana (width along z, edge toward +z) with a glowing temper line, brass collar, pierced
// guard, wrapped grip, pommel and tassel. o: len, w, mat (steel), tip (material of a coloured point)
(TW, B, M, o = {}) => {
  const len = o.len || 3, w = o.w || 0.26, H = TW.H, N = Math.max(7, Math.round(len * 2.2)), steel = o.mat || TW.like(H.steel, { r: 0.24, k: 1.15 }), sori = Math.min(0.055 * len, w * 0.75), th = Math.min(0.055, w * 0.17) + 0.012;
  const S = (t) => -sori * 4 * (t - t * t) * 0.5 + sori * 0.55 * t * t, W = (t) => w * (1 - 0.2 * t), L = len + w * 0.75;
  const sec = (y, z, hw, k) => [[0, y, z + hw], [th * 0.42 * k, y, z + hw * 0.5], [th * k, y, z - hw * 0.3], [th * 0.72 * k, y, z - hw * 0.86], [0, y, z - hw], [-th * 0.72 * k, y, z - hw * 0.86], [-th * k, y, z - hw * 0.3], [-th * 0.42 * k, y, z + hw * 0.5]];
  const rows = [], cut = 1 - w * 0.95 / L; for (let i = 0; i <= N; i++) { const t = i / N * cut; rows.push(sec(t * L, S(t), W(t) / 2, 1 - 0.25 * t)); }
  // the point: the edge sweeps back to meet the spine
  const n0 = rows.length; for (const q of [0, 0.35, 0.7, 0.92, 1]) { const t = cut + (1 - cut) * q, hw = W(t) / 2 * Math.max(0.02, Math.sqrt(1 - q * q)), back = S(t) - W(t) / 2; rows.push(sec(t * L, back + hw, hw, 0.75 * (1 - q * 0.9))); }
  B.mat(steel); B.surf(rows.slice(0, n0 + 1).reverse(), { close: true, angle: 26, wear: 0.25 }); B.mat(o.tip || steel); B.surf(rows.slice(n0).reverse(), { close: true, angle: 26, wear: 0.25 });
  // the temper line along the edge, wavy
  B.mat(TW.like(M.glowSoft, { k: 1 })); for (const s of [-1, 1]) { const a = [], b = [], m = Math.round(len * 7); for (let i = 0; i <= m; i++) { const t = 0.02 + i / m * (cut - 0.02), hw = W(t) / 2, k = 1 - 0.25 * t, z = S(t), e = 0.62 + 0.1 * Math.sin(i * 1.7) + 0.05 * Math.sin(i * 0.61); a.push([s * (th * 0.42 * k * (1 - e) / 0.5 + 0.004), t * L, z + hw * e]); b.push([s * 0.006, t * L, z + hw * 0.97]); } B.surf([a, b], { two: true, wear: 0 }); }
  // collar, guard, grip, pommel
  const g = Math.max(w * 0.62, 0.1), zz = S(0); B.mat(M.metal); B.push().t(0, 0.02, zz); TW.shapes(B).slab(th * 2 + 0.05, w * 0.5, w * 1.04, 0.012); B.pop();
  B.push().t(0, -w * 0.28, zz).s(0.8, 1, 1.12); B.mat(M.black ? TW.like(M.iron, { k: 0.7 }) : M.iron); B.revolve([[0, -0.035], [g * 1.02, -0.035], [g * 1.1, -0.02], [g * 1.1, 0.02], [g * 1.02, 0.035], [0, 0.035]], 20, { angle: 40 }); B.mat(M.metal); B.torus(g * 1.1, 0.026); for (let i = 0; i < 4; i++) { const a = i / 4 * 6.283 + 0.78; B.push().t(Math.cos(a) * g * 0.66, 0, Math.sin(a) * g * 0.66).s(1, 0.55, 1).sphere(g * 0.17).pop(); } B.pop();
  const hl = Math.max(0.55, Math.min(0.9, w * 3.4)), hr = Math.max(0.045, w * 0.2), y0 = -w * 0.28 - 0.04; B.mat(TW.own('#17120f', 0.85, 0, 0, 'cloth')); B.sweep([[0, y0, zz], [0, y0 - hl * 0.5, zz + 0.01], [0, y0 - hl, zz - 0.02]], [hr, hr * 0.86, hr], { sub: 2, n: 10, flat: [1.25, 0.8] });
  B.mat(M.cloth); const tn = Math.max(4, Math.round(hl / (hr * 2.1))); for (const s of [0, Math.PI]) { const P = []; for (let i = 0; i <= tn * 4; i++) { const t = i / (tn * 4), a = s + t * tn * Math.PI; P.push([Math.cos(a) * hr * 0.92, y0 - 0.02 - t * (hl - 0.05), zz + Math.sin(a) * hr * 1.36]); } B.sweep(P, hr * 0.2, { sub: 1, n: 4, wear: 0 }); for (const m of P) if (0) void m; }
  B.mat(M.metal); B.push().t(0, y0 - hl, zz - 0.02).s(0.9, 0.8, 1.35).sphere(hr * 1.12).pop();
}
