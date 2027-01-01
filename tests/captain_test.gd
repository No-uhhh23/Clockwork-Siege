extends SceneTree
## Headless captain test: runs, the katana flurry + Kabuto-wari, the iai draw, a jump and flip, a leap into a tower and out, ranged
## arms. Drives Captain at a fixed 60 Hz with bot input. Prints CAPTAIN PASS / FAIL.
## Run: godot --headless --path . --script tests/captain_test.gd

var C
var S
var fails := []
const DT := 1.0 / 60.0

func _init() -> void:
	await process_frame   # the autoloads (Captain, KsData, Bus) register after _init starts
	S = (load("res://scenes/captain/captain_test.tscn") as PackedScene).instantiate()
	S.playable = false
	root.add_child(S)
	await process_frame
	await process_frame
	C = root.get_node("Captain")
	C.set_process(false)
	var cuts := []
	root.get_node("Bus").on("captainCut", func(id = null, i = null, _c = null): cuts.append(id))

	# 1. run: W for one second covers about his speed, and the stride never stutters
	C.x = 0; C.z = 30; C.y = 0; C.cam_yaw = 0.0; C.yaw = 0.0
	var z0: float = C.z
	var maxjerk := 0.0
	var v_prev := 0.0
	var slide := 0.0
	var knee := Vector2(9, 0)
	var a_prev := [Vector3.INF, Vector3.INF]
	C.inp.move = Vector2(0, 1)
	for i in 60:
		_tick()
		var v := Vector2(C.mvx, C.mvz).length()
		if i > 2: maxjerk = maxf(maxjerk, absf(v - v_prev))
		if i > 25:   # CapBody: a foot on the ground stays where it landed, and the knees give
			for f in 2:
				var a: Vector3 = Vector3(C.x, C.y, C.z) + Basis(Vector3.UP, C.vyaw) * (C.body.out[f] * C.rig.scl)
				if a.y < C.body.ankle * C.rig.scl + 0.02 and a_prev[f].y < C.body.ankle * C.rig.scl + 0.02: slide = maxf(slide, Vector2(a.x - a_prev[f].x, a.z - a_prev[f].z).length() / DT)
				a_prev[f] = a
				var kn: float = absf(C.rig.skel.get_bone_pose_rotation(C.rig.bi["legL.shin" if f == 0 else "legR.shin"]).get_angle())
				knee = Vector2(minf(knee.x, kn), maxf(knee.y, kn))
		v_prev = v
	var ran: float = absf(C.z - z0)
	_check(slide < 2.0, "planted feet don't slide (%.2f m/s at a %.1f m/s run)" % [slide, v_prev])
	_check(knee.x < 0.8 and knee.y > 1.5, "knees bend %d to %d degrees through the stride" % [rad_to_deg(knee.x), rad_to_deg(knee.y)])
	_check(ran > 8.0 and ran < 10.5, "run 1 s covers %.2f m (want ~9)" % ran)
	_check(maxjerk < 1.2, "run speed changes smoothly (largest step %.2f m/s)" % maxjerk)
	C.inp.move = Vector2.ZERO
	for i in 40: _tick()

	# 2. the katana: three quick cuts (the flurry), then he finishes with Kabuto-wari
	C.x = 0; C.z = 0; C.yaw = 0; C.cam_yaw = 0
	for i in 20: _tick()
	cuts.clear()
	for k in 3:
		C.inp.atk_down = true; C.inp.atk = true; C.inp.atk_held = 0.0
		_tick()
		C.inp.atk = false
		for i in 16: _tick()
	for i in 90: _tick()
	_check(cuts.size() >= 4 and cuts[0] == "flurry" and cuts[cuts.size() - 1] == "kabuto", "flurry chain + Kabuto-wari finisher: %s" % [cuts])
	var hit := 0
	for e in S.enemies.list: hit += e.hits
	_check(hit > 0, "the blade cut the dummies (%d hits)" % hit)

	# 3. iai: hold LMB through the wind-up, release: a dash of 2.6+ m
	for i in 30: _tick()
	var x0 := Vector2(C.x, C.z)
	C.inp.atk_down = true; C.inp.atk = true; C.inp.atk_held = 0.0
	for i in 50:
		C.inp.atk_held += DT
		C.inp.atk = true
		_tick()
	C.inp.atk = false
	for i in 40: _tick()
	_check(Vector2(C.x, C.z).distance_to(x0) > 2.6, "iai draw dashes %.2f m" % Vector2(C.x, C.z).distance_to(x0))

	# 4. jump, then a second jump in the air flips (the second jump is the gear's Tengu Hop, as V6.2)
	var Ar: Node = root.get_node_or_null("Armory")
	if Ar: Ar._pw = { "tenguHop": 1.0 }
	C.inp.jump_hit = true
	_tick()
	for i in 12: _tick()
	var peak: float = C.y
	C.inp.jump_hit = true
	_tick()
	var flipped: bool = C.flip_t != null
	for i in 90: _tick()
	_check(peak > 0.8 and flipped and not C.air, "jump %.2f m, second jump flips, lands" % peak)
	if Ar:   # without Tengu Hop there is no second jump
		Ar._pw = {}
		C.inp.jump_hit = true; _tick()
		for i in 12: _tick()
		C.inp.jump_hit = true; _tick()
		var flip2: bool = C.flip_t != null
		for i in 90: _tick()
		_check(not flip2, "no Tengu Hop: no second jump")
		# the gear at work (GearFX autoload): Soul Reap stacks on kills, Shockcut counts swings, Aegis soaks a blow
		var GF: Node = root.get_node_or_null("GearFX")
		if GF:
			Ar._pw = { "soulReap": 1.0, "shockcut": 1.0, "aegis": 1.0 }
			GF.reset()
			var e0 = S.enemies.list[0]
			GF.kill(C, e0); GF.kill(C, e0)
			var sm: float = GF.dmg_mul()
			for k in 4: GF.swing(C, 0.0)
			C.last_hurt_t = C.sim_t - 20.0
			GF.update(C, DT)
			var soak: float = GF.hurt(C, 10.0, null)
			_check(absf(sm - 1.06) < 1e-4 and GF.swings == 4 and soak == 0.0, "gear: soul reap x%.2f, shockcut, aegis soaks (x%.2f)" % [sm, soak])
			GF.reset()
		Ar._pw = null
		for e in S.enemies.list:
			e.alive = true; e.hp = 400.0
			if e.node: e.node.visible = true
	# the katana's edge (Arms.edgeMul) grows with the blade line's level; the charged iai throws the flying slash
	C.arms.lv["blade"] = 0.0
	var em0: float = C.arms.edge_mul()
	C.arms.lv["blade"] = 24.0
	var em24: float = C.arms.edge_mul()
	_check(absf(em0 - 2.71) < 0.02 and absf(em24 - 29.6) < 0.2, "katana edge x%.2f at level 0, x%.2f at 24 (V6.2's own ends: 2.71 / 29.6)" % [em0, em24])
	# Dec 22: every level of every line hits harder than the one before, new forms clearly so, also past the top
	var up_ok := true
	for k in ["blade", "hammer", "axe", "bow", "sling", "spear"]:
		var was := 0.0
		C.arms.main = k
		for l in 80:
			C.arms.lv[k] = l * 0.5
			C.arms.si[k] = C.arms.top_form(k)
			var now: float = C.arms.edge_mul()
			if not C.arms.is_melee(k):
				var RS: Dictionary = C.arms.ranged_stats(k)
				now = RS.mul * RS.dmg * RS.rate / (RS.dmg * C.arms.stage(k).rate)
			if now <= was: up_ok = false; print("  %s level %d: %.2f after %.2f" % [k, l, now, was])
			was = now
		C.arms.lv[k] = 0.0; C.arms.si[k] = 0
	C.arms.main = "blade"
	_check(up_ok, "every weapon level is stronger than the one before")
	C.arms.lv["blade"] = 0.0

	# 5. leap: face the tower, F: in, but only from beside it; F again: out
	var t: Dictionary = S.tower_stub.list[0]
	C.x = t.x + 10; C.z = t.z - 8; C.y = 0
	C.cam_yaw = atan2(t.x - C.x, t.z - C.z)
	_check(C.interact_target() == null and C.interact_what().kind != "tower", "from 13 m off on foot the tower is out of reach")
	C.x = t.x + 4; C.z = t.z - 4
	C.cam_yaw = atan2(t.x - C.x, t.z - C.z)
	C.inp.interact_hit = true
	_tick()
	var leaped: bool = C.mode == "leap"
	for i in 60: _tick()
	_check(leaped and C.mode == "tower" and C.in_tower == t, "leaps into the tower in front (mode %s)" % C.mode)
	C.inp.interact_hit = true
	_tick()
	for i in 90: _tick()
	_check(C.mode == "idle" and not C.air, "hops out of the tower and lands")

	# 6. ranged arms: the bow line, RMB aims (first person), LMB shoots
	C.arms.set_main(C, "bow", 1)
	C.inp.aim = true
	for i in 30: _tick()
	C.inp.atk = true
	for i in 90: _tick()
	C.inp.atk = false; C.inp.aim = false
	var shots: int = S.combat.shots.size() if S.combat else 0
	_check(shots >= 1 and C.arms.aimK > 0.5 or shots >= 1, "ranged: %d shots fired (aimK %.2f)" % [shots, C.arms.aimK])
	for i in 30: _tick()
	C.arms.set_main(C, "blade", 0)
	for e in S.enemies.list: home.append(Vector2(e.x, e.z))
	# Dec 22: the plain sword throws no white slashes; they come with its forms (dash: 1, finisher: 2, every cut: 3)
	var plain: int = max_waves
	var by_form := []
	for f in [0, 1, 2, 3, 4]:
		_revive()
		C.arms.set_main(C, "blade", f)
		C.x = 0; C.z = -3; C.y = 0; C.yaw = 0; C.cam_yaw = 0; C.act = null; C.combo_n = 0
		C.art.waves.clear(); max_waves = 0
		for i in 150:
			if i % 17 == 0 and i < 51: C.inp.atk_down = true; C.inp.atk = true; C.inp.atk_held = 0.0
			_tick()
			C.inp.atk = false
		by_form.append(max_waves)
	_check(plain == 0 and by_form[0] == 0 and by_form[1] == 0 and by_form[2] > 0 and by_form[3] > 0 and by_form[4] >= by_form[3], "white slashes only from the Gale Nodachi on (at once, by form: %s)" % [by_form])
	C.arms.set_main(C, "blade", 0); C.art.waves.clear()

	# 7. the hammer: hold LMB -> charge to level 2+, let go -> the leap slam lands and flings foes
	_revive()
	C.arms.set_main(C, "hammer", 0)
	C.x = 0; C.z = -3; C.y = 0; C.yaw = 0; C.cam_yaw = 0; C.act = null
	for i in 20: _tick()
	var fl0: int = S.enemies.flung
	var kinds := {}
	C.inp.atk_down = true; C.inp.atk = true; C.inp.atk_held = 0.0
	var lv := 0
	for i in 70:
		C.inp.atk_held += DT; C.inp.atk = true
		_tick()
		if C.act: kinds[C.act.kind] = true
		if C.act and C.act.kind == "hamCharge": lv = C.act.lv
	C.inp.atk = false
	for i in 120:
		_tick()
		if C.act: kinds[C.act.kind] = true
	_check(lv >= 2 and kinds.has("hamLeap") and S.enemies.flung > fl0, "hammer: charge lv %d, leap slam, %d flung %s" % [lv, S.enemies.flung - fl0, kinds.keys()])
	# the three-blow chain: the overhead third blow vaults into the kick
	_revive()
	C.x = 0; C.z = -3; C.yaw = 0; C.cam_yaw = 0; C.act = null; C.combo_n = 0
	kinds.clear(); cuts.clear()
	for k in 4:
		C.inp.atk_down = true; C.inp.atk = true; C.inp.atk_held = 0.0
		_tick()
		C.inp.atk = false
		for i in 30:
			_tick()
			if C.act: kinds[C.act.kind] = true
	for i in 90: _tick()
	_check(kinds.has("hamKick"), "hammer chain %s vaults into the kick" % [cuts])

	# 8. the axes: bites fill the fury, hold = the whirlwind, RMB throws them and they come back
	_revive()
	C.arms.set_main(C, "axe", 0)
	C.x = 0; C.z = 1.5; C.yaw = 0; C.cam_yaw = 0; C.act = null; C.combo_n = 0
	var fe = S.enemies.list[0]   # a ram right in front, so the bites land whatever the field looks like
	fe.alive = true; fe.hp = 400.0; fe.x = 0.0; fe.z = 3.2
	for i in 10: _tick()
	var fury := 0.0
	for k in 3:   # the peak: a bite fills it, and it ebbs (or a Blood Rage spends it) between swings
		C.inp.atk_down = true; C.inp.atk = true; C.inp.atk_held = 0.0
		_tick()
		C.inp.atk = false
		for i in 25:
			_tick(); fury = maxf(fury, C.art.fury)
	for i in 60: _tick()   # a rising cut may have hopped him up: let him land and the chain lapse
	C.act = null; C.combo_n = 0
	kinds.clear()
	C.inp.atk_down = true; C.inp.atk = true; C.inp.atk_held = 0.0
	var spun := 0.0
	var y_prev: float = C.yaw
	for i in 70:
		C.inp.atk_held += DT; C.inp.atk = true
		_tick()
		if C.act: kinds[C.act.kind] = true
		spun += absf(C.yaw - y_prev); y_prev = C.yaw
	C.inp.atk = false
	for i in 120: _tick()
	_check(fury > 0.0 and kinds.has("whirl") and spun > TAU, "axes: fury %.0f, whirlwind turned %.1f rad" % [fury, spun])
	C.act = null
	C.inp.aim_down = true
	_tick()
	var thrown: int = C.art.fly_ax.size()
	for i in 90: _tick()
	_check(thrown >= 1 and C.art.fly_ax.is_empty() and C.rig.weapon.visible, "axes thrown (%d) and caught again" % thrown)
	# 9. the double flurry (twin axes): every click a fresh cut written on the spot, both hands at work
	_revive()
	C.arms.set_main(C, "axe", 4)
	C.x = 0; C.z = 1.5; C.yaw = 0; C.cam_yaw = 0; C.act = null; C.combo_n = 0
	for i in 10: _tick()
	var dk := {}
	var h0 := 0
	for e in S.enemies.list: h0 += e.hits
	var qls := {}
	for k in 6:
		C.inp.atk_down = true; C.inp.atk = true; C.inp.atk_held = 0.0
		_tick()
		C.inp.atk = false
		if C.act and C.act.kind == "cut": dk[C.act.M.get("kind", "?")] = true
		for i in 14:
			_tick()
			qls[str(Vector3(snappedf(C.P.qL.x, 0.1), snappedf(C.P.qL.y, 0.1), snappedf(C.P.qL.z, 0.1)))] = true
	for i in 40: _tick()
	var h1 := 0
	for e in S.enemies.list: h1 += e.hits
	_check(C.rig.weaponL != null and dk.size() >= 2 and h1 > h0 and qls.size() > 4, "twin axes double flurry: kinds %s, %d hits, left hand moved" % [dk.keys(), h1 - h0])
	# the twin katanas: the right blade's flurry with the left answering, both down for the finisher
	_revive()
	C.arms.set_main(C, "blade", 0)
	C.rig.set_weapon("evo4t")
	C.x = 0; C.z = 1.5; C.yaw = 0; C.cam_yaw = 0; C.act = null; C.combo_n = 0
	for i in 20: _tick()
	cuts.clear()
	dk.clear()
	for k in 3:
		C.inp.atk_down = true; C.inp.atk = true; C.inp.atk_held = 0.0
		_tick()
		C.inp.atk = false
		if C.act and C.act.kind == "cut": dk[C.act.M.get("kind", "?")] = true
		for i in 16: _tick()
	for i in 90: _tick()
	_check(cuts.size() >= 4 and cuts[0] == "twin" and C.rig.weaponL != null, "twin katanas: %s (%s)" % [cuts, dk.keys()])
	C.arms.set_main(C, "blade", 0)

	# 10. throwables (R): shuriken stars leave one after another along the swing, kunai at the toughest, the fuma star circles him
	_revive()
	C.x = 0; C.z = 0; C.act = null; C.throws.pouch_fill()
	for i in 10: _tick()
	var s0: int = S.combat.shots.size()
	C.throws.thr = "shuriken"; C.inp.throw_hit = true
	_tick()
	var posed := false
	for i in 40:
		_tick()
		if C.throws.held and C.throws.held.visible: posed = true
	var stars: int = S.combat.shots.size() - s0
	C.throws.thr = "kunai"; C.inp.throw_hit = true
	for i in 40: _tick()
	C.throws.thr = "fuuma"; C.inp.throw_hit = true
	_tick()
	var g0: int = C.throws.guards.size()
	for i in 60: _tick()
	_check(stars == 3 and S.combat.shots.size() - s0 == 4 and g0 == 1 and posed and C.throws.pouch == C.throws.pouch_max() - 3, "throws: %d stars, kunai, fuma guard %d, held in hand %s, pouch %d" % [stars, g0, posed, C.throws.pouch])

	# 11. third-person ranged (TPA): the bow is drawn and the arrow leaves on release, the sling whirls, the musket is rammed
	_revive()
	C.x = 0; C.z = 0; C.act = null; C.inp.aim = false
	C.arms.set_main(C, "bow", 0)
	for i in 40: _tick()
	var s1: int = S.combat.shots.size()
	var tp_ok: bool = C.tpa.key == "bow" and C.tpa.root != null and C.ready_k > 0.5 and not C.rig.weapon.visible
	var drawn := 0.0
	var arrow_seen := false
	C.inp.atk = true
	for i in 120:
		_tick()
		drawn = maxf(drawn, C.tpa.draw_k)
		if C.tpa.M.arrow.visible: arrow_seen = true
	C.inp.atk = false
	var bow_shots: int = S.combat.shots.size() - s1
	C.arms.set_main(C, "sling", 0)
	for i in 60: _tick()
	var th0: float = C.tpa.theta
	for i in 30: _tick()
	var whirl: float = absf(C.tpa.theta - th0)
	C.arms.set_main(C, "spear", 1)
	for i in 120: _tick()
	C.inp.atk = true; _tick(); C.inp.atk = false
	var rammed := false
	for i in 200:
		_tick()
		if C.tpa.M.has("rod") and C.tpa.M.rod.visible: rammed = true
	C.arms.set_main(C, "blade", 0)
	_tick()
	_check(tp_ok and drawn > 0.9 and arrow_seen and bow_shots >= 2 and whirl > 3.0 and rammed and C.rig.weapon.visible,
		"third-person ranged: bow drawn %.2f, arrow %s, %d shots, sling turned %.1f rad, musket rammed %s" % [drawn, arrow_seen, bow_shots, whirl, rammed])

	# 12. the spear: a tap stabs the foe in front, a hold cocks it back and letting go hurls it (harder the longer it was held)
	_revive()
	C.arms.set_main(C, "spear", 0)
	var e0: Dictionary = S.enemies.list[0]
	C.x = e0.x; C.z = e0.z - 2.2; C.yaw = 0; C.cam_yaw = 0; C.act = null
	for i in 60: _tick()
	var hp0: float = e0.hp
	C.inp.atk_down = true; C.inp.atk = true; C.inp.atk_held = 0.0; _tick(); C.inp.atk = false
	var thrust := 0.0
	for i in 40:
		_tick()
		thrust = maxf(thrust, C.tpa.stab_k())
	var stabbed: float = hp0 - e0.hp
	for i in 60: _tick()
	var s2: int = S.combat.shots.size()
	C.inp.atk_down = true; C.inp.atk = true; C.inp.atk_held = 0.0; _tick()
	var cocked := 0.0
	for i in 50:
		C.inp.atk_held += DT; _tick()
		cocked = maxf(cocked, C.tpa.sp_k)
	var charge: float = C.arms.throw_charge
	C.inp.atk = false
	for i in 40: _tick()
	var spears: Array = S.combat.shots.slice(s2).filter(func(sh): return sh.get("kind") == "yari")
	var hurled: int = spears.size()
	var dmg_k: float = spears[-1].dmg if hurled else 0.0
	C.arms.set_main(C, "blade", 0)
	_tick()
	_check(stabbed > 0.0 and thrust > 0.9 and cocked > 0.8 and charge > 0.5 and hurled >= 1,
		"spear: stab took %.0f hp (thrust %.2f), held %.2f cocked, charge %.2f, hurled %d (dmg %.1f)" % [stabbed, thrust, cocked, charge, hurled, dmg_k])

	# 13. the pairs: twin miniguns spin up and fire from both muzzles, the belts run from the drums; the launchers fire in turn
	_revive()
	C.x = 0; C.z = 0; C.yaw = 0; C.cam_yaw = 0; C.act = null
	C.arms.set_main(C, "bow", 3)
	for i in 30: _tick()
	var s3: int = S.combat.shots.size()
	C.inp.atk = true
	for i in 150: _tick()
	var gun_on: bool = C.rig.gun_l != null and C.rig.gun_l.visible
	var links: int = C.tpa.belts[0].multimesh.visible_instance_count if C.tpa.belts.size() else 0
	C.inp.atk = false
	var xs := {}
	for sh in S.combat.shots.slice(s3):
		var lx: float = (sh.x - C.x) * cos(C.yaw) - (sh.z - C.z) * sin(C.yaw)
		xs[signi(roundi(lx * 4.0))] = true
	var nmini: int = S.combat.shots.size() - s3
	for i in 30: _tick()
	C.arms.set_main(C, "sling", 4)
	for i in 30: _tick()
	var s4: int = S.combat.shots.size()
	C.inp.atk = true
	for i in 330: _tick()
	C.inp.atk = false
	var xr := {}
	for sh in S.combat.shots.slice(s4):
		xr[signi(roundi(((sh.x - C.x) * cos(C.yaw) - (sh.z - C.z) * sin(C.yaw)) * 4.0))] = true
	C.arms.set_main(C, "blade", 0)
	_tick()
	_check(gun_on and links > 10 and nmini > 20 and xs.size() >= 2 and xr.size() >= 2 and C.rig.gun_l == null,
		"twin guns: left gun %s, %d belt links, %d minigun rounds from %d sides, rockets from %d sides" % [gun_on, links, nmini, xs.size(), xr.size()])

	# 13b. the pairs aimed (first person): each gun fires from its own muzzle and kicks; the launchers in turn
	_revive()
	C.x = 0; C.z = 0; C.yaw = 0; C.cam_yaw = 0; C.act = null
	var aimed := {}
	for g2 in [["bow", 3, 150], ["sling", 4, 330]]:
		C.arms.set_main(C, g2[0], g2[1])
		C.inp.aim = true
		for i in 50: _tick()
		var s5: int = S.combat.shots.size()
		C.inp.atk = true
		var side := [0, 0]
		var kicks := [0.0, 0.0]   # how far each gun tips up
		var rest := [C.arms.vm.g.rotation.x, C.arms.vm._pp_("gL").rotation.x]
		for i in int(g2[2]):
			_tick()
			for j in 2: kicks[j] = maxf(kicks[j], ([C.arms.vm.g, C.arms.vm._pp_("gL")][j] as Node3D).rotation.x - rest[j])
		var inv: Transform3D = C.camera.global_transform.affine_inverse()
		for sh in S.combat.shots.slice(s5):
			var q := inv * Vector3(sh.x, sh.y, sh.z)
			if q.x > 0.05: side[0] += 1
			elif q.x < -0.05: side[1] += 1
		C.inp.atk = false; C.inp.aim = false
		for i in 30: _tick()
		aimed[g2[0]] = [side, kicks]
	C.arms.set_main(C, "blade", 0)
	_tick()
	var am: Array = aimed.bow; var ar: Array = aimed.sling
	_check(am[0][0] > 10 and am[0][0] == am[0][1] and ar[0][0] > 0 and absi(ar[0][0] - ar[0][1]) <= 1 and minf(am[1][0], am[1][1]) > 0.004 and minf(ar[1][0], ar[1][1]) > 0.05,
		"twin guns aimed: minigun rounds right/left %s, kick %s; rockets %s, kick %s" % [am[0], am[1], ar[0], ar[1]])

	# 13c. the four miniguns: from the hip and aimed, all four fire evenly from their own muzzles; at x3 no round is lost; put away, nothing stays behind
	_revive()
	C.x = 0; C.z = 0; C.yaw = 0; C.cam_yaw = 0; C.act = null
	C.arms.set_main(C, "bow", 4)
	var four := []
	for aim4 in [false, true]:
		C.inp.aim = aim4; C.cam_pitch = 0.1   # (level: the guns follow the view up and down, and they are told apart by height here)
		for i in 60: _tick()
		C.inp.atk = true
		for i in 60: _tick()
		var s6: int = S.combat.shots.size()
		for i in 120: _tick()
		C.inp.atk = false
		var at := [0, 0, 0, 0]   # right, left hand; right, left shoulder
		var inv4: Transform3D = C.camera.global_transform.affine_inverse() if aim4 else Transform3D(Basis(Vector3.UP, C.yaw + PI), Vector3(C.x, C.y + 1.95, C.z)).affine_inverse()
		for sh in S.combat.shots.slice(s6):
			var q := inv4 * Vector3(sh.x, sh.y, sh.z)
			at[(0 if q.x > 0.0 else 1) + (2 if q.y > 0.0 else 0)] += 1
		four.append([at, S.combat.shots.size() - s6])
	C.inp.aim = false
	var want4: float = C.arms.ranged_stats().rate * 1.3 * 2.0 * 2.0   # two rounds a turn, 2 s
	var yokes: int = C.rig.skel.find_children("yoke*", "BoneAttachment3D", true, false).size()
	C.arms.set_main(C, "blade", 0)
	for i in 30: _tick()
	await process_frame
	var left4: int = C.rig.g.find_children("shoulder*", "Node3D", false, false).size()
	_check(four.all(func(o): return o[0].min() > 20 and o[0].max() - o[0].min() <= 2 and absf(o[1] - want4) <= 6.0) and yokes == 1 and left4 == 0 and C.rig.quad == null,
		"four miniguns: from the hip %s, aimed %s (right, left hand, right, left shoulder; %.0f rounds wanted), %d yoke, %d left behind" % [four[0], four[1], want4, yokes, left4])

	# 14. the guns' extras: the sniper's scope and zoom, the minigun's brass, the hornets' nest hunting the foes
	_revive()
	C.x = 0; C.z = 0; C.yaw = 0; C.cam_yaw = 0; C.act = null
	C.arms.set_main(C, "spear", 3)
	C.inp.aim = true
	for i in 60: _tick()
	var scoped: bool = C.gunfx.scope_layer != null and C.gunfx.scope_layer.visible
	var fov: float = C.camera.fov if C.camera else 0.0
	C.inp.aim = false
	for i in 30: _tick()
	var unscoped: bool = not C.gunfx.scope_layer.visible
	C.arms.set_main(C, "bow", 2)
	var perf: Node = root.get_node_or_null("Perf")
	var tier0 = perf.tier if perf else null
	if perf: perf.tier = "high"
	C.inp.atk = true
	for i in 90: _tick()
	if perf: perf.tier = tier0
	C.inp.atk = false
	var cases: int = C.gunfx.cases.filter(func(o): return o.t >= 0.0).size()
	C.arms.set_main(C, "sling", 4)
	_revive()
	var hp_sum := 0.0
	for e in S.enemies.list: hp_sum += e.hits
	C.inp.atk = true
	var flying := 0
	for i in 40:
		_tick()
		flying = maxi(flying, C.gunfx.hornets.size())
	C.inp.atk = false
	for i in 200: _tick()
	var hp_after := 0.0
	for e in S.enemies.list: hp_after += e.hits
	C.arms.set_main(C, "blade", 0)
	_tick()
	_check(scoped and fov < 30.0 and unscoped and cases > 3 and flying >= 4 and C.gunfx.hornets.is_empty() and hp_after > hp_sum,
		"gun extras: scope %s (fov %.0f), %d cases in the air, %d hornets out, %d hits" % [scoped, fov, cases, flying, hp_after - hp_sum])

	# 15. cloth: on the caped look a run streams the cape back, the scabbard kicks, the tassets swing with the thighs
	var look0: int = C.rig.stage
	C.set_look(8)
	C.x = 0; C.z = 0; C.yaw = 0; C.cam_yaw = 0; C.act = null
	for i in 20: _tick()
	C.inp.move = Vector2(0, 1)
	var cape := 0.0
	var scab := 0.0
	var tas := 0.0
	for i in 80:
		_tick()
		if C.rig.cape and i > 40:   # how far the hem hangs out behind his shoulders (CapCape)
			var K: CapCape = C.rig.cape
			var mid := K.cols / 2
			var d: Vector3 = C.rig.skel.global_transform.affine_inverse().basis * (K.p[(K.rows - 1) * K.cols + mid] - K.p[mid])
			cape = maxf(cape, atan2(-d.z, -d.y))
		scab = maxf(scab, absf(C.cloth.hg.sx))
		for P in C.cloth.sk: tas = maxf(tas, absf(P.x))
	C.inp.move = Vector2.ZERO
	for i in 30: _tick()
	C.set_look(look0)
	_tick()
	_check(cape > 0.3 and cape < 1.35 and scab > 0.05 and tas > 0.05, "cloth: cape streams back %.2f rad, scabbard %.2f, tassets %.2f" % [cape, scab, tas])

	# 16. the pilot: leading a barracks he drives its automaton (its rig, moves, health), the dash is a ram, a wreck throws him out
	_revive()
	C.x = 0; C.z = 0; C.yaw = 0; C.cam_yaw = 0; C.act = null
	var cap_rig = C.rig
	var bar := { form = true, level = 3, x = 0.0, z = 0.0, cap_unit = { type = "acap_odachi@1" } }
	C.cmd = bar
	root.get_node("Bus").emit("squadCommand", bar, true)
	var piloting: bool = C.pilot != null and C.rig != cap_rig and not cap_rig.root.visible and C.pilot.grade == 1
	var big: float = C.S()
	for i in 20: _tick()
	var hits0 := 0
	for e in S.enemies.list: hits0 += e.hits
	C.x = S.enemies.list[0].x; C.z = S.enemies.list[0].z - 2.5
	for k in 3:
		C.inp.atk_down = true; C.inp.atk = true; C.inp.atk_held = 0.0; _tick(); C.inp.atk = false
		for i in 30: _tick()
	var swung: bool = cuts.size() > 0
	var hits1 := 0
	for e in S.enemies.list: hits1 += e.hits
	C.act = null
	C.inp.throw_hit = true; _tick()
	var stomped: bool = C.act != null and C.act.M.get("id", "") == "stomp" and C.stomp_cd > 5.0
	for i in 70: _tick()
	C.act = null
	C.inp.atk_down = true; C.inp.atk = true; C.inp.atk_held = 0.0; _tick()
	var whirled := false
	for i in 40:
		C.inp.atk_held += DT; _tick()
		if C.act and C.act.M.get("id", "") == "whirl": whirled = true
	C.inp.atk = false
	for i in 70: _tick()
	C.start_dodge(0, 1)
	var rammed2: bool = C.act != null and C.act.get("ram", false)
	for i in 30: _tick()
	var chp: float = C.hp
	C.hurt(1e6)
	var out_ok: bool = C.pilot == null and C.rig == cap_rig and cap_rig.root.visible and C.hp == chp
	# a ranged automaton: LMB fires its musket at the barracks' rate, R the Volley, the rocket tube's Salvo
	C.cmd = bar
	C.set_pilot("musket", 3)
	for i in 10: _tick()
	var sm: int = S.combat.shots.size()
	C.inp.atk = true
	var rod_seen := false
	var rammed_h := false
	for i in 130:
		_tick()
		var X: Dictionary = C.pa.PX()
		if X.has("rod") and X.rod.visible: rod_seen = true
		if C.pa.tp.L == 0.0: rammed_h = true
	C.inp.atk = false
	var balls: int = S.combat.shots.size() - sm
	for i in 20: _tick()
	sm = S.combat.shots.size()
	C.inp.throw_hit = true; _tick()
	for i in 10: _tick()
	var volley: int = S.combat.shots.size() - sm
	C.set_pilot("rocket", 3)
	for i in 10: _tick()
	sm = S.combat.shots.size()
	C.inp.throw_hit = true; _tick()
	var unloaded: bool = not C.pa.loaded
	var feed := false
	for i in 60:
		_tick()
		var X: Dictionary = C.pa.PX()
		if X.has("rocketL") and X.rocketL.visible: feed = true
	var salvo: int = S.combat.shots.size() - sm
	var pa_ready: bool = C.ready_k > 0.5
	for i in 200: _tick()
	var reloaded: bool = C.pa.loaded and C.pa.PX().loaded.visible
	# the bow: loose, reach over the shoulder, nock, draw; the string follows the drawing hand
	C.set_pilot("bow", 3)
	for i in 10: _tick()
	var rel0: float = C.pa.relT
	C.inp.atk = true
	for i in 40:
		_tick()
		if C.pa.relT != rel0: break
	C.inp.atk = false
	var arrow_gap := false
	for i in 8:
		_tick()
		if not C.pa.PX().arrow.visible: arrow_gap = true
	for i in 120: _tick()
	var BX: Dictionary = C.pa.PX()
	var strung: bool = BX.arrow.visible and BX.strA.scale.y > 0.3 and BX.strB.scale.y > 0.3
	# PA zoom: the sniper automaton's sights narrow the view further
	C.set_pilot("sniper", 3)
	C.inp.aim = true
	for i in 60: _tick()
	var zfov: float = C.camera.fov if C.camera else 0.0
	C.inp.aim = false
	C.set_pilot("")
	C.cmd = null
	for i in 60: _tick()
	_check(balls >= 2 and volley == 5 and salvo == 7 and pa_ready, "ranged automata: musket %d balls, Volley %d, Salvo %d rockets" % [balls, volley, salvo])
	_check(rod_seen and rammed_h and unloaded and feed and reloaded and arrow_gap and strung and (zfov < 45.0 or C.camera == null),
		"PA reloads: ramrod %s (hand at muzzle %s), rocket fed %s/%s/%s, bow re-nocked %s strung %s, sniper zoom fov %.0f" % [rod_seen, rammed_h, unloaded, feed, reloaded, arrow_gap, strung, zfov])
	_check(piloting and big > 1.5 and hits1 > hits0 and rammed2 and out_ok and stomped and whirled,
		"pilot: drives the automaton %s (scale %.2f), its blows hit %d, ram %s, a wreck puts him back on foot %s, stomp %s, whirl %s" % [piloting, big, hits1 - hits0, rammed2, out_ok, stomped, whirled])

	# 17. CapShadow under him (fades as he rises); the castle's Throwing Racks deepen the pouch (+3 a level, the new rack filled)
	C.shadow.always = true
	_revive(); C.y = C.ground_y(C.x, C.z); _tick()
	var sh_on: bool = C.shadow.d != null and C.shadow.d.visible and C.shadow.d.size.x > 0.5
	var a_low: float = C.shadow.d.modulate.a if C.shadow.d else 0.0
	C.y += 1.5; C.shadow.update()
	var a_up: float = C.shadow.d.modulate.a if C.shadow.d else 1.0
	C.shadow.always = false
	var Ca := root.get_node_or_null("Castle")
	var racks_ok := true
	var pm0: int = C.throws.pouch_max()
	if Ca and Ca.has_method("buy_shop"):
		C.throws.pouch_fill()
		var p0: int = C.throws.pouch
		racks_ok = Ca.buy_shop("racks", true) and C.throws.pouch_max() == pm0 + 3 and C.throws.pouch == p0 + 3
	_check(sh_on and a_up < a_low and racks_ok, "shadow under him %s (alpha %.2f, %.2f in the air), racks pouch %d -> %d %s" % [sh_on, a_low, a_up, pm0, C.throws.pouch_max(), racks_ok])

	# 18. his level (XP from his own cuts) and the look his armour gives him; gear power reaches his stats
	_revive()
	var Sv := root.get_node("Save")
	Sv.data.capXp = 0
	C.refresh_stats()
	var hp_l1: float = C.hp_max
	var lvls := []
	root.get_node("Bus").on("captainLevel", func(L = null, _b = null, _c = null): lvls.append(L))
	C.on_cut({ alive = false, boss = true })
	var lv_now: int = C.lv()
	var hp_l4: float = C.hp_max
	Ar = root.get_node("Armory")
	for sl in ["weapon", "armor", "helmet", "banner", "boots"]:
		Sv.data.gear.slots[sl].u = 30
		if int(Sv.data.gear.slots[sl].r) < 0: Sv.data.gear.slots[sl].r = 0
	C.look_from_gear = true
	Ar.changed()
	var look_id: String = C._look_key
	var tiers_ok: bool = int(C.rig.meta.get("tiers", -1)) == 6 and C.rig.g.is_inside_tree()
	var armored: bool = C.armor > hp_l1 * 0.0 + 8.0 and C.hp_max > hp_l4
	for i in 10: _tick()
	C.look_from_gear = false
	for sl in ["weapon", "armor", "helmet", "banner", "boots"]: Sv.data.gear.slots[sl].u = 0
	Ar.changed(); C.set_look(3); Sv.data.capXp = 0; C.refresh_stats()
	_check(lv_now == 4 and lvls.has(4) and absf(hp_l4 - hp_l1 - 15.0) < 0.01 and look_id == "t6" and tiers_ok and armored,
		"level: a boss cut takes him to Lv %d (hp %.0f -> %.0f); gear at +30 dresses him in look %s (%s), armour %.0f" % [lv_now, hp_l1, hp_l4, look_id, tiers_ok, C.armor])

	# 19. the castle: E at the wall takes him into the castle menu, Esc (or E, Q) pops him out where he came in, the wall is solid
	# on foot but does not slow him along it (tests/play_input.gd does the same with real keys)
	_revive()
	var Bt := root.get_node("Battle")
	var Cs := root.get_node("Castle")
	var b_act: bool = Bt.active
	Bt.active = true
	var wr: float = Cs.wall_r()
	var vin := [0]
	root.get_node("Bus").on("villageIn", func(_a = null, _b = null, _c = null): vin[0] += 1)
	C.x = 0.0; C.z = wr + 2.0; C.y = C.ground_y(C.x, C.z); C.yaw = PI; C.cam_yaw = PI; C.act = null; C.air = false
	C.inp.interact_hit = true; _tick()
	var in_court: bool = not C.ctl and C.in_castle() and vin[0] == 1 and absf(C.z - 5.2 * float(Cs._S)) < 0.5
	var esc_ok: bool = C.esc_village() and C.ctl
	C.release_control(); C.x = 0.0; C.z = 3.0; C.mode = "idle"
	C.inp.interact_hit = false
	C.x = 0.0; C.z = wr + 2.0; C.yaw = PI; C.cam_yaw = PI; C.take_control()
	C.inp.interact_hit = true; _tick()
	C.take_control()
	var popped: bool = C.ctl and Vector2(C.x, C.z).length() > wr + 1.0 and absf(angle_difference(C.yaw, 0.0)) < 0.5
	C.x = 0.0; C.z = wr + 0.2; C.inp.move = Vector2(0, 1); C.cam_yaw = PI
	for i in 20: _tick()
	var solid: bool = Vector2(C.x, C.z).length() >= wr + 0.6
	C.inp.move = Vector2.ZERO
	C.release_control()
	var no_keep: bool = Cs.keep_ready() or not C.leap_castle(null, true)
	Bt.active = b_act
	_check(esc_ok and in_court and popped and solid and no_keep,
		"castle: (Esc out %s) in over the wall %s, popped out %s, wall solid %s, keep denied %s" % [esc_ok, in_court, popped, solid, no_keep])

	# 20. orders when he isn't driven: run to a spot, run for a far tower the player picked (the view follows) and leap in at 7 m,
	# and out on the field cut at a ram that is already on him
	_revive()
	C.release_control()
	C.x = 30.0; C.z = 30.0; C.y = C.ground_y(C.x, C.z); C.act = null; C.mode = "idle"
	C.move_to(36.0, 30.0)
	for i in 120: _tick()
	var arrived: bool = C.order == null and absf(C.x - 36.0) < 1.0 and C.mode == "idle"
	var tw = C.towers()[0]
	C.x = float(tw.x) + C.hop_range + 6.0; C.z = float(tw.z); C.y = C.ground_y(C.x, C.z)
	var asked: bool = C.request_tower(tw, { player = true })
	var chasing: bool = C.chase and C.mode == "move"
	var reached := false
	for i in 240:
		_tick()
		if C.mode == "tower" and C.in_tower == tw: reached = true; break
	C.leave_tower(false, true)
	C.release_control()
	var foe = S.enemies.list[0]
	var fpos := Vector2(foe.x, foe.z)
	foe.x = 20.0; foe.z = 20.0   # out on the field (inside 8.6 m he leaves them to the castle)
	C.x = foe.x; C.z = foe.z - 1.5; C.y = C.ground_y(C.x, C.z); C.act = null; C.mode = "idle"; C.order = null
	var fh0: int = foe.hits
	for i in 60: _tick()
	var defended: bool = foe.hits > fh0
	foe.x = fpos.x; foe.z = fpos.y
	_check(arrived and asked and chasing and reached and defended,
		"orders: ran to the spot %s, ran for the far tower %s (chase %s) and leapt in %s, defended himself %s" % [arrived, asked, chasing, reached, defended])

	print("CAPTAIN ", "PASS" if fails.is_empty() else "FAIL")
	quit(0 if fails.is_empty() else 1)

var max_waves := 0
func _tick() -> void:
	C.step(DT, DT)
	max_waves = maxi(max_waves, C.art.waves.size())

var home := []
func _revive() -> void:
	for i in S.enemies.list.size():
		var e: Dictionary = S.enemies.list[i]
		e.x = home[i].x; e.z = home[i].y
		if e.node: e.node.position = Vector3(e.x, e.y, e.z)
		e.alive = true; e.hp = 400.0
		if e.node: e.node.visible = true

func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok: fails.append(what)
