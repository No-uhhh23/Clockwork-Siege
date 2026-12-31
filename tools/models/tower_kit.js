// a broad base, [foot, foot_r]: how much further out than its kind's wall it stops the captain, and the round limit past which he is left alone
// (m; cap_move.gd _towers). A new base: how far it stands out past the wall there + 0.2, and its drawn radius + 0.3
const FOOT = {bohiya: [0.27, 3.67], enjutsu: [0.11, 3.85], fujin: [0.24, 3.57], hiyatai: [0.38, 3.88], hoo: [0.15, 3.45], inugami: [0.42, 4.02], kagami: [0.51, 3.76], kagutsuchi: [0.66, 3.93], kikanju: [0.22, 4.29], kitsunebi: [0.51, 4.5], kunikuzushi: [0.74, 4.04], kyuba: [0.1, 3.26], ofuda: [0.22, 4.05], raijutsu: [0.1, 3.59], sanpatsu: [0.34, 3.95], sogeki: [0.15, 3.75], tetsubishi: [0.14, 3.62], tetsuhau: [0.45, 4.26], tokiyomi: [0.33, 3.47], yari: [0.49, 3.59]};
// Clockwork Siege: the towers' half of the HD kit (runs in the V6.2 page after kit.js, see towers.js): named colours the game repaints for every
// vow, surface classes (iron, wood, stone, tile...) for shaders/ks_tower.gdshader, the shapes buildings are made of, and the assembly.
(() => {
  const X = window.__ksx, { MB, THREE, lerp, clamp, TAU, mulberry32 } = X, H2 = Math.PI / 2, TW = HD.TW = { files: {} };
  const D2 = Math.PI / 180;
  // ---- named colours. The code a vertex carries (UV2.y) = 100 + class * 64 + slot; slot 63 = its own colour, baked
  const SLOTS = TW.SLOTS = ['iron', 'dark', 'rust', 'plate', 'plate2', 'brass', 'steel', 'spike', 'fire', 'ember', 'eye', 'cloth', 'clothD', 'wood', 'woodD',
    'f_roof', 'f_wall', 'f_board', 'f_beam', 'f_stone', 'f_trim', 'f_iron', 'f_fascia', 'f_soffit', 'f_paper', 'f_glow', 'f_cloth', 'f_lac',
    'm_lac', 'm_lac2', 'm_metal', 'm_iron', 'm_wood', 'm_cloth', 'm_glow', 'm_glowSoft', 'm_paper'];
  const CLS = TW.CLS = { plain: 0, metal: 1, woodX: 2, wood: 3, woodZ: 4, stone: 5, tile: 6, straw: 7, plaster: 8, cloth: 9 };
  const CLASS = { wood: 'wood', woodD: 'wood', cloth: 'cloth', clothD: 'cloth', f_roof: 'tile', f_wall: 'plaster', f_board: 'wood', f_beam: 'wood', f_stone: 'stone', f_fascia: 'wood', f_soffit: 'wood', f_cloth: 'cloth', m_wood: 'wood', m_cloth: 'cloth' };
  // V6.2's own fixed colours, told by their finish
  const guess = (r, m, e, c) => { if (e > 0.25) return 0; if (m >= 0.5) return 1; const mx = Math.max(...c), mn = Math.min(...c), s = (mx - mn) / Math.max(1e-4, mx); return r > 0.93 && s > 0.6 && c[1] > 0.1 ? 7 : r >= 0.9 && s < 0.35 ? 5 : r > 0.7 && s > 0.4 && c[0] > c[1] && c[1] > c[2] ? 3 : 0; };
  const tag = (o, pre) => { for (const k in o) if (Array.isArray(o[k]) && SLOTS.includes(pre + k)) { if (Object.isFrozen(o[k])) o[k] = o[k].slice(); o[k] = Object.assign(o[k].slice(), { slot: pre + k }); } return o; };
  // the same colour with another finish / glow (mult of its own), kept repaintable: TW.like(K.brass, { r: 0.5, e: 0.3, cls: 'stone', k: 0.8 (darker) })
  TW.like = (m, o = {}) => Object.assign([m[0], o.r ?? m[1], o.m ?? m[2], o.e ?? m[3] ?? 0], { slot: m.slot, cls: o.cls ?? m.cls, k: (m.k ?? 1) * (o.k ?? 1) });
  TW.dim = (m, k) => TW.like(m, { k });
  // V6.2's cut crystals, wherever its own code still sets one (extras a vow keeps, the ring of a gate): an iron thorn instead. Noah wants no crystals
  const noGem = function (r, h) { return this.mat(Object.assign(['#2a2220', 0.4, 0.85, 0], { cls: 'metal' })).thorn(r * 0.75, h * 2.1, true); };
  // a polished jewel along +Y: no cut faces, a softly six-lobed body with round ends. prof: [radius, y] from the bottom up (run through smoothly);
  // o.mats: colours along its height, bottom to top (blended); n sides, sub, lobe (0 = round), at(p, t): moves a point (to lean or bend it)
  TW.gem = (B, prof, o = {}) => {
    const n = o.n || 14, sub = o.sub || 3, N = prof.length, L = (N - 1) * sub, lobe = o.lobe ?? 0.05, ms = o.mats, at = (i, c) => prof[Math.max(0, Math.min(N - 1, i))][c], rows = [], ts = [];
    const cat = (a, b, c, d, t) => 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t);
    for (let i = 0; i <= L; i++) { const k = Math.min(N - 2, Math.floor(i / sub)), t = i / sub - k, q = (c) => cat(at(k - 1, c), at(k, c), at(k + 1, c), at(k + 2, c), t), r = Math.max(0, q(0)), y = q(1); ts.push(i / L);
      rows.push(Array.from({ length: n }, (_, j) => { const a = j / n * Math.PI * 2, w = r * (1 + lobe * Math.cos(a * 6)), p = [Math.cos(a) * w, y, Math.sin(a) * w]; return o.at ? o.at(p, i / L) : p; })); }
    const mix = (a, b, t) => a.slot != null ? TW.like(a, { e: (a[3] || 0) * (1 - t) + (b[3] || 0) * t, r: a[1] * (1 - t) + b[1] * t, k: 1 - t + t * (b.k ?? 1) / (a.k ?? 1) }) : TW.own(window.__ksx.mixHex(a[0], b[0], t), a[1] * (1 - t) + b[1] * t, a[2] * (1 - t) + b[2] * t, (a[3] || 0) * (1 - t) + (b[3] || 0) * t, a.cls);
    let sh = null; if (ms) { B.mat(ms[0]); sh = ts.map(t => { const x = t * (ms.length - 1), k = Math.min(ms.length - 2, Math.floor(x)); return mix(ms[k], ms[k + 1], x - k); }); }
    return B.surf(rows, { close: true, angle: 80, wear: 0, col: sh ? (i) => sh[Math.min(L, Math.floor(i / n))] : null });
  };
  const own = (hex, r, m, e, cls) => Object.assign([hex, r, m, e], { cls });
  HD.towerFins = (F) => { F = tag(F, 'f_'); F.glowM = Object.assign([F.glow, 0.5, 0, 1], { slot: 'f_glow' }); return F; };
  HD.towerKit = (B, M, vow, K) => { tag(K, ''); tag(M, 'm_'); return HD.on ? HD.kit(B, K) : K; };
  const mat0 = MB.prototype.mat;
  MB.prototype.mat = function (f, over) {
    mat0.call(this, f, over); if (!HD.tw) return this;
    const cu = this.cur, sl = Array.isArray(f) && !over ? SLOTS.indexOf(f.slot) : -1, k = f.k ?? 1;
    let cls = f.cls ?? (sl >= 0 ? CLASS[f.slot] : undefined); cls = cls !== undefined ? CLS[cls] : cu.e > 0.25 ? 0 : sl >= 0 ? (cu.m >= 0.4 ? 1 : 0) : guess(cu.r, cu.m, cu.e, cu.c);
    if (sl < 0 && f.cls === undefined && Array.isArray(f) && cu.e < 0.25) { const [r, g, b] = cu.c, mx = Math.max(r, g, b); if (cu.m >= 0.5 && r > b * 2 && g > b && mx > 0.3) cu.c = [r * 0.62, g * 0.5, b * 0.66]; else if (Math.min(r, g, b) > 0.5) cu.c = cu.c.map(v => v * 0.72); }   // V6.2's raw gold burns to lemon and its white to paper
    cu.code = 100 + cls * 64 + (sl >= 0 ? sl : 63); if (sl >= 0) { cu.c = [0.25 * k, 0.25 * k, 0.25 * k]; cu.e /= HD.tw.gi; } else if (k !== 1) cu.c = cu.c.map(v => v * k);
    this.part = cu.code; return this;
  };
  // painted by vertex: kit.js pushes this.part for every vertex, so set the codes after; and lay the wood's grain along the piece
  const mesh0 = MB.prototype.mesh, grain = (B, v) => { const lo = [1e9, 1e9, 1e9], hi = [-1e9, -1e9, -1e9], e = B.m.elements; for (const p of v) for (let i = 0; i < 3; i++) { const q = e[i] * p[0] + e[4 + i] * p[1] + e[8 + i] * p[2]; if (q < lo[i]) lo[i] = q; if (q > hi[i]) hi[i] = q; } const d = hi.map((x, i) => x - lo[i]); return d[1] > Math.max(d[0], d[2]) * 0.99 ? 3 : d[0] > d[2] ? 2 : 4; };
  MB.prototype.mesh = function (v, f, o = {}) {
    if (!HD.tw) return mesh0.call(this, v, f, o);
    const cu = this.cur; let g = 0; const code = (c) => { const x = c.code ?? 163, k = Math.floor((x - 100) / 64); if (k < 2 || k > 4) return x; g = g || grain(this, v); return x + (g - k) * 64; };
    if (o.col) { const col = o.col, me = this, memo = new Map(); o = Object.assign({}, o, { col: (i, p) => { const m = col(i, p); if (!m) return null; let r = memo.get(m); if (!r) { const c0 = me.cur, p0 = me.part; me.mat(m); r = me.cur; me.cur = c0; me.part = p0; memo.set(m, r); } return r; } }); }
    const n0 = this.PT.length; this._cu = o.col ? [] : null; mesh0.call(this, v, f, o);
    if (!o.col) { const c = code(cu); for (let i = n0; i < this.PT.length; i++) this.PT[i] = c; }
    else { const E = this._cu || []; for (let i = n0; i < this.PT.length; i++) this.PT[i] = code(E[i - n0] || cu); }
    this._cu = null; return this;
  };

  // a toothed ring as one shape (V6.2's was a tube with a rounded box for every tooth: four times the triangles)
  const ring0 = MB.prototype.gearRing; MB.prototype.gearRing = function (rr, rh, n, th, tl) { if (!HD.tw) return ring0.call(this, rr, rh, n, th, tl); tl = tl || Math.max(0.04, (rr - rh) * 0.8);
    const out = []; for (let i = 0; i < n; i++) for (const [f, r] of [[0, rr], [0.24, rr], [0.31, rr + tl], [0.69, rr + tl], [0.76, rr]]) { const a = (i + f) / n * TAU; out.push([a, r]); }
    const row = (k, y) => out.map(([a, r]) => { const q = k ? rh : r; return [Math.cos(a) * q, y, Math.sin(a) * q]; }), h = th / 2; return this.surf([row(0, -h), row(0, h), row(1, h), row(1, -h), row(0, -h)], { close: true, open: true, angle: 30, wear: 0.6 }); };
  // ================================================================================================ shapes for buildings
  const kitT = (B) => {
    const T = {}, V = HD.V;
    const S = () => Math.cbrt(Math.abs(B.m.determinant())) || 1;
    // a plank, beam or slab with a small bevel: 44 triangles (B.box's rounded edge takes 108-300)
    T.slab = (w, h, d, b) => { const H = [w / 2, h / 2, d / 2], c = Math.min(b ?? Math.min(w, h, d) * 0.16, Math.min(...H) * 0.8), vs = [], N = [], fs = [], ax = [[0, 1, 2], [1, 2, 0], [2, 0, 1]], id = {};
      for (const [i, j, k] of ax) for (const s of [-1, 1]) { const q = []; for (const [a, e] of [[-1, -1], [1, -1], [1, 1], [-1, 1]]) { const p = [0, 0, 0], n = [0, 0, 0]; p[i] = s * H[i]; p[j] = a * (H[j] - c); p[k] = e * (H[k] - c); n[i] = s; n[j] = a * 0.22; n[k] = e * 0.22; id[[i, p.map(Math.sign)]] = vs.length; q.push(vs.length); vs.push(p); N.push(n); } fs.push(s > 0 ? q : q.slice().reverse()); }
      const g = (i, a, b2, c2) => id[[i, [a, b2, c2]]], put = (q) => { const [a, b1, c1] = q.map(z => vs[z]), u = V(b1[0] - a[0], b1[1] - a[1], b1[2] - a[2]), v = V(c1[0] - a[0], c1[1] - a[1], c1[2] - a[2]), n = u.cross(v); fs.push(n.x * a[0] + n.y * a[1] + n.z * a[2] + n.x * b1[0] + n.y * b1[1] + n.z * b1[2] < 0 ? q.slice().reverse() : q); };
      for (const a of [-1, 1]) for (const e of [-1, 1]) { put([g(0, a, e, -1), g(0, a, e, 1), g(1, a, e, 1), g(1, a, e, -1)]); put([g(1, -1, a, e), g(1, 1, a, e), g(2, 1, a, e), g(2, -1, a, e)]); put([g(0, a, -1, e), g(0, a, 1, e), g(2, a, 1, e), g(2, a, -1, e)]); for (const z of [-1, 1]) put([g(0, a, e, z), g(1, a, e, z), g(2, a, e, z)]); }
      return B.mesh(vs, fs, { nrm: N, open: true }); };
    T.box = (x, y, z, w, h, d, b) => { B.push().t(x, y, z); T.slab(w, h, d, b); B.pop(); return T; };
    // a beam from a to b, w across, h high
    T.beam = (a, b, w, h = w, bev) => { const d = V(b[0] - a[0], b[1] - a[1], b[2] - a[2]), l = d.length(), q = new THREE.Quaternion(), z = d.normalize(), x = Math.abs(z.y) > 0.98 ? V(1, 0, 0) : V(0, 1, 0).cross(z).normalize(), y = V().crossVectors(z, x); q.setFromRotationMatrix(new THREE.Matrix4().makeBasis(x, y, z)); B.push(); B.m.multiply(new THREE.Matrix4().compose(V((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2), q, V(1, 1, 1))); T.slab(w, h, l, bev); B.pop(); return T; };
    // a round post or log, a little swollen, ends rounded; o.pt: its top cut to a point (a sharpened stake); bark knots by o.seed
    T.log = (a, b, r0, r1 = r0, o = {}) => { const d = V(b[0] - a[0], b[1] - a[1], b[2] - a[2]), l = d.length(), n = o.n || HD.sides(Math.max(r0, r1) * S() * 0.8, 7, 14), rn = mulberry32(((a[0] * 37 + a[2] * 91 + b[1] * 13) * 1000) | 0), ph = rn() * 6, rows = [];
      const pr = [[0, 0], [r0 * 0.82, 0], [r0, r0 * 0.2], ...[0.25, 0.5, 0.75].map(t => [lerp(r0, r1, t) * (1 + (rn() - 0.5) * (o.rough ?? 0.08)), l * t]), ...(o.pt ? [[r1, l - o.pt], [r1 * 0.55, l - o.pt * 0.42], [r1 * 0.1, l]] : [[r1, l - r1 * 0.2], [r1 * 0.82, l]]), [0, l]];
      const q = new THREE.Quaternion().setFromUnitVectors(V(0, 1, 0), d.normalize()); B.push(); B.m.multiply(new THREE.Matrix4().compose(V(...a), q, V(1, 1, 1)));
      const end = o.end, m = pr.length; for (const [r, y] of pr) { const row = []; for (let i = 0; i < n; i++) { const t = i / n * TAU, k = 1 + (o.rough ?? 0.08) * 0.6 * Math.sin(t * 3 + ph) * (r > 0 ? 1 : 0); row.push([Math.cos(t) * r * k, y, Math.sin(t) * r * k]); } rows.push(row); }
      B.surf(rows, { close: true, angle: 48, wear: 0.5, col: end ? (i) => { const j = Math.floor(i / n); return j >= m - (o.pt ? 2 : 2) || j < 2 ? end : null; } : null }); B.pop(); return T; };
    // a lashing of rope round a joint: c centre, axis dir, r radius, n turns
    T.lash = (c, dir, r, n = 3, t = 0.022, m) => { if (m) B.mat(m); const q = new THREE.Quaternion().setFromUnitVectors(V(0, 1, 0), V(...dir).normalize()); B.push(); B.m.multiply(new THREE.Matrix4().compose(V(...c), q, V(1, 1, 1))); for (let i = 0; i < n; i++) B.push().t(0, (i - (n - 1) / 2) * t * 1.7, 0).rz(((i * 7) % 3 - 1) * 0.06).torus(r, t).pop(); B.pop(); return T; };
    // one dressed stone lying on a plane: corners P (4 points, counter-clockwise from outside), n outward, th how far it swells out
    T.stone = (P, n, th, o = {}) => { const c = [0, 1, 2].map(i => P.reduce((a, p) => a + p[i], 0) / P.length), ring = [], gap = o.gap ?? 0.03, L = P.map((p, i) => { const l = Math.hypot(p[0] - c[0], p[1] - c[1], p[2] - c[2]) || 1; return p.map((v, k) => v + (c[k] - v) / l * gap); }), m = L.length;
      for (let i = 0; i < m; i++) { const p = L[i], a = L[(i + m - 1) % m], b = L[(i + 1) % m], f = o.round ?? 0.24; ring.push([0, 1, 2].map(k => lerp(p[k], a[k], f)), [0, 1, 2].map(k => p[k] + (a[k] + b[k] - 2 * p[k]) * f * 0.2), [0, 1, 2].map(k => lerp(p[k], b[k], f))); }
      const at = (k, h) => ring.map(p => p.map((v, i) => c[i] + (v - c[i]) * k + n[i] * h)); const T0 = o.tilt || 0;
      const rows = [at(1, -th * 0.35), at(1, th * 0.35), at(0.93, th * 0.8), at(0.72, th * (1 + T0)), at(0, th * 1.06)]; return B.surf(rows.reverse(), { close: true, open: true, angle: 62, wear: 0.55 }); };
    // a battered wall of fitted stones on the four sides of a square foot: half widths r0 (y0) -> r1 (y1), curving in like a castle's. o: size, seed, sag
    // (how hollow the batter is), skip(q, a, v) (q = side 0 = +z, 1 = +x..., a metres along, v height), mat, mats [..] picked per stone
    T.ishigaki = (r0, r1, y0, y1, o = {}) => { const rn = mulberry32(o.seed || 5), h = y1 - y0, sz = o.size || 0.55, nr = Math.max(2, Math.round(h / (sz * 0.8))), sag = o.sag ?? 0.12, R = (v) => lerp(r0, r1, v) - sag * (r0 - r1) * Math.sin(v * Math.PI), M = o.mats || [o.mat];
      const ys = [0]; for (let i = 0; i < nr; i++) ys.push(ys[i] + 1 / nr * (0.86 + rn() * 0.28)); const k0 = ys[nr]; for (let i = 0; i <= nr; i++) ys[i] /= k0;
      B.mat(o.back || TW.like(M[0], { k: 0.4 })); { const rows = []; for (let j = 0; j <= 4; j++) { const v = j / 4, r = R(v) - 0.035; rows.push([[r, y0 + h * v, r], [r, y0 + h * v, -r], [-r, y0 + h * v, -r], [-r, y0 + h * v, r]]); } B.surf([rows[0].map(() => [0, y0, 0]), ...rows, rows[4].map(() => [0, y1, 0])], { close: true, angle: 20, wear: 0 }); }
      for (let q = 0; q < 4; q++) { B.push().ry(q * H2);
        for (let j = 0; j < nr; j++) { const n = Math.max(3, Math.round(2 * R(ys[j]) / (sz * 1.25))), cut = [], cw = ((j + q) % 2 ? 0.95 : 0.55) * sz; for (let i = 0; i <= n; i++) cut.push(i === 0 ? 0 : i === n ? 1 : clamp(i / n + (rn() - 0.5) * 0.3 / n, 0, 1)); void cw;
          for (let i = 0; i < n; i++) { const a = (cut[i] + cut[i + 1] - 1) * R((ys[j] + ys[j + 1]) / 2), vm = (ys[j] + ys[j + 1]) / 2 * h; const jig = () => (rn() - 0.5) * 0.05 * sz, sl = (rn() - 0.5) * 0.16 * sz / h; if (o.skip && o.skip(q, a, vm)) continue;
            const pt = (u, v, sk) => { const vv = clamp(v + (u > 0.01 && u < 0.99 ? sk : 0), 0, 1), r = R(vv); return [(u * 2 - 1) * r, y0 + h * vv, r]; }, sh = i === 0 || i === n - 1 ? 0 : 1;
            const P = [pt(cut[i], ys[j], j ? sl * sh : 0), pt(cut[i + 1], ys[j], j ? -sl * sh : 0), pt(cut[i + 1], ys[j + 1], j < nr - 1 ? sl * sh : 0), pt(cut[i], ys[j + 1], j < nr - 1 ? -sl * sh : 0)]; P.forEach(p => { p[1] += jig() * 0.4; }); const nn = V(0, (r0 - r1) / h, 1).normalize();
            B.mat(TW.dim(M[Math.floor(rn() * M.length)], 0.8 + rn() * 0.34)); T.stone(P, [nn.x, nn.y, nn.z], sz * (0.09 + rn() * 0.05), { gap: 0.022, round: 0.2 + rn() * 0.12 }); } }
        B.pop(); } return T; };
    // a round foot of stones (radius r0 at y0 -> r1 at y1). skip(angle)
    T.ringStones = (r0, r1, y0, y1, o = {}) => { const rn = mulberry32(o.seed || 9), h = y1 - y0, sz = o.size || 0.45, nr = Math.max(1, Math.round(h / (sz * 0.75))), M = o.mats || [o.mat];
      B.mat(TW.like(M[0], { k: 0.4 })); if (!o.open) B.revolve([[0, y0], [r0 - 0.05, y0], [r1 - 0.05, y1 - 0.02], [0, y1 - 0.02]], 26, { wear: 0 });
      for (let j = 0; j < nr; j++) { const n = Math.round(TAU * r0 / (sz * 1.2)), off = rn(), w = Array.from({ length: n }, () => 0.8 + rn() * 0.4), tot = w.reduce((a, b) => a + b); let a = off;
        for (let i = 0; i < n; i++) { const a0 = a, a1 = a + w[i] / tot * TAU, am = (a0 + a1) / 2; a = a1; if (o.skip && o.skip(X.angDiff(am, 0))) continue; const v0 = j / nr, v1 = (j + 1) / nr, r = (v) => lerp(r0, r1, v), p = (t, v) => [Math.sin(t) * r(v), y0 + h * v + (rn() - 0.5) * 0.03, Math.cos(t) * r(v)], nn = V(Math.sin(am), (r0 - r1) / h * 0.7, Math.cos(am)).normalize();
          B.mat(TW.dim(M[Math.floor(rn() * M.length)], 0.8 + rn() * 0.34)); T.stone([p(a0, v0), p(a1, v0), p(a1, v1), p(a0, v1)], [nn.x, nn.y, nn.z], sz * (0.12 + rn() * 0.06), { gap: 0.02, round: 0.26 }); } }
      return T; };
    // a river boulder: a lumpy, flattened ball
    T.boulder = (x, y, z, r, sx = 1.15, sy = 0.75, sz = 1, seed = 1) => { const rn = mulberry32(seed * 7919), k = Array.from({ length: 6 }, () => [rn() * 2 - 1, rn() * 2 - 1, rn() * 2 - 1, 0.5 + rn() * 0.5]); const w0 = B.warp; B.warp = (a, b, c) => { const l = Math.hypot(a, b, c) || 1; let d = 1; for (const [p, q, s, m] of k) { const t = (a * p + b * q + c * s) / l / Math.hypot(p, q, s); if (t > m) d -= (t - m) * 0.5; } return [a * d, b * d, c * d]; }; B.push().t(x, y, z).ry(rn() * 6).s(sx, sy, sz).sphere(r).pop(); B.warp = w0; return T; };
    // a tiled roof over a square, every corner turned up. ex: half width at the eave, tx: at the top, y: the eave's height, h: rise. o: lift (corner), pitch (how
    // hollow, 0..1), fin, ridge (material of the hip ridges), trim (gold ends), fascia, soffit, rafter, wall (half width of the wall under it), cols, rows, cap
    T.roof = (o) => { const { ex, tx, y, h } = o, lift = o.lift ?? 0.3, pit = o.pitch ?? 0.45, cols = o.cols || Math.max(9, Math.round(ex * 2 / 0.27)) | 1, rows = o.rows || Math.max(4, Math.round(Math.hypot(ex - tx, h) / 0.24)), prof = o.prof || ((v) => v * (1 - pit) + pit * v * v), th = o.th || 0.055, W = (v) => lerp(ex, tx, v);
      const bow = (s, v) => lift * Math.pow(Math.abs(s), 3.2) * Math.pow(1 - v, 1.6), at = (s, v, up) => { const w = W(v) + bow(s, v) * 0.32; return [s * w, y + h * prof(v) + bow(s, v) + up, w]; };
      const us = []; for (let c = 0; c < cols; c++) for (const [f, u] of [[0.05, 0.05], [0.4, 0.05], [0.52, 0.85], [0.72, 1.1], [0.92, 0.85]]) us.push([(c + f) / cols, u]); us.unshift([0, 0.05]); us.push([1, 0.05]);
      const vs = []; for (let j = 0; j < rows; j++) vs.push([j / rows, 1], [(j + 0.88) / rows, 0.32]); vs.push([1, 0.32]);
      for (let q = 0; q < 4; q++) { B.push().ry(q * H2);
        B.mat(o.fin); B.surf([us.map(([u, c]) => at(u * 2 - 1, 0, -th * 0.7 + c * th * 0.35)), ...vs.map(([v, k]) => us.map(([u, c]) => at(u * 2 - 1, v, c * th + k * th * 0.55)))].reverse(), { open: true, angle: 40, wear: 0.45 });
        // the round end tiles along the eave
        for (let c = 0; c < cols; c++) { const s = ((c + 0.7) / cols) * 2 - 1, p = at(s, 0, th * 0.62); B.mat(o.end || o.fin); B.push().t(p[0], p[1], p[2] + 0.004).rx(H2); B.revolve([[ex * 2 / cols * 0.3, 0], [ex * 2 / cols * 0.27, 0.022], [ex * 2 / cols * 0.16, 0.01], [0, 0.018]], 14, { open: true, angle: 50 }).pop(); }
        // fascia board under the eave, soffit and rafter ends
        const nn = 14; B.mat(o.fascia); { const a = [], b = [], c = [], d = []; for (let i = 0; i <= nn; i++) { const s = i / nn * 2 - 1, p = at(s, 0, 0); a.push([p[0] * 0.985, p[1] - th * 0.6, p[2] - 0.03]); b.push([p[0] * 0.985, p[1] - th * 0.6 - 0.1, p[2] - 0.035]); c.push([p[0] * 0.96, p[1] - th * 0.6 - 0.1, p[2] - 0.1]); } const wl = o.wall ?? tx; B.surf([a, b, c].reverse(), { open: true, angle: 30 });
          B.mat(o.soffit || o.fascia); for (let i = 0; i <= nn; i++) { const s = i / nn * 2 - 1; d.push([s * wl, y + h * 0.16 + 0.02, wl]); } B.surf([c.map(p => [p[0], p[1] + 0.03, p[2]]), d].reverse(), { open: true, angle: 30, wear: 0 }); if (o.rafter) { B.mat(o.rafter); const nf = Math.round(ex * 2 / 0.3); for (let i = 0; i < nf; i++) { const s = ((i + 0.5) / nf * 2 - 1) * 0.94, p = at(s, 0, 0); T.beam([s * wl * 0.98, y + h * 0.16 - 0.04, wl * 0.98], [p[0] * 0.97, p[1] - 0.15, p[2] - 0.09], 0.06, 0.075, 0.012); } } }
        B.pop(); }
      // hip ridges: a fat rounded back of tiles, its foot curling up and out
      for (let q = 0; q < 4; q++) { B.push().ry(q * H2); const P = []; for (let i = 0; i <= 7; i++) { const v = 1 - i / 7, p = at(1, v, th * 1.7); P.push(p); } const e = P[7], d = ex * 0.05; P.push([e[0] + d, e[1] + d * 1.3, e[2] + d]); B.mat(o.ridge || o.fin); const g = Math.min(1, ex / 1.5); B.sweep(P, (t) => (0.082 + 0.02 * t) * g, { sub: 1, n: 8, flat: [1, 1.15] }); if (g > 0.5) B.sweep(P.slice(0, 8).map(p => [p[0], p[1] + 0.085, p[2]]), 0.045, { sub: 1, n: 6 });
        B.mat(o.trim || o.end || o.fin); const k = P[8]; B.push().t(k[0], k[1] + 0.02 * g, k[2]).ry(Math.PI / 4).s(g); B.push().s(1, 1.2, 0.55).sphere(0.115).pop(); for (const s of [-1, 1]) B.sweep([[s * 0.05, 0.08, 0], [s * 0.12, 0.17, 0.01], [s * 0.1, 0.27, 0.03]], [0.035, 0.028, 0.004], { sub: 2, n: 6 }); B.pop(); B.pop(); }
      if (o.cap) { B.mat(o.ridge || o.fin); T.box(0, y + h + 0.03, 0, tx * 2 + 0.16, 0.14, tx * 2 + 0.16); }
      return T; };
    // a gabled roof, ridge along x: half length lx, half span hz, eave y, rise h. o as T.roof, straw: thatch
    T.gable = (o) => { const { lx, hz, y, h } = o, straw = o.straw, pit = o.pitch ?? 0.3, lift = o.lift ?? 0.08, rows = o.rows || Math.max(3, Math.round(Math.hypot(hz, h) / (straw ? 0.34 : 0.2))), cols = o.cols || Math.round(lx * 2 / 0.2), th = straw ? 0.13 : o.th || 0.045, rn = mulberry32(o.seed || 3), pr = (v) => v * (1 - pit) + pit * v * v, at = (u, v, up) => [(u * 2 - 1) * lx * (1 + 0.04 * (1 - v)), y + h * pr(v) + lift * Math.pow(Math.abs(u * 2 - 1), 3) + up, hz * (1 - v)];
      for (const q of [0, 1]) { B.push().ry(q * Math.PI); B.mat(o.fin); const us = [];
        if (straw) { const n = Math.round(lx * 2 / 0.075), jag = Array.from({ length: n + 1 }, () => rn()), rowsV = []; for (let j = 0; j < rows; j++) { const v0 = j / rows, v1 = (j + 1) / rows; rowsV.push([v0 - 0.05, -0.02, j, 1], [v0 + 0.012, 1, j, 0.6], [lerp(v0, v1, 0.5), 0.92, j, 0.2], [v1 - 0.02, 0.6, j, 0]); }
          const pt = (i, v, k, j, r) => at(i / n, clamp(v - r * jag[(i * 7 + j * 13) % (n + 1)] * 0.09, -0.12, 1), k * th * (0.86 + 0.22 * jag[(i * 5 + j * 11) % (n + 1)])); B.surf(rowsV.map(([v, k, j, r]) => Array.from({ length: n + 1 }, (_, i) => pt(i, v, k, j, r))).reverse(), { open: true, angle: 55, wear: 0.7, col: o.fin2 ? (i) => ((Math.floor(i / (n + 1)) % 4 === 3) ? o.fin2 : null) : null });
          B.mat(o.fin2 || o.fin); B.surf([Array.from({ length: n + 1 }, (_, i) => at(i / n, -0.05, -0.02)), Array.from({ length: n + 1 }, (_, i) => at(i / n, 1, -th * 0.4))], { two: true, angle: 60, wear: 0 }); }
        else { for (let c = 0; c < cols; c++) for (const [f, u] of [[0, 0.1], [0.25, 0], [0.45, 0.2], [0.6, 1], [0.8, 1], [0.95, 0.2]]) us.push([(c + f) / cols, u]); us.push([1, 0.1]); const vs = []; for (let j = 0; j < rows; j++) vs.push([j / rows, 1], [(j + 0.88) / rows, 0.3]); vs.push([1, 0.3]); B.surf([us.map(([u]) => at(u, 0, -th)), ...vs.map(([v, k]) => us.map(([u, c]) => at(u, v, c * th + k * th * 0.6)))].reverse(), { open: true, angle: 40, wear: 0.45 }); B.mat(o.soffit || o.fascia || o.fin); B.surf([[0, 0.5, 1].map(u => at(u, 0, -th)), [0, 0.5, 1].map(u => at(u, 1, -th))], { two: true, angle: 60, wear: 0 }); }
        for (const s of [0, 1]) { B.mat(o.fascia || o.fin); const P = [0, 0.33, 0.66, 1].map(v => { const p = at(s, v, straw ? -0.01 : 0.02); p[0] *= 1.005; return p; }); if (!straw) B.sweep(P, 0.03, { sub: 2, n: 6, flat: [0.7, 1.4] }); else B.sweep(P.map(p => [p[0] * 0.985, p[1] - 0.05, p[2]]), 0.032, { sub: 2, n: 6 }); }
        B.pop(); }
      B.mat(o.ridge || o.fin); const P = [-1, -0.5, 0, 0.5, 1].map(s => [s * lx * 1.03, y + h + th * (straw ? 0.75 : 1.2) + lift * Math.pow(Math.abs(s), 3), 0]); if (straw) { B.sweep(P, 0.13, { sub: 2, n: 10, flat: [1.25, 0.8] }); } else { B.sweep(P, 0.075, { sub: 2, n: 8 }); B.mat(o.trim || o.fin); for (const s of [0, 4]) B.push().t(...P[s]).s(0.6, 1.2, 1).sphere(0.12).pop(); }
      return T; };
    // a wall of boards / a plank floor: n boards side by side on the xy plane (face +z), each its own shade. dir 'h' | 'v'
    T.boards = (w, h, n, m, o = {}) => { const rn = mulberry32(o.seed || 17), d = o.d || 0.05, v = o.dir === 'v'; for (let i = 0; i < n; i++) { const c = (i + 0.5) / n - 0.5, k = 0.82 + rn() * 0.32; B.mat(TW.dim(m, k)); T.box(v ? c * w : (rn() - 0.5) * 0.012, v ? (rn() - 0.5) * 0.02 : c * h, (rn() - 0.5) * 0.012, v ? w / n - 0.012 : w, v ? h : h / n - 0.01, d, 0.012); } return T; };
    // a paper window: a glowing pane, a frame, thin bars. on the xy plane facing +z. o: frame, bar, paper, nx, ny, shut (hinged shutters material)
    T.window = (w, h, o) => { B.mat(o.paper); B.quad([-w / 2, -h / 2, 0.012], [w / 2, -h / 2, 0.012], [w / 2, h / 2, 0.012], [-w / 2, h / 2, 0.012]); B.mat(o.frame); const f = o.f || 0.06; for (const s of [-1, 1]) { T.box(s * (w / 2 + f / 2), 0, 0.025, f, h + f * 2, 0.1, 0.014); T.box(0, s * (h / 2 + f / 2), 0.03, w + f * 3, f, 0.12, 0.014); }
      B.mat(o.bar || o.frame); const nx = o.nx ?? 3, ny = o.ny ?? 2; for (let i = 1; i <= nx; i++) T.box((i / (nx + 1) - 0.5) * w, 0, 0.026, 0.022, h, 0.03, 0.004); for (let i = 1; i <= ny; i++) T.box(0, (i / (ny + 1) - 0.5) * h, 0.024, w, 0.02, 0.026, 0.004); return T; };
    // a paper lantern hung at (x, y, z), swinging: s size, m paper, F fins table
    T.lantern = (x, y, z, s, F, red = true) => { X.swingT(B, x, y, z, 1, 0, 0.3, 0.1, 1.5 + (x * 3.1 + z) % 0.5, x > 0); const g = red ? own('#d63a1e', 0.7, 0, 0.5, 'plain') : TW.like(F.paper, { e: F.paper[3] * 0.95 }), hot = red ? own('#ff7a34', 0.7, 0, 1.05, 'plain') : TW.like(F.paper, { e: F.paper[3] * 1.5 });   // the flame shows through the paper's belly
      B.mat(F.iron); B.sweep([[x, y, z], [x, y - 0.13 * s, z]], 0.011 * s, { n: 5 }); B.mat(own('#2a1d16', 0.6, 0.2, 0)); for (const [yy, r] of [[-0.14, 0.09], [-0.52, 0.08]]) B.push().t(x, y + yy * s, z).cyl(r * s, r * s, 0.05 * s, 16).pop();
      const rows = [], n = 20; for (let i = 0; i <= 12; i++) { const t = i / 12, r = (0.085 + 0.075 * Math.pow(Math.sin(t * Math.PI), 0.6)) * (i % 2 ? 0.94 : 1.02) * s; rows.push(Array.from({ length: n }, (_, j) => [x + Math.cos(j / n * TAU) * r, y + (-0.5 + t * 0.35) * s, z + Math.sin(j / n * TAU) * r])); } B.mat(g); B.surf(rows, { close: true, open: true, wear: 0, angle: 80, col: (i) => { const j = Math.floor(i / n); return j > 2 && j < 9 ? hot : null; } }); B.mat(F.trim); B.push().t(x, y - 0.6 * s, z).thorn(0.024 * s, 0.12 * s, true).pop(); B.nospin(); return T; };
    // a cloth hung from its top edge: from (x, y, z), w wide along direction a (radians about y), drop h, blown out by o.out; m, a mark in o.mon at the middle
    T.cloth = (x, y, z, w, h, a, m, o = {}) => { const c = Math.cos(a), s = Math.sin(a), rr = mulberry32(((x * 97 + y * 13 + z * 31) * 1000) | 0), n = o.n || 8, tear = Array.from({ length: n + 1 }, () => rr()), k = rr() * 6, out = o.out ?? 0.12, pt = (u, v, up = 0) => { const q = (u - 0.5) * w * (1 - 0.05 * v), j = clamp(Math.floor(u * n + 1e-6), 0, n - 1), hem = 1 - (o.torn ?? 0.08) * lerp(tear[j], tear[j + 1], u * n - j), f = Math.sin(u * 6.5 + v * 2.2 + k) * w * 0.045 * (0.25 + v) + out * v * v * h * 0.3 + up; return [x + q * c + f * s, y - v * h * hem, z - q * s + f * c]; };
      if (o.swing !== false) X.swingT(B, x, y, z, c, 0, -s, 0.07, 1.3 + Math.abs(x * 7 % 1), x > 0); B.mat(m); B.sheet(n, 7, (u, v) => pt(u, v), { col: o.hem ? (i) => (Math.floor(i / (n + 1)) >= 6 ? o.hem : null) : null });
      // the mark: three claw slashes torn slantwise across it. (A ring with commas in it read as a face from afar; never use hooked four-armed stars)
      if (o.mon) for (const sd of [1, -1]) { B.mat(o.mon); const r = Math.min(w, h) * (o.monR || 0.26) * 1.2; for (let i = -1; i <= 1; i++) { const L = i ? 0.86 : 1.15, rows = [[], [], []]; for (let k = 0; k <= 7; k++) { const t = k / 7, e = (t * 2 - 1) * L, x = i * 0.52 + 0.34 * -e + 0.12 * (1 - e * e), wd = 0.15 * Math.pow(Math.sin(Math.PI * Math.min(1, 0.06 + t * 0.94) ** 0.7), 0.8) + 0.004; [-1, 0, 1].forEach((q, n) => rows[n].push(pt(0.5 + (x + q * wd) * r / w, 0.42 + e * r / h, (q ? 0.008 : 0.024) * sd))); } B.surf(rows, { open: true, two: true, wear: 0 }); } }
      if (o.swing !== false) B.nospin(); return T; };
    // a cast gun barrel along +z from z0 to z1, bore r (the outside at the middle): breech knob, fillets, reinforcing rings, a swelling muzzle you can see down.
    // o: mat, band, flare, knob, bands [0..1...], oct (eight-sided like a matchlock's), bore (0..1 of r), inlay (material: a wave of inlay round it)
    T.barrel = (r, z0, z1, o = {}) => { const L = z1 - z0, m = o.mat, fl = o.flare ?? 1.3, bo = (o.bore ?? 0.62) * r, n = o.oct ? 8 : HD.sides(r * S() * 1.15, 12, 32);
      B.push().rx(H2); B.mat(m); const pr = HD.fillet([[0, z0 - r * 0.1], [r * 0.7, z0 - r * 0.08], [r * 1.22, z0 + r * 0.16], [r * 1.24, z0 + r * 0.55], [r * 1.1, z0 + r * 0.7], [r * 1.08, z0 + L * 0.34], [r * 0.97, z1 - r * 1.7], [r * fl * 0.96, z1 - r * 0.6], [r * fl, z1 - r * 0.3], [r * fl * 0.93, z1], [bo * 1.15, z1], [bo, z1 - r * 0.16], [bo * 0.96, z1 - r * 2.2]], r * 0.12, 2); B.revolve(pr, n, { open: true, angle: o.oct ? 24 : 44, rot: Math.PI / 8 });
      B.mat(own('#070605', 0.9, 0, 0, 'plain')); B.push().t(0, z1 - r * 2.1, 0); B.revolve([[bo, 0], [0, 0.0001]], n, { open: true, wear: 0 }); B.pop();
      if (o.knob !== false) { B.mat(o.band || m); B.revolve(HD.fillet([[0, z0 - r * 0.72], [r * 0.3, z0 - r * 0.6], [r * 0.34, z0 - r * 0.42], [r * 0.2, z0 - r * 0.2], [r * 0.42, z0 - r * 0.06], [0, z0]], r * 0.1), 12, { angle: 60 }); }
      if (o.band) { B.mat(o.band); for (const f of o.bands || [0.12, 0.36, 0.64]) { const y = z0 + L * f, q = r * (f < 0.34 ? 1.1 : lerp(1.08, 0.97, (f - 0.34) / 0.6)); B.push().t(0, y, 0); const w = o.bw || r * 0.3; B.revolve([[q * 0.98, -w * 0.62], [q * 1.12, -w * 0.5], [q * 1.12, -w * 0.18], [q * 1.2, 0], [q * 1.12, w * 0.18], [q * 1.12, w * 0.5], [q * 0.98, w * 0.62]], n, { open: true, angle: 40 }); B.pop(); } }
      if (o.inlay) { B.mat(o.inlay); for (const a0 of [0, Math.PI]) { const P = []; for (let i = 0; i <= 18; i++) { const u = i / 18, a = a0 + Math.sin(u * 12.5) * 0.55; P.push([Math.sin(a) * r * 1.055, z0 + L * (0.4 + 0.2 * u), Math.cos(a) * r * 1.055]); } B.sweep(P, r * 0.055, { sub: 1, n: 5 }); } }
      B.pop(); return T; };
    // a round turntable the gun stands on: r, height h, bevelled skirt, studs. m body, t trim
    T.turntable = (r, h, m, t, o = {}) => { B.mat(m); B.revolve(HD.fillet([[0, 0], [r * 1.08, 0], [r * 1.1, h * 0.3], [r * 0.98, h * 0.42], [r * 0.95, h], [0, h]], h * 0.16), HD.sides(r * S(), 20, 44), { angle: 46 }); B.mat(t); for (const y of o.rings || [0.36]) B.push().t(0, h * y, 0).torus(r * 1.03, h * 0.075).pop(); const n = o.studs ?? 14; for (let i = 0; i < n; i++) { const a = i / n * TAU, s = Math.sin(a), c = Math.cos(a); B.rivet([s * r * 0.965, h * 0.7, c * r * 0.965], [s * r * 1.2, h * 0.7, c * r * 1.2], o.sr || 0.034); } return T; };
    // a cheek plate (side of a gun carriage) in the yz plane at x: outline pts [[z, y]...], thick t, edge raised
    T.cheek = (x, pts, t, m, trim) => { const p = HD.fillet(pts, 0.09, 3, true); B.mat(m); B.push().t(x, 0, 0).ry(-H2).extrude(p, t).pop(); if (trim) { B.mat(trim); const s = Math.sign(x) || 1, c = p.reduce((a, q) => [a[0] + q[0] / p.length, a[1] + q[1] / p.length], [0, 0]); B.sweep(p.map(q => [x + s * t * 0.5, c[1] + (q[1] - c[1]) * 0.9, c[0] + (q[0] - c[0]) * 0.9]), 0.018, { loop: true, sub: 1, n: 5 }); } return T; };
    // a torch's or a brazier's fire standing at (x, y, z), h high. Not a shape: a live flame (TW.flame)
    T.fire = (x, y, z, h, m) => { TW.flame(B, [x, y - h * 0.06, z], [0, 1, 0], h * 1.45, h * 0.42, m); return T; };
    return T;
  };
  TW.own = own; TW.shapes = kitT;
  // Fire is never sculpted: a builder says where it burns, and the game draws it alive (scripts/towers/tower_fire.gd, shaders/towers/tower_fire.gdshader).
  // B: the mesh it belongs to (it moves with that mesh); p: its root, d: which way it blows, h: how long, r: how wide (half), in the current space.
  // m: a material: warm colours burn as real fire, others in that colour, the tower's glow in the tower's colour. o.lift: 0..1 how far its tip turns up to the sky (0.6)
  TW.flame = (B, p, d, h, r, m, o = {}) => { const e = B.m.elements, at = (v, w) => [0, 1, 2].map(i => e[i] * v[0] + e[4 + i] * v[1] + e[8 + i] * v[2] + e[12 + i] * w), l = Math.hypot(...d) || 1, q = at(d.map(v => v / l * h), 0), k = Math.cbrt(Math.abs(B.m.determinant())); let c = 0;
    if (Array.isArray(m) && Array.isArray(m[0])) m = m[Math.floor(m.length / 2)];
    if (m && m.slot) c = /glow|eye/.test(m.slot) ? 1 : 0; else if (m && typeof m[0] === 'string') { const n = parseInt(m[0].slice(1), 16), R = n >> 16, G = (n >> 8) & 255, L = n & 255; if (!(R > G * 1.15 && R > L * 1.5)) c = m[0]; }
    const f = v => +v.toFixed(3); (B.fires = B.fires || []).push([...at(p, 1).map(f), ...q.map(f), f(r * k), f(o.lift ?? 0.6), c]); };
  // Smoke isn't sculpted either: soft billows the game draws alive (tower_fire.gd smoke, tower_smoke.gdshader). p: its middle, r: radius, c: '#rrggbb' or a material.
  // o.k: squashed 0..1 (0.8), o.rise: it climbs that high, thins out and starts again, o.storm: lightning inside 0..1
  TW.smoke = (B, p, r, c, o = {}) => { const e = B.m.elements, k = Math.cbrt(Math.abs(B.m.determinant())), f = v => +v.toFixed(3);
    (B.smokes = B.smokes || []).push([...[0, 1, 2].map(i => f(e[i] * p[0] + e[4 + i] * p[1] + e[8 + i] * p[2] + e[12 + i])), f(r * k), o.k ?? 0.8, f((o.rise || 0) * k), o.storm || 0, Array.isArray(c) ? c[0] : c]); };
  // fixed colours (V6.2 HUMBLE) with their surfaces
  TW.H = { wood: own('#6a4326', 0.84, 0, 0, 'wood'), woodD: own('#452b18', 0.86, 0, 0, 'wood'), woodL: own('#8a6040', 0.82, 0, 0, 'wood'), end: own('#a8804e', 0.9, 0, 0, 'plain'), rope: own('#93733f', 0.95, 0, 0, 'straw'), dirt: own('#5a4630', 0.95, 0, 0, 'stone'),
    straw: own('#a08041', 0.96, 0, 0, 'straw'), strawD: own('#79592c', 0.96, 0, 0, 'straw'), stone: own('#8f897d', 0.92, 0, 0, 'stone'), stoneD: own('#6f6a61', 0.93, 0, 0, 'stone'), moss: own('#46562a', 0.97, 0, 0, 'straw'), paper: own('#efe6d2', 0.9, 0, 0.12, 'plain'), skin: own('#e8dcc0', 0.75, 0, 0, 'plain'), steel: own('#9aa0a4', 0.34, 1, 0, 'metal') };

  // ================================================================================================ assembly
  const paletteOf = (form, vow) => { const P = X.PALETTE, f = X.TOWERS[form]; return vow ? P[X.VOWS[vow].fin] || P[f.pal || f.br] : P[f.pal] || P[f.br]; };
  // slot -> its colour in this palette, linear
  const paint = (pal, br, vow) => { const o = {}, M = X.pm(pal), K = HD.towerKit(new MB(), M, vow, towerKitRaw(new MB(), X.pm(pal), vow)), F = X.TART.fins(X.pm(pal), br, vow); for (const s of SLOTS) { const m = s.startsWith('f_') ? (s === 'f_glow' ? [F.glow] : F[s.slice(2)]) : s.startsWith('m_') ? M[s.slice(2)] : K[s]; let c = X.lin(m[0]); if (['brass', 'f_trim', 'm_metal'].includes(s)) c = [c[0] * 0.8, c[1] * 0.66, c[2] * 0.85];   // old gold: V6.2's burns to lemon on round, mirrored shapes
    o[s] = c.map(v => +v.toFixed(5)); } return SLOTS.map(s => o[s]); };
  let towerKitRaw = null; TW.ready = () => { const HK = HD.towerKit; towerKitRaw = (B, M, vow) => { const t = HD.tw; HD.tw = null; try { return X.TART && window.__ks.B16.towerKit(B, M, vow); } finally { HD.tw = t; } }; void HK; };
  const old = { VP: { ...X.VP }, GART: { ...X.GART }, TP: { ...X.TP } };
  const run = (tol, gi, f) => { HD.u = 1; HD.tol = tol; HD.stats = {}; HD.tw = { gi }; HD.enable(true); MB.prototype.gem = noGem; // parts/<name>.js would go here: redesigned library parts replace V6.2's
    for (const n in TW.files) { const m = /^(VP|GART|TP)_(\w+)$/.exec(n); if (m) X[m[1]][m[2]] = (...a) => TW.files[n](TW, ...a); }
    try { return f(); } finally { HD.enable(false); HD.tw = null; for (const k in old) Object.assign(X[k], old[k]); } };
  const meshOf = (B, name, ao) => { const g = B.geometry(true); HD.bakeAO(g, { dist: ao }); const m = KX.fromGeo(g, name); return [m, g.attributes.position.count / 3]; };
  const strip = (o) => { const r = {}; for (const k in o) { if (o[k] instanceof MB) continue; r[k] = o[k]; } return r; };
  // the bases by form, and how much taller a vow's body stands (V6.2 raised the deck a little at tier 4)
  TW.bases = () => TW._bases || (TW._bases = Object.assign({}, ...Object.keys(TW.files).filter(n => n.startsWith('bases_')).map(n => TW.files[n](TW))));
  TW.SY = { A: 1.077, B: 1.07, C: 1.085 };
  TW.build = async (kind, id, opt) => {
    const T = THREE, tris = {}, fires = {}, smokes = {}, root = new T.Object3D(); root.name = id;
    const put = (B, name, to, ao = 0.7) => { if (B && B.fires) fires[name] = B.fires; if (B && B.smokes) smokes[name] = B.smokes; if (!B || !B.count()) return null; const [m, n] = meshOf(B, name, ao); tris[name] = n; to.add(m); return m; };
    const burn = () => { const m = { ...(Object.keys(fires).length ? { fires } : {}), ...(Object.keys(smokes).length ? { smokes } : {}) }; return Object.keys(m).length ? m : undefined; };
    if (kind === 'body') { const br = id[5], tier = +id[6], pal = X.PALETTE[br], B = new MB(); run(opt.tol * (tier < 3 ? 1.1 : 1.35), pal.gi, () => TW.files['body_' + br](B, X.pm(pal), tier, TW)); put(B, 'body', root, 0.9); return { glb: await KX.glb(root), tris, stats: HD.stats, meta: burn() }; }
    // a form's own base (bases_*.js), from the ground to the deck its top stands on; its vows wear it too, stretched to their height by the game
    if (kind === 'base') { const f = X.TOWERS[id], pal = paletteOf(id, null), B = new MB(); run(opt.tol * (f.tier < 3 ? 1.1 : 1.35), pal.gi, () => { const M = X.pm(pal); TW.bases()[id](TW.files._base(TW, B, M, f)); }); put(B, 'body', root, 0.9); return { glb: await KX.glb(root), tris, stats: HD.stats, meta: burn() }; }
    if (kind === 'dress') { const M = X.pm(X.PALETTE.C); HD.towerKit(new MB(), M, false, {}); let R; run(opt.tol, X.PALETTE.C.gi, () => { R = TW.files.dress(M, TW); }); for (const n in R) put(R[n], n, root, 0.4); return { glb: await KX.glb(root), tris, stats: HD.stats, meta: burn() }; }
    const vow = kind === 'vow' ? id : null, form = vow ? X.VOWS[vow].form : id, f = X.TOWERS[form], pal = paletteOf(form, vow), tier = vow ? 4 : f.tier;
    // V6.2's own tower first: where everything sits (mount, muzzles, eye, heights) is its word
    const v62 = X.buildTowerModel(form, vow), S = X.MOUNT_FIT.get(form + '|' + (vow || '')) || null, o62 = strip(v62.out);
    const group = new T.Object3D(); group.name = 'group'; group.scale.setScalar(v62.tsc); root.add(group);
    const headG = new T.Object3D(); headG.name = 'headG'; headG.position.copy(v62.headG.position); headG.scale.copy(v62.headG.scale); group.add(headG);
    const gunG = new T.Object3D(); gunG.name = 'gunG'; gunG.position.copy(v62.gunG.position); headG.add(gunG);
    const topY = v62.headG.position.y - (S ? S.dh : 0) * v62.headK * (v62.out.headLift ? 1 : 0);
    const pz = v62.out.pivotZ || 0, M = X.pm(pal), hdForm = TW.files[form]; const shared = !!vow && !!hdForm;   // a vow wears its form's redesigned meshes
    const build = (p, t, vw) => { const m = X.pm(p); HD.towerKit(new MB(), m, false, {}); const c = { M: m, head: new MB(), gun: new MB(), base: new MB(), out: { muzzles: [[0, 0, 1]], eye: [0, 1.2, -1.6], gunY: 0.8 }, tier: t, br: f.br, S, vow: vw, pal: p }; c.base.det = c.base; return c; };   // (det: tells V6.2 a square building stands here, so what rings its foot steps clear of the walls)
    const c = build(pal, tier, vow), refGi = pal.gi; let note = '';
    run(opt.tol, refGi, () => {
      if (!shared) { if (hdForm) hdForm(c, TW); else (tier <= 1 && X.HEADS_T1[form] ? X.HEADS_T1 : X.HEADS_T)[form](c); }
      else { const c0 = build(paletteOf(form, null), 3, null); hdForm(c0, TW); c.out = c0.out; c.formHead = c0.head; c.formGun = c0.gun; }
    });
    const head = c.head, gun = c.gun, extra = { base: c.base, head, gun }, mount = !opt.clear && (vow || tier < 3) ? head : new MB();   // few meshes = few draw calls
    if (vow) run(opt.tol, refGi, () => { const k = { M: c.M, base: extra.base, head: extra.head, gun: extra.gun, out: c.out, topY, br: f.br, S, pal, tier }; HD.towerKit(new MB(), k.M, true, {}); if (TW.files[vow]) TW.files[vow](k, TW); else { if (X.VOW_VIS[vow]) X.VOW_VIS[vow](k); if (X.VOW_PLUS[vow]) X.VOW_PLUS[vow](k); } });
    const out = c.out; // the gun, muzzles and eye stay where V6.2 has them
    if (S) run(opt.tol, refGi, () => (TW.files.mount)({ head: mount, out: o62, M: c.M, tier, br: f.br, vow, S, form, gunY0: o62.gunY - S.dg }, TW)); else if (f.br === 'B' && tier >= 2) run(opt.tol, refGi, () => TW.files.mount({ head: mount, out: o62, M: c.M, tier, br: 'B', vow, S: null, form, gunY0: o62.gunY }, TW));
    if (S && !hdForm && S.trims && S.trims.length) note += 'V6.2 pressed parts of this head down out of the gun\'s way (S.trims); a redesign must stay clear by itself. ';
    put(extra.base, 'base_x', group);
    put(head, shared ? 'head_x' : 'head', headG); if (mount !== head) put(mount, 'mount', headG);
    const at = (m) => { if (m) m.position.z = -pz; return m; };
    at(put(gun, shared ? 'gun_x' : 'gun', gunG));
    if (!shared) { if (out.drum) { const d = put(out.drum, 'drum', gunG); if (d) d.position.z = (out.drumZ || 0) - pz; } if (out.drumMesh) { const d = put(out.drumMesh, 'drumMesh', headG); if (d) d.position.y = out.drumY; } if (out.armMesh) { const d = put(out.armMesh, 'arm', headG); if (d) d.position.y = out.armY; } }
    if (opt.clear && S) note += TW.clearance(shared ? c.formHead : head, shared ? c.formGun : gun, mount, o62, S);
    const near = (a, b) => JSON.stringify(a) === JSON.stringify(b);
    { const m2 = (out.muzzles || []).map(m => [m[0], m[1], m[2] - pz]); if (!vow && hdForm && !near(m2.map(m => m.map(v => +v.toFixed(3))), o62.muzzles.map(m => m.map(v => +v.toFixed(3))))) note += `MUZZLES MOVED: ${JSON.stringify(m2)} but V6.2 has ${JSON.stringify(o62.muzzles)}`; }
    delete o62.mount; const wider = (v, m) => +((v - m) * (vow ? v62.tsc / 1.3176 : 1) + m).toFixed(2);   // vows are drawn larger than their form
    const meta = Object.assign(vow ? { form } : {}, { out: o62, topY: v62.topY, gunYW: v62.gunYW, palette: pal, tsc: v62.tsc, tier, headK: v62.headK, hd: { ...(FOOT[form] ? { foot: wider(FOOT[form][0], 0.2), foot_r: wider(FOOT[form][1], 0.3) } : {}), body: TW.bases()[form] ? form : f.br + tier, ...(vow && TW.bases()[form] ? { sy: TW.SY[f.br] } : {}), gi: pal.gi, paint: paint(pal, f.br, tier >= 4) } }); if (shared) meta.hd.form = form; if (pz) for (const n of ['gun', 'gun_x']) for (const q of [...fires[n] || [], ...smokes[n] || []]) q[2] = +(q[2] - pz).toFixed(3); Object.assign(meta, burn());
    return { glb: await KX.glb(root), tris, stats: HD.stats, meta, note };
  };
  // how much of the head the gun passes through on its full swing (cells of 6 cm), for the shapes as redesigned
  TW.clearance = (head, gun, mount, out, S) => { const cell = 0.06, key = (x, y, z) => Math.round(x / cell) + ',' + Math.round(y / cell) + ',' + Math.round(z / cell), occ = new Map(), P = head.P, hit = new Map(); const each = (A, f) => { for (let i = 0; i < A.length; i += 9) for (const [a, b, c] of [[1, 0, 0], [0, 1, 0], [0, 0, 1], [0.34, 0.33, 0.33], [0.5, 0.5, 0], [0, 0.5, 0.5], [0.5, 0, 0.5]]) f(A[i] * a + A[i + 3] * b + A[i + 6] * c, A[i + 1] * a + A[i + 4] * b + A[i + 7] * c, A[i + 2] * a + A[i + 5] * b + A[i + 8] * c); };
    each(P, (x, y, z) => { if (y > 0.05) occ.set(key(x, y, z), [x, y, z]); }); const pz = S.pz, Y = out.gunY; let n = 0, lo = 9, hi = -9; for (let k = 0; k <= 10; k++) { const p = lerp(-S.up, S.dn, k / 10), cs = Math.cos(p), sn = Math.sin(p); each(gun.P, (x, y, z0) => { const z = z0 - pz, yy = y * cs - z * sn, zz = y * sn + z * cs; const q = key(x, yy + Y, zz + pz); if (occ.has(q) && Math.hypot(yy, zz) > 0.16 && !hit.has(q)) { hit.set(q, p); lo = Math.min(lo, p); hi = Math.max(hi, p); n++; } }); }
    const c = [...hit.keys()].slice(0, 400).map(q => occ.get(q)), a = c.length ? [0, 1, 2].map(i => (c.reduce((s, v) => s + v[i], 0) / c.length).toFixed(2)) : []; return n ? `the gun passes through ${n} cells of its head, pitch ${lo.toFixed(2)}..${hi.toFixed(2)}, round (${a})` : 'the gun swings clear of its head'; };
})();
