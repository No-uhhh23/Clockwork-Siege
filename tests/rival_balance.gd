extends SceneTree
## Rival Castles on paper: the computer rival against itself (both sides KsRivalBot), 200 matches a pairing in a second or two.
##   godot --headless --path . --script tests/rival_balance.gd -- [--n=200]
class Side extends RefCounted:   # what KsRivalBot asks of the match it plays in
	var bot: RefCounted; var foe: RefCounted
	func my_share() -> float: return foe.share
	func receive(k: int) -> void: foe.hit(k, foe.n)

func _init() -> void:
	await process_frame
	var Bot: GDScript = load("res://scripts/net/rival_bot.gd"); var R: GDScript = load("res://scripts/net/rival_rules.gd")
	var N := 200
	for a in OS.get_cmdline_user_args(): if a.begins_with("--n="): N = int(a.substr(4))
	var tot := {}
	for pr in [["guard", "raid"], ["guard", "mixed"], ["raid", "mixed"], ["guard", "guard"], ["raid", "raid"], ["mixed", "mixed"]]:
		var w := [0, 0]; var ts := []; var turns := 0
		for i in N:
			var a: RefCounted = Bot.new(pr[0], i * 2 + 1); var b: RefCounted = Bot.new(pr[1], i * 2 + 2)
			var A := Side.new(); A.bot = a; A.foe = b
			var B := Side.new(); B.bot = b; B.foe = a
			var t := 0.0; var clock: float = R.FIRST_T; var n := 0; var dt := 0.1; var lead := 0
			while a.share > 0.0 and b.share > 0.0 and t < 3600.0:
				t += dt; clock -= dt
				if clock <= 0.0: n += 1; clock = R.WAVE_T; a.wave(n); b.wave(n)
				if i % 2: a.step(dt, A); b.step(dt, B)
				else: b.step(dt, B); a.step(dt, A)
				var l := 1 if a.share > b.share + 0.08 else -1 if b.share > a.share + 0.08 else lead
				if l != lead and lead != 0: turns += 1
				lead = l
			w[0 if b.share <= 0.0 else 1] += 1; ts.append(t)
		ts.sort()
		print("BAL %s %d%% : %s %d%%   length median %.1f min (10%% %.1f, 90%% %.1f)   lead changes a match %.1f" % [pr[0], 100.0 * w[0] / N, pr[1], 100.0 * w[1] / N, ts[N / 2] / 60.0, ts[N / 10] / 60.0, ts[N * 9 / 10] / 60.0, float(turns) / N])
	quit()
