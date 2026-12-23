extends SceneTree
## Whole matches of Rival Castles played by simple test players, headless and faster than life. One copy against the computer:
##   godot --headless --path . --script tests/rival_match.gd -- --rival=test --plan=mixed --foe=mixed --seed=1 [--realm=2] [--max=1500] [--n=1 matches]
## or two copies against each other (tools/net/rival_pair.sh starts them): --pair=DIR --me=a|b. Prints a line a wave and RIVAL END.
const DT := 1.0 / 30.0
const Fighter := preload("res://tests/net_fighter.gd")
var o := {"plan": "mixed", "foe": "mixed", "seed": "1", "max": "1500", "me": "a", "realm": "2", "n": "1"}

func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		o[kv[0]] = kv[1] if kv.size() > 1 else "1"
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 4: await process_frame
	for m in int(o.n): await _match(int(o.seed) + m * 100)
	print("RIVAL PASS"); quit()

func _match(sd: int) -> void:
	var G := root.get_node("Game"); var B := root.get_node("Battle"); var E := root.get_node("Enemies"); var C := root.get_node("Captain"); var L := root.get_node("Loot"); var TW := root.get_node("Towers")
	var M: Node = load("res://scripts/net/ks_net.gd").rival
	var Rules: GDScript = load("res://scripts/net/rival_rules.gd")
	var pair: String = o.get("pair", "")
	seed(sd * 7919 + (1 if o.me == "b" else 0)); C.player_input = false
	M.begin()
	C.set_process(false)
	if pair == "":
		M.bot = load("res://scripts/net/rival_bot.gd").new(str(o.foe), sd * 31 + 5, float(o.get("skill", "1")))
	E.quiet = true; root.get_node("Sfx").quiet = true; root.get_node("FX").process_mode = Node.PROCESS_MODE_DISABLED   # (nobody looks or listens)
	var kb: RefCounted = load("res://scripts/game/bot.gd").new(); kb.enable("mix", sd); kb.economy = false
	var plan: RefCounted = Rules.Plan.new(str(o.plan), sd * 13 + (1 if o.me == "b" else 0))
	var out: Array = []; M.pack_sent.connect(func(k): out.append(k))
	var tap := 0.0; var think := 0.0; var wire := 0.0; var fr := 0; var steps := 0; var shown := 0
	var A := root.get_node("Arms")
	while M.on and M.T < float(o.max):
		tap -= DT; think -= DT; wire -= DT; steps += 1
		Fighter.drive(C, E, tap, Vector2(9999, 9999), 1.0)
		if tap <= 0.0: tap = 0.17
		C.step(DT, DT); G.step_sim(DT); M._process(DT)
		kb.update(DT, G)
		for g in L.gears.duplicate(): L.take_gear(g, "villager")
		while A.tok() > 0 and A.upgrade("blade"): pass
		if think <= 0.0 and M.n >= 1:
			think = 1.2
			var w: int = M.n
			var k: int = plan.pick(w, M.my_share(), M.him.share, E.at_castle_n > 14)
			if k == 3:
				var low: Variant = null
				for t in TW.list:
					if t.form and t.broken: G.repair(t)
					if t.form and (low == null or t.enh < low.enh): low = t
				if low != null and L.gold >= low.enhance_cost():
					var c: float = low.enhance_cost()
					if low.enhance(): plan.did(3, c)
			elif M.can_send(k): plan.did(k, M.purse.price(k, w)); M.send(k)
		if pair != "" and wire <= 0.0:
			wire = 0.5; fr += 1
			_put("%s/%s_%d_%d" % [pair, o.me, sd, fr], {"packs": out.duplicate(), "share": M.my_share(), "foes": E.list.size(), "income": M.purse.income(maxi(1, M.n)), "fallen": not M.on})
			out.clear()
			var d: Dictionary = _get_("%s/%s_%d_%d" % [pair, "b" if o.me == "a" else "a", sd, fr])
			if d.is_empty(): print("RIVAL the other copy is gone"); return
			M.him.share = d.share; M.him.foes = d.foes; M.him.income = d.income; M.him.n = M.n
			for k in d.packs: M.receive(int(k))
			if d.fallen: M._end(true)
		while o.has("v") and shown < M.log_.size(): print("RW ", JSON.stringify(M.log_[shown]), " ms ", Time.get_ticks_msec()); shown += 1
		if steps % 60 == 0: await process_frame
	if pair != "" and M.won == false: _put("%s/%s_%d_%d" % [pair, o.me, sd, fr + 1], {"packs": [], "share": 0.0, "foes": 0, "income": 0, "fallen": true})
	print("RIVAL END ", JSON.stringify({"me": o.me, "plan": o.plan, "foe": o.foe, "seed": sd, "realm": o.realm, "won": M.won, "t": int(M.T), "n": M.n, "share": snappedf(M.my_share(), 0.01), "him": snappedf(M.him.share, 0.01), "sent": M.purse.sent, "got": M.him.sent, "spent": int(M.purse.spent), "towers": int(plan.on_towers), "peak": E.max_count}))
	E.max_count = 0

func _put(p: String, d: Dictionary) -> void:
	var f := FileAccess.open(p + "~", FileAccess.WRITE); f.store_string(JSON.stringify(d)); f.close(); DirAccess.rename_absolute(p + "~", p)
func _get_(p: String) -> Dictionary:
	var t0 := Time.get_ticks_msec()
	while not FileAccess.file_exists(p):
		OS.delay_usec(300)
		if Time.get_ticks_msec() - t0 > 60000: return {}
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(p)); DirAccess.remove_absolute(p); return d
