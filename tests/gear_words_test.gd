extends SceneTree
## Every gear ability does something: the same 20 seconds of fighting with and without it (cuts, sprints, dodges, leaps, blows taken, soldiers and a tower beside him), and what changed.
##   godot --headless --fixed-fps 60 --path . --script tests/gear_words_test.gd [-- --only=chain,crown2 --slot=weapon]
const DT := 1.0 / 60.0
const Fighter := preload("res://tests/net_fighter.gd")
const NEEDS := {"twinWave": ["fireWave"], "dragonBreath": ["fireWave"], "bigBlast": ["retort"], "retortBolt": ["retort"], "eye": ["static"], "charged": ["stormTrail"], "chainTrail": ["stormTrail"],
	"crown2": ["chain"], "ranks": ["warCall"], "warGod": ["warCall"], "bastion": ["lastStand"]}
var o := {"only": "", "slot": ""}
var G: Node; var B: Node; var E: Node; var C: Node; var A: Node; var TW: Node; var FXs: Node; var H: Node
var bad := 0

func _init() -> void:
	for a in OS.get_cmdline_user_args(): o[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	G = root.get_node("Game"); B = root.get_node("Battle"); E = root.get_node("Enemies"); C = root.get_node("Captain"); A = root.get_node("Armory"); TW = root.get_node("Towers"); FXs = root.get_node("GearFX"); H = root.get_node("Towers")
	while G.state != "title" or G._loading_up(): await process_frame
	var S := root.get_node("Save"); S.dev_on = true; S.data.story = {"intro": 9, "lessons": 1, "castleLesson": 1}
	G.dev_enter(1); for i in 10: await process_frame
	C.player_input = false; C.set_process(false); E.quiet = true; root.get_node("FX").process_mode = Node.PROCESS_MODE_DISABLED
	var AB: Dictionary = root.get_node("KsData").table("gear_abil"); var base := {}
	for slot in AB:
		if o.slot != "" and slot != o.slot: continue
		for a in AB[slot]:
			if o.only != "" and not a[0] in o.only.split(","): continue
			var need: Array = NEEDS.get(a[0], []); var key := ",".join(need)
			if not base.has(key): base[key] = [_play(need, 1), _play(need, 2)]
			var b: Array = base[key]; var m := [_play(need + [a[0]], 1), _play(need + [a[0]], 2)]; var out := []
			for k in m[0]:
				var x: float = (b[0][k] + b[1][k]) * 0.5; var y: float = (m[0][k] + m[1][k]) * 0.5
				if absf(y - x) > maxf(0.02, 0.06 * absf(x)): out.append("%s %.2f -> %.2f" % [k, x, y])
			print("%-5s %-13s %-62s %s" % ["ok" if out.size() else "DEAD?", a[0], a[2], ", ".join(out)])
			if out.is_empty(): bad += 1
			await process_frame
	print("GEAR WORDS ", "PASS" if bad == 0 else "%d to look at" % bad); quit(bad)

func _play(abil: Array, sd: int) -> Dictionary:
	seed(sd); E.clear(); FXs.reset(); A.boons.clear()
	var AB: Dictionary = root.get_node("KsData").table("gear_abil")
	for s in AB:
		for a in AB[s]:
			if a[0] in abil:
				A.boons[a[0]] = 1.0
				if a.size() > 3:
					for k in a[3]: A.boons[k] = A.boons.get(k, 0.0) + a[3][k]
	A._pw = null; C.refresh_stats(); C.hp = C.hp_max; C.x = 0.0; C.z = 34.0; C.mode = "idle"; C.combat_t = -99.0; C.last_hurt_t = -99.0
	for k in ["surge_t"]: C.remove_meta(k)
	var P: GamePath = B.paths[0]; var big := []
	for i in 14:
		var e: Foe = E.spawn("hitsuji", P, P.L * 0.7 + i, 0.0, {"hp_mul": 1.0, "spd_mul": 0.01, "grown": true}); e.x = sin(i * 0.45) * (3.0 + i * 0.7); e.z = 34.0 + cos(i * 0.45) * (3.0 + i * 0.7); e.max_hp = 1e6; e.hp = 1e6; big.append(e)
	var r := {"damage": 0.0, "stuns": 0.0, "healed": 0.0, "hp lost": 0.0, "kills": 0.0, "speed": 0.0, "burning": 0.0, "hp": C.hp_max, "leap": C.leap_max if "leap_max" in C else 0.0, "magnet": C.magnet_r,
		"od rate": A.power("odRate"), "od": A.power("odDur"), "gold": A.power("gold"), "aura": A.power("auraDmg") + A.power("auraRate"), "weak": A.power("weak")}
	var tap := 0.0; var kills0: int = C.kills; var small: Array = []
	for i in 1200:
		tap -= DT; var hp0: float = C.hp; var sec := i / 60
		if i % 60 == 0:
			for k in 2: var e: Foe = E.spawn("inoshishi", P, P.L * 0.7, 0.0, {"hp_mul": 0.4, "spd_mul": 0.01, "grown": true}); e.x = C.x + randf_range(-4, 4); e.z = C.z + randf_range(-4, 4); small.append(e)
		Fighter.drive(C, E, tap, Vector2(9999, 9999), 1.0)
		if tap <= 0.0: tap = 0.3
		if sec % 5 == 3: C.inp.atk = false; C.inp.atk_down = false; C.inp.move = Vector2(0.3, 1); C.inp.sprint = true
		if i % 240 == 200: C.inp.dodge_hit = true
		if i % 300 == 280: C.inp.jump_hit = true
		if i % 300 == 295: C.inp.jump_hit = true
		if i == 60: C.inp.war_hit = true
		C.step(DT, DT); G.step_sim(DT)
		if i % 150 == 149 and C.alive(): var q: float = C.hp; C.hurt(12.0 if sec < 14 else 45.0, big[sec % 14]); r["hp lost"] += maxf(0.0, q - C.hp); hp0 = C.hp
		r.healed += maxf(0.0, C.hp - hp0); r.speed += KsUhyp(C.mvx, C.mvz) / 1200.0
		for e in big:
			if e.stun_t > 0.0: r.stuns += 1.0 / 60.0
			if e.burn_t > 0.0: r.burning += 1.0 / 60.0
	for e in big: r.damage += 1e6 - e.hp
	r.kills = C.kills - kills0
	return r
func KsUhyp(a: float, b: float) -> float: return sqrt(a * a + b * b)
