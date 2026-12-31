extends SceneTree
## Auto quality on a made-up machine: frame times are worked out from the tier, the resolution and a horde that comes and goes, and fed to
## Perf.tick on a clock of their own. Headless, a few seconds: godot --headless --path . --script tests/perf_climb_test.gd [-- --v]
## Checked: it steps down in a swarm and is back on the best tier soon after, does not swing up and down under a load that stays, holds
## still when a level is picked by hand, stops where the card's limit is, and nothing on screen ever moves by more than a small step.

const STUB := """
extends "res://scripts/ui/perf.gd"
var horde := 0.0
func horde_load() -> float: return horde
func running() -> bool: return true
"""
# what the card needs for a frame at full window size on each tier (ms), before the resolution's share
const COST := {"lite": 0.55, "low": 0.62, "medium": 0.8, "high": 1.0, "ultra": 1.25}

var P: Node; var S: Node; var t := 100000.0; var fails: Array = []; var said := false; var frames := 0
var worst := {}; var changes: Array = []

func ok(c: bool, what: String) -> void:
	print("  ", "ok   " if c else "FAIL ", what)
	if not c: fails.append(what)

## secs of play: full = the card's ms for High at 100%; cpu = the main thread's ms; hz = the screen's; blind = the card gives no times
func play(secs: float, full: float, cpu: float, horde := 0.0, hz := 60.0, blind := false, noise := 0.0) -> void:
	P.horde = horde
	var T := 1000.0 / hz; var end := t + secs * 1000.0; var was: Dictionary = P.look.duplicate(); var tier: String = P.key(); var i := 0
	while t < end:
		var sc: float = P._res_on
		var card: float = full * COST[P.key()] * (0.25 + 0.75 * sc * sc)
		var need := maxf(cpu, card); var raw := T * ceilf(need / T - 0.001)   # vsync: whole refreshes only
		i += 1; frames += 1
		if noise > 0.0 and i % int(noise * 60.0) == 0: raw += 25.0   # a hitch now and then
		t += raw
		P.gauge.work = cpu; P.gauge.card = 0.0 if blind else card
		P.tick(raw, t)
		for n: String in P.look:
			var d := absf(P.look[n] / was[n] - 1.0) if n in ["res", "flora", "far"] else absf(P.look[n] - was[n])
			worst[n] = maxf(worst.get(n, 0.0), d * minf(1.0, 16.7 / raw) if n != "res" else d)
		was = P.look.duplicate()
		if P.key() != tier:
			changes.append([snappedf(t / 1000.0, 0.1), tier, P.key()]); tier = P.key()
			if said: print("    %6.1f s  %s  res %.2f  cpu %.1f card %.1f" % [t / 1000.0, tier, P.look.res, cpu, card])

func fresh(from: String, gpu_home := "") -> void:
	S.settings().quality = "auto"; S.settings().favor = "balanced"; P.cls = 3; P.dev_tier = "high"
	P.tier = from; P.home = gpu_home if gpu_home != "" else from; P.dyn_scale = 1.0; P.probe = null; P.buckets.clear(); P.gpu_ms = null; P.cpu_ms = 4.0
	P.apply_settings(); P.ok_since = 0.0; P._valid_from = 0.0; changes.clear(); worst.clear(); t += 1000.0; P._bk = P._fresh_bk(t)

func _init() -> void:
	await process_frame
	said = OS.get_cmdline_user_args().has("--v")
	S = root.get_node("Save"); S.data = S.fresh_save()
	root.size = Vector2i(3840, 2160)
	var G := GDScript.new(); G.source_code = STUB; G.reload()
	P = G.new(); root.add_child(P)
	await process_frame

	print("a swarm comes and goes (RTX 3060 Ti at 4K)")
	fresh("high"); play(30, 14, 7); ok(P.key() in ["high", "ultra"] and P.look.res > 0.6, "steady on high at full detail: %s %.2f" % [P.key(), P.look.res])
	var res0: float = P.look.res
	play(30, 60, 12, 400); ok(P.look.res < res0 * 0.9 or P.key() != "high", "the swarm eases it: %s %.2f" % [P.key(), P.look.res])
	var low: String = P.key(); var t0 := t; var back := -1.0
	for k in 90:
		play(1, 14, 7, 20)
		if back < 0 and P.idx(P.key()) >= P.idx("high") and P.look.res >= res0 - 0.01: back = (t - t0) / 1000.0
	ok(back > 0 and back < 60, "from %s back to high, full resolution, %.0f s after the swarm" % [low, back])
	for n in ["res", "flora", "far", "fine", "ink", "wear"]: ok(worst[n] < 0.08, "%s never moves by more than %.3f in a frame" % [n, worst[n]])

	print("a processor-bound swarm that costs it tiers")
	fresh("high"); play(20, 10, 7); play(40, 10, 24, 400); low = P.key(); ok(P.idx(low) < 3, "down to %s" % low)
	t0 = t; back = -1.0
	for k in 90:
		play(1, 10, 7, 20)
		if back < 0 and P.idx(P.key()) >= 3: back = (t - t0) / 1000.0
	ok(back > 0 and back < 60, "back to high after %.0f s" % back)

	print("the card gives no times")
	fresh("low", "high"); play(120, 12, 7, 0, 60, true); ok(P.key() == "high", "low to high: %s" % P.key())
	print("hitches every 5 s")
	fresh("low", "high"); play(120, 12, 7, 0, 60, false, 5.0); ok(P.idx(P.key()) >= 3, "low to high: %s" % P.key())
	print("144 Hz")
	fresh("low", "high"); play(120, 12, 5, 0, 144); ok(P.idx(P.key()) >= 3, "low to high: %s" % P.key())
	print("Low remembered from an old save as the best")
	fresh("low"); play(120, 10, 7); ok(P.idx(P.key()) >= 3, "low to high: %s" % P.key())

	print("a load that stays, just over what High can do: no swinging")
	for c in [[23.0, 9.0], [30.0, 9.0], [40.0, 9.0], [12.0, 17.5]]:
		fresh("high"); play(60, c[0], c[1], 200); changes.clear()
		var slow := 0; var all := 0
		for k in 600:
			var f0 := frames; play(1, c[0], c[1], 200); all += 1
			if frames - f0 < 55: slow += 1
		ok(changes.size() <= 10, "card %.0f ms, processor %.0f ms: %d tier changes in ten minutes, on %s at %.2f" % [c[0], c[1], changes.size(), P.key(), P.look.res])
		if c[1] < 16.0: ok(slow <= 60, "  smooth in %d of %d s" % [all - slow, all])

	print("a level picked by hand stays")
	for q in ["low", "high"]:
		S.settings().quality = q; P.apply_settings(); changes.clear(); var r: float = P.look.res
		play(30, 5, 4); play(20, 80, 30, 400); play(30, 5, 4)
		ok(changes.is_empty() and P.key() == q and is_equal_approx(P.look.res, r), "%s stays %s" % [q, P.key()])
	print("PERF CLIMB ", "PASS" if fails.is_empty() else "FAIL %s" % [fails])
	quit(0 if fails.is_empty() else 1)
