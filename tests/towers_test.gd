extends SceneTree
## Headless DPS check for every tower form and vow that shoots (troops excepted): one tower, one tough dummy at 60% of its range
## (standing, then walking across), 33 s of game time at 60 Hz. For the direct-fire kinds the measured damage per second must
## match V6.2's own formula (a mortar's bomblets that reach the dummy included) (stat dmg x1.3 x the form/element/balance multipliers x rate (whole frames at 60 Hz) x shots; crits off) within 20%;
## the rest (beams, wisps, auras, pellets, traps) are reported. Prints TOWERS PASS / FAIL.
## Run: godot --headless --path . --script tests/towers_test.gd [-- --vows] [-- --ids=a,b]

const SIM := 33.0
const DIRECT := ["bolt", "chain", "snipe", "shell", "ray", "sky", "salvo"]

func _init() -> void:
	await process_frame
	var vows := "--vows" in OS.get_cmdline_user_args()
	var only: PackedStringArray = []
	for a in OS.get_cmdline_user_args(): if a.begins_with("--ids="): only = a.substr(6).split(",")
	var stub: Node = load("res://tests/towers_stub_enemies.gd").new(); root.add_child(stub)
	var C: Node = root.get_node("Combat"); var TW: Node = root.get_node("Towers"); var P: Node = root.get_node("Possess")
	C.E = stub; stub.use_crit = false; C.auto_tick = false; TW.auto_tick = false; P.auto_tick = false
	var T: Dictionary = root.get_node("KsData").table("towers"); var V: Dictionary = root.get_node("KsData").table("vows")
	var jobs: Array = []
	for id in T: if T[id].st.kind != "units" and (only.is_empty() or id in only): jobs.append([id, null])
	if vows: for v in V: if T[V[v].form].st.kind != "units" and (only.is_empty() or v in only): jobs.append([V[v].form, v])
	var fails := 0; var n := 0
	for j in jobs:
		var t: Tower = TW.build({"x": 0.0, "y": 0.0, "z": 0.0}, P.form_path(j[0]), j[1])
		var st := t.st
		var R := t.range_()
		var e: Variant = stub.spawn(Vector3(0, 0, R * 0.6), {}, Vector3.ZERO)
		var warm := 3.0; var dt := 1.0 / 60.0
		var at := 0.0
		for i in int(SIM / dt):
			stub.step(dt); C.update(dt); TW.update(dt); t.xp = 0.0   # (a star earned on the way would raise the sum it is held against)
			if i * dt < warm: at = stub.total
		var dps: float = (stub.total - at) / (SIM - warm)
		var k: String = st.kind
		var shots := float(st.get("multi", 1)) if k == "bolt" or k == "pellets" or k == "salvo" else 1.0
		var crit := 1.0   # crits off in this test
		var per := float(st.get("dmg", 0)) * t.dmg_mul()
		if k == "zone": per += float(st.zone.get("dps", 0)) * t.dmg_mul() * float(st.zone.get("dur", 0))
		# V6.2 reloads with cd = 1 / rate (the overshoot is dropped), so at 60 Hz a shot waits a whole number of frames
		var rate := 1.0 / (ceilf((1.0 / float(st.get("rate", 1))) / (dt * t.rate_mul()) - 1e-6) * dt)
		if st.get("streams"): rate *= float(st.streams)
		var want := per * rate * shots * crit
		if st.get("cluster") is Array: want *= 1.0 + _bomblets(st, KsU.rad(e) * 0.5)   # (a blast reaches a foe half its radius away)
		if k == "hook":   # V6.2 ChainSaw: a tick every CHAIN_K.tick through the rip, x tipK on the foe at the tip; one lash a cycle
			var CK: Dictionary = KsChainSaw.CHAIN_K
			var cyc := maxf((0.5 / float(st.rate) + CK.out + CK.rip + CK.back) / t.rate_mul(), CK.out + CK.rip + CK.back)
			want = float(st.dmg) * t.dmg_mul() * CK.tickK * CK.tipK * ceilf(CK.rip / CK.tick) / cyc   # one dummy: the other loops of a many-chain vow stay idle
		var direct: bool = (k in DIRECT or (k == "hook" and not t.fx.get("reap"))) and not t.fx.get("thunderBeast") and not t.fx.get("snipeLine") and not t.fx.get("multiRay") and not t.fx.get("twin") and not t.fx.get("crossStrike") and not t.fx.get("pctMaxHp") and not t.fx.get("eliteBonus") and not t.fx.get("execute") and not t.fx.get("chainOnHit") and not t.fx.get("fireField") and not t.fx.get("smokeField") and not t.fx.get("topAttack") and not t.model.out.get("mount", {}).get("failed", false)
		var ratio := dps / want if want > 0 else 0.0
		var ok: bool = not direct or (ratio > 0.8 and ratio < 1.2)
		if not ok: fails += 1
		n += 1
		print("%s %-12s %-14s %-8s dps %8.1f  v6.2 %8.1f  x%.2f" % ["ok  " if ok else "FAIL", j[0], j[1] if j[1] else "-", k, dps, want, ratio] if direct else "info %-12s %-14s %-8s dps %8.1f" % [j[0], j[1] if j[1] else "-", k, dps])
		TW.clear(); C.clear(); stub.list.clear(); stub.total = 0
		for c in TW.layer.get_children(): c.free()
	# TITAN form (V6.2 batch 9/12): 25 upgrades make a tower eligible; ascended, every GOD_EVERY s its branch power deals
	# ~GOD_DPS s of its own fire. One tower per branch, 6 dummies, 15 s with vs without; the extra must be at least half of that.
	var B: Node = root.get_node("Battle"); var L: Node = root.get_node("Loot")
	var st0: String = B.state; B.state = "wave"
	for path in [["yagura", "tane", "rensha"], ["onmyo", "raiden", "raijin"], ["heisha", "bushi", "tetsubishi"]]:
		var dealt := [0.0, 0.0]; var gk := 0.0
		for g in 2:
			var t: Tower = TW.build({"x": 0.0, "y": 0.0, "z": 0.0}, path)
			t.enh = Tower.GOD_AT; t.compute_stats()
			if g == 1:
				L.gold = 1e9
				if not t.god or not TW.ascend_god(t) or not t.god_on or t.god_g == null: fails += 1; print("FAIL titan %s did not ascend" % path[2])
				t.god_t = 0.0
			for k in 6: stub.spawn(Vector3(-3.0 + k * 1.2, 0, t.range_() * 0.5), {}, Vector3.ZERO)
			var dt := 1.0 / 60.0
			for i in int(15.0 / dt): stub.step(dt); C.update(dt); TW.update(dt)
			dealt[g] = stub.total
			if g == 1: gk = t.god_dps() * Tower.GOD_DPS * ceilf(15.0 / Tower.GOD_EVERY[t.branch])
			TW.clear(); C.clear(); stub.list.clear(); stub.total = 0
			for c in TW.layer.get_children(): c.free()
		var extra: float = dealt[1] - dealt[0]
		var tok := extra > gk * 0.5
		if not tok: fails += 1
		print("%s titan %-10s +%.0f dmg in 15 s (power budget %.0f, x%.2f)" % ["ok  " if tok else "FAIL", path[2], extra, gk, extra / maxf(1, gk)])
	B.state = st0; L.gold = 0
	# batch 50: the .50's torn air hurts foes beside the round's line (wave), not only those it passes through
	for k in 5: stub.spawn(Vector3(1.5 if k % 2 else -1.5, 0, 10.0 + k * 4), {}, Vector3.ZERO)
	C.fire({"kind": "bullet", "x": 0.0, "y": 1.0, "z": 0.0, "tx": 0.0, "ty": 1.0, "tz": 60.0, "speed": 340.0, "dmg": 100.0, "pierce": 999, "range": 260.0, "manual": true,
		"wave": {"r": 2.6, "core": 1.0, "k": 0.6, "fl": 4.5, "max": 40, "hr": 12}})
	for i in 30: stub.step(1.0 / 60.0); C.update(1.0 / 60.0)
	var wn := 0
	for e in stub.list: if e.dealt > 0: wn += 1
	var wok := wn == 5
	if not wok: fails += 1
	print("%s wave .50: %d of 5 foes beside the line torn" % ["ok  " if wok else "FAIL", wn])
	C.clear(); stub.list.clear(); stub.total = 0
	# possession: in a tower the same gun hits x1.6 harder and fires x1.3 faster
	var t2: Tower = TW.build({"x": 0.0, "y": 0.0, "z": 0.0}, ["yagura", "tane"])
	var before := t2.dmg_mul() * t2.rate_mul()
	P.enter(t2, {"preserve_view": false})
	var after := t2.dmg_mul() * t2.rate_mul()
	var pk := absf(after / before - Tower.POSSESS_DMG * Tower.POSSESS_RATE) < 0.01
	P.exit(true)
	if not pk: fails += 1
	print("possess x%.2f %s" % [after / before, "ok" if pk else "FAIL"])
	print("TOWERS %s: %d towers, %d failed" % ["PASS" if fails == 0 else "FAIL", n, fails])
	quit(0 if fails == 0 else 1)

## V6.2 Combat.detonate + splash: n bomblets land rr x (0.4 .. 1) away from the shell, each frac of its damage, 1 at the middle to half at the
## edge of its own blast. The mean share of the shell's damage they add to a foe (of radius rad) standing where the shell came down.
func _bomblets(st: Dictionary, rad: float) -> float:
	var n: float = st.cluster[0]; var frac: float = st.cluster[1]; var rr: float = st.cluster[2]; var r := maxf(1.2, float(st.splash) * 0.55)
	var sum := 0.0
	for i in 1000:
		var d := rr * (0.4 + 0.6 * (i + 0.5) / 1000.0)
		if d < r + rad: sum += 1.0 - 0.5 * (d / (r + 0.01))
	return n * frac * sum / 1000.0
