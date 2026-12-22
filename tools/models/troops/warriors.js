// The sixteen armoured warriors of the barracks (V6.2 UNIT_GEO.soldier): one body, dressed and armed by its line. Height, hip and shoulder
// pivots, gait and blow are V6.2's (legSwing 0.8 / 0.36 / 0.5, the weapon arm's strikeSwing); shots leave from data/unit_types.json's muzzle.
(() => {
  const PI = Math.PI, LOOK = {
    spear: { m: 'spear', head: 'jingasa', wp: 'spear', gren: 1 }, pike: { m: 'pike', head: 'jingasa', wp: 'pike', shield: 1 }, sword: { m: 'sword', head: 'kabuto', horns: 1, crest: 'moon', wp: 'sword' },
    nodachi: { m: 'nodachi', head: 'kabuto', horns: 1.3, crest: 'disc', oni: 0.9, spikes: 0.15, wp: 'nodachi' }, iai: { m: 'iai', head: 'amigasa', robe: 1, wp: 'iai' }, gunner: { m: 'gun', head: 'flat', bandolier: 1, wp: 'gun' },
    archer: { m: 'bow', head: 'flat', wp: 'bow', quiver: 1 }, minigun: { m: 'minigun', head: 'kabuto', horns: 0.8, hornM: 'iron', crest: 'gear', spikes: 0.12, wp: 'minigun', pack: 'drum' }, rocket: { m: 'rocket', head: 'jingasa', wp: 'rocket', pack: 'rockets' },
    sniper: { m: 'sniper', head: 'hood', goggle: 1, wp: 'sniper', cloak: 1 }, rail: { m: 'rail', head: 'kabuto', horns: 0.85, hornM: 'copper', crest: 'coil', wp: 'rail', pack: 'cell' },
    mage: { m: 'mage', head: 'hood', robe: 1, magic: 'spirit' }, pyro: { m: 'pyro', head: 'hood', robe: 1, magic: 'fire', orb: 1 }, storm: { m: 'storm', head: 'hood', robe: 1, magic: 'storm', orb: 1 }, voidm: { m: 'voidm', head: 'hood', robe: 1, magic: 'void', orb: 1 },
  };
  const build = (B, id) => {
    const X = window.__ksx, { THREE, lerp, TAU, legSwing, armSwing, strikeSwing, UNIT_STRIKE } = X, o = LOOK[id], M = HD.troopLook(o.m), T = HD.troopArms(B, M, HD.troop(B, M)), W = T.arm, V = HD.V;
    if (o.magic) M.eye = [M.mon[0], 0.4, 0, 4]; if (id === 'nodachi') M.fire = ['#ff5a1c', 0.5, 0, 3.6];
    const at = (x, y, z, k, f, ky = k) => { B.push().t(x, y, z).s(k, ky, k); f(); B.pop(); };
    // a limb part from a to b (drawn hanging L down -Y), its front toward f
    const limb = (a, b, f, L, k, fn) => { const y = V(a[0] - b[0], a[1] - b[1], a[2] - b[2]), l = y.length(); y.normalize(); const z = V(...f).addScaledVector(y, -V(...f).dot(y)).normalize(), x = V().crossVectors(y, z), m = new THREE.Matrix4().makeBasis(x, y, z); B.push().t(...a); B.m.multiply(m); B.s(k, l / L, k); fn(); B.pop(); };
    // legs
    for (const s of [-1, 1]) {
      legSwing(B, 0.8, 0.36, 0.5, s > 0); const x = s * 0.135;
      if (o.robe) { B.push().t(s * 0.105, 0.86, 0); T.hakama(0.8, 0.125, 0.185, s); B.pop(); at(x, 0.05, 0.01, 1.12, () => { B.mat(M.dark); B.push().t(0, -0.034, 0.034).box(0.1, 0.022, 0.25, 0.009).pop(); B.mat(M.cloth2); B.sculpt([{ q: [[0, -0.004, 0.036], [0.047, 0.024, 0.11], 0.024] }], { cell: 0.02 }); B.mat(M.cord); B.sweep([[-0.05, 0.004, 0.0], [0, 0.026, 0.09], [0.05, 0.004, 0.0]], 0.0085, { sub: 2, n: 5, wear: 0 }); }); }
      else { B.push().t(x, 0.8, 0).s(1.08, 0.36 / 0.43, 1.08); T.thigh(); B.pop(); B.push().t(x, 0.44, 0).s(1.1, 0.9, 1.1); T.shin({ spike: o.spikes ? 0.07 : 0 }); B.pop(); at(x, 0.053, 0, 1.12, () => T.foot()); }
      B.nospin();
    }
    // hips and trunk
    if (!o.robe) { at(0, 0.79, 0, 1.18, () => T.girdle()); for (let i = 0; i < 7; i++) { const a = -1.95 + i * 0.65; B.push().t(Math.sin(a) * 0.212, 0.868, Math.cos(a) * 0.165).ry(a).rx(-0.2); T.tasset(0.152, 0.285, 3); B.pop(); } }
    B.push().t(0, 0.87, 0).s(1.24, 1.03, 1.2); if (o.robe) { T.robe(); if (o.magic) { B.mat(M.gold); for (let i = 0; i < 13; i++) { const a = -1.9 + i / 12 * 3.8; T.ball(Math.sin(a) * 0.15, 0.36 - 0.12 * Math.cos(a) * (Math.cos(a) > 0 ? 1 : 0.4), Math.cos(a) * 0.11 + 0.055, 0.0165); } T.mon([0, 0.215, 0.175], [0, 0.1, 1], 0.03, M.gold); } } else { T.cuirass({ grille: 1 }); T.gorget(); } B.pop();
    if (o.robe && !o.magic) for (const s of [-1, 1]) at(0, 0.87, 0, 1.2, () => T.mon([s * 0.105, 0.33, 0.137], [s * 0.35, 0, 1], 0.021, M.bone));
    // neck and head
    at(0, 1.375, 0.005, 1.18, () => { T.neck(); if (o.head === 'hood') T.hood({ goggle: o.goggle }); else if (o.head === 'amigasa') T.amigasa(); else { T.face(); if (o.head === 'kabuto') T.kabuto({ horns: o.horns, hornM: M[o.hornM], crest: o.crest, oni: o.oni }); else T.jingasa({ flat: o.head === 'flat' }); } });
    // weapon and hands. hold = [grip point, haft direction]; each arm bends at the elbow to reach its grip
    const SK = UNIT_STRIKE[o.wp], blow = (s) => { if (SK) strikeSwing(B, 0.37, 1.3, 0, SK[0], SK[1], SK[2], SK[3]); };
    const mw = (x, y, z, up, yaw = 0) => { const q = new THREE.Matrix4().makeTranslation(x, y, z).multiply(new THREE.Matrix4().makeRotationY(yaw)).multiply(new THREE.Matrix4().makeRotationX(PI / 2 - up)); return { q, p: (h, z2 = 0) => V(0, h, z2).applyMatrix4(q).toArray(), d: V(0, 1, 0).transformDirection(q).toArray(), on: (f) => { B.push(); B.m.multiply(q); f(); B.pop(); } }; };
    const arm = (s, G, ax, { open, pole = [s * 0.75, -0.75, -0.55], palm = [-s, 0.1, 0.2], k = 1.12, spin, sleeve } = {}) => {
      const S = V(s * 0.315, 1.275, 0), g = V(...G), A = V(...ax).normalize(), UP = 0.325, FO = 0.285, Wr = () => { const d = S.clone().sub(g); d.addScaledVector(A, -d.dot(A)); return g.clone().addScaledVector(d.normalize(), 0.085); }, w = open ? g.clone() : Wr(); let d = w.clone().sub(S), l = d.length(); const kk = Math.max(1, l / ((UP + FO) * 0.985)), a = UP * kk, b = FO * kk; d.normalize();
      const c = (a * a - b * b + l * l) / (2 * l), h = Math.sqrt(Math.max(0, a * a - c * c)), p = V(...pole); p.addScaledVector(d, -p.dot(d)).normalize(); const E = S.clone().addScaledVector(d, c).addScaledVector(p, h);
      spin(); limb(S.toArray(), E.toArray(), [0, 0.2, 1], 0.28, 1.1, () => T.upper({ robe: sleeve })); if (!sleeve) limb(E.toArray(), w.toArray(), [s, 0, 0.4], 0.26, 1.12, () => T.vambrace());
      // the hand: haft along its x, palm toward `palm`
      const y = open ? E.clone().sub(w).normalize() : w.clone().sub(g).normalize(); let x = open ? V(1, 0, 0) : A.clone(); x.addScaledVector(y, -x.dot(y)).normalize(); let z = V().crossVectors(x, y); if (z.dot(V(...palm)) < 0) { x.negate(); z.negate(); }
      B.push(); if (open) B.t(...w.toArray()); else { const off = V().addScaledVector(y, -0.075 * k).addScaledVector(z, 0.036 * k); B.t(g.x - off.x, g.y - off.y, g.z - off.z); } B.m.multiply(new THREE.Matrix4().makeBasis(x, y, z)); B.s(k); T.fist(s * Math.sign(x.x || 1), { open }); B.pop();
      if (sleeve) T.sleeve(E.toArray(), w.toArray(), 0.098, 0.24); return { w, E }; };
    const still = () => B.nospin(), walk = (s, amp) => () => armSwing(B, 1.3, 0, amp, s < 0), sode = (s) => { B.nospin(); if (o.robe) return; B.push().t(s * 0.3, 1.31, 0).rz(s * 0.13).s(1.2, 1.12, 1.2); T.sode(s, { spikes: o.spikes }); B.pop(); };
    const fist = (s, x = 0.4, z = 0.2) => arm(s, [s * x, 0.88, z], [0, 0.35, 1], { spin: walk(s, 0.26) });
    if (o.magic) {
      for (const s of [-1, 1]) { const P = [s * 0.34, 0.95, 0.3]; arm(s, P, [1, 0, 0], { open: true, spin: walk(s, 0.34), sleeve: true, palm: [0, 1, 0.3] }); B.push().t(s * 0.345, 0.905, 0.4); W.spell(o.magic, 0.062); B.pop(); B.nospin(); }
      if (o.orb) { B.spin(0, 1.04, 0.5, 0, 1, 0, 0, 1.4); B.push().t(0, 1.04, 0.5); W.spell(o.magic, 0.098); B.pop(); B.nospin(); }
      B.mat(M.cloth2); for (const s of [-1, 1]) T.cloth([s * 0.075, 0.84, 0.178], 0.095, 0.56, M.cloth2, { out: [0, 0.1], hem: M.gold, nv: 5 });   // the stole
    } else if (o.wp === 'spear' || o.wp === 'pike') {
      const pk = o.wp === 'pike', w = mw(0.35, 0.89, 0.24, 0.25, -0.035); blow(); w.on(() => { W.shaft(pk ? -1.25 : -0.82, pk ? 3.05 : 1.88, 0.0225, pk ? [-1.2, -0.2, 0.25, 1.4, 2.2] : [-0.78, -0.2, 0.3, 1.2]); W.spear(pk ? 3.05 : 1.88, pk ? 0.52 : 0.46, pk ? 0.05 : 0.056, { wing: pk ? 0.19 : 0 }); }); arm(1, w.p(0), w.d, { spin: blow, palm: [-1, 0, 0] }); sode(1);
      if (o.shield) { arm(-1, [-0.41, 1.0, 0.27], [0, 1, 0], { spin: still, palm: [-1, 0, 0] }); T.shield(); } else fist(-1); sode(-1);
    } else if (o.wp === 'sword' || o.wp === 'nodachi' || o.wp === 'iai') {
      const N = o.wp === 'nodachi', I = o.wp === 'iai', w = N ? mw(0.4, 0.9, 0.24, 1.12, 0.12) : I ? mw(0.38, 0.86, 0.26, -0.42, -0.1) : mw(0.37, 0.89, 0.25, 0.66, -0.1); blow();
      w.on(() => { W.hilt(N ? -0.36 : -0.13, N ? 0.1 : 0.075, 0.0235, N ? 0.082 : 0.068); if (N) { W.blade(0.13, 1.62, 0.08, 0.17, 0.013, ['#ff7a34', 0.25, 0.4, 1.5]); } else W.blade(0.1, I ? 0.95 : 1.0, 0.056, 0.1, 0.0105); }); arm(1, w.p(0), w.d, { spin: blow, palm: [-1, 0, 0], sleeve: I }); sode(1); B.nospin();
      B.push().t(-0.275, 0.9, 0.2).rz(-0.12).rx(1.02); W.scabbard(N ? 0.9 : 0.98, 0.036, 0.1); B.mat(M.cord); for (const y of [-0.14, -0.2]) T.ring(y, 0.03, 0.043, 0.008, 0, { n: 10 }); B.pop();
      arm(-1, [-0.285, 0.905, 0.24], [0.1, 0.55, 0.85], { spin: still, palm: [1, 0, 0], sleeve: I }); sode(-1);
    } else if (o.wp === 'bow') {
      const G = [-0.4, 1.0, 0.44]; B.push().t(...G).rz(0.06); W.bow(0.86, 0.74, 0.17); B.mat(M.bone); B.sweep([[0, 0.86, -0.17], [0, 0, -0.18], [0, -0.74, -0.17]], 0.0045, { sub: 1, n: 4, wear: 0 }); B.pop(); arm(-1, G, [0, 1, 0], { spin: still, palm: [0.3, 0, 1] }); sode(-1);
      const w = mw(0.38, 0.9, 0.3, -0.5, -0.35); walk(1, 0.12)(); w.on(() => { B.push().t(0, -0.16, 0).rx(PI / 2); W.arrow(0.78); B.pop(); }); arm(1, w.p(0), w.d, { spin: walk(1, 0.12), palm: [-1, 0, 0] }); sode(1);
    } else if (o.wp === 'rocket') {
      const w = mw(0.345, 1.27, 0.3, 0); w.on(() => { W.rocket(0.6); B.push().t(0, 0.615, -0.17); W.shell(); B.pop(); }); arm(1, w.p(-0.015, 0.01), [0, 1, 0.25], { spin: still, palm: [-1, 0, 0], pole: [0.6, -1, 0.1] }); fist(-1, 0.4, 0.24); sode(-1);
      B.push().t(0.35, 1.25, 0).rz(0.2).s(1.1, 0.9, 1.1); T.sode(1, { n: 3, h: 0.18 }); B.pop();
    } else {   // long guns and the rotary gun, both hands on them
      const mg = o.wp === 'minigun', w = mg ? mw(0.25, 0.955, 0.24, 0, -0.03) : mw(0.17, 1.085, 0.27, 0.02, -0.03);
      if (mg) { w.on(() => { W.minigun(); }); B.spin(...w.p(0.4, -0.045), ...w.d, 0, 5); w.on(() => { B.push().t(0, 0.4, -0.045); W.barrels(0.48); B.pop(); }); B.nospin(); arm(1, w.p(-0.085, 0.03), [1, 0, 0.1], { spin: still, palm: [0, 0, 1] }); arm(-1, w.p(0.13, -0.168), w.d, { spin: still, palm: [0, -1, 0.3], pole: [-0.8, -0.4, 0.2] }); }
      else { w.on(() => W[o.wp === 'gun' ? 'musket' : o.wp](o.wp === 'gun' ? 0.98 : o.wp === 'sniper' ? 1.27 : 1.1)); arm(1, w.p(-0.045, 0.014), w.d, { spin: still, palm: [-1, 0, 0] }); arm(-1, w.p(0.2, 0.0), w.d, { spin: still, palm: [0.4, 1, 0], pole: [-0.5, -1, 0.1] }); }
      sode(1); sode(-1);
    }
    B.nospin();
    // on the back: the clan's war banner, a turning key, the line's pack
    T.banner(o.quiver ? -0.1 : 0.06, 1.0, -0.265, 1.36, 0.3, 0.66, { band: o.robe });
    if (!o.pack) { const y = 1.12; T.key(y, o.robe ? -0.165 : -0.185, 0.105); }
    if (o.quiver) at(0, 0.87, 0, 1.12, () => T.quiver());
    if (o.pack) T.pack(o.pack);
    if (o.bandolier) { B.mat(M.leather); const p = (t) => { const a = lerp(-0.95, 0.9, t), q = T.tor(lerp(0.4, 0.05, t), a, 0.03); return [q[0] * 1.24, 0.87 + q[1] * 1.03, q[2] * 1.2]; }; B.sweep([p(0), p(0.25), p(0.5), p(0.75), p(1)], 0.031, { flat: [1, 0.26], sub: 2, n: 7, up: [0.5, 0.6, 0.6], wear: 0 }); for (let i = 0; i < 8; i++) { const q = p(0.08 + i * 0.12); B.push().t(q[0], q[1], q[2] + 0.014).rz(-0.62); B.mat(M.copper); B.revolve([[0, -0.034], [0.0135, -0.034], [0.0135, 0.016], [0.008, 0.03], [0, 0.036]], 8); B.pop(); }
      B.push().t(-0.265, 0.84, 0.12).rz(0.7).rx(0.3); B.mat(M.bone); B.sweep([[0, 0.11, 0], [0.02, 0.04, 0], [0.01, -0.06, 0], [-0.05, -0.15, 0]], [0.05, 0.046, 0.03, 0.013], { sub: 2, n: 10, wear: 0.4 }); B.mat(M.gold); T.ball(0, 0.125, 0, 0.044, 1, 0.5, 1); B.pop(); }
    if (o.cloak) { B.mat(M.cloth); B.sheet(9, 6, (u, v) => { const a = PI + (u - 0.5) * 2.7, r = 1 + 0.35 * v + 0.05 * Math.sin(u * 24) * v; return [Math.sin(a) * 0.27 * r, 1.36 - v * 0.92 - 0.05 * (Math.round(u * 9) % 2) * (v > 0.9 ? 1 : 0), Math.cos(a) * 0.2 * r - 0.03 - 0.06 * v]; }, { col: (i) => (i * 7 % 5 === 0 ? M.cloth2 : null) }); }
  };
  // gear only the warriors carry
  const base = HD.troopArms; HD.troopArms = (B, M, T0) => { const T = base(B, M, T0), W = T.arm, TAU = Math.PI * 2;
    // the pike wall's great wooden shield: planks, iron bands, the clan's crest
    T.shield = () => { B.push().t(-0.5, 0.98, 0.3).ry(-0.32 - Math.PI / 2); const w = 0.56, h = 1.0, z = (x) => 0.05 - x * x * 0.55; for (let i = 0; i < 5; i++) { const x0 = (i / 5 - 0.5) * w + 0.004, x1 = ((i + 1) / 5 - 0.5) * w - 0.004, top = h / 2 - Math.abs(i - 2) * 0.035; B.mat(i % 2 ? ['#7a5230', 0.8, 0, 0] : ['#69452a', 0.82, 0, 0]); B.push().t((x0 + x1) / 2, (top - h / 2) / 2, z((x0 + x1) / 2)).ry((x0 + x1) * 0.55).box(x1 - x0 + 0.006, top + h / 2, 0.03, 0.009).pop(); }
      for (const y of [-0.36, 0.3]) { B.mat(M.iron); T.plate((u, v) => { const x = (u - 0.5) * (w + 0.02); return [x, y + (0.5 - v) * 0.075, z(x) + 0.016]; }, 8, 1, 0.012, { c: [0, y, -1] }); B.mat(M.trim); for (let i = 0; i < 6; i++) { const x = (i / 5 - 0.5) * w * 0.92; B.rivet([x, y, z(x) + 0.026], [x, y, 1], 0.014); } }
      B.mat(M.bone); B.push().t(0, -0.02, z(0) + 0.008).rx(Math.PI / 2); B.revolve([[0.155, -0.008], [0.155, 0.012], [0.14, 0.017], [0, 0.021]], 26, { open: true }); B.pop(); T.mon([0, -0.02, z(0) + 0.03], [0, 0, 1], 0.105, ['#3f5a2c', 0.7, 0, 0]); B.mat(M.dark); B.sweep([[0, 0.12, -0.0], [0, 0.08, -0.035], [0, -0.04, -0.035], [0, -0.08, 0]], 0.014, { sub: 1, n: 6 }); B.pop(); return T; };
    T.pack = (k) => {
      if (k === 'drum') { B.push().t(0, 1.12, -0.285).rz(Math.PI / 2); B.mat(M.gun); B.revolve(HD.fillet([[0, -0.17], [0.175, -0.17], [0.19, -0.15], [0.19, 0.15], [0.175, 0.17], [0, 0.17]], 0.02, 1), 24); B.mat(M.trim); for (const y of [-0.12, 0.12]) T.ring(y, 0.194, 0.194, 0.014, 0, { n: 24 }); B.mat(M.dark); for (const s of [-1, 1]) { B.push().t(0, s * 0.172, 0); B.torus(0.11, 0.011); B.pop(); } B.pop();
        for (const s of [1]) T.gear(s * 0.0, 1.12, -0.48, 0.075, 0.025, 2, M.gold, 10); const P = [[0.12, 1.0, -0.2], [0.3, 0.92, -0.1], [0.38, 0.88, 0.1], [0.37, 0.93, 0.32]]; for (let i = 0; i < 13; i++) { const t = i / 12 * 3, q = Math.min(2, Math.floor(t)), f = t - q, a = P[q], b = P[q + 1]; B.mat(M.gold); B.push().t(a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f).rx(0.4); B.revolve([[0, -0.045], [0.0145, -0.045], [0.0145, 0.02], [0.005, 0.044], [0, 0.046]], 7); B.pop(); } }
      else if (k === 'rockets') { B.mat(M.leather); B.push().t(0, 1.02, -0.27).box(0.32, 0.3, 0.15, 0.035).pop(); B.mat(M.trim); for (const y of [0.92, 1.1]) B.push().t(0, y, -0.27).box(0.335, 0.024, 0.165, 0.008).pop(); for (const [x, z, h] of [[-0.09, -0.27, 0], [0.09, -0.27, 0.03], [0, -0.3, 0.09]]) { B.push().t(x, 1.27 + h, z).s(1.05); W.shell({ body: true }); B.pop(); } }
      else { B.mat(M.gun); B.push().t(0, 1.1, -0.27).box(0.34, 0.42, 0.13, 0.035).pop(); B.mat(M.trim); for (const y of [0.92, 1.28]) B.push().t(0, y, -0.27).box(0.355, 0.03, 0.145, 0.01).pop(); for (let i = 0; i < 3; i++) { const x = (i - 1) * 0.095; B.mat(M.glow); B.sweep([[x, 0.97, -0.335], [x, 1.23, -0.335]], 0.021, { n: 8 }); B.mat(M.copper); for (const y of [0.985, 1.1, 1.215]) { B.push().t(x, y, -0.335).torus(0.0255, 0.0075).pop(); } } for (const s of [-1, 1]) { B.mat(M.copper); B.sweep([[s * 0.12, 1.31, -0.27], [s * 0.15, 1.42, -0.27], [s * 0.1, 1.5, -0.27]], 0.012, { sub: 3, n: 6 }); B.mat(M.glow); T.ball(s * 0.1, 1.51, -0.27, 0.026); } B.mat(M.copper); B.sweep([[0.17, 1.0, -0.26], [0.34, 0.92, -0.08], [0.32, 0.97, 0.2], [0.2, 1.06, 0.36]], 0.015, { sub: 3, n: 6 }); }
      return T; };
    return T; };
  const out = {}; for (const k in LOOK) out[k] = (B) => build(B, k); return out;
})()
