// The parts every barracks warrior and automaton is made of (runs in the V6.2 page after kit.js; see build_troops.js and README.md "Troops").
// HD.troop(B, M): M = the look's materials (looks.js). Sizes and origins are the pilot rig's (V6.2 buildAutomatonRig): torso from the waist
// (0) to the neck (0.49), limbs hang down -Y from their joint, +Z is forward, weapons stand along +Y with the right hand at the origin and
// their edge (or a gun's underside) at +Z. The warriors use the same parts, placed and scaled in warriors.js.
HD.troop = (B, M) => {
  const { THREE, TAU, lerp, clamp, mulberry32, swingT } = window.__ksx, T = { M }, V = HD.V, D = Math.PI / 180;
  const tab = (rows, y) => { let i = 0; while (i < rows.length - 2 && y > rows[i + 1][0]) i++; const a = rows[i], b = rows[i + 1], t = clamp((y - a[0]) / (b[0] - a[0]), 0, 1), g = (k) => rows[clamp(k, 0, rows.length - 1)]; return a.slice(1).map((v, c) => { const p = g(i - 1)[c + 1], q = b[c + 1], r = g(i + 2)[c + 1]; return 0.5 * (2 * v + (q - p) * t + (2 * p - 5 * v + 4 * q - r) * t * t + (3 * v - p - 3 * q + r) * t * t * t); }); };
  const nrm = (f, u, v) => { const e = 1e-3, g = (a, b) => V(...f(a, b)); return V().crossVectors(g(u, v + e).sub(g(u, v - e)), g(u + e, v).sub(g(u - e, v))).normalize(); };
  const side = (f, c) => { const n = nrm(f, 0.5, 0.5); return n.dot(V(...f(0.5, 0.5)).sub(V(...c))) < 0 ? -1 : 1; };   // which way is out, seen from c
  T.tab = tab;

  // lapped plates (kozane): n lames down a patch f(u, v), each standing t off the one below, a lip at its foot. c = a point inside.
  // o: nu, m (materials, cycled), hem (material of the last lip; o.lip: of every lip), close (a full turn), back (material behind, false = none),
  // cords (lacing: count across), cord, cw (its width)
  T.lames = (f, n, t, o = {}) => {
    const nu = o.nu || 6, s = side(f, o.c || [0, 0, 0]), rows = [], ms = o.m || [M.lac], R = o.close ? nu : nu + 1, col = [];
    const row = (v, h, m) => { const r = []; for (let i = 0; i < R; i++) { const u = i / nu, p = f(u, v), q = nrm(f, u, clamp(v, 0.002, 0.998)); r.push([p[0] + q.x * s * h * t, p[1] + q.y * s * h * t, p[2] + q.z * s * h * t]); col.push(m); } rows.push(r); };
    for (let i = 0; i < n; i++) { const m = ms[i % ms.length], l = i === n - 1 ? (o.hem || o.lip || m) : (o.lip || m), at = (d) => (i + d) / n; row(at(0), 0.15, m); row(at(0.55), 0.8, m); row(at(0.84), 1.05, m); if (l !== m) row(at(0.84), 1.05, l); row(at(1), 0.75, l); if (i === n - 1) row(1, -0.35, l); }
    B.surf(s < 0 ? rows.map(r => r.slice().reverse()) : rows, { open: true, close: !!o.close, angle: 48, wear: 0.7, col: (k) => col[k] });
    if (o.back !== false && !o.close) { B.mat(o.back || M.dark); const b = [0, 0.5, 1].map(v => Array.from({ length: Math.ceil(nu / 2) + 1 }, (_, i) => { const u = i / Math.ceil(nu / 2), p = f(u, v), q = nrm(f, u, clamp(v, 0.002, 0.998)); return [p[0] - q.x * s * 0.3 * t, p[1] - q.y * s * 0.3 * t, p[2] - q.z * s * 0.3 * t]; })); B.surf(s > 0 ? b.map(r => r.slice().reverse()) : b, { open: true, wear: 0 }); }
    if (o.cords) { const vs = [], fs = [], w = (o.cw || 0.004), put = (u, v, h) => { const p = f(u, v), q = nrm(f, u, clamp(v, 0.002, 0.998)), e = 1e-3, a = f(u + e, v), b = f(u - e, v), x = V(a[0] - b[0], a[1] - b[1], a[2] - b[2]).normalize(); for (const k of [-1, 1]) vs.push([0, 1, 2].map(c => p[c] + x.getComponent(c) * k * w + q.getComponent(c) * s * h * t)); };
      for (let i = 0; i < n; i++) for (let k = 0; k < o.cords; k++) { const u = (k + 0.5) / o.cords, z = vs.length; put(u, (i + 0.04) / n, 0.55); put(u, (i + 0.8) / n, 1.4); fs.push(s > 0 ? [z, z + 2, z + 3, z + 1] : [z, z + 1, z + 3, z + 2]); }
      B.mat(o.cord || M.cord); B.mesh(vs, fs, { open: true, wear: 0 }); }
    return T;
  };
  // a thick bent plate over f(u, v), its rim raised; o.edge: a bead of trim along its lower edge (v = 1) or all round ('all')
  T.plate = (f, nu, nv, t, o = {}) => {
    const c = o.c || [0, 0, 0]; B.bent(f, nu, nv, t, { c, rim: o.rim ?? 0.4 });
    if (o.edge) { const r = o.er || t * 0.75, s = side(f, c), on = (u, v) => { const p = f(u, v), q = nrm(f, clamp(u, 0.01, 0.99), clamp(v, 0.01, 0.99)); return [p[0] + q.x * s * t * 0.8, p[1] + q.y * s * t * 0.8, p[2] + q.z * s * t * 0.8]; }; B.mat(o.em || M.trim); const k = Math.max(3, Math.round(nu * 0.8)), kv = Math.max(2, Math.round(nv * 0.6)), run = (n, g) => Array.from({ length: n + 1 }, (_, i) => g(i / n));
      if (o.edge === 'all') { const l = [...run(k, i => on(i, 0)).slice(0, -1), ...run(kv, i => on(1, i)).slice(0, -1), ...run(k, i => on(1 - i, 1)).slice(0, -1), ...run(kv, i => on(0, 1 - i)).slice(0, -1)]; B.sweep(l, r, { loop: true, sub: 1, n: 4, wear: 0.3 }); }
      else B.sweep(run(k, i => on(i, 1)), r, { sub: 1, n: 4, wear: 0.3 }); }
    return T;
  };
  // rings along y [[y, rx, rz, cz], ...]: a smooth trunk; o.fl flutes of depth o.fd; caps
  T.trunk = (rings, o = {}) => { const S = Math.max(...rings.map(r => r[1])), n = o.n || (o.fl ? o.fl * 4 : HD.sides(S, 8, 30)), sub = o.sub || 1, rows = [], y0 = rings[0][0], y1 = rings[rings.length - 1][0], up = y1 > y0, rs = up ? rings : rings.slice().reverse(), N = (rs.length - 1) * sub;
    for (let j = 0; j <= N; j++) { const y = lerp(rs[0][0], rs[rs.length - 1][0], j / N) , yy = sub === 1 ? rs[j][0] : y, [rx, rz, cz = 0, cx = 0] = sub === 1 ? rs[j].slice(1) : tab(rs.map(r => [r[0], r[1], r[2], r[3] || 0, r[4] || 0]), y), r = []; for (let i = 0; i < n; i++) { const a = i / n * TAU, k = o.fl ? 1 + (o.fd || 0.05) * (Math.abs(Math.cos(a * o.fl / 2)) - 0.5) : 1; r.push([cx + Math.sin(a) * rx * k, yy, cz + Math.cos(a) * rz * k]); } rows.push(r); }
    const cap = (r) => { const c = [0, 1, 2].map(k => r.reduce((a, p) => a + p[k], 0) / n); return r.map(() => c); };
    B.surf(o.open ? rows : [cap(rows[0]), ...rows, cap(rows[N])], { close: true, open: !!o.open, angle: o.angle || 50, wear: o.wear ?? 0.6, two: o.two }); return T; };
  // an oval ring (belt, strap, hem) round the y axis
  T.ring = (y, rx, rz, r, cz = 0, o = {}) => { const n = o.n || HD.sides(Math.max(rx, rz), 10, 28); B.sweep(Array.from({ length: n }, (_, i) => { const a = i / n * TAU; return [Math.sin(a) * rx + (o.cx || 0), y + (o.tilt || 0) * Math.cos(a), cz + Math.cos(a) * rz]; }), r, { loop: true, sub: 1, n: o.m || 5, flat: o.flat, up: o.flat ? [0, 1, 0] : undefined, wear: 0.4 }); return T; };
  T.ball = (x, y, z, r, sx = 1, sy = 1, sz = 1) => { B.push().t(x, y, z).s(sx, sy, sz).sphere(r).pop(); return T; };
  T.horn = (p, d, len, r, hook = 0.25, to = [0, 0, -1], n) => { const l = Math.hypot(...d) || 1, q = (t) => [0, 1, 2].map(c => p[c] + d[c] / l * len * t + to[c] * len * hook * t * t); B.sweep([q(-0.06), q(0.35), q(0.7), q(1)], [r * 1.1, r * 0.84, r * 0.5, r * 0.05], { sub: 1, n: n || HD.sides(r, 5, 10), wear: 0.3 }); return T; };
  T.rope = (pts, r, o = {}) => { B.mat(o.m || M.rope); B.sweep(pts, r, { sub: o.sub || 2, n: 6, loop: o.loop, wear: 0 }); return T; };
  T.tassel = (x, y, z, r, h, m = M.cord) => { B.mat(m); T.ball(x, y, z, r * 0.8); B.push().t(x, y - h * 0.55, z); B.revolve([[r * 0.45, h * 0.5], [r * 0.9, h * 0.2], [r * 1.05, -h * 0.35], [r * 0.8, -h * 0.5], [0, -h * 0.42]].reverse(), 7, { angle: 60, wear: 0 }); B.pop(); B.mat(M.trim); T.ball(x, y - h * 0.12, z, r * 0.62, 1, 0.5, 1); return T; };
  // a clan crest: a raised ring round a ball, on a face looking along d
  T.mon = (p, d, r, m = M.mon) => { B.push().t(...p); B.m.multiply(new THREE.Matrix4().makeRotationFromQuaternion(new THREE.Quaternion().setFromUnitVectors(V(0, 1, 0), V(...d).normalize()))); B.mat(m); B.torus(r * 0.8, r * 0.2); for (let i = 0; i < 3; i++) { const a = i / 3 * TAU + 0.5; T.ball(Math.sin(a) * r * 0.32, 0, Math.cos(a) * r * 0.32, r * 0.27, 1, 0.5, 1); } B.pop(); return T; };

  // ------------------------------------------------------------------------------------------------ the torso (waist 0 .. neck 0.49)
  const TOR = [[-0.03, 0.148, 0.112, 0], [0.06, 0.152, 0.114, 0.002], [0.16, 0.184, 0.134, 0.006], [0.27, 0.222, 0.153, 0.009], [0.36, 0.232, 0.152, 0.005], [0.42, 0.206, 0.134, 0], [0.47, 0.15, 0.1, -0.004]];
  T.tor = (y, a, h = 0) => { const [rx, rz, cz] = tab(TOR, y), s = Math.sin(a), c = Math.cos(a), k = Math.pow(Math.pow(Math.abs(s), 2.4) + Math.pow(Math.abs(c), 2.4), -1 / 2.4); return [s * (rx + h) * k, y, cz + c * (rz + h) * k]; };
  // the body plate: a dark core, lapped lames to the ribs, a breastplate over a furnace grille. o: lames, chest (plate material), grille, cords, rows
  T.cuirass = (o = {}) => {
    B.mat(M.under); T.trunk([[-0.05, 0.13, 0.1], [0.1, 0.14, 0.1], [0.3, 0.19, 0.12], [0.42, 0.2, 0.125], [0.47, 0.12, 0.09], [0.52, 0.062, 0.06]], { n: 14 });
    const n = o.lames ?? 4, top = 0.24, nu = 26;
    T.lames((u, v) => T.tor(lerp(top, -0.035, v), Math.PI + u * TAU, 0.004), n, 0.013, { nu, close: true, c: [0, 0.1, 0], m: o.m || [M.lac, M.lac2], hem: M.trim, lip: o.lip, cords: o.cords ?? 22, cw: 0.0042 });
    // front and back plates: a waisted top edge, the armholes cut away
    const pl = (a0, a1, c, y0, y1) => (u, v) => { const w = Math.abs(u * 2 - 1), y = lerp(y1 - 0.035 * w * w * w - (c < 0 ? 0 : 0.014 * (1 - w * w)), y0, v); return T.tor(y, lerp(a0, a1, u) * (1 - 0.16 * (1 - v)) + (c < 0 ? Math.PI : 0), 0.009); };
    B.mat(o.chest || M.lac); T.plate(pl(-1.36, 1.36, 1, 0.205, 0.425), 12, 5, 0.012, { c: [0, 0.3, 0], edge: 'all', er: 0.0065 });
    B.mat(o.chest || M.lac); T.plate(pl(-1.3, 1.3, -1, 0.205, 0.43), 10, 4, 0.012, { c: [0, 0.3, 0], edge: true, er: 0.0065 });
    // straps over the shoulders, with their toggles
    for (const s of [-1, 1]) { B.mat(M.lac2); B.sweep([[s * 0.118, 0.385, 0.135], [s * 0.125, 0.455, 0.085], [s * 0.128, 0.482, 0], [s * 0.125, 0.455, -0.085], [s * 0.118, 0.39, -0.135]], 0.03, { flat: [1, 0.36], sub: 2, n: 8, up: [0, 0, 1] }); B.mat(M.trim); T.ball(s * 0.118, 0.395, 0.158, 0.014); }
    if (o.rivets !== false) { B.mat(M.trim); for (let i = 0; i < 7; i++) { const a = lerp(-0.95, 0.95, i / 6), p = T.tor(0.226, a, 0.021), q = T.tor(0.226, a, 0.06); B.rivet(p, q, 0.0075); } }
    if (o.grille) T.grille(0.315, o.grille); return T;
  };
  // the furnace in the chest: a rounded window with bars, fire behind them
  T.grille = (y, k = 1) => { const w = 0.062 * k, h = 0.044 * k, z = (x, yy) => T.tor(yy, Math.atan2(x, 0.165), 0.02)[2];
    B.mat(M.dark); T.plate((u, v) => { const x = (u - 0.5) * 2.5 * w, yy = y + (0.5 - v) * 2.6 * h; return [x, yy, z(x, yy) - 0.002]; }, 4, 3, 0.006, { c: [0, y, 0] });
    B.mat(M.fire); B.surf([1, 0, -1].map(v => [-1, -0.5, 0, 0.5, 1].map(u => [u * w, y + v * h, z(u * w, y + v * h) + 0.0065])), { open: true, wear: 0 });
    B.mat(M.trim); B.sweep([[-1, -0.6], [-1, 0.6], [-0.7, 1.1], [0.7, 1.1], [1, 0.6], [1, -0.6], [0.7, -1.1], [-0.7, -1.1]].map(([a, b]) => [a * w * 1.08, y + b * h * 1.05, z(a * w, y + b * h) + 0.008]), 0.0085, { loop: true, sub: 2, n: 6 });
    B.mat(M.dark); for (let i = 0; i < 4; i++) { const x = (i - 1.5) * w * 0.48; B.sweep([[x, y - h, z(x, y - h) + 0.008], [x, y, z(x, y) + 0.016], [x, y + h, z(x, y + h) + 0.008]], 0.0062, { sub: 1, n: 6 }); } return T; };
  // the throat guard: two lapped collars
  T.gorget = () => { T.lames((u, v) => { const a = lerp(-1.75, 1.75, u), r = lerp(0.066, 0.135, v); return [Math.sin(a) * r * 1.12, lerp(0.51, 0.435, v), Math.cos(a) * r + 0.012]; }, 2, 0.009, { nu: 12, c: [0, 0.3, -0.05], m: [M.lac2], hem: M.trim, back: false }); return T; };
  // a kimono under a sash: smooth cloth, crossed collars, a wide belt with its knot behind. o: sash, collar (its edge)
  T.robe = (o = {}) => {
    B.mat(M.cloth); T.trunk([[-0.09, 0.168, 0.13], [0, 0.156, 0.12], [0.08, 0.16, 0.12], [0.2, 0.19, 0.138, 0.006], [0.32, 0.215, 0.142, 0.004], [0.4, 0.21, 0.128], [0.45, 0.15, 0.1], [0.5, 0.08, 0.075]], { n: 22, sub: 2 });
    for (const s of [-1, 1]) { B.mat(s > 0 ? M.collar : M.collar2); B.sweep([[s * 0.045, 0.5, -0.062], [s * 0.088, 0.475, 0.03], [s * 0.06, 0.37, 0.135], [-s * 0.01, 0.23, 0.158 + (s > 0 ? 0.006 : 0)], [-s * 0.075, 0.09, 0.128]], [0.022, 0.026, 0.028, 0.028, 0.022], { flat: [1, 0.34], sub: 3, n: 8, up: [s, 0, 0.6], wear: 0.2 }); }
    B.mat(M.sash); T.trunk([[-0.045, 0.166, 0.13], [-0.03, 0.172, 0.136], [0.045, 0.17, 0.133], [0.06, 0.163, 0.126]], { n: 22 }); B.mat(M.sash2); T.ring(0.006, 0.173, 0.137, 0.008);
    B.mat(M.sash); for (const s of [-1, 1]) B.sweep([[0, 0.01, -0.135], [s * 0.05, 0.04, -0.165], [s * 0.085, 0.005, -0.16], [s * 0.04, -0.015, -0.15]], [0.018, 0.03, 0.03, 0.016], { flat: [1, 0.45], sub: 2, n: 7, wear: 0 }); T.ball(0, 0.006, -0.158, 0.022);
    for (const s of [-1, 1]) T.cloth([s * 0.02, -0.01, -0.158], 0.05, 0.2, M.sash, { out: [s * 0.03, -0.05], ry: s * 0.25 });
    return T; };
  // a hanging strip of cloth from its top middle, folded and blown toward out
  T.cloth = (p, w, L, m, o = {}) => { const rr = mulberry32(((p[0] * 97 + p[1] * 13 + p[2] * 31 + L * 7) * 1000) | 0), k = rr() * 6, n = o.n || 4, tear = Array.from({ length: n + 1 }, (_, i) => o.torn ? (i % 2 ? 0.84 : 1) - rr() * 0.14 : 1), [ox, oz] = o.out || [0, 0], c = Math.cos(o.ry || 0), s = Math.sin(o.ry || 0); B.mat(m);
    B.sheet(n, o.nv || 4, (u, v) => { const h = v * tear[Math.round(u * n)], a = (u - 0.5) * w * (1 + v * (o.widen || 0)), f = Math.sin(u * 7 + v * 2.4 + k) * w * 0.09 * (0.3 + v); return [p[0] + a * c + f * s + ox * v * v, p[1] - h * L, p[2] - a * s + f * c + oz * v * v]; }, { col: o.hem ? (i) => (i >= (n + 1) * ((o.nv || 4) - 0) ? o.hem : null) : null }); return T; };
  // the wind-up key in the back (turning about its own axis, pointing -z): a stem, two pierced loops, a jewel
  T.key = (y, z, k, o = {}) => { B.mat(M.dark); B.push().t(0, y, z).rx(-Math.PI / 2); B.revolve(HD.fillet([[0, -k * 0.1], [k * 0.44, -k * 0.1], [k * 0.44, k * 0.06], [k * 0.28, k * 0.14], [0, k * 0.16]], k * 0.05, 1), 12); B.pop();
    B.spin(0, y, z, 0, 0, 1, 0, o.rate || 1.6); B.push().t(0, y, z); B.mat(M.key || M.trim); B.sweep([[0, 0, 0], [0, 0, -k * 0.75]], [k * 0.13, k * 0.1], { n: 8 });
    for (const s of [-1, 1]) { B.push().t(s * k * 0.44, 0, -k * 0.95).rx(Math.PI / 2); B.torus(k * 0.34, k * 0.105); B.pop(); } B.push().t(0, 0, -k * 0.95).rx(Math.PI / 2); B.revolve(HD.fillet([[0, -k * 0.16], [k * 0.2, -k * 0.16], [k * 0.2, k * 0.16], [0, k * 0.16]], k * 0.06, 1), 10); B.pop();
    B.mat(M.fire); T.ball(0, 0, -k * 1.1, k * 0.12); B.pop(); B.nospin(); return T; };
  // a clock gear facing z that turns
  T.gear = (x, y, z, r, th, rate, m = M.trim, n = 9) => { B.spin(x, y, z, 0, 0, 1, 0, rate); B.mat(m); B.push().t(x, y, z).rx(Math.PI / 2).gear(r, r * 0.76, n, th).pop(); B.nospin(); return T; };

  // ------------------------------------------------------------------------------------------------ hips
  T.girdle = (o = {}) => { B.mat(M.under); T.trunk([[-0.09, 0.14, 0.11], [-0.02, 0.16, 0.12], [0.06, 0.155, 0.118], [0.1, 0.14, 0.105]], { n: 16 }); B.mat(M.leather); T.trunk([[0.05, 0.162, 0.123], [0.062, 0.17, 0.13], [0.098, 0.168, 0.128], [0.11, 0.158, 0.12]], { n: 20 });
    B.mat(M.trim); B.push().t(0, 0.08, 0.132).rx(Math.PI / 2); B.revolve(HD.fillet([[0, -0.01], [0.034, -0.01], [0.034, 0.004], [0.022, 0.009], [0, 0.012]], 0.004, 1), 14); B.pop(); return T; };
  // one hanging plate of the skirt: top middle at the origin, facing +z. n lames
  T.tasset = (w, h, n = 3, o = {}) => T.lames((u, v) => { const x = (u - 0.5) * 2, k = w * 0.5 * (1 + 0.16 * v); return [x * k, -v * h - 0.012 * v * (1 - x * x), -0.32 * w * x * x * 0.5 + 0.02 * v]; }, n, 0.011, { nu: 4, c: [0, -h / 2, -1], m: o.m || [M.lac, M.lac2], hem: M.trim, cords: o.cords ?? 3, cw: 0.005, back: M.dark });
  // a cloth panel of the plain soldier's skirt
  T.flap = (w, h) => { B.mat(M.cloth); B.sheet(4, 3, (u, v) => [(u - 0.5) * w * (1 + 0.2 * v), -v * h, 0.012 * Math.sin(u * 9) * v + 0.02 * v - Math.pow(u * 2 - 1, 2) * w * 0.16], { col: (i) => i >= 15 ? M.cloth2 : null }); return T; };

  // ------------------------------------------------------------------------------------------------ arms (joint at 0, hanging down)
  T.upper = (o = {}) => { const L = 0.28; if (o.robe) { B.mat(M.cloth); B.sweep([[0, 0.03, 0], [0, -0.08, 0], [0, -0.2, 0], [0, -L - 0.02, 0]], [0.066, 0.086, 0.088, 0.084], { sub: 2, n: 14, wear: 0.2 }); return T; } B.mat(o.m || M.cloth); B.sweep([[0, 0.02, 0], [0, -0.09, 0.004], [0, -0.19, 0], [0, -L, 0]], [0.066, 0.074, 0.064, 0.05], { sub: 2, n: HD.sides(0.07, 9, 14), wear: 0.2 }); if (o.fold !== false) { B.mat(o.m || M.cloth); for (const [y, r] of [[-0.13, 0.071], [-0.2, 0.063]]) T.ring(y, r, r, 0.009, 0, { tilt: 0.012, n: 10 }); }
    B.mat(M.dark); B.push().t(0, -L, 0).rz(Math.PI / 2); B.revolve(HD.fillet([[0, -0.056], [0.046, -0.056], [0.054, 0], [0.046, 0.056], [0, 0.056]], 0.01, 1), 12); B.pop(); B.mat(M.trim); for (const s of [-1, 1]) B.rivet([s * 0.055, -L, 0], [s, -L, 0], 0.026); return T; };
  T.vambrace = (o = {}) => { B.mat(M.under); B.sweep([[0, 0, 0], [0, -0.1, 0], [0, -0.26, 0]], [0.05, 0.058, 0.036], { sub: 2, n: 9, wear: 0 });
    B.mat(o.m || M.lac); T.trunk([[-0.03, 0.058, 0.058], [-0.05, 0.068, 0.068], [-0.11, 0.07, 0.068], [-0.19, 0.056, 0.054], [-0.225, 0.052, 0.05], [-0.235, 0.044, 0.042]], { fl: 7, fd: 0.09, open: false }); B.mat(M.trim); T.ring(-0.052, 0.07, 0.07, 0.0075, 0, { n: 14 }); T.ring(-0.218, 0.054, 0.052, 0.007, 0, { n: 12 }); return T; };
  // a fist round a grip that runs along x through (0, -0.075, 0.035). sd: +1 / -1, where the thumb is not. o.open: fingers spread (casters)
  T.fist = (sd, o = {}) => { B.mat(M.glove); B.push().t(0, -0.038, 0.004).box(0.084, 0.078, 0.046, 0.02).pop();
    const rows = o.open ? [[0, 0], [0.006, -0.045], [0.02, -0.085], [0.045, -0.108]] : [[0, 0], [0.004, -0.032], [0.036, -0.046], [0.062, -0.026], [0.056, 0.0]];
    for (let k = 0; k < 4; k++) { const x = (k - 1.5) * 0.0215, e = 1 - Math.abs(k - 1.4) * 0.07, sp = o.open ? (k - 1.5) * 0.012 : 0; B.sweep(rows.map(([z, y], i) => [x + sp * i, -0.062 + y * e, 0.002 + z * e]), [0.0125, 0.0125, 0.0115, 0.0095, 0.008].slice(0, rows.length), { sub: o.lite === false ? 3 : 1, n: o.lite === false ? 11 : 6, wear: 0.3 }); }
    B.sweep(o.open ? [[-sd * 0.038, -0.03, 0.012], [-sd * 0.062, -0.05, 0.034], [-sd * 0.07, -0.078, 0.05]] : [[-sd * 0.036, -0.03, 0.014], [-sd * 0.05, -0.056, 0.04], [-sd * 0.028, -0.066, 0.068]], [0.0155, 0.0145, 0.0105], { sub: o.lite === false ? 4 : 2, n: o.lite === false ? 12 : 6 });
    B.mat(o.plate || M.lac); T.plate((u, v) => { const x = (u - 0.5) * 0.092; return [x, 0.012 - v * 0.082, -0.027 + x * x * 5.5 - 0.004 * v]; }, 4, 3, 0.007, { c: [0, -0.03, 0.05], edge: 'all', er: 0.0042 });
    B.mat(M.trim); T.ring(0.012, 0.05, 0.043, 0.0085, 0, o.lite === false ? { n: 28, m: 9 } : { n: 12 }); return T; };
  // Which hand is it? In a hand's own space the fingers hang down -Y and the palm looks along +Z, so a LEFT hand has its thumb at +X and a RIGHT hand at -X:
  // sd = -1 for the left, +1 for the right (Noah, Dec 31: they were swapped). A right fist that must keep its thumb up the haft (+X) is a left one
  // turned over: T.flipZ(() => T.fist(-1)), its palm then looks along -Z. Only where B's own matrix is still plain.
  T.flipZ = (f) => { const i0 = B.P.length; f(); for (let i = i0; i < B.P.length; i += 3) { B.P[i + 2] *= -1; B.N[i + 2] *= -1; } for (let i = i0; i < B.P.length; i += 9) for (const a of [B.P, B.N, B.C, B.F]) for (let c = 3; c < 6; c++) { const x = a[i + c]; a[i + c] = a[i + c + 3]; a[i + c + 3] = x; } return T; };
  // a caster's open hand, cupped round the ball it holds (centre BALL): a full palm, four jointed fingers and a thumb that close about the ball, bent
  // plates on their backs, a domed back plate and a round flared cuff. Seen from close up in first person. o.lite: for the squads, no finger plates
  T.BALL = [0, -0.088, 0.088];
  T.cupHand = (sd, o = {}) => { const pl = o.plate || M.lac, C = Math.cos, S = Math.sin, PI = Math.PI, th = -sd;
    B.mat(M.glove); B.sculpt([{ q: [[0, -0.052, 0.002], [0.045, 0.045, 0.0185], 0.017] }, { b: [[th * 0.026, -0.036, 0.013], [0.021, 0.03, 0.017]], k: 0.014 }, { b: [[-th * 0.03, -0.046, 0.011], [0.014, 0.032, 0.014]], k: 0.014 }, { b: [[0, -0.09, 0.006], [0.044, 0.014, 0.015]], k: 0.012 }, { s: [[0, 0.02, 0], [0, -0.02, 0], 0.034, 0.036], k: 0.016 }], { cell: o.lite ? 0.016 : 0.0085, wear: 0.2 });
    // one limb of bones from p: lens, angles (0 = straight on, + = toward the palm), side = its lean, r0 -> r1
    const limb = (p, lens, ang, dir, r0, r1, plates) => { const pts = [p], n = lens.length; for (let i = 0; i < n; i++) { const q = pts[i], d = dir(ang[i]); pts.push(q.map((v, c) => v + d[c] * lens[i])); }
      const R = (i) => lerp(r0, r1, i / n);
      B.mat(M.glove); for (let i = 0; i < n; i++) { const a = pts[i], b = pts[i + 1], m = a.map((v, c) => (v + b[c]) / 2); B.sweep([a, m, b], [R(i), R(i + 0.5) * 0.97, R(i + 1)], { sub: o.lite ? 1 : 2, n: o.lite ? 7 : 12, wear: 0.15 }); if (i && !o.lite) T.ball(...a, R(i) * 1.05); }
      if (!plates) return;
      for (let i = 0; i < n; i++) { const a = pts[i], b = pts[i + 1], d = V(b[0] - a[0], b[1] - a[1], b[2] - a[2]), l = d.length(); d.divideScalar(l); const f = dir(ang[i] + 0.15), z = V(...f).addScaledVector(d, -V(...f).dot(d)).normalize(), x = V().crossVectors(z, d);   // z: the way it closes
        B.mat(pl); T.plate((u, v) => { const t = (u - 0.5) * 2.15 * (1 - 0.16 * Math.pow(Math.abs(v * 2 - 1), 3)), r = R(i + v) + 0.0012 + 0.0016 * S(v * PI), al = lerp(i ? 0.1 : 0.16, i === n - 1 ? 0.86 : 0.94, v) * l; return [0, 1, 2].map(c => a[c] + d.getComponent(c) * al + x.getComponent(c) * S(t) * r + z.getComponent(c) * -C(t) * r); }, 8, 5, 0.0022, { c: a.map((v, c) => (v + b[c]) / 2), rim: 0.3 }); } };
    // index (k 0, by the thumb) to little finger
    for (let k = 0; k < 4; k++) { const e = [0.93, 1, 0.94, 0.77][k], x = th * (1.5 - k) * 0.0238, lean = th * (1.5 - k) * 0.075, w = [0.0118, 0.012, 0.0115, 0.0102][k];
      limb([x, -0.091 + Math.abs(k - 1.2) * 0.0035, 0.0045], [0.041 * e, 0.03 * e, 0.024 * e], [0.38 + k * 0.05, 0.95 + k * 0.06, 1.42 + k * 0.06], (a) => { const q = [S(lean) * C(a), -C(lean) * C(a), S(a)]; return q; }, w, w * 0.76, !o.lite); }
    // the thumb stands off to the side and comes round to meet them
    limb([th * 0.036, -0.026, 0.012], [0.034, 0.031, 0.025], [0, 0.4, 0.8], (a) => { const g = 0.95 - a * 0.95, y = -0.5 - a * 0.22, z = 0.42 + a * 0.62, l = Math.hypot(g, y, z); return [th * g / l, y / l, z / l]; }, 0.0142, 0.0108, !o.lite);
    // the back of the hand, domed, its lower edge cut to the knuckles
    B.mat(pl); T.plate((u, v) => { const x = (u - 0.5) * 2, w = lerp(0.041, 0.049, v) * (1 - 0.13 * Math.pow(v, 6)); return [x * w, 0.004 - v * (0.097 - 0.019 * x * x), -0.0185 - 0.0105 * (1 - x * x) * (0.55 + 0.45 * S(v * PI)) + 0.014 * Math.pow(Math.abs(x), 3)]; }, o.lite ? 6 : 12, o.lite ? 3 : 7, 0.0045, { c: [0, -0.045, 0.03], edge: 'all', er: 0.0032 });
    // the cuff: a round bell over the wrist
    B.mat(pl); T.trunk([[-0.014, 0.0455, 0.037], [0.0, 0.0445, 0.0375], [0.02, 0.046, 0.041], [0.044, 0.0515, 0.048], [0.066, 0.0595, 0.0565]], { n: o.lite ? 14 : 30, open: true, two: true, angle: 70 }); B.mat(M.trim); T.ring(-0.014, 0.046, 0.0375, 0.0045, 0, { n: o.lite ? 14 : 30, m: o.lite ? 5 : 8 }); T.ring(0.067, 0.06, 0.057, 0.0055, 0, { n: o.lite ? 14 : 30, m: o.lite ? 5 : 8 });
    return T; };
  // the shoulder shield: a deep curved panel of lames. s: side. o: n, h, spikes, r (its curve)
  T.sode = (s, o = {}) => { const h = o.h || 0.23, r = o.r || 0.135, n = o.n || 4;
    B.mat(M.dark); B.push().t(s * -0.012, -0.012, 0).s(1, 0.85, 1.05).sphere(0.076).pop();
    T.lames((u, v) => { const a = (u - 0.5) * 2.05, k = 1 + 0.1 * v; return [s * (Math.cos(a) * r * k - r + 0.076 + 0.05 * Math.pow(v, 1.4)), 0.052 - v * h + 0.012 * (1 - Math.cos(a)), Math.sin(a) * r * 1.02 * k]; }, n, 0.013, { nu: 9, c: [s * -0.2, -0.08, 0], m: [M.lac, M.lac2], hem: M.trim, lip: o.lip, cords: 9, cw: 0.0045, back: M.lac2 });
    B.mat(M.trim); T.plate((u, v) => { const a = (u - 0.5) * lerp(2.9, 2.2, v), k = lerp(0.62, 1.04, v); return [s * (Math.cos(a) * r * k - r + 0.076 - 0.045 * (1 - v)), 0.092 - v * v * 0.048, Math.sin(a) * r * 1.05 * k]; }, 8, 3, 0.01, { c: [s * -0.05, -0.1, 0] });
    if (o.spikes) { B.mat(M.spike); for (let k = -1; k <= 1; k++) T.horn([s * (0.066 - Math.abs(k) * 0.02), 0.075, k * 0.075], [s * 0.75, 1, k * 0.35], o.spikes * (k ? 0.8 : 1), 0.017, 0.3, [s * -0.6, 0.4, 0]); } return T; };
  // a wide cloth sleeve hanging from an arm between shoulder a and wrist b (model space)
  T.sleeve = (a, b, w, L, m = M.cloth, hem = M.cloth2) => { const N = 14, rows = [], d = V(b[0] - a[0], b[1] - a[1], b[2] - a[2]), ln = d.length(); d.normalize(); const dn = V(0, -1, 0).addScaledVector(d, d.y).normalize(), x = V().crossVectors(d, dn);
    const st = [[-0.06, 0.6, 0], [0.08, 0.95, 0.02], [0.35, 1.05, 0.22], [0.7, 1.22, 0.62], [0.98, 1.36, 1], [1.02, 1.3, 1.02]], col = []; st.forEach(([t, k, g], j) => { const r = []; for (let i = 0; i < N; i++) { const q = i / N * TAU, c = Math.cos(q), s = Math.sin(q), dp = c > 0 ? c * (w * k + L * g) : c * w * k, wd = s * w * k * (1 - 0.35 * g * Math.max(0, c)) * (1 + 0.07 * Math.sin(q * 4 + t * 3)); r.push([0, 1, 2].map(z => a[z] + d.getComponent(z) * ln * t * (1 - 0.08 * Math.max(0, c) * g) + dn.getComponent(z) * dp + x.getComponent(z) * wd)); col.push(j > 3 ? hem : m); } rows.push(r); });
    B.mat(m); B.surf(rows, { close: true, two: true, angle: 75, wear: 0, col: (i) => col[i] }); return T; };

  // ------------------------------------------------------------------------------------------------ legs
  T.thigh = (o = {}) => { B.mat(o.m || M.cloth); B.sweep([[0, 0.05, 0], [0, -0.1, 0.006], [0, -0.26, 0.008], [0, -0.41, 0.002]], [0.086, 0.104, 0.1, 0.07], { sub: 2, n: 12, wear: 0.1 }); if (o.plate !== false) T.lames((u, v) => { const a = (u - 0.5) * 2.3, r = lerp(0.112, 0.106, v); return [Math.sin(a) * r, lerp(-0.13, -0.355, v), Math.cos(a) * r + 0.006]; }, o.n || 3, 0.01, { nu: 6, c: [0, -0.24, 0], m: [M.lac2, M.lac], hem: M.trim, cords: 5, cw: 0.005, back: false }); return T; };
  T.shin = (o = {}) => { B.mat(M.cloth2); B.sweep([[0, 0.01, 0], [0, -0.12, -0.012], [0, -0.26, -0.006], [0, -0.42, 0]], [0.068, 0.077, 0.062, 0.05], { sub: 2, n: 11, wear: 0.1 });
    // greave: fluted steel over the shin, open behind, two straps
    B.mat(o.m || M.lac); const f = (u, v) => { const a = (u - 0.5) * 3.5, r = tab([[0, 0.083], [0.35, 0.09], [0.7, 0.074], [1, 0.068]], v)[0], k = 1 + 0.045 * Math.abs(Math.cos(a * 2.5)); return [Math.sin(a) * r * k, lerp(-0.055, -0.375, v) - 0.03 * (1 - v) * -Math.cos(a), Math.cos(a) * r * k * 1.04 - 0.004]; }; T.plate(f, 12, 4, 0.009, { c: [0, -0.2, 0], edge: 'all', er: 0.0065 });
    B.mat(M.leather); for (const [y, r] of [[-0.15, 0.092], [-0.3, 0.079]]) T.ring(y, r, r, 0.011, 0, { flat: [1, 0.45], n: 14 });
    // knee: a domed cop with a rim and a boss
    B.mat(o.knee || M.lac2); T.plate((u, v) => { const a = (u - 0.5) * 2.7, e = (0.5 - v) * 2.3; return [Math.sin(a) * Math.cos(e) * 0.086, 0.008 + Math.sin(e) * 0.085, 0.004 + Math.cos(a) * Math.cos(e) * 0.094]; }, 7, 5, 0.01, { c: [0, 0, 0], edge: 'all', er: 0.0062 }); B.mat(M.trim); B.rivet([0, 0.008, 0.106], [0, 0.008, 1], 0.02); if (o.spike) { B.mat(M.spike); T.horn([0, 0.01, 0.11], [0, 0.35, 1], o.spike, 0.016, 0.3, [0, 1, 0]); } return T; };
  T.foot = (o = {}) => { B.mat(M.boot); B.sculpt([{ q: [[0, -0.016, 0.036], [0.052, 0.026, 0.118], 0.026] }, { b: [[0, 0.026, -0.022], [0.052, 0.062, 0.058]], k: 0.05 }, { b: [[0, -0.008, 0.13], [0.058, 0.03, 0.045]], k: 0.03 }], { cell: 0.021 });
    T.lames((u, v) => { const a = (u - 0.5) * 2.5, y = tab([[0, 0.062], [0.4, 0.042], [0.75, 0.024], [1, 0.012]], v)[0], z = lerp(0.028, 0.158, v); return [Math.sin(a) * lerp(0.056, 0.064, v), -0.014 + (y + 0.016) * Math.cos(a), z]; }, 3, 0.009, { nu: 7, c: [0, -0.05, 0.05], m: [M.lac, M.lac2], hem: M.trim, back: false });
    B.mat(M.dark); B.push().t(0, -0.041, 0.034).box(0.108, 0.016, 0.24, 0.007).pop(); return T; };
  // one leg of a pleated hakama, hanging from the hip joint. r0 -> r1
  T.hakama = (L, r0, r1, sx, o = {}) => { const N = 22, rows = [], col = []; for (const [t, k] of [[0, 0], [0.12, 0.25], [0.35, 0.5], [0.62, 0.78], [0.95, 1], [1, 1]]) { const a = [], r = lerp(r0, r1, k); for (let i = 0; i < N; i++) { const q = i / N * TAU, pl = 1 + 0.1 * k * Math.cos(q * 7 + 0.4) + 0.03 * Math.sin(q * 3 + t * 5); a.push([Math.sin(q) * r * pl * (Math.sin(q) * sx < 0 ? 0.74 : 1), -t * L, Math.cos(q) * r * pl * 1.1]); col.push(t > 0.94 ? (o.hem || M.cloth2) : M.cloth); } rows.push(a); }
    B.mat(M.cloth); B.surf(rows, { close: true, two: false, open: true, angle: 75, wear: 0, col: (i) => col[i] }); B.mat(M.dark); B.surf([rows[5], rows[5].map(p => [p[0] * 0.3, p[1] + 0.12, p[2] * 0.3])], { close: true, open: true, wear: 0 }); return T; };

  // ------------------------------------------------------------------------------------------------ the head (neck joint at 0, eyes at 0.155, crown at 0.31)
  T.neck = () => { B.mat(M.dark); T.trunk([[-0.03, 0.056, 0.054], [0.08, 0.05, 0.05]], { n: 12 }); B.mat(M.trim); for (const y of [0.0, 0.028]) T.ring(y, 0.055, 0.053, 0.0075, 0, { n: 12 }); return T; };
  // the face: a sculpted war mask, scowling brows over burning eyes. o.fangs, o.whisk (moustache material), o.jaw (its material), o.eye
  T.face = (o = {}) => { const f = o.m || M.mask, j = o.jaw || M.menpo;
    B.mat(f); B.sculpt([{ b: [[0, 0.15, -0.012], [0.082, 0.105, 0.088]], m: f }, { b: [[0, 0.083, 0.035], [0.06, 0.05, 0.056]], k: 0.03, m: j }, { b: [[0.045, 0.122, 0.055], [0.03, 0.026, 0.03]], mir: true, k: 0.022, m: j }, { s: [[0, 0.165, 0.078], [0, 0.122, 0.106], 0.011, 0.018], k: 0.016, m: f }, { s: [[0.014, 0.171, 0.09], [0.066, 0.192, 0.06], 0.0135, 0.012], mir: true, k: 0.012, m: f },
      { b: [[0.036, 0.152, 0.098], [0.023, 0.0115, 0.022], [0, 0, 0.3]], cut: true, mir: true, k: 0.008, m: M.dark }, { b: [[0, 0.085, 0.105], [0.038, 0.013, 0.03]], cut: true, k: 0.01, m: M.dark }, { b: [[0, 0.052, 0.075], [0.026, 0.018, 0.024]], k: 0.02, m: j }], { cell: o.cell || 0.0125, wear: 0.7 });
    if (o.eye !== null) { B.mat(o.eye || M.eye); for (const s of [-1, 1]) { B.push().t(s * 0.036, 0.1515, 0.079).rz(s * 0.3).s(1.9, 0.78, 0.8).sphere(0.0105).pop(); } }
    B.mat(M.bone); if (o.fangs !== 0) { for (const s of [-1, 1]) { T.horn([s * 0.03, 0.072, 0.088], [s * 0.15, 1, 0.3], 0.04, 0.0072, 0.2, [0, 0, 1], 5); T.horn([s * 0.013, 0.098, 0.093], [0, -1, 0.1], 0.02, 0.0058, 0, [0, 0, 1], 5); } }
    if (o.whisk) { B.mat(o.whisk); for (const s of [-1, 1]) for (let k = 0; k < 3; k++) B.sweep([[s * 0.012, 0.104, 0.108], [s * (0.05 + k * 0.004), 0.1 - k * 0.012, 0.104], [s * (0.088 - k * 0.012), 0.082 - k * 0.026, 0.078 + k * 0.004]], [0.0085, 0.0075, 0.0012], { sub: 2, n: 5, wear: 0 }); B.sweep([[0, 0.05, 0.09], [0, 0.012, 0.1], [0, -0.03, 0.086]], [0.012, 0.011, 0.001], { sub: 2, n: 6, flat: [1.3, 0.8], wear: 0 }); }
    return T; };
  // the great helmet: a ridged bowl, a visor, a neck guard of lames, turned-back cheek plates. o: horns (size), hornM, crest 'moon' | 'gear' | 'disc' | 'ring'
  T.kabuto = (o = {}) => { const y0 = 0.193, R = 0.118, zz = 1.13, n = 16, N = n * 3, rows = []; for (const e of [0, 0.22, 0.5, 0.82, 1.15, 1.4]) { const r = []; for (let i = 0; i < N; i++) { const a = i / N * TAU, k = R * Math.cos(e) * (1 + (i % 3 ? 0 : 0.05)); r.push([Math.sin(a) * k, y0 + Math.sin(e) * R * 1.02, Math.cos(a) * k * zz - 0.006]); } rows.push(r); } rows.push(rows[5].map(() => [0, y0 + R * 1.03, -0.006]));
    B.mat(M.bowl); B.surf(rows.reverse(), { close: true, open: true, angle: 24, wear: 1.2 }); B.mat(M.trim); B.push().t(0, y0 + R * 1.02, -0.006); B.revolve([[0, 0.034], [0.007, 0.026], [0.012, 0.014], [0.02, 0.011], [0.03, 0.0], [0.032, -0.006], [0, -0.008]].reverse(), 12); B.pop(); T.ring(y0 + 0.002, R * 1.03, R * 1.03 * zz, 0.0085, -0.006, { n: 26 });
    for (let i = 0; i < 9; i++) { const a = (i / 8 - 0.5) * 2.6; B.rivet([Math.sin(a) * R * 1.0, y0 + 0.026, Math.cos(a) * R * zz - 0.006], [Math.sin(a), y0 + 0.2, Math.cos(a)], 0.0062); }
    B.mat(M.lac); T.plate((u, v) => { const a = (u - 0.5) * 2.5, k = 1 + v * 0.36 * (1 - Math.pow(Math.abs(u * 2 - 1), 3) * 0.6); return [Math.sin(a) * R * 1.01 * k, y0 + 0.002 - v * 0.02 - 0.012 * v * v, Math.cos(a) * R * zz * k - 0.006]; }, 10, 3, 0.007, { c: [0, y0 - 0.25, 0], edge: 'all', er: 0.005 });
    T.lames((u, v) => { const a = Math.PI + (u - 0.5) * 4.05, r = R * 1.02 + 0.078 * Math.pow(v, 0.85); return [Math.sin(a) * r, y0 + 0.004 - v * 0.128, Math.cos(a) * r * 1.06 - 0.006]; }, 4, 0.011, { nu: 20, c: [0, y0 + 0.2, 0], m: [M.lac, M.lac2], hem: M.trim, cords: 19, cw: 0.0042, back: M.dark });
    for (const s of [-1, 1]) { B.mat(M.lac); T.plate((u, v) => { const a = u * 1.5; return [s * (0.112 + 0.03 * Math.sin(a) + 0.012 * v), y0 + 0.014 - v * 0.062, 0.058 + 0.028 * (1 - Math.cos(a)) - u * 0.045]; }, 4, 3, 0.007, { c: [0, 0.16, -0.1], edge: 'all', er: 0.0045 }); T.mon([s * 0.149, y0 - 0.016, 0.052], [s, 0, 0.45], 0.013, M.gold); }
    if (o.horns) { B.mat(o.hornM || M.gold); const k = o.horns; for (const s of [-1, 1]) B.sweep([[s * 0.02, y0 + 0.05, 0.13], [s * 0.06, y0 + 0.05 + 0.055 * k, 0.142], [s * (0.09 + 0.02 * k), y0 + 0.05 + 0.15 * k, 0.138], [s * (0.09 + 0.028 * k), y0 + 0.05 + 0.235 * k, 0.115], [s * (0.08 + 0.01 * k), y0 + 0.05 + 0.3 * k, 0.085]], [0.013, 0.02, 0.024 * Math.sqrt(k), 0.018 * Math.sqrt(k), 0.001], { flat: [1, 0.3], sub: 3, n: 8, up: [0, 0, 1], wear: 1 }); B.mat(M.dark); B.push().t(0, y0 + 0.045, 0.133).rx(-0.12).box(0.052, 0.03, 0.014, 0.006).pop(); }
    if (o.crest === 'moon') { B.mat(M.gold); B.sweep(Array.from({ length: 9 }, (_, i) => { const a = lerp(-2.45, 2.45, i / 8); return [Math.sin(a) * 0.034, y0 + 0.086 - Math.cos(a) * 0.034, 0.142]; }), (t) => 0.0012 + 0.0125 * Math.sin(t * Math.PI), { flat: [1, 0.4], sub: 2, n: 6, up: [0, 0, 1] }); }
    else if (o.crest === 'gear') { T.gear(0, y0 + 0.082, 0.136, 0.05, 0.016, 1.6, M.gold, 10); B.mat(M.fire); T.ball(0, y0 + 0.082, 0.149, 0.014); }
    else if (o.crest === 'disc') T.mon([0, y0 + 0.07, 0.14], [0, 0.1, 1], 0.034, M.gold);
    else if (o.crest === 'coil') { B.mat(M.glow); for (let i = 0; i < 3; i++) { B.push().t(0, y0 + 0.055 + i * 0.022, 0.136).rx(0.15).torus(0.022 - i * 0.004, 0.0052).pop(); } B.mat(M.trim); B.sweep([[0, y0 + 0.03, 0.132], [0, y0 + 0.13, 0.142]], [0.008, 0.004], { n: 6 }); }
    if (o.oni) { B.mat(M.bone); for (const s of [-1, 1]) T.horn([s * 0.075, y0 + 0.075, 0.04], [s * 1, 0.7, 0.25], 0.16 * o.oni, 0.021, 0.55, [0, 1, 0], 9); }
    return T; };
  // the foot soldier's hat: an iron cone in eight panels, a brass rim, the clan's crest, a neck cloth. o.flat: wide and low
  T.jingasa = (o = {}) => { const R = o.flat ? 0.292 : 0.262, H = o.flat ? 0.082 : 0.125, y = o.flat ? 0.232 : 0.222, n = 10, N = n * 3, prof = o.flat ? [[0.06, 1.0], [0.3, 0.9], [0.62, 0.52], [0.88, 0.17], [1, 0]] : [[0.05, 1], [0.22, 0.86], [0.5, 0.52], [0.82, 0.16], [1, 0]], rows = [[...Array(N)].map(() => [0, y + H * 1.03, 0])];
    for (const [r, h] of prof) rows.push([...Array(N)].map((_, i) => { const a = (i + 1.5) / N * TAU, k = r * R * (i % 3 ? 1 : 1.0), b = i % 3 ? 0 : 0.0065; return [Math.sin(a) * k, y + H * h + b * Math.min(1, r * 2.4), Math.cos(a) * k]; }));
    B.mat(M.hat); B.surf(rows, { close: true, open: true, angle: 22, wear: 1 }); B.mat(M.dark); B.surf([rows[5], [...Array(N)].map((_, i) => { const a = (i + 1.5) / N * TAU; return [Math.sin(a) * 0.1, y + H * 0.35, Math.cos(a) * 0.1]; })], { close: true, open: true, wear: 0 });
    B.mat(M.trim); T.ring(y, R, R, 0.0088, 0, { n: 30 }); B.push().t(0, y + H, 0); B.revolve([[0, -0.008], [0.03, -0.004], [0.026, 0.008], [0.012, 0.014], [0.011, 0.024], [0, 0.031]], 12); B.pop();
    for (let i = 0; i < n; i++) { const a = (i * 3 + 1.5) / N * TAU; B.rivet([Math.sin(a) * R * 0.88, y + H * 0.17 + 0.004, Math.cos(a) * R * 0.88], [Math.sin(a) * R, y + 1, Math.cos(a) * R], 0.0075); }
    { const r = R * 0.62, h = H * 0.5, sl = Math.atan2(H * 0.7, R * 0.6); T.mon([0, y + h + 0.01, r], [0, Math.cos(sl), Math.sin(sl)], 0.036, M.mon); }
    B.mat(M.cloth); B.sheet(9, 3, (u, v) => { const a = Math.PI + (u - 0.5) * 3.3, r = 0.105 + 0.06 * v + 0.007 * Math.sin(u * 22) * v; return [Math.sin(a) * r, y + 0.0 - v * 0.17, Math.cos(a) * r]; }, { col: (i) => i >= 30 ? M.cloth2 : null });
    B.mat(M.cord); for (const s of [-1, 1]) B.sweep([[s * 0.1, y, 0.02], [s * 0.082, 0.11, 0.05], [s * 0.03, 0.034, 0.075], [0, 0.026, 0.08]], 0.0058, { sub: 2, n: 5, wear: 0 }); return T; };
  // the wanderer's deep basket hat: woven reed, eyes burning through a slit
  T.amigasa = () => { const n = 28, m = 11, rows = [], col = [], prof = [[0, 0.345], [0.055, 0.338], [0.1, 0.318], [0.132, 0.285], [0.15, 0.245], [0.158, 0.205], [0.161, 0.165], [0.162, 0.125], [0.163, 0.085], [0.165, 0.045], [0.172, 0.01]], A = ['#b8935a', 0.9, 0, 0], C = ['#94703c', 0.92, 0, 0];
    prof.forEach(([r, y], j) => { for (let q = 0; q < 1; q++) { const a = []; for (let i = 0; i < n; i++) { const t = i / n * TAU, w = (i + j) % 2; a.push([Math.sin(t) * r * (1 + (w ? 0.022 : -0.018)), y, Math.cos(t) * r * (1 + (w ? 0.022 : -0.018))]); col.push(w ? A : C); } rows.push(a); } }); B.mat(A); B.surf(rows, { close: true, open: true, angle: 55, wear: 0, col: (i) => col[i] }); B.mat(M.dark); B.surf([rows[m - 1], rows[m - 1].map(p => [p[0] * 0.5, 0.06, p[2] * 0.5])], { close: true, open: true, wear: 0 });
    B.mat(['#5e4522', 0.9, 0, 0]); T.ring(0.01, 0.174, 0.174, 0.009, 0, { n: 28 }); T.ring(0.262, 0.148, 0.148, 0.0055, 0, { n: 24 }); T.ring(0.105, 0.167, 0.167, 0.0055, 0, { n: 26 });
    B.mat(M.dark); T.plate((u, v) => { const a = (u - 0.5) * 1.15; return [Math.sin(a) * 0.166, 0.178 - v * 0.036, Math.cos(a) * 0.166]; }, 6, 1, 0.004, { c: [0, 0.16, 0] }); B.mat(M.eye); for (const s of [-1, 1]) B.push().t(s * 0.045, 0.16, 0.166).ry(s * 0.27).rz(s * 0.16).s(2.3, 0.75, 0.45).sphere(0.0105).pop();
    B.mat(M.cord); T.ring(0.02, 0.178, 0.178, 0.004, 0, { n: 26 }); for (const s of [-1, 1]) T.tassel(s * 0.155, 0.0, 0.09, 0.013, 0.07, M.cord); return T; };
  // a deep cowl over darkness and two eyes. o.goggle: the marksman's single brass lens
  T.hood = (o = {}) => { const c = M.cloth; B.mat(c); B.sculpt([{ b: [[0, 0.17, -0.018], [0.122, 0.15, 0.135]] }, { s: [[0, 0.285, -0.05], [0, 0.262, -0.165], 0.052, 0.016], k: 0.05 }, { b: [[0, 0.018, -0.022], [0.162, 0.07, 0.125]], k: 0.075 }, { b: [[0, 0.225, 0.075], [0.085, 0.066, 0.06]], k: 0.05 }, { b: [[0, 0.115, 0.14], [0.072, 0.108, 0.1]], cut: true, k: 0.02 }], { cell: 0.0165, wear: 0.2 });
    B.mat(M.cloth2); { const p = []; for (let i = 0; i < 16; i++) { const a = i / 16 * TAU, s = Math.sin(a), k = Math.cos(a); p.push([s * 0.08, 0.122 + k * 0.108, 0.112 + 0.022 * k - 0.018 * s * s - (k < 0 ? 0.02 * k * k : 0)]); } B.sweep(p, 0.0125, { loop: true, sub: 1, n: 6, wear: 0 }); }
    B.mat(['#050406', 0.95, 0, 0]); B.push().t(0, 0.125, 0.052).s(0.078, 0.1, 0.042).sphere(1).pop();
    if (o.goggle) { T.lens(0.034, 0.152, 0.094, 0.026, M.eye); B.mat(M.eye); B.push().t(-0.036, 0.15, 0.093).s(1.8, 0.7, 0.5).sphere(0.009).pop(); B.mat(M.dark); T.plate((u, v) => { const a = (u - 0.5) * 2.1; return [Math.sin(a) * 0.082, 0.118 - v * 0.078, 0.02 + Math.cos(a) * 0.082]; }, 7, 3, 0.006, { c: [0, 0.08, 0], edge: true, er: 0.004 }); }
    else { B.mat(M.eye); for (const s of [-1, 1]) B.push().t(s * 0.033, 0.15, 0.093).rz(s * 0.32).s(2.0, 0.72, 0.6).sphere(0.0115).pop(); }
    B.mat(M.gold); T.mon([0, 0.268, 0.112], [0, 0.55, 1], 0.017, M.gold); return T; };
  T.lens = (x, y, z, r, m, d = [0, 0, 1]) => { B.push().t(x, y, z); B.m.multiply(new THREE.Matrix4().makeRotationFromQuaternion(new THREE.Quaternion().setFromUnitVectors(V(0, 1, 0), V(...d).normalize()))); B.mat(M.trim); B.revolve([[r * 1.12, -r * 0.7], [r * 1.2, r * 0.1], [r * 1.12, r * 0.35], [r * 0.95, r * 0.35], [r * 0.9, r * 0.05]], HD.sides(r * 1.6, 12, 26), { open: true, angle: 40 }); B.mat(m); B.push().t(0, r * 0.02, 0).s(1, 0.42, 1).sphere(r * 0.93).pop(); B.pop(); return T; };
  // the workshop's engine: a brass dome with one great furnace eye, iron lids, a little chimney, gears at the temples
  T.eyeHead = () => { B.mat(M.gold); B.push().t(0, 0.17, -0.004); B.revolve([[0.05, -0.12], [0.092, -0.1], [0.114, -0.04], [0.118, 0.02], [0.102, 0.075], [0.066, 0.112], [0.024, 0.128], [0, 0.13]], 24, { open: true, angle: 60 }); B.pop(); B.mat(M.dark); T.ring(0.165, 0.121, 0.121, 0.011, -0.004, { n: 26 }); B.mat(M.trim); for (let i = 0; i < 12; i++) { const a = i / 12 * TAU + 0.26; if (Math.abs(Math.sin(a / 2)) < 0.42) continue; B.rivet([Math.sin(a) * 0.129, 0.165, Math.cos(a) * 0.129 - 0.004], [Math.sin(a), 0.165, Math.cos(a)], 0.008); }
    B.mat(M.dark); B.push().t(0, 0.17, 0.1).rx(Math.PI / 2); B.revolve([[0.082, -0.03], [0.084, 0.012], [0.07, 0.024], [0.062, 0.006]], 24, { open: true }); B.pop(); T.lens(0, 0.17, 0.112, 0.054, M.fire); B.mat(M.iron); B.push().t(0, 0.17, 0.07); B.shell([0, 0, 0], [0.09, 0.09, 0.088], -80, 80, -6, 50, 0.008, { rim: 0.5 }); B.rz(Math.PI); B.shell([0, 0, 0], [0.088, 0.088, 0.086], -62, 62, 8, 44, 0.007, { rim: 0.5 }); B.pop();
    for (const s of [-1, 1]) { B.push().t(s * 0.122, 0.165, -0.01).ry(s * Math.PI / 2); T.gear(0, 0, 0, 0.048, 0.016, s * 1.4, M.trim, 9); B.pop(); }
    B.push().t(0.052, 0.26, -0.045).rz(-0.2); B.mat(M.dark); B.revolve([[0.02, 0], [0.018, 0.07], [0.027, 0.09], [0.028, 0.1], [0.018, 0.1], [0.014, 0.08]], 12, { open: true }); B.mat(M.fire); B.revolve([[0.0165, 0.086], [0, 0.0861]], 10, { open: true, wear: 0 }); B.pop();
    B.mat(M.iron); T.plate((u, v) => { const a = (u - 0.5) * 2.4; return [Math.sin(a) * 0.1, 0.088 - v * 0.062, Math.cos(a) * 0.092 + 0.008 * v]; }, 8, 2, 0.008, { c: [0, 0.06, 0], edge: 'all', er: 0.0045 }); for (let i = 0; i < 5; i++) { const a = (i - 2) * 0.3; B.mat(M.dark); B.push().t(Math.sin(a) * 0.112, 0.056, Math.cos(a) * 0.104).ry(a).box(0.009, 0.036, 0.007).pop(); } return T; };

  // ------------------------------------------------------------------------------------------------ on the back
  // a tall war banner on its pole and crossbar (it sways): torn hem, the clan's crest
  T.banner = (x, y, z, h, w, L, o = {}) => { const rr = mulberry32(71), tear = Array.from({ length: 6 }, () => rr()); B.mat(M.wood); B.sweep([[x, y, z], [x, y + h, z]], [0.0125, 0.0095], { n: 6 }); B.mat(M.trim); B.push().t(x, y + h, z); B.revolve([[0, -0.012], [0.017, -0.006], [0.012, 0.012], [0.02, 0.028], [0.008, 0.05], [0, 0.085]], 8); B.pop();
    swingT(B, x, y + h, z, 0, 1, 0, 0.22, 2.3, 0); B.mat(M.wood); B.sweep([[x - 0.03, y + h - 0.045, z], [x + w + 0.02, y + h - 0.045, z]], 0.0085, { n: 5 }); const at = (u, v) => [x + 0.008 + u * w, y + h - 0.05 - v * L * (1 - (v > 0.9 ? (Math.round(u * 5) % 2 ? 0.13 : 0) + tear[Math.round(u * 5)] * 0.08 : 0)), z + Math.sin(v * 6.5 + u * 1.8) * 0.032 * (0.25 + u) * (0.4 + v)];
    B.mat(M.flag); B.sheet(5, 9, at, { col: (i) => { const j = Math.floor(i / 6); return j === 1 || j === 2 && o.band ? M.flag2 : j === 9 ? M.flagHem || M.flag2 : null; } }); const c = at(0.5, 0.42), p2 = at(0.5, 0.46), r = w * 0.27; for (const s of [-1, 1]) { B.push().t(c[0], c[1], c[2] + s * 0.004).rx(Math.PI / 2 + (p2[2] - c[2]) / (c[1] - p2[1] || 1)).s(1, 0.35, 1); B.mat(M.mon); B.torus(r * 0.86, r * 0.15); for (let i = 0; i < 3; i++) { const a = i / 3 * TAU + 0.52; T.ball(Math.sin(a) * r * 0.36, 0, Math.cos(a) * r * 0.36, r * 0.27); } B.pop(); }
    B.nospin(); return T; };
  T.quiver = (o = {}) => { B.push().t(0.09, 0.32, -0.19).rz(-0.42).rx(-0.12); B.mat(M.leather); B.revolve([[0, -0.25], [0.05, -0.25], [0.056, -0.2], [0.06, 0.16], [0.068, 0.2], [0.066, 0.215], [0.052, 0.2]], 14); B.mat(M.trim); for (const [y, r] of [[-0.2, 0.058], [0.0, 0.06], [0.185, 0.068]]) T.ring(y, r, r, 0.0065, 0, { n: 14 });
    for (let i = 0; i < 7; i++) { const a = i / 6 * TAU, k = i === 6 ? 0 : 0.034, x = Math.sin(a) * k, z = Math.cos(a) * k, h = 0.33 + (i % 3) * 0.018; B.mat(M.wood); B.sweep([[x, 0.12, z], [x * 1.35, h, z * 1.35]], 0.0052, { n: 5 }); B.mat(i % 2 ? M.bone : M.mon); for (let q = 0; q < 3; q++) { const b = q / 3 * TAU + i, c = Math.cos(b), s = Math.sin(b); B.sheet(1, 2, (u, v) => [x * 1.35 + c * u * 0.019 * (v > 0.9 ? 0.4 : 1), h - 0.01 - v * 0.085, z * 1.35 + s * u * 0.019 * (v > 0.9 ? 0.4 : 1)]); } } B.pop();
    B.mat(M.leather); B.sweep([[0.13, 0.46, -0.1], [0.1, 0.45, 0.09], [-0.02, 0.28, 0.185], [-0.13, 0.08, 0.13]], 0.016, { flat: [1, 0.32], sub: 3, n: 6, up: [0, 0, 1], wear: 0 }); return T; };
  // twin smoke stacks (the full-grown automaton)
  T.stacks = (o = {}) => { for (const s of [-1, 1]) { B.push().t(s * 0.092, 0.33, -0.185).rx(-0.1).rz(-s * 0.06); B.mat(M.iron); B.revolve(HD.fillet([[0.05, -0.02], [0.046, 0.04], [0.034, 0.06], [0.032, 0.28], [0.044, 0.31], [0.046, 0.345], [0.035, 0.345], [0.027, 0.29]], 0.006, 1), 14, { open: true }); B.mat(M.trim); for (const y of [0.09, 0.2]) T.ring(y, 0.035, 0.035, 0.0065, 0, { n: 12 }); B.mat(M.fire); B.revolve([[0.03, 0.315], [0, 0.3152]], 12, { open: true, wear: 0 }); B.pop(); } return T; };
  return T;
};
