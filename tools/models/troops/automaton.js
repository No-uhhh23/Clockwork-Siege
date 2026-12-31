// The barracks' automaton at its four grades, whatever its line carries. V6.2's buildAutomatonRig still makes the skeleton (bones, hinges, the
// props the pilot's hands animate, every weapon's numbers); only what hangs on it is new. One rig, two uses: `pilot` = the one the captain drives
// (assets/models/pilot), `acap` = the one in the squad, baked from it in its ready stance by V6.2's own acapBake (assets/models/units/acap_*).
(() => {
  const X = window.__ksx, { MB, THREE, CR, AUTO_ARMS, clamp } = X, PI = Math.PI, HEAD = { spear: 'jingasa', sword: 'kabuto', club: 'eye', mage: 'hood', gun: 'flat' };
  const LINE = { spear: 'spear', pike: 'pike', musket: 'gun', odachi: 'sword', nodachi: 'nodachi', katana: 'sword', shuriken: 'ninja', mallet: 'club', spirit: 'mage', fire: 'pyro', storm: 'storm', void: 'voidm', sniper: 'sniper', rail: 'rail', minigun: 'minigun', rocket: 'rocket', bow: 'bow' };
  const STYLE = { spear: 'acapSpear', sword: 'acapSword', club: 'acapClub', mage: 'acapMage', gun: 'acapGun' };
  const make = (base, ao) => (style, armsId, grade = 3) => {
    const g = clamp(grade | 0, 0, 3), R = base(style, armsId, grade), AR = AUTO_ARMS[armsId], M = HD.troopLook(LINE[armsId] || 'sword', { auto: true, grade: g }), PX = R.PX || {}, mage = AR.look === 'mage', head = HEAD[AR.look] || 'jingasa', H = AR.look === 'sword' && g === 0 ? 'jingasa' : head;
    if (AR.hand) { M.glow = [AR.hand, 0.4, 0, 2.6]; M.glowHot = [X.mixHex(AR.hand, '#ffffff', 0.55), 0.4, 0, 3.4]; }
    let mat = null; R.g.traverse(o => { if (o.isMesh && !mat) mat = o.material; });
    // hang a new mesh on a group in place of the old one (null: keep the group bare)
    const put = (p, fn, name) => { if (!p) return; const old = p.children.filter(o => o.isMesh); for (const o of old) { p.remove(o); o.geometry.dispose(); } if (!fn) return; const B = new MB(), T = HD.troopArms(B, M, HD.troop(B, M)); fn(B, T, T.arm); if (!B.count()) return; const geo = B.geometry(true); if (ao) HD.bakeAO(geo); const m = new THREE.Mesh(geo, mat); m.castShadow = true; if (name) m.name = name; p.add(m); };
    // a mesh beside the group's own, under a name the game looks for
    const add = (p, fn, name) => { const keep = p.children.filter(o => o.isMesh); for (const o of keep) p.remove(o); put(p, fn, name); for (const o of keep) p.add(o); };
    put(R.hips, (B, T) => { T.girdle(); B.mat(M.dark); for (const s of [-1, 1]) T.ball(s * CR.LEG_X, -0.065, 0, 0.088); if (g >= 2) T.mon([0, 0.082, 0.146], [0, 0, 1], 0.02, M.gold); });
    // the skirt's plates, each on its own hinge
    { const nP = R.skirt.length, ph = g === 0 ? 0.2 : 0.25; R.skirt.forEach((k, i) => put(k.piv, (B, T) => { const a = -2.2 + i * 4.4 / (nP - 1); B.push().ry(a).t(0, 0.01, 0.004).rx(-0.16); if (g === 0) T.flap(0.21, ph * 1.15); else T.tasset(0.142, ph * 1.08, 3, { cords: g > 1 ? 3 : 0, m: i % 2 ? [M.lac2, M.lac] : [M.lac, M.lac2] }); B.pop(); })); }
    put(R.spine, (B, T) => {
      if (mage) { T.robe(); if (g >= 1) { B.mat(M.gold); for (let i = 0; i < 11; i++) { const a = -1.5 + i * 0.3; T.ball(Math.sin(a) * 0.15, 0.36 - 0.14 * Math.cos(a), Math.cos(a) * 0.075 + 0.092, 0.0155); } } if (g >= 2) T.gorget(); if (g >= 3) T.grille(0.3, 0.9); }
      else { T.cuirass({ grille: g >= 3 ? 1.05 : 0, cords: g >= 1 ? 22 : 0, rivets: g >= 1, lames: g ? 4 : 3 }); if (g >= 1) T.gorget(); }
      if (g === 0 && !mage) { B.mat(M.cloth2); B.sweep([[0.15, 0.44, 0.09], [0.07, 0.33, 0.185], [-0.05, 0.18, 0.182], [-0.15, 0.03, 0.11]], 0.034, { flat: [1, 0.26], sub: 3, n: 8, up: [0.5, 0.5, 0.7], wear: 0 }); }
      if (g === 1 || g === 2) { if (!mage) T.mon([0, 0.325, T.tor(0.325, 0, 0.026)[2]], [0, 0, 1], g === 1 ? 0.04 : 0.05, g === 1 ? M.trim : M.gold); }
      if (g >= 3) { { const q = HD.tol; if (ao) HD.tol *= 0.12; T.gear(0, 0.405, 0.172, 0.052, 0.018, 2.2, M.gold, 9); HD.tol = q; }   // (the pilot looks down on it from close up: rounded teeth)
        T.stacks(); }
      T.key(0.3, -0.172, 0.085 + 0.02 * g, { rate: 1.6 });
    });
    R.sodes.forEach((p, i) => put(p, g === 0 ? null : (B, T) => { const s = i ? 1 : -1; B.push().t(-s * 0.045, -0.03, 0).rz(s * 0.16).s(1.02); T.sode(s, { n: g === 1 ? 2 : 4, h: g === 1 ? 0.14 : 0.23, spikes: g >= 3 && (armsId === 'nodachi' || armsId === 'mallet' || armsId === 'minigun') ? 0.12 : 0, lip: g >= 3 ? M.trim : undefined }); B.pop(); }));
    put(R.neck, (B, T) => { T.neck(); if (H === 'eye') return T.eyeHead(); if (H === 'hood') return T.hood({}); T.face({ whisk: g >= 1 ? ['#e6dcca', 0.9, 0, 0] : null, fangs: g >= 2 ? 1 : 0 });
      if (H === 'kabuto') T.kabuto({ horns: g >= 3 ? (armsId === 'nodachi' ? 1.3 : 1.05) : 0, crest: g >= 2 ? 'gear' : 'disc', oni: g >= 3 && armsId === 'nodachi' ? 0.8 : 0 }); else T.jingasa({ flat: H === 'flat' }); });
    for (const A of [R.armR, R.armL]) { put(A.up, (B, T) => { if (mage) return T.upper({ robe: true }); T.upper(); });
      if (mage && ao) {   // driven: the sleeve is a mesh of its own over a plated forearm, drawn back while he aims (CapPA._sleeves)
        put(A.fore, (B, T) => T.vambrace({ m: g === 0 ? M.lac2 : M.lac }));
        add(A.fore, (B, T) => T.sleeve([0, 0.01, 0], [0, -0.225, -0.022], 0.09, 0.14), 'PX_sleeve_' + (A.side < 0 ? 0 : 1)); }
      else put(A.fore, (B, T) => { if (mage) { B.mat(M.under); B.sweep([[0, 0, 0], [0, -0.12, 0], [0, -0.25, 0]], [0.05, 0.05, 0.036], { sub: 1, n: 9, wear: 0 }); T.sleeve([0, 0.01, 0], [0, -0.225, -0.022], 0.09, 0.14); if (g >= 2) { B.mat(M.trim); T.ring(-0.24, 0.046, 0.042, 0.008, 0, { n: 12 }); } } else T.vambrace({ m: g === 0 ? M.lac2 : M.lac }); });
      put(A.hand, (B, T) => { const o = { plate: g === 0 ? M.iron : M.lac, lite: !ao }; if (mage) T.cupHand(-A.side, o); else if (A.side > 0) T.fist(-1, o); else T.flipZ(() => T.fist(-1, o)); }); }
    for (const L of [R.legR, R.legL]) { put(L.thigh, (B, T) => T.thigh({ plate: g >= 1 && !mage })); put(L.shin, (B, T) => T.shin({ spike: g >= 3 && armsId === 'nodachi' ? 0.06 : 0 })); put(L.foot, (B, T) => { B.push().t(0, 0.0, 0); T.foot(); B.pop(); }); }
    // ---- what it carries: V6.2's lengths and grips (R.w), so the pilot's blows, aim and muzzles stay true
    put(R.weapon, mage ? null : (B, T, W) => {
      if (armsId === 'spear') { W.shaft(-1.1, 1.86, 0.027, [-1.05, -0.25, 0.3, 0.9, 1.5]); W.spear(1.86, 0.52, 0.068, { wing: 0.17 }); B.mat(M.dark); B.push().t(0, -1.1, 0).rx(PI).t(0, 0.05, 0).cone(0.03, 0.12, 9).pop(); }
      else if (armsId === 'pike') { W.shaft(-1.25, 2.98, 0.028, [-1.2, -0.2, 0.75, 1.5, 2.4]); W.spear(2.98, 0.55, 0.068, { wing: 0.23 }); }
      else if (armsId === 'nodachi') { W.hilt(-0.5, 0.09, 0.028, 0.105); W.blade(0.12, 2.0, 0.095, 0.17, 0.015, g >= 2 ? ['#ff7a34', 0.25, 0.4, 1.4] : null); }
      else if (armsId === 'katana') { W.hilt(-0.31, 0.09, 0.027, 0.08); W.blade(0.12, 1.12, 0.062, 0.11, 0.012); }
      else if (armsId === 'odachi') { W.hilt(-0.35, 0.09, 0.028, 0.09); W.blade(0.12, 1.58, 0.076, 0.13, 0.014); }
      else if (armsId === 'mallet') { W.shaft(-0.25, 1.05, 0.034, [-0.2, 0.28, 0.85]); W.mallet(1.15, 0.2, 0.46); }
      else if (armsId === 'musket') W.musket(1.26); else if (armsId === 'sniper') W.sniper(1.58); else if (armsId === 'rail') W.rail(1.34); else if (armsId === 'minigun') W.minigun(); else if (armsId === 'rocket') W.rocket(0.82);
      else if (armsId === 'bow') W.bow(PX.bow.LU, PX.bow.LL, PX.bow.bh);
    });
    put(PX.barrels, (B, T, W) => W.barrels(0.66)); put(PX.loaded, (B, T, W) => W.shell()); put(PX.held, (B, T, W) => W.star(0.15)); put(PX.quiver, (B, T) => { B.push().t(0, CR.HIP + CR.SPINE, 0); T.quiver(); B.pop(); });
    put(PX.rocketL, (B, T, W) => { B.push().t(0, 0.13, 0); W.shell({ body: true }); B.pop(); });
    put(PX.rod, (B) => { B.mat(M.wood); B.sweep([[0, -0.45, 0], [0, 0.45, 0]], 0.008, { n: 6 }); B.mat(M.trim); B.push().t(0, 0.45, 0).cyl(0.013, 0.013, 0.03, 8).pop(); });
    if (PX.arrow) { const B = new MB(), T = HD.troopArms(B, M, HD.troop(B, M)); T.arm.arrow(PX.arrowL); PX.arrow.geometry.dispose(); PX.arrow.geometry = B.geometry(true); }
    if (PX.glow) PX.glow.forEach(s => put(s, (B, T, W) => { B.push().t(T.BALL[0], T.BALL[1] + 0.06, T.BALL[2] - 0.02); W.spell({ spirit: 'spirit', fire: 'fire', storm: 'storm', void: 'void' }[armsId], 0.062); B.pop(); }));
    if (AR.fam === 'chain') for (const A of [R.armR, R.armL]) for (const s of A.fore.children.filter(o => !o.isMesh && o !== A.hand)) put(s, (B, T) => { B.mat(M.copper); for (let k = 0; k < 3; k++) T.ring(-0.02 - k * 0.032, ao ? 0.071 : 0.058, ao ? 0.071 : 0.058, 0.008, 0, ao ? { n: 30, m: 9 } : { n: 14 }); });
    if (armsId === 'shuriken') for (const s of R.g.children.filter(o => !o.isMesh && o !== R.weapon && o !== R.hips && o.children.length === 1 && o.children[0].isMesh)) put(s, (B, T, W) => { B.push().t(0.2, 0.95, 0.09).rx(-1.9).rz(0.12).s(1.05); W.kama(); B.pop(); for (let k = 0; k < 3; k++) { B.push().t(-0.1 + k * 0.1, 1.24 + k * 0.05, -0.175 - (k % 2) * 0.012); W.star(0.085); B.pop(); } });
    return R;
  };
  if (!window.__rig0) window.__rig0 = X.rig0(); const base = (...a) => { const on = HD.on; if (on) HD.enable(false); try { return window.__rig0(...a); } finally { if (on) HD.enable(true); } };
  return {
    acap(B, id) { const [k, gr] = id.slice(5).split('@'), A = AUTO_ARMS[k], ut = X.UNIT_TYPES[id], n = X.ACAP_BAKE.fail; X.setRig(make(base, false)); try { X.acapBake(B, A.look, k, gr === undefined ? 3 : +gr); } finally { X.setRig(window.__rig0); } if (X.ACAP_BAKE.fail > n) throw new Error('acapBake fell back to the old body');
      return { muzzle: ut.muzzle || null, hands: X.ACAP_BAKE.hands[id.slice(5)] }; },
    async pilot(id, src) { const [k, gr] = id.split('@'), rig = make(base, true), K = { B34: { AUTO_ARMS, buildAutomatonRig: rig } }; let tris = 0; const f = new Function('K', 'X', 'return ' + src)(K, Object.assign({}, KX)), o = f(id); o.obj.traverse(m => { if (m.isMesh && m.geometry) tris += (m.geometry.index ? m.geometry.index.count : m.geometry.attributes.position.count) / 3; }); HD.enable(false); return { glb: await KX.glb(KX.conv(o.obj)), meta: o.meta, tris: Math.round(tris) }; },
  };
})()
