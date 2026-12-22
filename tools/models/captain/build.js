// Puts one look together: V6.2's skeleton for the tier, the body, what he wears, then one skinned mesh.
(() => {
  const H = window.HERO, { THREE, capBuildK, buildCaptainModel, capLookSets, clamp } = window.__ksx, V = HD.V;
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
    try { if (opt.naked) { H.addBody(S, o, { torso: 1, legs: 1, feet: 1 }, w); H.addFace(S, o); H.addHands(S, o, null); } else H.dress(S, o, w); } finally { HD.enable(false); HD.u = u0; HD.tol = t0; }
    const geo = S.finish({ err: opt.err, rays: opt.rays });
    // his bind pose: the arms were modelled with the biceps to the front; the IK turns an arm bone's -Z that way
    const inv = S.order.map(n => { const m = new THREE.Matrix4().makeTranslation(...pos[n]); if (/^arm[RL]\.(up|fore)$/.test(n)) m.multiply(new THREE.Matrix4().makeRotationY(Math.PI)); return m.invert(); });
    const dead = []; g.traverse(q => { if (q.isMesh || q.isSkinnedMesh) { let k = q, wp = false; while (k) { if (k === p.weapon) wp = true; k = k.parent; } if (!wp) dead.push(q); } }); for (const q of dead) q.parent.remove(q);
    const sm = new THREE.SkinnedMesh(geo, old.material); sm.name = 'body'; g.add(sm); g.updateMatrixWorld(true); sm.bind(new THREE.Skeleton(Bn, inv), new THREE.Matrix4()); g.scale.copy(scale);
    const meta = Object.assign(KX.meta(p), { tiers: tier, hd: 1 }, o.meta); delete meta.hangs; delete meta.armR; delete meta.armL; delete meta.legR; delete meta.legL; delete meta.sodes; meta.skirt = (meta.skirt || []).map(k => ({ side: k.side, front: k.front })); delete meta.capeHinge;
    return { obj: KX.conv(g), meta, tris: geo.index.count / 3, cut: geo.userData.cut };
  };
})();
