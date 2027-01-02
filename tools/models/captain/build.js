// Puts one look together: V6.2's skeleton for the tier, the body, what he wears, then one skinned mesh.
(() => {
  const H = window.HERO, { THREE, capBuildK, buildCaptainModel, capLookSets, clamp } = window.__ksx, V = HD.V;
  // V6.2's first looks wore no armour at all: a leather breastplate with the first upgrade, then more iron with every step (Noah, Dec 30)
  { const A = window.__ksx.ARMOR_SETS, set = (slot, t, o) => { for (const k in A[slot][t]) delete A[slot][t][k]; Object.assign(A[slot][t], o); };
    set('armor', 0, { gi: '#a08a5e', sleeves: 0, open: 1, scarf: 1 });
    set('armor', 1, { gi: '#a08a5e', sleeves: 1, scarf: 1, bracer: '#6b4a30', do: { col: '#7a4a2a', trim: '#4a3424', lam: 0 }, sode: { col: '#7a4a2a', trim: '#4a3424', size: 0.66, n: 2 } });
    set('armor', 2, { gi: '#a08a5e', sleeves: 0, scarf: 1, bracer: '#6b4a30', do: { col: '#6b3a26', trim: '#8a9096', lam: 0 }, sode: { col: '#6d6a66', trim: '#c4923e', size: 0.76, n: 3 } });
    set('armor', 3, { gi: '#a08a5e', sleeves: 1, scarf: 1, do: { col: '#5e5a56', trim: '#3b3936', lam: 2 }, sode: { col: '#5e5a56', trim: '#c4923e', size: 0.86, n: 3 }, kote: { col: '#8a9096', trim: '#5b5a56' } });
    set('armor', 4, { gi: '#6a2620', sleeves: 1, do: { col: '#4b5058', trim: '#c4923e', lam: 2 }, sode: { col: '#4b5058', trim: '#c4923e', size: 0.9, n: 4 }, kote: { col: '#8a9096', trim: '#5b5a56' }, kusazuri: { col: '#4b5058', trim: '#c4923e' } });
    set('boots', 1, { pants: '#363a52', len: 'ankle', feet: 'sandal', shin: { kind: 'wrap', wrap: '#b8a684' } });
    set('boots', 2, { pants: '#39425f', len: 'ankle', feet: 'tabi', tabi: '#2e3448', shin: { kind: 'splint', col: '#7a4a2a', trim: '#5b5a56', n: 3, hide: 1 } });
    set('boots', 3, { pants: '#39425f', len: 'ankle', feet: 'boot', boot: '#5a3a24', shin: { kind: 'splint', col: '#8a9096', trim: '#5b5a56', n: 3 } });
    set('boots', 4, { pants: '#1c2442', len: 'ankle', feet: 'boot', boot: '#4a3426', shin: { kind: 'splint', col: '#6d7278', trim: '#c4923e', n: 4, knee: 1 } });
    set('helmet', 1, { head: 'band', band: '#b8291f', topknot: 1, plate: 1 });
    set('helmet', 2, { head: 'band', band: '#26305a', topknot: 1, plate: 2 });
    set('helmet', 3, { head: 'band', band: '#26305a', topknot: 1, jin: 1 });
    A.banner[1] = { col: '#efe4cc', mon: 'dot', k: 0.62 }; Object.assign(A.banner[2], { col: '#a3241b', k: 0.7 }); }
  H.build = (tier, opt = {}) => {
    const T = { weapon: tier, armor: tier, helmet: tier, banner: tier, boots: tier, evo: 0, melee: { key: '' } }, p = buildCaptainModel(5, { tiers: T }); KX.nameKeys(p);
    const g = p.g, L = p.look || capLookSets(T), bk = capBuildK(L, 5); let old = null; g.traverse(o => { if (o.isSkinnedMesh) old = o; });
    const Bn = old.skeleton.bones.slice(), scale = g.scale.clone(); g.scale.set(1, 1, 1); g.position.set(0, 0, 0); g.updateMatrixWorld(true);
    // new joints: a shoulder that swings without twisting; more are added by the clothes (H.extra: { name: [parent, x, y, z] in rest space })
    const byName = Object.fromEntries(Bn.map(b => [b.name, b])), pos = {}; for (const b of Bn) { const e = b.matrixWorld.elements; pos[b.name] = [e[12], e[13], e[14]]; }
    const addBone = (name, parent, at) => { const b = new THREE.Object3D(); b.name = name; const q = parent ? pos[parent] : [0, 0, 0]; b.position.set(at[0] - q[0], at[1] - q[1], at[2] - q[2]); (parent ? byName[parent] : g).add(b); byName[name] = b; pos[name] = at; Bn.push(b); };
    for (const s of ['R', 'L']) addBone(`arm${s}.sho`, 'spine', pos[`arm${s}.up`]);
    const o = H.man(L, pos, bk); o.tier = tier; o.addBone = addBone; o.meta = {};
    if (H.bones && !opt.naked) H.bones(o);
    o.b = pos; const S = new H.Skin(pos, Bn.map(b => b.name)), w = H.weigh(o), u0 = HD.u, t0 = HD.tol; HD.u = 1; HD.tol = 0.0007; HD.enable(true);
    try { if (opt.head) { H.addBody(S, o, { arms: false, helm: L.head === 'kabuto' }, w); H.addFace(S, o); S.tag('head'); H.headgear(S, o); S.tag('head'); } else if (opt.naked) { H.addBody(S, o, { torso: 1, legs: 1, feet: 1 }, w); H.addFace(S, o); H.addHands(S, o, null); } else H.dress(S, o, w); } finally { HD.enable(false); HD.u = u0; HD.tol = t0; }
    const geo = S.finish({ err: opt.err, rays: opt.rays, slots: 1 });
    // his bind pose: the arms were modelled with the biceps to the front; the IK turns an arm bone's -Z that way
    const inv = S.order.map(n => { const m = new THREE.Matrix4().makeTranslation(...pos[n]); if (/^arm[RL]\.(up|fore)$/.test(n)) m.multiply(new THREE.Matrix4().makeRotationY(Math.PI)); return m.invert(); });
    const dead = []; g.traverse(q => { if (q.isMesh || q.isSkinnedMesh) { let k = q, wp = false; while (k) { if (k === p.weapon) wp = true; k = k.parent; } if (!wp) dead.push(q); } }); for (const q of dead) q.parent.remove(q);
    const sk = new THREE.Skeleton(Bn, inv); for (const [n, q] of Object.entries(geo)) { const sm = new THREE.SkinnedMesh(q, old.material); sm.name = n; g.add(sm); g.updateMatrixWorld(true); sm.bind(sk, new THREE.Matrix4()); } g.scale.copy(scale);
    const meta = Object.assign(KX.meta(p), { tiers: tier, hd: 1 }, o.meta); delete meta.hangs; delete meta.armR; delete meta.armL; delete meta.legR; delete meta.legL; delete meta.sodes; meta.skirt = (meta.skirt || []).map(k => ({ side: k.side, front: k.front })); delete meta.capeHinge;
    return { obj: KX.conv(g), meta, tris: Object.values(geo).reduce((a, q) => a + q.index.count / 3, 0), cut: Object.entries(geo).map(([n, q]) => n + ' ' + q.index.count / 3).join(', ') };
  };
})();
