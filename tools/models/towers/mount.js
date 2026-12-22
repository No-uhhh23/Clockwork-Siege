// What carries a tower's weapon, in the head's own space: for guns (C) the yoke V6.2 solved for that very gun (S: where its cheeks may stand), the
// turret ring that lifts it clear; for spirit cores (B) the claws, the ring of teeth inside them and the thread of light that binds the core.
(c, TW) => {
  const X = window.__ksx, { TAU, lerp } = X, { head: B, out, M, tier, br, S } = c, K = window.__ks.B16.towerKit(B, M, tier >= 4), T = TW.shapes(B), H = TW.H, H2 = Math.PI / 2, rustic = tier <= 1, MO = X.MOUNT;
  if (S && br === 'C' && S.yoke) {
    const Yp = out.gunY, pz = S.pz, mb = rustic ? H.woodD : K.dark, mt = rustic ? H.rope : K.brass, th = MO.th, aw = MO.aw, y0 = S.yb, h = Yp - y0;
    for (const s of [-1, 1]) { const x = s * S.xa;
      // the cheek: a forged fork tapering up into a round eye
      const P = HD.fillet([[-aw * 1.25, 0], [aw * 1.25, 0], [aw * 1.02, h * 0.3], [aw * 0.62, h * 0.72], [MO.rb * 1.12, h], [MO.rb * 0.8, h + MO.rb * 0.95], [-MO.rb * 0.8, h + MO.rb * 0.95], [-MO.rb * 1.12, h], [-aw * 0.62, h * 0.72], [-aw * 1.02, h * 0.3]], MO.rb * 0.55, 3, true);
      B.mat(mb); B.push().t(x, y0, pz).ry(-H2).extrude(P, th).pop(); if (!rustic) { B.mat(K.rust); T.box(x + s * th * 0.5, y0 + h * 0.36, pz, 0.035, h * 0.5, aw * 0.8, 0.015); }
      B.mat(mt); B.push().t(x, Yp, pz).rz(H2); if (rustic) for (const q of [-1, 0, 1]) B.push().t(0, q * 0.045, 0).torus(MO.rb * 0.95, 0.024).pop(); else B.revolve(HD.fillet([[0, -th * 0.8], [MO.rb * 0.8, -th * 0.8], [MO.rb, -th * 0.6], [MO.rb, th * 0.6], [MO.rb * 0.8, th * 0.8], [0, th * 0.8]], 0.015), 20, { angle: 45 }); B.pop();
      B.mat(mb); B.push().t(x + s * th * 0.85, Yp, pz).rz(H2).cyl(MO.rb * 0.5, MO.rb * 0.5, th * 0.5, 10).pop();
      const x0 = s * Math.max(S.xin, 0.02), x1 = s * (S.xa - th * 0.5); if (Math.abs(x1 - x0) > 0.02) { B.mat(K.steel); K.seg([x0, Yp, pz], [x1, Yp, pz], 0.06, 0.055); B.mat(mt); B.push().t(x0 + s * 0.02, Yp, pz).rz(H2).torus(0.07, 0.02).pop(); }
      if (!rustic) { B.mat(K.brass); for (const [y, z] of [[0.18, 0.62], [0.18, -0.62], [0.55, 0.38], [0.55, -0.38]]) { const p = [x + s * th * 0.5, y0 + h * y, pz + aw * z]; B.rivet(p, [p[0] + s, p[1], p[2]], 0.036); } }
      B.mat(mb); T.box(x, y0 + 0.05, pz, th * 1.9, 0.12, aw * 2.8, 0.03); if (rustic) T.lash([x, y0 + h * 0.42, pz], [0, 1, 0], aw * 0.86, 3, 0.022, H.rope); }
    // legs down to the turntable, whatever the head under it looks like (V6.2 stood the yoke on its own head's top)
    if (y0 > 0.16) { const q = Math.min(S.xa, 0.7), zf = Math.max(-0.45, Math.min(0.45, pz)); for (const s of [-1, 1]) { B.mat(mb); if (rustic) T.log([s * q, 0.05, zf], [s * S.xa, y0 + 0.04, pz], 0.075, 0.07, { end: H.end }); else { B.sweep([[s * q, 0.1, zf], [s * (q * 0.4 + S.xa * 0.6), 0.1 + (y0 - 0.1) * 0.5, (zf + pz) / 2], [s * S.xa, y0 + 0.05, pz]], [0.12, 0.085, 0.1], { sub: 4, n: 10, flat: [0.8, 1.2] }); B.mat(K.brass); B.push().t(s * q, 0.2, zf).torus(0.115, 0.024).pop(); } } }
    if (S.tie) { B.mat(mb); T.box(0, y0 + 0.05, pz, S.xa * 2, 0.11, 0.2, 0.03); if (!rustic) { B.mat(K.brass); for (const f of [-0.5, 0.5]) T.box(S.xa * f, y0 + 0.05, pz, 0.07, 0.13, 0.22, 0.02); } }
  }
  if (S && S.dh > 0.02) { const rd = S.rd || 0.6, y0 = -S.dh; B.mat(rustic ? H.woodD : K.dark); B.revolve(HD.fillet([[0, y0], [rd * 1.05, y0], [rd * 1.04, y0 + S.dh * 0.25], [rd * 0.98, y0 + S.dh * 0.5], [rd, 0.02], [0, 0.02]], 0.025), HD.sides(rd, 20, 40), { angle: 45 }); B.mat(rustic ? H.rope : K.brass); for (const y of [y0 + 0.035, -0.03]) B.push().t(0, y, 0).torus(rd * 1.03, 0.034).pop(); if (!rustic && S.dh > 0.14) K.rivets(y0 + S.dh * 0.5, rd * 1.0, 12, 0.036); }
  if (br !== 'B' || tier < 2) return;
  // ---- the spirit's cradle
  const gy = c.gunY0, aim = !!S && !out.float, n = tier >= 4 ? 6 : tier >= 3 ? 5 : 4, ct = Math.max(0.6, gy - 0.55), r0 = 0.42, r1 = 0.62 + tier * 0.06;
  B.mat(K.dark); B.revolve(HD.fillet([[0, -0.06], [0.63, -0.06], [0.6, 0.06], [0.5, 0.14], [0.36, 0.17], [0, 0.17]], 0.035), 26, { angle: 48 }); K.rivets(0.04, 0.6, 10, 0.034); B.mat(K.brass); B.push().t(0, 0.13, 0).torus(0.45, 0.028).pop();
  for (let i = 0; i < n; i++) { const a = i / n * TAU + 0.3, s = Math.sin(a), q = Math.cos(a), P = [[r0, 0.08], [r1 * 0.94, ct * 0.3], [r1, ct * 0.58], [r1 - 0.12, ct], [r1 - 0.38, ct + 0.32]].map(([r, y]) => [s * r, y, q * r]); B.mat(K.iron); B.sweep(P.slice(0, 4), [0.08, 0.075, 0.062, 0.045], { sub: 4, flat: [0.8, 1.1] }); B.mat(K.brass); B.push().t(...P[2]).sphere(0.078).pop(); B.push().t(...P[3]); B.pop(); K.ball(...P[3], 0.056); B.mat(K.spike); B.sweep([P[3], [s * (r1 - 0.2), ct + 0.17, q * (r1 - 0.2)], P[4]], [0.046, 0.034, 0.003], { sub: 3 }); }
  B.spin(0, 0, 0, 0, 1, 0, 0, 0.8); B.mat(K.brass).push().t(0, ct * 0.55, 0).gearRing(r1 - 0.13, r1 - 0.21, 18 + 2 * tier, 0.06, 0.06).pop(); B.nospin();
  if (tier >= 3) for (let i = 0; i < n; i++) { const a = (i + 0.5) / n * TAU + 0.3; B.mat(K.fire); B.push().t(Math.sin(a) * (r1 + 0.05), ct * 0.55, Math.cos(a) * (r1 + 0.05)).sphere(0.055).pop(); }
  // the thread of light up to the core
  const top = Math.max(0.25, aim ? out.gunY + S.lo - 0.1 : gy - 0.35), len = top + 0.3; B.mat(M.glow); B.sweep([[0, -0.3, 0], [0.012, -0.3 + len * 0.5, 0], [0, top, 0]], [0.032, 0.04, 0.022], { sub: 2, n: 7, wear: 0 }); for (let k = 0; k < 3; k++) B.push().t(0, -0.3 + len * (0.22 + k * 0.26), 0).torus(0.17 - k * 0.035, 0.016).pop();
}
