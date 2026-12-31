// The ring of spikes outside the castle's outer wall (the work "Spike Ring"), one bay of it per grade: assets/castle/spikes.scn, meshes g0..g4.
// CastleView stands five or six bays side by side in each eighth of the ring. A bay is a carpenter's frame that stands on the ground by itself, clear
// of the wall's stones: a sill log at their foot, posts, braces and a rail, with five stakes fanned over the rail.
// Frame: +x along the wall, +y up, +z away from it; z = 0 is just outside the foot of the stones; W wide.
//   grade 0 hewn stakes, rope | 1 forged spearheads, iron straps | 2 a second, low row of fangs | 3 barbed, chained | 4 ward-steel in gold sockets, light in the blades
// Each grade is built three times (l = 0 near, 1, 2 far): thin blades fall to pieces in an automatic mesh reducer.
// usage: V62=~/v62.html node tools/castle/spikes.js <outDir> [--grades=0,1,2,3,4]   then: godot --headless --path . --script tools/castle/spikes_pack.gd -- --src=<outDir>
const fs = require('fs'), path = require('path'); const { open } = require('../extract/lib');
const SRC = process.env.V62 || path.join(process.env.HOME, 'v62.html'), OUT = process.argv[2], GR = ((process.argv.find(a => a.startsWith('--grades=')) || '').slice(9) || '0,1,2,3,4').split(',').map(Number);
const NAMES = ['MB', 'THREE', 'KitB', 'TOWERS', 'VOWS', 'PALETTE', 'pm', 'HEADS_T', 'HEADS_T1', 'VOW_VIS', 'VOW_PLUS', 'TART', 'VP', 'GART', 'TP', 'HUMBLE', 'MOUNT', 'MOUNT_FIT', 'mobKey', 'mobKit', 'mulberry32', 'angDiff', 'lerp', 'clamp', 'TAU', 'lin', 'mixHex', 'shade', 'vividHex', 'swingD', 'swingT', 'swingW', 'FIN', 'vAt'];

const bay = (g, l) => {   // runs in the page
  const X = window.__ksx, { MB, lerp, mulberry32, TAU } = X, TW = HD.TW, own = TW.own, B = new MB(), T = TW.shapes(B), A = TW.files.lib_arms(B, TW), W = TW.files._war(TW, B, {}), rn = mulberry32(40 + g);
  TW.CLS.lean = 10;   // wood whose grain runs up the stakes (ks_tower.gdshaderinc, KS_SPIKES)
  const w = 2.15, near = l === 0, mid = l < 2, S = Math.sin, C = Math.cos;
  const oak = g >= 4 ? '#3f1d10' : g >= 3 ? '#4a3122' : g >= 1 ? '#6b4529' : '#80573a', beam = (k = 1) => TW.dim(own(oak, g >= 4 ? 0.5 : 0.84, 0, 0, 'wood'), k), shaft = own(g >= 4 ? '#2e170e' : g >= 1 ? '#7d5434' : '#7f5836', g >= 4 ? 0.45 : 0.82, 0, 0, 'lean'), cut = own('#a5804f', 0.85, 0, 0, 'lean'), char = own('#33241b', 0.9, 0, 0, 'plain'), grain = own(g >= 4 ? '#5a2a1c' : '#b08a5c', 0.9, 0, 0, 'plain'), rope = own('#a58a58', 0.95, 0, 0, 'straw');
  const iron = own('#4b4d52', 0.42, 0.75, 0, 'metal'), black = own('#34343a', 0.4, 0.75, 0, 'metal'), gold = own('#7a5422', 0.36, 1, 0, 'metal'), strap = g >= 4 ? gold : iron;
  const steel = g >= 4 ? own('#34465a', 0.3, 0.9, 0, 'metal') : g >= 3 ? own('#525055', 0.36, 0.85, 0, 'metal') : own('#69676c', 0.36, 0.85, 0, 'metal'), edge = g >= 4 ? own('#a9d4ee', 0.24, 0.6, 0.12, 'metal') : own('#b9b9bb', 0.26, 0.9, 0.02, 'metal'), ward = own('#69c8ff', 0.4, 0, 1.5, 'plain');
  const log = (a, b, r, m, k = 0.1) => { B.mat(m); T.log(a, b, r, r * 0.94, { n: near ? 14 : mid ? 7 : 5, rough: k, end: near ? grain : null }); };
  // an iron strap round a log lying along x
  const hoop = (x, y, z, r, d = [1, 0, 0], h = 0.045, m = strap) => { if (!mid) return; A.at([x, y, z], d, () => { B.mat(m); const n = near ? 22 : 7; B.revolve([[r * 0.96, -h], [r + 0.02, -h * 0.8], [r + 0.02, h * 0.8], [r * 0.96, h]], n, { open: true, angle: 40, wear: 1 }); if (near) for (const q of [0.6, 2.7]) B.rivet([C(q) * (r + 0.02), 0, S(q) * (r + 0.02)], [C(q) * 9, 0, S(q) * 9], 0.02); }); };
  // a two-edged blade along the points P, w wide, th thick; up: which way its flat faces. Its outline swells and runs out in one curve; the edges are ground bright
  const cat = (P, t) => { const x = Math.min(0.99999, Math.max(0, t)) * (P.length - 1), i = Math.floor(x), f = x - i, q = (k) => P[Math.max(0, Math.min(P.length - 1, i + k))]; return [0, 1, 2].map(k => { const a = q(-1)[k], b = q(0)[k], c = q(1)[k], d = q(2)[k]; return 0.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f * f * f); }); };
  const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]], unit = (a) => { const q = Math.hypot(...a) || 1; return a.map(v => v / q); };
  const arc = (a, b, c, d, n = 8) => Array.from({ length: n + 1 }, (_, i) => { const t = i / n, q = 1 - t; return a.map((_, k) => q * q * q * a[k] + 3 * q * q * t * b[k] + 3 * q * t * t * c[k] + t * t * t * d[k]); });   // a round bend from a to d
  const blade = (P, wd, up, th, st, base = 0.55) => { const rows = []; for (let i = 0; i <= st; i++) { const t = i / st, p = cat(P, t), a = cat(P, t - 0.02), b = cat(P, t + 0.02), d = unit(b.map((v, k) => v - a[k])), x = unit(cross(up, d)), y = cross(d, x);
      const q = Math.max(0.002, wd * (t < 0.34 ? base + (1 - base) * S(t / 0.34 * Math.PI / 2) : Math.pow(C((t - 0.34) / 0.66 * Math.PI / 2), 0.9))), h = Math.max(0.0015, th * 0.5 * Math.pow(1 - t, 0.5)), at = (u, v) => p.map((k, j) => k + x[j] * u + y[j] * v); rows.push([at(q * 0.5, 0), at(q * 0.4, h * 0.3), at(0, h), at(-q * 0.4, h * 0.3), at(-q * 0.5, 0), at(-q * 0.4, -h * 0.3), at(0, -h), at(q * 0.4, -h * 0.3)]); }
    const c = rows[0].map(() => [0, 1, 2].map(k => rows[0].reduce((s, v) => s + v[k], 0) / 8)); B.mat(steel); B.surf([c, ...rows], { close: true, angle: 24, wear: 0.8, col: (i) => (i % 4 === 0 ? edge : null) }); };
  // ---- the frame
  const e = w / 2, px = e - 0.2, ry = 0.56, rz = 0.68;   // the rail: height, distance
  log([-e - 0.03, 0.12, 0.14], [e + 0.03, 0.12, 0.14], 0.17, beam(0.82));   // the sill, at the foot of the stones
  log([-e - 0.05, ry, rz], [e + 0.05, ry, rz], 0.125, beam(1.05));          // the rail
  for (const s of [-1, 1]) {
    log([s * px, -0.25, rz + 0.02], [s * px, g >= 1 ? 0.84 : 0.9, rz + 0.02 - 0.02], 0.115, beam(0.95), 0.12);                         // post
    if (mid) log([s * (px - 0.01), 0.1, 0.02], [s * (px - 0.01), 0.13, rz + 0.2], 0.075, beam(0.75));                                      // tie on the ground
    log([s * (px - 0.02), -0.12, rz + 0.62], [s * (px - 0.02), 0.62, rz + 0.06], 0.075, beam(0.9));                                      // strut outside, against the charge
    if (g >= 1 && mid) { A.at([s * px, 0.84, rz], [0, 1, 0], () => { B.mat(strap); B.revolve(HD.fillet([[0.125, -0.12], [0.135, 0], [0.09, 0.05], [0.035, 0.16 + 0.05 * (g >= 3)], [0, 0.26 + 0.06 * (g >= 3)]], 0.012), near ? 20 : 6, { open: true, angle: 45, wear: 1 }); }); }   // the post's iron cap, pointed
    if (g === 0) { if (mid) A.lash([s * px, ry, rz], [1, 0.1, 0], 0.15, near ? 4 : 2, near ? 0.022 : 0.044, rope); } else { hoop(s * (px - 0.19), ry, rz, 0.128); if (near) hoop(s * (px - 0.3), 0.12, 0.14, 0.17); }
  }
  // ---- the stakes: [x, how far it turns out, pitch, length, thickness]
  const fan = [[0, 0, 0.8, 1.62, 0.098], [-0.36, -0.1, 0.72, 1.22, 0.084], [0.37, 0.11, 0.73, 1.26, 0.084], [-0.7, -0.19, 0.6, 0.98, 0.076], [0.71, 0.18, 0.61, 0.94, 0.076]];
  fan.forEach(([x, yaw, pit, L, r], i) => {
    const d = [S(yaw) * C(pit), S(pit), C(yaw) * C(pit)], sd = [C(yaw), 0, -S(yaw)], up = [-S(yaw) * S(pit), C(pit), -C(yaw) * S(pit)];
    // it lies on the rail: go back from there to its butt, which rests on the sill clear of the stones
    const c = [x, ry + (0.125 + r) * C(pit), rz - (0.125 + r) * S(pit)], back = Math.min((c[1] - 0.05) / d[1], (c[2] - 0.05) / d[2]), a = c.map((v, k) => v - d[k] * back), at = (t, u = 0, v = 0) => a.map((q, k) => q + d[k] * t + up[k] * u + sd[k] * v), N = back + L * 0.42;   // N: where the head starts
    if (g === 0) { const n = near ? 9 : mid ? 7 : 5, E = back + L * 0.86, ph = rn() * 6, rows = [], P = [[0, 1.04], [back * 0.6, 1], [back + 0.1, 1.03], [N, 0.97], [N + 0.02, 0.9], [lerp(N, E, 0.45), 0.6], [lerp(N, E, 0.8), 0.27], [E, 0.02]];
      for (const [t, k] of P) rows.push(Array.from({ length: n }, (_, j) => { const q = j / n * TAU + ph, z = r * k * (1 + 0.07 * S(q * 2 + i) * (t < N)); return at(t + (t === N || t === N + 0.02 ? 0.05 * S(q * 3 + i) : 0), S(q) * z, C(q) * z); }));
      B.mat(shaft); B.surf(rows.reverse(), { close: true, open: true, angle: 26, wear: 0.8, col: (j) => { const k = 7 - Math.floor(j / n); return k >= 7 ? char : k >= 4 ? cut : null; } });
    } else {
      B.mat(shaft); B.sweep([at(0), at(back), at(N + 0.06)], [r * 1.05, r, r * 0.86], { sub: 1, n: near ? 12 : mid ? 7 : 5, caps: 'none', flip: true });
      const H = L * (g >= 3 ? 0.72 : 0.66), big = i === 0, wd = (big ? 0.23 : i < 3 ? 0.19 : 0.16) * (g >= 4 ? 1.08 : 1), f = (t, u) => at(N + t * H, u * H);
      // the socket: a flared iron sleeve with a ring at its mouth, its tongue riveted down the wood
      A.at(at(N), d, () => { const n = near ? 22 : mid ? 7 : 5; B.mat(g >= 4 ? gold : black); B.revolve(near ? [[r, -0.122], [r * 1.24, -0.118], [r * 1.35, -0.1], [r * 1.35, -0.074], [r * 1.22, -0.052], [r * 1.07, -0.036], [r * 0.99, 0.05], [r * 0.82, 0.13], [r * 0.58, 0.21], [r * 0.3, 0.3]] : [[r * 1.0, -0.12], [r * 1.34, -0.11], [r * 1.34, -0.06], [r * 1.08, -0.04], [r * 0.98, 0.06], [r * 0.62, 0.2], [r * 0.3, 0.3]], n, { open: true, angle: near ? 60 : 38, wear: 1 }); });
      // the blade: a leaf with a high spine, its edges ground bright, curling up toward the point
      const leaf = [f(0.06, 0), f(0.34, -0.012), f(0.68, 0.006), f(1.02, 0.07)]; blade(leaf, wd, up, wd * 0.42, near ? 18 : mid ? 6 : 3);
      if (g >= 4 && near) { B.mat(ward); for (const s of [1, -1]) B.sweep([0.12, 0.22, 0.32, 0.42, 0.52, 0.62, 0.72].map(t => cat(leaf, t).map((v, k) => v + up[k] * s * wd * 0.21 * Math.pow(1 - t, 0.5))), [0.012, 0.016, 0.004], { n: 4, sub: 1, wear: 0, caps: 'none', flip: true }); }
      if (g >= 3 && mid) for (const s of i < 3 ? [-1, 1] : [Math.sign(x)]) blade(arc([0.1 * H, 0, r * 0.5], [0.3 * H, 0, r + wd * 0.3], [0.2 * H, 0.01, r + wd * 1.05], [-0.14 * H, 0.03, r + wd * 0.98]).map(([t, u, v]) => at(N + t, u, s * v)), wd * 0.4, up, 0.045, near ? 16 : 5, 0.8);   // barbs, swept back in one round hook
      if (g >= 2 && near) hoop(...at(back + 0.2), r * 0.98, d, 0.03);
      if (g >= 4 && big && mid) { B.mat(gold); A.at(at(N - 0.17), d, () => B.revolve([[r * 0.9, -0.03], [r * 1.55, -0.015], [r * 1.55, 0.015], [r * 0.9, 0.03]], near ? 24 : 8, { open: true, angle: 40 })); }
    }
    // tied down where it crosses the rail
    if (mid) { const tie = c.map((v, k) => v + d[k] * 0.02); if (g < 2 || !near) A.lash(tie, d, r * 1.08, near ? 3 : 1, near ? 0.02 : 0.05, g >= 3 ? black : rope); else { A.lash(tie, d, r * 1.05, 3, 0.02, g >= 3 ? black : rope); } }
  });
  // ---- the second row: iron fangs low on the rail, at the height of a wheel or a shin
  if (g >= 2) for (const x of [-0.54, -0.19, 0.18, 0.55]) { const p = (z, y) => [x + x * 0.12 * z, ry + y, rz + z]; if (mid) { B.mat(black); B.push().t(x, ry, rz + 0.1); T.slab(0.15, 0.2, 0.09, 0.02); B.pop(); } blade(arc([0.08, -0.02], [0.3, -0.13], [0.55, -0.15], [0.74, 0.03]).map(q => p(...q)), 0.13, [1, 0, 0], 0.07, near ? 14 : mid ? 5 : 3, 0.7); }
  // ---- grade 3: a chain slung from post to post
  if (g === 3 && near) W.chain([-px, 0.42, rz + 0.17], [px, 0.42, rz + 0.17], 0.036, 0.16, iron);
  return B;
};
(async () => {
  let html = fs.readFileSync(SRC, 'utf8'); html = html.replace('window.__ks = {', `window.__ksx = { ${NAMES.join(', ')} };\nwindow.__ks = {`);
  const tmp = `/tmp/v62_spikes_${process.pid}.html`; fs.writeFileSync(tmp, html); const { b, p } = await open({ html: tmp, exporter: true }); let bad = 0;
  try {
    await p.evaluate(() => { window.requestAnimationFrame = () => 0; });
    const M = path.join(__dirname, '../models'); for (const f of ['../extract/conv.js', '../models/kit.js', '../models/tower_kit.js']) await p.addScriptTag({ path: path.join(__dirname, f) });
    for (const n of ['_guns', '_war', 'lib_arms']) await p.evaluate(([n, s]) => { HD.TW.files[n] = eval(s); }, [n, fs.readFileSync(path.join(M, 'towers', n + '.js'), 'utf8')]);
    fs.mkdirSync(OUT, { recursive: true });
    for (const g of GR) try {
      const r = await p.evaluate(async ([g, src]) => {
        const T = window.__ksx.THREE, root = new T.Object3D(), n = []; root.name = 'g' + g;
        for (const l of [0, 1, 2]) { HD.u = 1; HD.tol = [0.007, 0.014, 0.03][l]; HD.stats = {}; HD.tw = { gi: 1 }; HD.enable(true); let B; try { B = eval('(' + src + ')')(g, l); } finally { HD.enable(false); HD.tw = null; }
          const q = B.geometry(true); HD.bakeAO(q, { dist: 0.5 }); root.add(KX.fromGeo(q, 'l' + l)); n.push(q.attributes.position.count / 3); if (!l) window.ST = JSON.stringify(HD.stats); }
        return { glb: await KX.glb(root), n, st: window.ST };
      }, [g, bay.toString()]);
      fs.writeFileSync(`${OUT}/g${g}.glb`, Buffer.from(r.glb, 'base64')); console.log(`g${g}: ${r.n.join(' / ')} triangles`); if (process.argv.includes('--stats')) console.log(r.st);
    } catch (e) { bad++; console.log('FAIL', g, String(e.stack || e).slice(0, 700)); }
  } finally { await b.close(); fs.unlinkSync(tmp); }
  process.exitCode = bad ? 1 : 0;
})();
