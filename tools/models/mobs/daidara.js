// The Long-Necked Dread: a black-lacquer lantern cage high on four stilt legs, and (part `neck`) a street-long neck of iron vertebrae that
// ends in a white hannya mask with a burning mouth and a fall of black hair.
(MB, kitFor, HD, X) => {
  const B = new MB(), K = kitFor(B), M = X.DAIDA_M, { swingD, swingT, mobKey, gCrv, gLerp3, lerp } = X, TAU = Math.PI * 2, PI = Math.PI, om = PI / 6.2;
  // ---- stilts: a lacquered thigh rising to a gilt knee above its back, a long bowed shin ending in a needle
  for (const [sx, sz, ph] of [[1, 1, 0], [-1, -1, 0], [-1, 1, 1], [1, -1, 1]]) {
    const hip = [sx * 1.7, 14.2, sz * 1.3], kn = [sx * 6.4, 20.2, sz * 5.2], ft = [sx * 8.6, 0, sz * 7.4], mid = (f, o) => { const p = gLerp3(kn, ft, f); return [p[0] + sx * o, p[1], p[2] + sz * o * 0.8]; };
    swingD(B, ...hip, 0, 1, 0, 0.2, om, ph);
    B.mat(M.lac); B.sweep([hip, [sx * 3.6, 17.4, sz * 2.9], kn], [0.7, 0.86, 0.42], { sub: 5 });
    B.mat(M.red); B.sweep([[sx * 2.7, 16.15, sz * 2.15], [sx * 3.8, 17.85, sz * 3.05], [sx * 5.1, 19.2, sz * 4.1]], [0.8, 0.98, 0.72], { sub: 4, wear: 1 }); B.mat(M.gold); for (const p of [[2.75, 16.2, 2.2], [5.05, 19.15, 4.05]]) K.seg([sx * p[0], p[1], sz * p[2]], [sx * (p[0] + 0.22), p[1] + 0.26, sz * (p[2] + 0.18)], p[0] < 3 ? 0.87 : 0.79);
    B.push().t(...kn).ry(sx * sz * 0.68).rx(PI / 2); B.revolve(HD.fillet([[0, -0.72], [0.5, -0.68], [0.74, -0.34], [0.74, 0.34], [0.5, 0.68], [0, 0.72]], 0.1, 2), 24); B.pop();
    B.mat(M.lac); B.sweep([kn, mid(0.2, 0.5), mid(0.45, 0.75), mid(0.75, 0.45), ft], [0.46, 0.52, 0.38, 0.24, 0.05], { sub: 5 });
    B.mat(M.gold); for (const [f, o, r] of [[0.14, 0.38, 0.53], [0.4, 0.72, 0.44], [0.66, 0.58, 0.32]]) { const p = mid(f, o), q = mid(f + 0.02, o); K.seg(p, q, r + 0.08); }
    B.mat(M.fang); K.horn([kn[0], kn[1] + 0.5, kn[2]], [sx * 0.45, 1, sz * 0.4], 2.5, 0.27, 0.35, [-sx, 0, -sz]); K.horn(mid(0.3, 1.1), [sx, 0.35, sz], 1.4, 0.2, 0.4, [0, 1, 0]); K.horn(mid(0.52, 1.0), [sx, 0.35, sz], 1.0, 0.15, 0.4, [0, 1, 0]);
    B.nospin();
  }
  // ---- the lantern: a dished lacquer bowl, bowed ribs, a caged fire with turning gears, a red girdle
  B.mat(M.lac); B.push().t(0, 11.6, 0); B.revolve(HD.fillet([[0, -0.7], [0.4, -0.5], [0.55, 0], [1.5, 0.15], [2.6, 0.95], [2.95, 1.7], [2.72, 1.75], [2.3, 1.1], [0, 0.7]], 0.12, 3), 40, { angle: 55 }); B.pop();
  B.mat(M.hole); B.push().t(0, 15.0, 0).s(1, 1.35, 1).sphere(1.75).pop();
  B.mat(M.ember); B.sculpt([{ b: [[0, 14.4, 0.75], [1.35, 1.25, 1.25]] }, { s: [[0, 15.2, 0.8], [0.2, 17.0, 0.9], 0.9, 0.12], k: 0.5 }], { cell: 0.3 }); for (let i = 0; i < 5; i++) K.flame([(i - 2) * 0.6, 14.7, 1.4], [(i - 2) * 0.12, 1, 0.1], 1.9 + (i % 2) * 0.7, 0.42, M.ember, M.eye, i % 2 ? 1 : -1);
  for (const [y, r, rate] of [[15.8, 1.2, 1.4], [13.95, 0.9, -2.0]]) { B.spin(0, y, 2.2, 0, 0, 1, 0, rate); B.mat(M.gold); B.push().t(0, y, 2.35).rx(PI / 2).gear(r, r * 0.78, Math.round(r * 10), 0.2, r * 0.24).pop(); B.nospin(); }
  B.mat(M.lac); for (let i = 0; i < 12; i++) { const a = (i + 0.5) / 12 * TAU, c = Math.cos(a), s = Math.sin(a); B.sweep([[2.6, 12.7], [3.12, 14.2], [3.15, 16.2], [2.45, 18.9]].map(([r, y]) => [c * r, y, s * r]), 0.2, { sub: 4, flat: [1.25, 0.8] }); }
  B.mat(M.gold); for (const y of [14.2, 16.4]) B.push().t(0, y, 0).torus(y < 15 ? 3.12 : 3.12, 0.085).pop(); B.mat(M.red); B.push().t(0, 12.95, 0).torus(2.82, 0.27).pop(); B.push().t(0, 18.6, 0).torus(2.55, 0.25).pop();
  // the roof: six swept lobes with ribs and curled eaves, a jewel on top
  const rf = (a, v) => { const e = Math.pow(Math.abs(Math.cos(a * 3)), 3), r = lerp(4.15 + e * 0.75, 0.35, v); return [Math.cos(a) * r, 18.75 + 2.5 * Math.pow(v, 1.6) + e * (1 - v) * (1 - v) * 0.75, Math.sin(a) * r]; };
  B.mat(M.lac); { const rows = []; for (let j = 0; j <= 7; j++) { const r = []; for (let i = 0; i < 48; i++) r.push(rf(i / 48 * TAU, j / 7)); rows.push(r); } const un = rows.map(r => r.map(p => [p[0] * 0.98, p[1] - 0.2, p[2] * 0.98])).reverse(); B.surf([...un, ...rows], { close: true, open: true, angle: 55, loop: true }); }
  for (let i = 0; i < 6; i++) { const a = i / 6 * TAU; B.mat(M.red); B.sweep([0, 0.3, 0.65, 1].map(v => { const p = rf(a, v); return [p[0], p[1] + 0.08, p[2]]; }), 0.15, { sub: 3 }); const c = rf(a, 0); B.mat(M.gold); K.horn(c, [Math.cos(a), 0.55, Math.sin(a)], 1.25, 0.2, 0.7, [0, 1, 0]); } B.push().t(0, 21.3, 0); B.revolve(HD.fillet([[0, -0.2], [0.6, -0.15], [0.42, 0.15], [0.62, 0.55], [0.3, 1.0], [0, 1.5]], 0.08, 3), 20); B.pop();
  mobKey(B, 0, 20.2, -2.2, 2.6, -PI / 2 - 0.4);
  // ---- chains under it with temple bells and paper charms
  for (let i = 0; i < 9; i++) { const a = i / 9 * TAU + 0.3, x = Math.cos(a) * 1.7, z = Math.sin(a) * 1.7, L = 2.6 + (i % 3) * 1.4; swingT(B, x, 11.7, z, Math.cos(a + 1.57), 0, Math.sin(a + 1.57), 0.16, 1.1 + i * 0.13, i % 2); B.mat(M.chain); K.chain([x, 11.9, z], [x, 11.5 - L, z], Math.round(L / 0.5) + 1, 0.12);
    if (i % 2) { B.mat(M.gold); B.push().t(x, 10.9 - L, z); B.revolve(HD.fillet([[0, 0.72], [0.2, 0.68], [0.36, 0.45], [0.42, 0.05], [0.56, -0.12], [0.46, -0.14], [0.3, 0.1], [0, 0.4]], 0.04, 2), 18, { angle: 55 }); B.pop(); K.ball(x, 10.75 - L, z, 0.13); } else { const s = Math.sin(a), c = Math.cos(a); K.strip(x, 11.6 - L, z, 0.62, 1.6, M.paper, { ry: a }); B.mat(M.ink); B.sheet(1, 4, (u, v) => [x + (u - 0.5) * 0.2 * c - 0.05 * s, 11.35 - L - v * 0.95, z - (u - 0.5) * 0.2 * s + 0.09 * c]); } B.nospin(); }
  // ======== the neck
  const N = new MB(), Q = kitFor(N), crv = gCrv([[0, 0, 0], [0, 2.6, 1.6], [0, 3.9, 4.2], [0, 3.2, 7.0], [0, 1.0, 9.0], [0, -0.6, 9.9]]), VN = 20;
  N.mat(M.gold); N.sweep(Array.from({ length: 11 }, (_, i) => crv(i / 10)), [0.56, 0.4, 0.34], { sub: 3 });
  for (let i = 0; i < VN; i++) { const a = crv(i / VN), b = crv((i + 1) / VN), d = HD.V(b[0] - a[0], b[1] - a[1], b[2] - a[2]), L = d.length(), r = 0.8 - i / VN * 0.26, up = [0, d.z / L, -d.y / L]; d.normalize();
    N.push().t(...a); N.m.multiply(new X.THREE.Matrix4().makeRotationFromQuaternion(new X.THREE.Quaternion().setFromUnitVectors(HD.V(0, 1, 0), d))); N.mat(i % 2 ? M.lac : M.lacL); N.revolve(HD.fillet([[r * 0.6, -0.02], [r * 1.02, L * 0.08], [r * 1.08, L * 0.3], [r * 0.82, L * 0.88], [r * 0.5, L * 0.9]], 0.05, 2), 18, { open: true, angle: 55 }); N.pop();
    N.mat(M.fang); Q.horn([a[0], a[1] + up[1] * r * 0.95, a[2] + up[2] * r * 0.95], [0, up[1] - d.y * 0.6, up[2] - d.z * 0.6], 1.05 + (i % 3) * 0.4, 0.2, 0.3, [0, -d.y, -d.z]); if (i % 2) for (const s of [-1, 1]) Q.horn([s * r * 0.95, a[1], a[2]], [s, -d.y * 0.4, -d.z * 0.4], 0.5, 0.11, 0.3); }
  const h = crv(1), hx = 0, hy = h[1] - 0.4, hz = h[2] + 0.5;
  // hair: long heavy locks from a widow's peak
  N.mat(M.hair); N.sculpt([{ b: [[hx, hy + 0.55, hz - 0.35], [1.55, 1.35, 0.95]] }], { cell: 0.25 }); for (let i = 0; i < 24; i++) { const a = -2.5 + i / 23 * 5.0, x = Math.sin(a), z = -Math.abs(Math.cos(a)) * 0.6, L = 4.6 + (i * 5 % 7) * 0.45; N.sweep([[hx + x * 1.15, hy + 1.35, hz - 0.5 + z], [hx + x * 1.75, hy - 0.2, hz - 0.75 + z], [hx + x * 1.6, hy - L * 0.55, hz - 1.0 + z], [hx + x * 1.95 + Math.sin(i * 2.1) * 0.25, hy - L, hz - 1.6 + z]], [0.3, 0.36, 0.26, 0.02], { sub: 3, n: 6, wear: 0.1 }); }
  // the mask: carved brows, sockets, cheeks and a howling mouth
  N.mat(M.mask); N.sculpt([
    { b: [[hx, hy + 0.15, hz], [1.32, 1.72, 0.95]] }, { b: [[hx + 0.55, hy + 0.98, hz + 0.72], [0.62, 0.24, 0.32], [0, 0, 0.45]], mir: true, k: 0.16 }, { s: [[hx, hy + 0.75, hz + 0.95], [hx, hy + 0.02, hz + 1.22], 0.15, 0.25], k: 0.16 }, { b: [[hx + 0.8, hy - 0.08, hz + 0.62], [0.38, 0.32, 0.38]], mir: true, k: 0.2 },
    { b: [[hx, hy - 1.28, hz + 0.5], [0.78, 0.42, 0.5]], k: 0.25 }, { s: [[hx, hy - 1.45, hz + 0.75], [hx, hy - 1.85, hz + 0.85], 0.26, 0.12], k: 0.15 },
    { b: [[hx + 0.54, hy + 0.5, hz + 1.05], [0.36, 0.2, 0.36], [0, 0, 0.32]], mir: true, cut: true, k: 0.07, m: M.hole }, { b: [[hx, hy - 0.68, hz + 0.95], [0.82, 0.44, 0.75]], cut: true, k: 0.1, m: M.maw }, { b: [[hx + 0.09, hy - 0.05, hz + 1.42], [0.07, 0.06, 0.12]], mir: true, cut: true, k: 0.03, m: M.hole }, { s: [[hx + 0.55, hy + 0.1, hz + 1.12], [hx + 1.05, hy - 0.62, hz + 0.75], 0.045, 0.05], mir: true, cut: true, k: 0.06, m: M.maskD },
  ], { cell: 0.1, base: true });
  N.mat(M.fang); for (let i = 0; i < 7; i++) { const x = (i - 3) * 0.2, c = Math.abs(i - 3), z = hz + 1.02 - c * c * 0.03; Q.horn([hx + x, hy - 0.3 - c * 0.02, z], [0, -1, 0.05], c === 2 ? 0.62 : 0.32, c === 2 ? 0.1 : 0.085, 0.12); Q.horn([hx + x * 0.95, hy - 1.08 + c * 0.02, z - 0.06], [0, 1, 0.05], c === 3 ? 0.55 : 0.26, 0.08, 0.12); }
  for (const s of [-1, 1]) { N.mat(M.eye); N.push().t(hx + s * 0.54, hy + 0.48, hz + 0.86).rz(s * 0.32).s(1.45, 0.72, 0.7).sphere(0.17).pop(); N.mat(M.red); N.sweep([[hx + s * 0.22, hy + 0.82, hz + 1.06], [hx + s * 0.6, hy + 1.12, hz + 1.0], [hx + s * 1.05, hy + 1.35, hz + 0.68]], [0.05, 0.1, 0.03], { sub: 3 });
    N.mat(M.gold); N.sweep([[hx + s * 0.65, hy + 1.4, hz + 0.3], [hx + s * 1.15, hy + 2.3, hz + 0.05], [hx + s * 1.4, hy + 3.2, hz - 0.5], [hx + s * 1.05, hy + 4.0, hz - 1.3]], t => 0.3 * (1 - t) * (1 + 0.08 * Math.sin(t * 70)) + 0.01, { sub: 6, wear: 1 }); }
  N.mat(M.red); N.sweep([[hx - 1.1, hy + 1.18, hz + 0.45], [hx, hy + 1.6, hz + 0.72], [hx + 1.1, hy + 1.18, hz + 0.45]], [0.07, 0.13, 0.07], { sub: 5 });
  return { body: B, parts: { neck: [N, [0, 18.0, 2.0]] } };
}
