// The captain's face (Noah's picture, Jan 2 2027: a weathered ronin), in the neck bone's space: crown 0.27, eyes 0.14, chin 0.035, face toward +z.
// A lean face with a strong jaw, heavy straight brows low over narrow dark eyes, a broad straight nose, a moustache and a short rough beard. Stylised: clean
// planes and painted tones, no pores. It is the same man in all thirteen looks; J (0 .. 1.4, his muscle) only broadens the jaw. Notes: README.md
(() => {
  const H = window.HERO, { lerp, clamp, mulberry32, TAU, shade } = window.__ksx, ss = HD.smooth, V = HD.V, K = H.K, THREE = window.__ksx.THREE;
  const EYE = [0.0322, 0.1392, 0.0752], ER = 0.0162, TILT = 0.10, EW = 0.0162;
  // the eye's opening: u runs from the nose (-1) to the temple (1); the upper lid is flat and heavy, the lower one a shallow bow
  const lidU = (u) => 0.0050 * (1 - Math.pow(Math.abs(u + 0.12) / 1.12, 2.3)) , lidL = (u) => -0.0054 * (1 - Math.pow(Math.abs(u - 0.1) / 1.1, 2.0));
  const eyeUV = (x, y) => { const dx = x - EYE[0], dy = y - EYE[1]; return [dx * Math.cos(TILT) + dy * Math.sin(TILT), dy * Math.cos(TILT) - dx * Math.sin(TILT)]; };
  const eyeXY = (u, v) => [EYE[0] + u * Math.cos(TILT) - v * Math.sin(TILT), EYE[1] + v * Math.cos(TILT) + u * Math.sin(TILT)];
  const mouthY = (x) => 0.0795 + 0.0012 * Math.exp(-((x - 0.006) ** 2) / 0.00003) - 0.0014 * ss(0.010, 0.025, x);

  H.headSolid = (f, o) => {
    const M = o.M, J = clamp(M, 0, 1.4), hw = 1 + 0.03 * M, kk = (k) => ({ k }), cut = (k) => ({ k, cut: true }); f.km = 1; f.frame(o.head);
    f.ell([0, 0.19, -0.014], [0.0745 * hw, 0.079, 0.094], kk(0.02));
    f.ell([0, 0.152, 0.018], [0.0665 * hw, 0.062, 0.074], kk(0.024));
    f.ell([0, 0.103, 0.032], [0.0500 * hw, 0.056, 0.056], kk(0.024));
    // the jaw: a clear corner under the ear, a straight line down to a squared chin
    f.cap([0.0468 * hw + 0.005 * J, 0.0880, 0.008], [0.0165 + 0.005 * J, 0.0470 - 0.002 * J, 0.0690], 0.0140 + 0.002 * J, 0.0135 + 0.002 * J, kk(0.020));
    f.cap([0.0555 * hw + 0.002 * J, 0.138, -0.002], [0.0478 * hw + 0.004 * J, 0.0890, 0.006], 0.0135, 0.0140 + 0.002 * J, kk(0.024));
    f.cap([0, 0.0465 - 0.002 * J, 0.0845], [0.0120 + 0.003 * J, 0.0472 - 0.002 * J, 0.0810], 0.0135 + 0.001 * J, 0.0125 + 0.001 * J, kk(0.013));
    f.ell([0.0460 * hw, 0.1200, 0.0530], [0.0195, 0.0140, 0.0170], [0.15, 0.75, 0.30], kk(0.026));                                // cheekbone, high and wide
    f.ell([0.0660, 0.0900, 0.0720], [0.0160, 0.0260, 0.0150], [0, 0.7, 0.2], cut(0.030));                                       // the hollow under it
    f.cap([0.0100, 0.1580, 0.0905], [0.0540 * hw, 0.1660, 0.0640], 0.0108, 0.0088, kk(0.013));                                     // heavy brow
    f.ell([EYE[0] - 0.001, EYE[1] + 0.001, 0.1045], [0.0235, 0.0120, 0.0165], [0, 0.18, 0.06], cut(0.014));                        // the socket
    // the frown: two short folds over the nose, two long ones across the brow
    f.cap([0.0058, 0.1560, 0.1035], [0.0076, 0.1730, 0.0990], 0.0024, 0.0010, cut(0.005));
    for (const [y, a] of [[0.1835, 0.9], [0.1945, 0.7]]) f.limb([[0, y - 0.0015, 0.0955], [0.018, y, 0.0915], [0.036, y - 0.001, 0.0795]], [0.0016 * a + 0.0006, 0.0017 * a + 0.0004, 0.0005], cut(0.004));
    // the nose: a strong straight bridge, a broad tip, wings
    f.cap([0, 0.1480, 0.0840], [0, 0.1100, 0.0890], 0.0110, 0.0165, kk(0.012));   // what it stands on
    f.cap([0, 0.1560, 0.0915], [0, 0.1300, 0.1010], 0.0066, 0.0080, kk(0.009)); f.cap([0, 0.1300, 0.1010], [0, 0.1115, 0.1095], 0.0078, 0.0092, kk(0.008));
    f.ell([0, 0.1085, 0.1110], [0.0098, 0.0080, 0.0088], kk(0.007)); f.ell([0.0112, 0.1068, 0.0995], [0.0066, 0.0064, 0.0094], [0, 0.25, 0], kk(0.0055));
    f.ell([0.0060, 0.0992, 0.1050], [0.0036, 0.0022, 0.0046], [0.2, 0.3, 0], cut(0.003));
    f.cap([0.0200, 0.1070, 0.0935], [0.0315, 0.0860, 0.0855], 0.0014, 0.0008, cut(0.007));                                          // the fold from nose to mouth
    // the mouth
    f.ell([0, 0.0810, 0.0810], [0.0275, 0.0235, 0.0165], kk(0.018));
    f.cap([0.0040, 0.0848, 0.0975], [0.0225, 0.0802, 0.0880], 0.0030, 0.0012, kk(0.004)); f.cap([0, 0.0747, 0.0965], [0.0150, 0.0768, 0.0905], 0.0042, 0.0020, kk(0.004));
    f.ell([0, 0.0645, 0.1005], [0.0140, 0.0042, 0.0055], cut(0.009));                                                              // under the lower lip
    { const P = [0, 0.006, 0.012, 0.019, 0.0255].map(x => [x, mouthY(x), 0.1030 - 0.0010 * x - 22 * x * x]); f.limb(P, [0.0019, 0.0019, 0.0017, 0.0012, 0.0006], cut(0.002)); }
    // eyelids: a shell over the eyeball, cut open along the lids' own curves
    f.ell(EYE, [ER + 0.0025, ER + 0.0016, ER + 0.0023], kk(0.005));
    f.add((x, y, z) => { const [a, b] = eyeUV(x, y), u = a / EW; return Math.max(b - lidU(clamp(u, -1.24, 1)), lidL(clamp(u, -1, 1.2)) - b, (Math.abs(a) - EW) * 0.8, EYE[2] - 0.002 - z) * 0.9; }, [EYE[0], EYE[1], EYE[2] + 0.012], 0.024, cut(0.001));
    { const P = []; for (let i = 0; i <= 6; i++) { const u = lerp(-0.95, 1.12, i / 6), v = lidU(clamp(u, -1, 0.9)) + 0.0036, [x, y] = eyeXY(u * EW, v); P.push([x, y, EYE[2] + Math.sqrt(Math.max(0, (ER + 0.0030) ** 2 - (u * EW) ** 2 - v * v))]); } f.limb(P, P.map((_, i) => 0.0005 + 0.0007 * Math.sin(i / 6 * Math.PI)), cut(0.002)); }   // the fold over the lid
    // the ear
    f.ell([0.0762 * hw, 0.1385, -0.012], [0.0075, 0.0305, 0.0185], [0.18, -0.32, -0.1], kk(0.005)); f.ell([0.0835 * hw, 0.143, -0.0075], [0.0062, 0.0195, 0.0112], [0.18, -0.32, -0.1], cut(0.005));
    f.ell([0.0798 * hw, 0.133, -0.005], [0.0042, 0.0085, 0.006], kk(0.004)); f.ell([0.0765 * hw, 0.1165, -0.0035], [0.0056, 0.0078, 0.0075], kk(0.009));
    f.ell([0, 0.17, -0.093], [0.045, 0.045, 0.02], kk(0.03));
    f.frame(null);
  };

  // how thick the beard grows at (x, y, z), 0..1: moustache, chin and jaw, thinning up the cheek
  const beard = H.beard = (x, y, z) => {
    const lip = mouthY(Math.min(x, 0.026)), mo = ss(0.0260, 0.0200, x) * ss(0.0040, 0.0070, y - lip) * ss(0.0165, 0.0125, y - lip + 0.20 * x) * (0.55 + 0.45 * ss(0.001, 0.007, x));
    const low = ss(lip - 0.0110, lip - 0.0165, y + 0.10 * Math.max(0, 0.012 - x)) * ss(0.045, 0.02, x), soul = 0.8 * ss(0.0075, 0.0035, x) * ss(0.0085, 0.0115, lip - y) * ss(0.02, 0.016, lip - y);
    const side = ss(0.022, 0.036, x) * ss(0.090 + 0.55 * Math.max(0, x - 0.045) + 0.9 * Math.max(0, 0.03 - z), 0.070 + 0.55 * Math.max(0, x - 0.045) + 0.9 * Math.max(0, 0.03 - z), y) * ss(-0.014, 0.004, z), burn = ss(0.056, 0.062, x) * ss(-0.006, 0.010, z) * ss(0.036, 0.018, z) * ss(0.160, 0.140, y) * ss(0.075, 0.110, y);
    return Math.max(mo, low, soul, side * 0.9, burn * 0.8) * ss(0.018, 0.034, y) * ss(-0.014, 0.004, z);
  };

  const skinC = {};
  H.faceTone = (o, c0, x, y, z, q, q2) => {
    const C = skinC.c ||= { red: H.hex('#9c3c28'), dark: H.hex('#3a1f16'), lip: H.hex('#7d3a2c'), hair: H.hex('#1b1412'), line: H.hex('#1c0d0a') }, pale = H.hex(shade(o.skin, 1.14)), g = (cx, cy, cz, s) => Math.exp(-((x - cx) ** 2 + (y - cy) ** 2 + (z - cz) ** 2) / (s * s));
    let c = H.mix(c0, pale, 0.25 * (q - 0.3) + 0.35 * g(0, 0.135, 0.105, 0.012) + 0.25 * g(0.048, 0.126, 0.07, 0.014)), r = 0.66;
    c = H.mix(c, C.red, 0.20 * g(0, 0.108, 0.117, 0.012) + 0.14 * g(0.040, 0.108, 0.078, 0.018) + 0.3 * g(0.08, 0.135, -0.01, 0.024));
    const front = ss(0.045, 0.06, z), [a, b] = eyeUV(x, y), u = a / EW;
    c = H.mix(c, C.dark, front * (0.34 * Math.exp(-(((a + 0.002) / 0.0190) ** 2) - ((b - 0.0085) / 0.0062) ** 2) + 0.15 * Math.exp(-((a / 0.0150) ** 2) - ((b + 0.0095) / 0.0036) ** 2)));   // deep under the brow, tired under the eye
    c = H.mix(c, C.dark, front * 0.46 * ss(0.0035, 0.0008, Math.abs(x - 0.0062 - 0.15 * (y - 0.159))) * ss(0.155, 0.160, y) * ss(0.175, 0.168, y));
    for (const yy of [0.1835, 0.1945]) c = H.mix(c, C.dark, front * 0.20 * ss(0.0022, 0.0006, Math.abs(y - yy + 0.0012 * Math.cos(x * 90))) * ss(0.040, 0.026, x));
    { const t = clamp((0.1070 - y) / 0.021, 0, 1), fx = 0.0200 + 0.0115 * t; c = H.mix(c, C.dark, front * 0.22 * ss(0.0036, 0.0008, Math.abs(x - fx)) * ss(0.110, 0.104, y) * ss(0.082, 0.090, y)); }
    const ly = mouthY(x), up = ss(0.0074 - 0.00024 * (x * 1000), 0.0054 - 0.00024 * (x * 1000), y - ly) * (y > ly), lo = ss(0.0100 - 0.00030 * (x * 1000), 0.0076 - 0.00030 * (x * 1000), ly - y) * (y <= ly), lp = Math.max(up * 0.75, lo * 0.55) * ss(0.0265, 0.0225, x) * front; c = H.mix(c, C.lip, lp); r = lerp(r, 0.5, lp);
    c = H.mix(c, C.line, 0.9 * front * ss(0.0022, 0.0009, Math.abs(y - ly)) * ss(0.0275, 0.0245, x));
    const nb = beard(x, y, z); c = H.mix(c, C.hair, (1 - lp) * nb * (0.58 + 0.20 * (q2 - 0.5))); r = lerp(r, 0.8, nb * 0.6);
    return [c, r];
  };

  // ---------------------------------------------------------------- what lies on the skin: eyes, lashes, brows, beard, a scar on the old warrior
  H.addFace = (S, o) => {
    const B = H.mb(), rnd = mulberry32(5), bk = o.bk, iris = bk > 0.5 ? '#8a3a14' : '#3a2112', f = H.solid(o, 'h'), masked = !!o.L.mask, hairs = bk > 0.5 ? ['#24100c', '#2e1610', '#1c0d0a'] : ['#15100f', '#1f1815', '#0f0c0c'];
    const at = (x, y) => { let z = 0.135; for (; z > -0.03; z -= 0.0008) if (f.at(x, y + o.N[1], z + o.N[2]) < 0) break; let u = z + 0.0008; for (let i = 0; i < 5; i++) { const c = (z + u) / 2; if (f.at(x, y + o.N[1], c + o.N[2]) < 0) z = c; else u = c; } return u; }, nrm = (p) => f.grad(p[0], p[1] + o.N[1], p[2] + o.N[2], 0.001);
    // one tuft: a pointed blade of hair lying on the skin, from p along d, w wide, h thick; its tip lifts off by up
    const tuft = (p, d, len, w, h, up, col) => { const n = nrm(p), P = V(...p), N = V(...n), D = V(...d); D.addScaledVector(N, -D.dot(N)).normalize(); const X = V().crossVectors(D, N).normalize(), rows = []; for (const [t, k] of [[0, 0.55], [0.3, 1], [0.68, 0.72], [1, 0.04]]) { const c = P.clone().addScaledVector(D, t * len).addScaledVector(N, up * t * t + 0.0001); rows.push([[-0.5, 0], [0, 1], [0.5, 0], [0, -0.4]].map(([a, b]) => c.clone().addScaledVector(X, a * w * k).addScaledVector(N, b * h * k).toArray())); } B.use(H.mat.hair(col)); B.surf(rows.reverse(), { close: true, open: false, angle: 40, wear: 0 }); };
    for (const s of [-1, 1]) {
      const e = [s * EYE[0], EYE[1], EYE[2]], rows = [], n = 24, look = [s * -0.035, -0.02]; for (let j = 0; j <= 20; j++) { const a = j / 20 * 1.6, r = []; for (let i = 0; i < n; i++) { const t = i / n * TAU, R = ER + (a < 0.42 ? 0.0006 * (1 - a / 0.42) : 0); r.push([e[0] + Math.sin(a) * Math.cos(t) * R, e[1] + Math.sin(a) * Math.sin(t) * R, e[2] + Math.cos(a) * R]); } rows.push(r); }
      const white = '#b5a898', ring = (i) => { const a = Math.floor(i / n) / 20 * 1.6; return a < 0.24 ? H.mat.eye('#040202') : a < 0.47 ? H.mat.eye(iris) : a < 0.56 ? H.mat.eye('#170c08') : H.mat.eye(white); };
      B.push().t(...e).ry(look[0] * s).rx(-look[1]).t(-e[0], -e[1], -e[2]); B.push(); B.use(H.mat.eye('#fffaf0')); B.t(e[0] - 0.0032, e[1] + 0.0030, e[2] + ER * 0.965); B.s(1, 1, 0.4); B.sphere(0.0015, 1); B.pop(); B.use(H.mat.eye(white)); B.surf(rows, { close: true, open: true, angle: 90, wear: 0, col: (i) => { const m = ring(i); if (!m._c) { const c = B.cur, p = B.part; B.use(m); m._c = B.cur; B.cur = c; B.part = p; } return m._c; } }); B.pop();
      // the lids' dark edges: a strong one above with a short wing at the temple, a thin one below
      const edge = (fn, u0, u1, r, dv) => { const p = []; for (let i = 0; i <= 14; i++) { const u = lerp(u0, u1, i / 14), v = fn(clamp(u, -1, 1)) + dv, [x, y] = eyeXY(u * EW, v); p.push([s * x, y, EYE[2] + Math.sqrt(Math.max(0.00001, (ER + 0.0021) ** 2 - (u * EW) ** 2 - v * v))]); } B.use(H.mat.hair('#120a08')); B.sweep(p, r, { n: 6, sub: 1, wear: 0 }); };
      edge(lidU, -0.98, 1.10, [0.0006, 0.0013, 0.0016, 0.0014, 0.0005], 0.0002); edge(lidL, -0.75, 1.0, [0.0003, 0.0005, 0.0007, 0.0005], -0.0002);
      // the brow: low and straight, heavy at the nose; a solid stroke with rough hairs over its edge
      const by = (t) => lerp(0.1508, 0.1652, t) + 0.0028 * Math.sin(t * Math.PI) - 0.0062 * ss(0.62, 1, t), bx = (t) => 0.0098 + 0.0485 * t, bh = (t) => 0.0046 * ss(-0.18, 0.12, t) * Math.pow(1 - t, 0.42) + 0.0004;
      { const R = []; for (let i = 0; i <= 18; i++) { const t = i / 18, x = bx(t), y = by(t), h = bh(t), r = []; for (let q = 0; q < 8; q++) { const a = q / 8 * TAU, yy = y + Math.sin(a) * h; r.push([s * x, yy, at(x, yy) + Math.cos(a) * Math.min(0.0019, h * 0.5) + 0.0002]); } R.push(s > 0 ? r : r.reverse()); } B.use(H.mat.hair(hairs[0])); B.surf(R, { close: true, open: false, angle: 60, wear: 0 }); }
      for (let i = 0; i < 34; i++) { const t = (i + rnd()) / 36, lo = i % 2 ? -1 : 1, x = bx(t), y = by(t) + lo * bh(t) * (0.25 + 0.5 * rnd()), p = [s * x, y, at(x, y) + 0.0010], a = lo > 0 ? lerp(1.15, 0.15, ss(0, 0.5, t)) : lerp(0.5, -0.1, t); tuft(p, [s * Math.cos(a), Math.sin(a), 0], 0.0070 + 0.0035 * rnd(), 0.0019, 0.0011, 0.0006, hairs[i % 3]); }
    }
    // the moustache's body, parted under the nose, and the chin's: solid hair under the tufts
    if (!masked) for (const s of [-1, 1]) { const R = []; for (let i = 0; i <= 12; i++) { const t = i / 12, x = 0.0014 + 0.0216 * t, y = mouthY(Math.min(x, 0.026)) + 0.0094 - 0.0026 * t - 0.0066 * t * t * t, h = 0.0023 * ss(-0.25, 0.25, t) * Math.pow(1 - t, 0.4) + 0.0003, r = []; for (let q = 0; q < 8; q++) { const a = q / 8 * TAU, yy = y + Math.sin(a) * h; r.push([s * x, yy, at(x, yy) + Math.cos(a) * Math.min(0.0014, h * 0.5)]); } R.push(s > 0 ? r : r.reverse()); } B.use(H.mat.hair(hairs[0])); B.surf(R, { close: true, open: false, angle: 60, wear: 0 }); }
    // the beard: short rough tufts, thickest on the chin and over the lip, sparse along the jaw (a mask hides them)
    if (!masked) { let n = 0; for (let i = 0; i < 2600 && n < 360; i++) { const s = rnd() < 0.5 ? -1 : 1, x = 0.066 * Math.pow(rnd(), 0.8), y = lerp(0.030, 0.125, rnd()), z = at(x, y), k = beard(x, y, z); if (rnd() > (y > 0.088 && x < 0.025 ? k * 1.5 : k * k) || z < 0 || (x > 0.036 && y > 0.090)) continue;
        const mo = y > mouthY(Math.min(x, 0.026)) && x < 0.025, chin = !mo && x < 0.026, p = [s * x, y, z], d = mo ? [s * (0.25 + x * 18), -1, 0] : chin ? [s * x * 14, -1, 0.1] : [s * -0.1, -1, 0.45], l = mo ? 0.0040 : chin ? 0.0062 : 0.0040; n++;
        tuft(p, [d[0] + (rnd() - 0.5) * 0.5, d[1] + (rnd() - 0.5) * 0.3, d[2]], l * (0.75 + 0.5 * rnd()), mo ? 0.0016 : chin ? 0.0017 : 0.0010, mo ? 0.0009 : 0.0006, chin ? 0.0015 : 0.0007, hairs[i % 3]); } }
    if (o.m > 0.75) { const P = [[0.050, 0.128], [0.0465, 0.119], [0.0425, 0.109], [0.0400, 0.099]].map(([x, y]) => [-x, y, at(x, y) - 0.0004]); B.use([shade(o.skin, 1.2), 0.5, 0, 0, K.skin]); B.sweep(P, [0.0004, 0.0013, 0.0012, 0.0003], { n: 6, sub: 4, wear: 0 }); }
    S.kit(B, 'neck');
  };
  // a point on his skin at (x, y) seen from in front (kept off the turn of the cheek), and at (y, z) seen from the side; each lifted off by off
  H.onFace = (o) => { const f = H.solid(o, 'h'), N = o.N, lift = (p, off) => { const g = f.grad(p[0], p[1] + N[1], p[2] + N[2], 0.002); return p.map((v, i) => v + g[i] * off); };
    return { front: (x, y, off) => { const s = x < 0 ? -1 : 1; for (let c = Math.abs(x); ; c -= 0.001) for (let z = 0.13; z > 0.030; z -= 0.0008) if (f.at(c, y + N[1], z + N[2]) < 0) return lift([s * c, y, z], off); },
      side: (s, y, z, off) => { let x = 0.12; for (; x > 0.02; x -= 0.0006) if (f.at(x, y + N[1], z + N[2]) < 0) break; return lift([s * x, y, z], off); } }; };
  H.EYE = EYE; H.ER = ER; void THREE;
})();
