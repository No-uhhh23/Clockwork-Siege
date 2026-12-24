extends SceneTree
## Bonuses that once did nothing in this version though their cards promised them: each is switched on in a real battle and its effect
## measured against the same moment without it. Prints BONUS PASS / FAIL.
## Run: godot --headless --path . --script tests/bonus_test.gd

var fails := []
func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok: fails.append(what)
func near(a: float, b: float) -> bool: return absf(a - b) <= 0.02 * maxf(0.01, absf(b))

var A: Node
## gives him exactly these gear powers (Armory.power's own cache)
func gear(d: Dictionary) -> void:
	A.power("dmg"); A._pw = d

func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 5: await process_frame
	var G: Node = root.get_node("Game"); var B: Node = root.get_node("Battle"); var S: Node = root.get_node("Save"); var C: Node = root.get_node("Captain")
	var TW: Node = root.get_node("Towers"); var E: Node = root.get_node("Enemies"); var K: Node = root.get_node("Castle"); var P: Node = root.get_node("Possess")
	var L: Node = root.get_node("Loot"); var H: Node = root.get_node("Hud"); var W: Node = root.get_node("World"); var bus: Node = root.get_node("Bus")
	A = root.get_node("Armory")
	S.data.story = {"intro": 99}
	root.get_node("UI").start_battle(0, null)
	for i in 5: await process_frame
	if G.story.on: G.story.finish()
	G.set_process(false); G.set_physics_process(false)   # stepped by hand from here
	var build := func(i: int, id: String, vow: Variant = null) -> Tower: return TW.build(W.plots[i], P.form_path(id), vow)
	var t: Tower = build.call(0, "onmyo")
	# ---- castle workshop
	if not (K.P.get("shop") is Dictionary): K.P.shop = {}
	K.P.shop.quarter = 0; K.P.shop.drills = 0; K.recalc()
	t.enh = 20
	var c0 := t.enhance_cost()
	K.P.shop.quarter = 20; K.recalc()
	check(t.enhance_cost() < c0 * 0.95 and absf(t.enhance_cost() / c0 - K.quarter_k()) < 0.05, "Quartermaster: reinforcing costs %.0f, was %.0f" % [t.enhance_cost(), c0])
	var a: Tower = null
	var ids: Dictionary = root.get_node("KsData").table("towers")
	for id in ids:
		if ids[id].st.kind == "units": a = build.call(1, id); break
	check(a != null and a.branch == "A", "a barracks stands (%s)" % a.form)
	a.compute_stats(); var h0 := a.hp_scale
	for i in 5: K.buy_shop("drills", true)
	check(near(a.hp_scale / h0, K.drill_hp_k()) and K.drill_hp_k() > 1.05, "Barracks Drills: troop health x%.2f" % (a.hp_scale / h0))
	var g0 := t.base_range; K.buy_shop("lookout", true)
	check(t.base_range > g0, "Watchtowers: the towers that stand see further at once")
	# ---- his gear
	gear({})
	C.x = t.x + 10.0; C.z = t.z
	TW.update(1.0 / 60.0); var d0 := t.dmg_mul(); var r0 := t.rate_mul()
	gear({"auraDmg": 20.0, "auraRate": 10.0}); TW.update(1.0 / 60.0)
	check(near(t.dmg_mul() / d0, 1.2) and near(t.rate_mul() / r0, 1.1), "his banner within 14 m: damage x%.2f, rate x%.2f" % [t.dmg_mul() / d0, t.rate_mul() / r0])
	C.x = t.x + 20.0; TW.update(1.0 / 60.0)
	check(near(t.dmg_mul(), d0), "not 20 m away")
	gear({"auraDmg": 20.0, "wideBanner": 1.0}); TW.update(1.0 / 60.0)
	check(near(t.dmg_mul() / d0, 1.2), "but with the Wide Banner it reaches there")
	var cd := func(pw: Dictionary, wind: bool) -> float:
		gear(pw); C.wind_step = wind; C.dash_cd = 1.0
		C.step(1.0 / 60.0, 1.0 / 60.0); return 1.0 - C.dash_cd
	var b0: float = cd.call({}, false)
	check(b0 > 0 and near(cd.call({"quickStep": 1.0}, false) / b0, 1.4) and near(cd.call({}, true) / b0, 2.0), "the dodge comes back 1.4x sooner (Quick Step), 2x (Wind Step)")
	C.wind_step = false
	var heal := func(pw: Dictionary, r: float) -> float:
		gear(pw); C.x = r; C.z = 0.0; C.hp = C.hp_max * 0.5; C.last_hurt_t = C.sim_t
		var hp: float = C.hp; C.step(1.0 / 60.0, 1.0 / 60.0); return (C.hp - hp) * 60.0
	var far: float = K.village_out() + 12.0
	check(absf(heal.call({}, far)) < 0.01 and near(heal.call({"regen": 3.0}, far), 3.0), "armour regeneration heals him in a fight")
	check(near(heal.call({}, K.village_out() - 3.0), C.hp_max * 0.06), "he heals 6% a second at home")
	# ---- overdrive
	P.enter(t); check(P.active == t, "he is in the tower")
	var fill := func(pw: Dictionary, bell: int) -> float:
		gear(pw); K.P.works.bell = bell; P.res = 0.0; P.elapsed += 1.0; P.on_hit(1.0, null, false); return P.res
	var f0: float = fill.call({}, 0)
	check(near(fill.call({"odRate": 30.0}, 0) / f0, 1.3), "his banner fills the overdrive 30% faster")
	check(near(fill.call({}, 2) / f0, 1.3), "so do two Resonance Bells")
	gear({}); var l1: int = P.link_count(); K.P.works.bell = 0
	check(l1 == P.link_count() + 2, "each bell links one more tower")
	B.sword_start = true; B.od_left = 1
	P.overdrive(); var o0: float = P.od_t
	check(o0 > 0 and B.od_left == 0, "an overdrive spends the wave's charge")
	P.od_t = 0.0; P.res = 100.0; P.overdrive()
	check(P.od_t == 0.0 and P.res == 100.0, "no second one that wave, and the gauge is kept")
	gear({"odDur": 25.0}); B.od_left = 1; P.overdrive()
	check(near(P.od_t / o0, 1.25), "his helmet makes it 25% longer")
	check(B.od_charges(1) == 1 and B.od_charges(12) == 2 and B.od_charges(60) == 5, "1 a wave, one more every 5 waves, 5 at most")
	P.exit()
	gear({})
	# ---- charms from giants' chests
	K.recalc(); d0 = t.dmg_mul()
	B.charms.fury = 2; K.recalc()
	check(near(K.charm("fury"), 2) and t.dmg_mul() > d0 * 1.1, "two War-Drum Charms: towers x%.2f" % (t.dmg_mul() / d0))
	B.snapshot(); var run: Dictionary = S.data.run
	B.charms = {}; B.restore(run)
	check(int(B.charms.get("fury", 0)) == 2, "charms survive Continue")
	# ---- vows and mastery
	var foe := func(x: float, z: float) -> Foe:
		var f: Foe = E.spawn("kohitsuji", W.paths[0], 10.0, 0.0); f.x = x; f.z = z; return f
	var V: Dictionary = root.get_node("KsData").table("vows")
	TW.update(1.0 / 60.0)
	var mur: Tower = build.call(3, V.muramasa.form, "muramasa"); mur.thirst = 0.0
	B.on_kill(foe.call(mur.x + 3.0, mur.z), mur)
	check(near(mur.thirst, 0.08), "Muramasa: its own kill feeds its thirst")
	S.data.mastery = {}
	mur.on_kill(foe.call(mur.x + 3.0, mur.z))
	check(int(S.data.mastery.get(mur.form, 0)) == 1, "a Tier III tower's kill counts towards its mastery")
	# ---- announcements
	H.field = false   # (a small swell is told inside the castle only)
	for ev in [["hordeCharge", [40, 1], "The horde charges"], ["lastStand", [], "Last stand"], ["armsEvolve", ["bow", 1], "Your weapon evolves"], ["siegeLevel", [1.1, true], "The horde swells"]]:
		bus.callv("emit", [ev[0]] + ev[1])
		await process_frame
		await process_frame
		check(_said(H, ev[2]), "%s is announced" % ev[2])
	B.set_auto(true); check(S.settings().autoWave == true, "auto-skip is remembered"); B.set_auto(false)
	print("BONUS ", "PASS" if fails.is_empty() else "FAIL: " + ", ".join(fails))
	quit(0 if fails.is_empty() else 1)

func _said(n: Node, what: String) -> bool:
	for c in n.find_children("*", "", true, false):
		if (c is Label or c is RichTextLabel) and c.text.to_lower().contains(what.to_lower()): return true
	return false
