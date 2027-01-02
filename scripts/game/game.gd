extends Node
## Autoload `Game`: V6.2 section 30 GAME (game.js ~44917-47085), the glue that ties every ported system into one game.
## - Boot -> title (an attract battle behind the menus, camera orbiting) -> campaign -> battle -> results -> next realm.
## - The FIXED SIMULATION STEP (V6.2 batch 43): Battle (+ siege + Enemies), Towers, Combat, Castle, Loot, Villagers, Meta and the
##   Bot step here at Perf.sim_hz (60 a second; 40 Low; 30 Lite; 0.04 s steps at x2/x3), on Godot's physics tick. Game speed
##   x1/x2/x3 is Engine.time_scale with the tick rate raised to match, so a step is always the same length of game time.
##   Music and Sfx run on the real clock (KsAu.now), so speed never touches the music.
## - Input routing between strategic view / on foot / possessed / menus (V6.2 Game.handleKeys); clicking plots and towers.
## - The tower-side bits of Battle V6.2 kept on Battle (raiseTower / upgrade / buyRepair) and the build / upgrade cards.
## - Victory / defeat screens, Save & Quit, resume (SAVE.run), hit-stop and slow-mo, and `simulate()` for headless sims.
## Systems are reached through Nb so a missing port is skipped, never an error.

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")
@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")

const TARGET_MODES := ["first", "last", "strong", "close"]
const TOWER_UP_EASE := [0.45, 0.06]   # V6.2 TOWER_UP.easeIn / easeK
const TOWER_UP_HOLD := 1.1            # V6.2 TOWER_UP.hold: the view stays on a tower while it rebuilds itself
const SIM_SYS := ["Towers", "Units", "Combat", "Bosses", "Castle", "Loot", "Villagers", "Meta"]   # Units = separate + unstick + Crowd + Guards

var speed_log: Node             # each wave's speed, in a small file on this computer
var state := "boot"          # boot | title | battle
var speed := 1:
	set(v): speed = clampi(v, 1, 3); _apply_speed()
var paused := false          # V6.2 Game.paused (the tree pause is UI's; this one only holds the sim)
var bot := KsBot.new()
var dev: KsDevMode               # V6.2 batch 49 Developer Mode (scripts/game/dev_mode.gd)
var photo: KsPhoto             # the photo mode (scripts/game/photo.gd)
var triumph: KsTriumph         # a realm won: the people, the fireworks (scripts/game/triumph.gd)
var cine: KsCine                 # V6.2 batch 35 cinematics: letterbox + the castle's fall (scripts/game/cine.gd)
var story: KsStory               # V6.2 StoryCine: the opening story, once (scripts/game/story.gd)
var threat: KsThreat             # V6.2 Threat: red edge glow toward off-screen hordes, boss pips, the hunt list (scripts/game/threat.gd)
var warm: KsWarm                 # loads what the battle will need before it needs it (scripts/game/warm.gd)
var loading: KsLoading           # the loading screen of a start, gone once the title is in view (scripts/game/loading.gd)
var camera: Camera3D
var scene: Node3D             # the 3D root the battle draws under (main.tscn)
var real_t := 0.0
var sim_t := 0.0
var frame_n := 0
var hit_stop_t := 0.0
var up_freeze: Variant = null   # {t, T}: a tower rebuilding itself before the camera holds time (V6.2 batch 53)
var up_hold := false
var feats: RefCounted            # scripts/game/feats.gd: his streak, the wave held
var swarm: RefCounted            # scripts/game/swarm.gd: the great swarms, and foes that leave the road for him
var gold_ram: RefCounted         # scripts/game/gold_ram.gd: the gilded runaway, every fourth wave
var dares: RefCounted            # scripts/game/dares.gd: one small thing to try, every second wave
var slow_mo_t := 0.0
var slow_mo_k := 1.0
var slow_mo_dur := 0.0
var attract_t := 0.0
var attract_wave := 6.0
var orbit_a := 0.0
var last_key_t := {}
var errs := {}
var _ext_idle_t := 0.0
var _down_at := Vector2.ZERO
var _sim_rate := 60.0
var _in_sim := false
var _simulating := false     # inside simulate(): nothing is drawn, so no Interp
var interp_on := true          # tests can turn Interp off to compare
var interp := KsInterp.new()     # V6.2 Interp (batch 43): foes, troops and shots drawn between their last two fixed steps

## Runs a callable every frame at a given process priority (Interp: apply before everything draws, restore after).
class _FrameHook extends Node:
	var f: Callable
	func _process(_dt: float) -> void: f.call()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	dev = KsDevMode.new(); dev.name = "DevMode"; add_child(dev)
	cine = KsCine.new(); cine.name = "Cine"; add_child(cine)
	photo = KsPhoto.new(); photo.name = "Photo"; add_child(photo)
	triumph = KsTriumph.new(); triumph.name = "Triumph"; add_child(triumph)
	story = KsStory.new(); story.name = "Story"; add_child(story)
	threat = KsThreat.new(); threat.name = "Threat"; add_child(threat)
	warm = KsWarm.new(); warm.name = "Warm"; add_child(warm)
	feats = load("res://scripts/game/feats.gd").new()
	dares = load("res://scripts/game/dares.gd").new()
	gold_ram = load("res://scripts/game/gold_ram.gd").new()
	swarm = load("res://scripts/game/swarm.gd").new()
	for h in [["SimHalfB", -200000, _half_b],
			["InterpApply", -100000, _interp_apply], ["InterpRestore", 100000, func(): interp.restore()], ["PaceEnd", 1 << 29, _pace_end]]:
		var n := _FrameHook.new(); n.name = h[0]; n.process_priority = h[1]; n.f = h[2]; add_child(n)
	get_tree().physics_frame.connect(_pace_mark); get_tree().process_frame.connect(_pace_mark)
	speed_log = preload("res://scripts/ui/speed_log.gd").new(); speed_log.name = "SpeedLog"; add_child(speed_log)
	_actions()
	KsNet.from_args(self)
	Bus.on("victory", func(info = null, _b = null, _c = null): _on_end(true, info))
	Bus.on("defeat", func(info = null, _b = null, _c = null): _on_end(false, info))
	Bus.on("captainControl", func(on = null, _b = null, _c = null): Nb.do("Hud", "setField", [bool(on)]))
	Bus.on("relic", func(rel = null, _b = null, _c = null):
		var B := Nb.node("Battle")
		if B and B.active and not B.attract:
			B.new_charms.append(rel))
	Bus.on("castleUp", func(_a = null, _b = null, _c = null): if Nb.v("Battle", "active", false): Nb.do("Captain", "onCastleUp"))

## Key actions owned by the game loop (added at run time so project.godot stays conflict-free, like Captain's)
func _actions() -> void:
	var keys := {
		g_call_wave = [KEY_ENTER, KEY_KP_ENTER, KEY_N], g_auto = [KEY_J], g_speed = [KEY_P], g_pause = [KEY_SPACE],
		g_castle = [KEY_O], g_weapons = [KEY_I], g_target = [KEY_T], g_enhance = [KEY_G], g_repair = [KEY_R], g_upgrade = [KEY_U] }
	for a in keys:
		if InputMap.has_action(a): continue
		InputMap.add_action(a)
		for k in keys[a]:
			var ev := InputEventKey.new(); ev.physical_keycode = k
			InputMap.action_add_event(a, ev)

# ================================================================================================= boot
## main.tscn calls this once: the 3D root and the camera every system draws through.
func boot(root3d: Node3D, cam: Camera3D = null) -> void:
	scene = root3d
	camera = Nb.do("Cam", "attach", [cam]) if Nb.node("Cam") else cam
	if camera == null:
		camera = Camera3D.new(); scene.add_child(camera); camera.current = true
	_take_sim()
	Nb.do("Enemies", "attach", [scene])
	if KsLoading.wanted(get_tree()):
		loading = KsLoading.new(); loading.name = "Loading"; add_child(loading)
		await loading.step(0.12)
	to_title()
	# `-- --realm=N` (1-12) jumps straight into that realm's battle: handy for checks and screenshots
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--realm="): start_battle(clampi(int(a.substr(8)) - 1, 0, 11), null)
	if loading: loading.reveal(_drawn_under())

func _drawn_under() -> Array: return [scene, Nb.node("FX"), Nb.node("Ground"), Nb.node("Combat"), Nb.node("Units"), Nb.node("Loot"), Nb.node("Frac"), Nb.node("Castle"), Nb.node("Towers")]

func _loading_up() -> bool: return is_instance_valid(loading) and loading.busy()

## the first battle of a session starts behind the loading screen too: after an update its first frames compile shaders
var _covered := false
func _cover() -> void:
	var on := is_instance_valid(loading)
	if not KsLoading.wanted(get_tree()) or (on and loading.realm < 0) or (_covered and not on): return
	if not on: loading = KsLoading.new(); loading.name = "Loading"; add_child(loading)
	loading.in_view.connect(func(): if state == "battle" and not story.on: Nb.do("Hud", "title_card"))   # its first showing passed unseen
	if _covered: loading.uncover(); return
	_covered = true
	warm.hold = true
	loading.reveal(_drawn_under(), warm)

## the way into a realm: its picture is on the screen before the field is built (UI.start_battle waits for this)
func loading_card(mi: int) -> void:
	if is_instance_valid(loading) or not KsLoading.wanted(get_tree()): return
	loading = KsLoading.new(); loading.name = "Loading"; loading.realm = mi; add_child(loading)
	await loading.step(0.35)

## Every system that ticks itself in tests is stepped here instead (V6.2 SIM_SYS order).
func _take_sim() -> void:
	var B := Nb.node("Battle")
	if B: B.manual = true
	for n in ["Towers", "Combat", "Units"]:
		var s := Nb.node(n)
		if s and s.get("auto_tick") != null: s.auto_tick = false
	_apply_speed()

## x1 / x2 / x3; the title, and the captain's fall (CapRescue: a scene to be seen), always run at x1
func _sp() -> int: return 1 if state == "title" or (Captain.rescue != null and Captain.rescue.on) else speed

## steps a game second: what the graphics level and the horde ask for, and no more than the pace allows
func _hz(sp: int) -> float:
	var hz := float(Nb.do("Perf", "sim_hz", [float(sp)], 60.0))
	return minf(hz, _long_hz(sp)) if _pace_long else hz
func _long_hz(sp: int) -> float: return PACE_HZ_LAST if sp == 1 and _pace_last else PACE_HZ if sp == 1 and not _pace_slow else PACE_HZ_FAST

var _sp_was := 1
func _apply_speed() -> void:
	var sp := _sp(); _sp_was = sp
	var hz := _hz(sp)
	_sim_rate = hz
	var n := clampi(roundi(hz * sp), 15, 240)
	Engine.time_scale = float(sp) * n / (hz * sp) if hz * sp >= 15.0 else float(sp)   # (n is hz * sp but for rounding: a step is always the same game time)
	Engine.physics_ticks_per_second = n
	# Steps one frame may run to catch up (_pace_look): what this frame rate needs, and one more
	Engine.max_physics_steps_per_frame = mini(ceili(hz * sp / 20.0) + 1, _pace_cap)

# ================================================================================================= the pace
## The battle's clock always runs at the speed he chose (Noah, Jan 1: big fights must not go into slow motion). When steps and frames together no
## longer fit, the work gives way, not the clock: at x1 the steps become longer (30 a second instead of 60-40, what the horde governor does
## with 260 foes anyway; foes and shots are drawn between steps, so they move as smoothly). x2 / x3 run 25 a game second, 20 in a great crowd.
## The cost of a step and of the rest of a frame is measured five times a second.
const PACE_MS := 15.0          # a frame's scripts and steps; the rest of the 16.7 is the renderer's share
const PACE_FLOOR := 30.0         # a frame at x2 / x3 in the worst of a crowd
const PACE_EVEN := 16.0         # a frame with two steps at x3: past this the steps go to one a frame
const PACE_EVERY := 0.2        # real seconds between looks
const PACE_TIGHT := 10.5       # that budget when frames keep coming late although the average fits (kills come in bursts): see _pc_strain
var pace_on := DisplayServer.get_name() != "headless"   # sims and tests run at the full rate
const PACE_HZ := 30.0          # steps a game second when they are long
## x1 with long steps: the share of real time its steps may take. A frame must run the steps of its own length, so it lasts rest / (1 - share): at 0.5 twice the
## rest, at 0.9 ten times, past 1 it never ends (Twin Roads, waves 79 to 88: 175 ms a frame). Above PACE_SHARE the steps go to 20 a second; back to 30
## once those would take PACE_BACK at most
const PACE_SHARE := 0.45
const PACE_BACK := 0.3
## the last way out at x1, only in the heaviest seconds of a late castle: where 20 steps would fill this much of the clock any single hitch starts that slide
const PACE_LAST := 0.55
const PACE_HZ_LAST := 15.0
const PACE_HZ_FAST := 20.0     # ... and at x2 / x3 (25 otherwise): when even the frames of PACE_FLOOR can't hold them all, and at x3 in a crowd (PACE_EVEN)
var _pace_long := false        # long steps now
var _pace_slow := false        # the longer ones at x1
var _pace_last := false        # the longest
var _pace_cap := 64            # steps one frame may run
var _pace_t := 0.0
var _pc_sim := 0.0             # ms in steps, ms in frames outside them, steps and frames since the last look
var _pc_rest := 0.0
var _pc_steps := 0
var _pc_frames := 0
var _pc_t0 := -1
var _pc_us := 0                # usec of steps in this frame, and how many
var _pc_n := 0
var frame_steps := 0           # the last frame's (the speed log)
var _pc_c := 0.0               # smoothed ms a step / ms a frame outside the steps
var _pc_r := 0.0
var _pc_late := 0              # frames since the last look that took longer than a 60 Hz frame has
var _pc_strain := 0.0          # 0..1: up within half a second of late frames, down over twenty seconds (the speed must not flutter)
var _pc_dt := 1.0 / 60.0       # smoothed real seconds a frame

func _pace_mark() -> void:
	if _pc_t0 < 0: _pc_t0 = Time.get_ticks_usec()

## a frame is over. One long frame (a menu built, a chain of kills) is no sign of a heavy battle: it counts for twice the usual at most
func _pace_end() -> void:
	if _pc_t0 < 0: return
	var sim := _pc_us / 1000.0; var rest := (Time.get_ticks_usec() - _pc_t0) / 1000.0 - sim
	if _running() and not get_tree().paused:
		_pc_sim += minf(sim, 2.0 * _pc_c * maxi(1, _pc_n) + 1.0) if _pc_c > 0.0 else sim
		_pc_rest += minf(rest, 2.0 * _pc_r + 1.0) if _pc_r > 0.0 else minf(rest, 8.0)
		_pc_steps += _pc_n; _pc_frames += 1
		if sim + rest > 16.0: _pc_late += 1
	frame_steps = _pc_n
	_pc_t0 = -1; _pc_us = 0; _pc_n = 0

func _pace_clear() -> void:
	_pc_sim = 0.0; _pc_rest = 0.0; _pc_steps = 0; _pc_frames = 0; _pc_late = 0; _pace_t = 0.0

func _pace_look(real_dt: float) -> void:
	_pace_t += real_dt
	_pc_dt = lerpf(_pc_dt, clampf(real_dt, 1.0 / 240.0, 0.1), 0.05)
	if _pace_t < PACE_EVERY: return
	if not pace_on or not _running() or _pc_steps == 0 or _pc_frames == 0:
		_pace_clear()
		if (_pace_long or _pace_cap != 64) and (not pace_on or not _running()): _pace_long = false; _pace_slow = false; _pace_last = false; _pace_cap = 64; _pc_c = 0.0; _pc_strain = 0.0; _apply_speed()
		return
	var c := _pc_sim / _pc_steps; var r := maxf(0.0, _pc_rest / _pc_frames)
	_pc_strain = clampf(_pc_strain + (0.34 if _pc_late > 1 else 0.1 if _pc_late == 1 else -0.01), 0.0, 1.0)
	_pace_clear()
	# quick to see a surge grow, slow to believe it is over
	_pc_c = c if _pc_c <= 0.0 else lerpf(_pc_c, c, 0.5 if c > _pc_c else 0.2)
	_pc_r = r if _pc_r <= 0.0 else lerpf(_pc_r, r, 0.5 if r > _pc_r else 0.2)
	var sp := _sp()
	# steps a frame can hold, against what the clock needs with short steps. Back to short ones only with room to spare (no fluttering)
	var fit := maxf(0.1, (lerpf(PACE_MS, PACE_TIGHT, _pc_strain) - _pc_r) / maxf(0.05, _pc_c))
	var need := float(Nb.do("Perf", "sim_hz", [float(sp)], 60.0)) * sp / 60.0
	var most := maxi(1, floori((PACE_FLOOR - _pc_r) / maxf(0.05, _pc_c)))   # steps in the longest frame allowed at x2 / x3
	var back := 1.3 if _pace_long else 1.0
	var long := fit < need * back if sp == 1 else most * 1000.0 / maxf(16.7, _pc_r + most * _pc_c) < need * 60.0 * back
	# x3 takes 75 steps a second: one frame in four holds two. Where those no longer fit the screen's 16.7 ms, 60 a second are one in each
	if sp > 2 and not long: long = (_pc_r + 2.0 * _pc_c) * back > PACE_EVEN
	var slow := sp == 1 and long and _pc_c * PACE_HZ / 1000.0 > (PACE_BACK if _pace_slow else PACE_SHARE)
	var last := slow and _pc_c * PACE_HZ_FAST / 1000.0 > (PACE_LAST * 0.7 if _pace_last else PACE_LAST)
	var was := [_pace_slow, _pace_last]; _pace_slow = slow; _pace_last = last
	# steps in one frame: what this frame rate needs to keep real time, one more for a late frame, and as many as fit. A single hitch
	# beyond that is not caught up (piling its steps onto the next frame would make that one late too); a low frame rate always is
	var hz := minf(_sim_rate, _long_hz(sp)) if long else _sim_rate
	var cap := maxi(ceili(hz * sp * _pc_dt + 1.0), floori(fit))
	# at x2 / x3 a frame never runs more steps than fit in PACE_FLOOR: past that every late frame would owe the next one more, down to a slide
	# show. Only there, in the very biggest crowds, x3 eases off. x1 always gets its steps
	if sp > 1: cap = mini(cap, most)
	if long == _pace_long and was == [slow, last] and cap == _pace_cap: return
	_pace_long = long; _pace_cap = cap
	_apply_speed()

# ================================================================================================= the fixed step
func _physics_process(dt: float) -> void:
	if not _running(): return
	var t0 := Time.get_ticks_usec()
	var k := 1.0
	if hit_stop_t > 0.0: k = 0.04
	elif slow_mo_t > 0.0: k = slow_mo_k + (1.0 - slow_mo_k) * pow(1.0 - clampf(slow_mo_t / maxf(0.01, slow_mo_dur), 0, 1), 3)
	if Nb.v("Possess", "state", "") == "enter": k *= 0.35
	if split_on:
		_flush_b()   # the last step's second half, if no frame has run it yet (sim rate near the frame rate)
		_step_a(dt * k)
		_b_dt = dt * k; _b_frame = frame_n
	else: step_sim(dt * k)
	_pc_us += Time.get_ticks_usec() - t0; _pc_n += 1

func _running() -> bool:
	var B := Nb.node("Battle")
	if B == null or not B.active or paused: return false
	if state == "battle" and _loading_up(): return false
	if B.state == "defeat" or (B.state == "victory" and not B.attract): return false
	if story.on or up_hold: return false
	var intro: Variant = Nb.v("Hud", "intro")   # a new foe's close-up holds time (V6.2 FoeIntro.hold)
	if intro is Object and intro.get("hold"): return false
	return true

## One fixed step of the whole battle (V6.2 Game.stepSim): every system guarded on its own.
func step_sim(dt: float) -> void:
	_step_a(dt)
	_step_b(dt)

## In play a step is cut in two (split_on): the first half (foes, then towers) runs on the physics tick, the rest (troops, shots,
## bosses, castle, loot...) at the start of the next frame, before anything is drawn. At the horde governor's 30 Hz on a 60 Hz
## screen that puts half a step's work on each frame instead of a whole step on every other one. Same systems, same order,
## same dt, so the same battle; only the frame the second half lands on moves. Sims and tests call step_sim (both halves).
var split_on := true
const SIM_A := ["Towers"]                  # SIM_SYS entries in the first half; the rest of SIM_SYS is the second
var _b_dt := -1.0                          # the second half still owed (< 0: none)
var _b_frame := -1

func _step_a(dt: float) -> void:
	sim_t += dt
	_in_sim = true
	if not _simulating and Nb.node("Enemies"): interp.capture(Enemies.list, Nb.v("Units", "list", []), Nb.v("Combat", "projs", []))   # V6.2 Interp.capture (sims draw nothing)
	_guard("battle", func(): Nb.do("Battle", "step", [dt]))   # Battle.update + Waves.siege + Enemies.update
	for n in SIM_A:
		var s := Nb.node(n)
		if s and s.has_method("update"): _guard(n, func(): s.update(dt))
	_in_sim = false

func _step_b(dt: float) -> void:
	_in_sim = true
	for n in SIM_SYS:
		if n in SIM_A: continue
		var s := Nb.node(n)
		if s and s.has_method("update"): _guard(n, func(): s.update(dt))
	if bot.on: _guard("bot", func(): bot.update(dt, self))
	_in_sim = false

func _half_b() -> void:
	if _b_dt < 0.0 or frame_n == _b_frame: return
	var t0 := Time.get_ticks_usec()
	_flush_b()
	_pc_us += Time.get_ticks_usec() - t0

func _flush_b() -> void:
	if _b_dt < 0.0: return
	var dt := _b_dt
	_b_dt = -1.0
	_step_b(dt)

var prof_on := false   # tests (sim_test --prof, surge_profile) set it: usec per system summed in prof, worst single call in prof_worst
var prof := {}
var prof_worst := {}
func _guard(name: String, f: Callable) -> void:
	# GDScript has no try/catch: a failing call logs and returns null. Count calls so a test can spot a dead system.
	if not prof_on:
		f.call(); return
	var t0 := Time.get_ticks_usec()
	f.call()
	var us := Time.get_ticks_usec() - t0
	prof[name] = int(prof.get(name, 0)) + us
	if us > int(prof_worst.get(name, 0)): prof_worst[name] = us

# ================================================================================================= per frame
## V6.2 Interp.apply (Game.frame, just before the camera and drawing): only while the fixed step is running, at the fraction of the
## way to the next tick. Shots are redrawn here (Combat draws them in its step).
func _interp_apply() -> void:
	if not interp_on or not _running() or _simulating or Engine.time_scale <= 0.0:
		interp.clear(); return
	interp.apply(Engine.get_physics_interpolation_fraction())
	if interp.on: Nb.do("Combat", "render")

func _process(delta: float) -> void:
	var real_dt := minf(0.1, delta / maxf(Engine.time_scale, 1e-3))
	real_t += real_dt; frame_n += 1
	_pace_look(real_dt)
	# V6.2 reads Perf.simH every frame: the horde governor (batch 51) drops the sim to 45/40/30 Hz while a big horde is on the
	# field, and a tier change moves it too. Only speed changes used to reach the physics tick, so the governor never acted.
	var sp := _sp()
	if sp != _sp_was or not is_equal_approx(_hz(sp), _sim_rate): _apply_speed()
	if hit_stop_t > 0.0: hit_stop_t -= real_dt
	elif slow_mo_t > 0.0: slow_mo_t -= real_dt
	if up_freeze != null: _update_up_freeze(real_dt)
	if state == "title": _update_attract(real_dt)
	var gdt := real_dt * Engine.time_scale * (0.04 if hit_stop_t > 0.0 else (slow_mo_k if slow_mo_t > 0.0 else 1.0)) if _running() else 0.0
	cine.update(real_dt, gdt); triumph.update(real_dt)
	if not _loading_up(): story.update(real_dt)
	if state == "battle":
		_watchdog(real_dt)
		_keep_mouse()
	var W := Nb.node("World")
	if W and W.get("built_ok") and W.fell: W.fell.step(real_dt if triumph.on else gdt)
	if W and W.get("built_ok") and W.has_method("update_plots"):
		var sel: Variant = Nb.v("Hud", "sel")
		W.update_plots(real_t, KsU.g(sel, &"plot", sel) if sel is Object else sel)

## An evolution is built before your eyes: the world, the captain and the foes stand still while the camera holds on the tower; as the
## view turns back to him time eases in again. Never longer than 3 s (V6.2 Game.upFreeze). The tower's own animation runs on real time.
func freeze_for(t: Object) -> void:
	if KsNet.shared(): return
	var TW := Nb.node("Towers")
	if TW and state == "battle" and not bot.on and TW.tower_up_busy(t) and Nb.do("Cam", "hold_on", [t, TOWER_UP_HOLD], false):
		up_freeze = {"t": t, "T": 0.0}; up_hold = true

func _update_up_freeze(real_dt: float) -> void:
	up_freeze.T += real_dt
	var s: Variant = Nb.v("Cam", "show")
	up_hold = s != null and is_same(s.t, up_freeze.t) and s.dir > 0 and float(s.get("hold", 0.0)) > 0.0 and up_freeze.T < 3.0 and bool(Nb.v("Battle", "active", false))
	if up_hold: Nb.do("Towers", "tower_up_update", [real_dt]); return
	up_freeze = null; slow_mo_t = 0.0
	slow_mo(TOWER_UP_EASE[0], TOWER_UP_EASE[1], true)

## the mouse belongs to whoever drives (on foot, in a tower, on the keep) whenever no menu is up: whatever let go of it, a view that
## cannot be turned never lasts longer than a frame. Alt-tabbing away frees it; the first click or the window's focus takes it back.
func _keep_mouse() -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or DisplayServer.get_name() == "headless": return
	var C := Nb.node("Captain")
	if C == null or not C.player_input or get_tree().paused or paused or not DisplayServer.window_is_focused(): return
	if not (C.ctl or Nb.v("Possess", "active") != null or Nb.v("Keep", "active", false)): return
	if str(Nb.v("UI", "mode", "none")) != "none" or Nb.v("UI", "choice_open", false) or dev.panel or story.on or cine.on: return
	if str(Nb.v("Battle", "state", "")) in ["victory", "defeat", "breach"]: return
	var intro: Variant = Nb.v("Hud", "intro")
	if intro is Object and intro.get("hold"): return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

## a view nobody drives goes back to the captain (V6.2 batch 7 watchdog; there is no map view to fall back to any more)
func _watchdog(real_dt: float) -> void:
	var C := Nb.node("Captain"); var K := Nb.node("Cam")
	if K == null: return
	var st: String = str(Nb.v("Battle", "state", ""))
	if K.mode in ["external", "strategic"] and C and C.alive() and not C.ctl and not C.chase and C.mode != "leap" and not bot.on and B_live() and not Nb.v("Possess", "active") and not Nb.v("Keep", "active", false) \
			and str(Nb.v("UI", "mode", "none")) == "none" and not (st in ["victory", "defeat", "breach"]):
		_ext_idle_t += real_dt
		if _ext_idle_t > 0.25:
			_ext_idle_t = 0.0
			resume_control()
	else: _ext_idle_t = 0.0

func B_live() -> bool:
	var B := Nb.node("Battle")
	return B != null and B.active and not B.attract and bool(B.sword_start)

## With this many foes on the field the clock is nobody's toy: cuts, parries, dodges and slams came so thick in a crowd that their held
## moments ran together into one slow fight. Shake, sparks, sound and the axe sticking in its foe still sell each blow.
const CROWD := 30
const SLOW_GAP := 4.0          # seconds of real time between two slow moments of his in a smaller fight
var _slow_at := -99.0
func crowded() -> bool: return int(Nb.v("Enemies", "count", 0)) >= CROWD

func hit_stop(t: float) -> void:
	if KsNet.shared(): return   # one clock for two players
	if Nb.v("Battle", "attract", false) or bot.on: return
	if crowded(): return
	hit_stop_t = maxf(hit_stop_t, minf(0.12, t))

## scene: part of a scene (his fall, the breach, the castle's rise, a tower's evolution), whatever the field holds
func slow_mo(t: float, k: float, scene := false) -> void:
	if KsNet.shared(): return
	if Nb.v("Battle", "attract", false) or bot.on or str(Save.settings().get("reduceFlash", "")) == "motion": return
	if not scene:
		if crowded() or (slow_mo_t <= 0.0 and real_t - _slow_at < SLOW_GAP): return
		_slow_at = real_t
	if slow_mo_t <= 0.0 or k <= slow_mo_k: slow_mo_k = k; slow_mo_dur = t
	slow_mo_t = maxf(slow_mo_t, t)

# ================================================================================================= state transitions
## V6.2 Game.startBattle (UI calls it from the campaign map, Continue, Restart and the results' Next realm).
func startBattle(i: int, run: Variant = null) -> void: start_battle(i, run)
func start_battle(mi: int, run: Variant = null) -> void:
	_b_dt = -1.0   # a half step owed to the last battle is dropped with it
	Nb.do("Perf", "on_battle")
	Nb.do("UI", "clear")
	get_tree().paused = false
	paused = false; hit_stop_t = 0.0; slow_mo_t = 0.0; up_freeze = null; up_hold = false
	if cine.on or cine._bars_on: cine.on = false; cine.t = 0.0; cine.bars(false)
	_leave_controls()
	bot.on = false
	var B := Nb.node("Battle")
	if B == null: return
	if B.active and not B.attract and B.state == "victory": B.keep_break()   # on from the victory screen: the won battle stays as it stands
	B.attract = false
	if not (KsNet.co and KsNet.co.in_it): B.take_up(mi, run)
	Save.data.stats.battles = float(Save.data.stats.get("battles", 0)) + 1
	Nb.do("Loot", "reset")
	B.new_charms = []
	B.rank0 = int(Save.data.get("rank", 0))
	B.start(mi, run)
	warm.battle(mi)
	state = "battle"
	speed = 1
	Nb.do("Hud", "build"); Nb.do("Hud", "show_hud", [true])
	var K := Nb.node("Cam")
	if K: K.mode = "strategic"; K.reset(0.0, 2.0)
	if B.sword_start: _captain_to_gate(mi, run)
	if story.want(): story.start()
	Nb.do("Music", "want_map", [mi]); Nb.do("Music", "battle")
	Nb.do("Sfx", "ambience", [str(Nb.v("World", "region_key"))])
	Bus.emit("gameState", "battle")
	_cover()

## the captain stands outside the gate, facing the side the first wave comes from, and takes control (V6.2 swordStart)
func _captain_to_gate(mi: int, run: Variant) -> void:
	var C := Nb.node("Captain"); var B := Nb.node("Battle")
	if C == null or C.rig == null: return
	var gates: Array = Nb.do("Waves", "active_gates", [mi, B.wave + 1 if run else 1], [0])
	var sp := sector_point(int(gates[0]) if gates.size() else 0)
	var a := atan2(sp.x, sp.y)
	var cs: Object = B.castle()
	var r0: float = (cs.outer_r() if cs.has_method("outer_r") else 12.0) + 2.5
	C.x = sin(a) * r0; C.z = cos(a) * r0; C.y = C.ground_y(C.x, C.z); C.yaw = a
	C.take_control(camera)
	C.cam_yaw = a

## V6.2 sectorPoint: 60 m out towards a gate's camps
func sector_point(gi: int) -> Vector2:
	var m: Variant = Nb.v("World", "map")
	if not (m is Dictionary) or not m.has("gates") or m.gates.is_empty(): return Vector2(0, 60)
	var g: Dictionary = m.gates[gi % m.gates.size()]
	var s := Vector2.ZERO
	for si in g.spawns: s += Vector2(m.spawns[int(si)][0], m.spawns[int(si)][1])
	return s.normalized() * 60.0 if s.length() > 0.001 else Vector2(0, 60)

## after a results screen (endless mode) hand control straight back (V6.2 resumeControl)
func resumeControl() -> void: resume_control()
func resume_control() -> void:
	var B := Nb.node("Battle")
	if B == null or not B.active or B.attract: return
	Nb.do("Hud", "show_hud", [true])
	var C := Nb.node("Captain")
	if Nb.v("Possess", "active") or Nb.v("Keep", "active", false) or (C and C.ctl): return
	if C and C.has_method("in_castle") and C.in_castle(): return
	if C and C.alive() and C.mode != "leap":
		C.take_control(camera)
		if C.ctl: return
	var K := Nb.node("Cam")
	if K and K.mode != "fly": K.mode = "strategic"

## the title's Developer's World button (V6.2 DevMode.enter)
func dev_enter(i := 0) -> void: dev.enter(i)

func toTitle(to_campaign := false) -> void: to_title(to_campaign)
func to_title(to_campaign := false) -> void:
	_b_dt = -1.0
	if dev.on and not dev.leaving:   # out of the sandbox: the real save back
		dev.exit()
		if to_campaign: Nb.do("UI", "campaign")
		return
	if KsNet.co and KsNet.co.in_it and not KsNet.co.leaving:   # out of a friend's battle: his own save back
		KsNet.co.leave()
		if to_campaign: Nb.do("UI", "campaign")
		return
	if KsNet.rival and KsNet.rival.begun() and not KsNet.rival.leaving:   # out of a Rival Castles match: his own save back
		KsNet.rival.leave()
		if to_campaign: Nb.do("UI", "campaign")
		return
	if cine.on or cine._bars_on: cine.on = false; cine.t = 0.0; cine.bars(false)
	if story.on: story.finish()
	_leave_controls()
	var B := Nb.node("Battle")
	if B and B.active and not B.attract: B.keep_break(); B.quit()
	get_tree().paused = false
	paused = false; speed = 1
	Nb.do("Hud", "show_hud", [false])
	var U := Nb.node("UI")
	if U: U.pause_open = false
	start_attract()
	warm.captain()   # his body, read while the menus are up, for the battle to come
	if U:
		if to_campaign: U.campaign()
		else: U.title()
	Nb.do("Music", "title")

func _leave_controls() -> void:
	var P := Nb.node("Possess")
	if P and P.active: P.exit(true)
	Nb.do("Keep", "exit", [true])
	var C := Nb.node("Captain")
	if C and C.ctl: C.release_control()

## the title screen's battle: random vowed towers on every plot of a realm you have reached, the camera circling the castle
func start_attract() -> void:
	state = "title"
	_apply_speed()
	var B := Nb.node("Battle")
	if B == null: return
	var n := clampi(int(Save.data.get("unlocked", 1)), 1, 12)
	var mi := randi() % n
	B.attract = true
	var Cs := Nb.node("Castle")
	if Cs and "sim_p" in Cs: Cs.sim_p = null   # Battle.start borrows this realm's expected castle for the title
	B.start(mi, null, true)
	B.attract = true
	var W := Nb.node("World")
	for pl in (W.plots if W else []):
		pl.open = true
		var brs := ["heisha", "onmyo", "yagura"] if Nb.node("Units") else ["onmyo", "yagura"]   # barracks need the Units port
		var t: Variant = raise_tower(pl, brs[randi() % brs.size()], true)
		if t == null: continue
		for k in 3:
			if k == 2 and randf() > 0.7: break
			var o: Array = _real_opts(t)
			if o.is_empty(): break
			t.no_anim = true; t.choose(o[randi() % o.size()], false); t.no_anim = false
		t.stars = randi() % 3; t.compute_stats()
	B.wave = int(attract_wave)
	B.state = "between"; B.between_t = 1.0
	bot.on = false
	Nb.do("Hud", "show_hud", [false])
	orbit_a = randf() * TAU
	var K := Nb.node("Cam")
	if K: K.mode = "external"
	attract_t = 0.0

func _update_attract(real_dt: float) -> void:
	attract_t += real_dt
	orbit_a += real_dt * 0.05
	var W := Nb.node("World")
	if camera == null or W == null or not W.get("built_ok"): return
	var r := 52.0
	var tx := cos(orbit_a) * r; var tz := sin(orbit_a) * r
	var ch := float(W.castle_h)
	var ty := maxf(W.height(tx, tz), ch) + 22.0 + sin(attract_t * 0.2) * 4.0
	camera.position = Vector3(tx, ty, tz)
	camera.look_at(Vector3(cos(orbit_a + 2.5) * 10.0, ch + 2.0, sin(orbit_a + 2.5) * 10.0))
	camera.fov = 46.0
	var st: String = str(Nb.v("Battle", "state", ""))
	if st == "victory" or st == "defeat" or attract_t > 150.0:
		attract_wave += 3.0
		start_attract()

## results: the victory / defeat screens after V6.2's pause, with the mouse freed
func _on_end(won: bool, info: Variant) -> void:
	var B := Nb.node("Battle")
	if B == null or B.attract or bot.on: return
	var d := Dictionary(info) if info is Dictionary else {}
	if won: d.merge({"newCharms": B.new_charms})
	var after_cine := not won and cine.t >= cine.dur and not cine.on   # the breach cinematic already held the moment
	var mine: int = B.nth
	get_tree().create_timer(1.6 if won else (0.05 if after_cine else 1.4)).timeout.connect(func():
		if state != "battle" or B.nth != mine: return   # (he may be in another battle by now)
		_leave_controls()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if won and not triumph.begin(func(): Nb.do("UI", "victory", [d]), d.get("stand")): Nb.do("UI", "victory", [d])
		elif not won: Nb.do("UI", "defeat", [d]))

# ================================================================================================= towers (V6.2 Battle bits)
## raise a tower on an open plot (V6.2 Battle.raiseTower). free = attract/sim: no build right spent.
func raise_tower(pl: Variant, branch_id: String, free := false) -> Variant:
	var B := Nb.node("Battle"); var TW := Nb.node("Towers")
	if B == null or TW == null or not bool(KsU.g(pl, &"open", false)) or KsU.g(pl, &"tower", null) != null: return null
	if not free and not B.attract and not B.use_right(): return null
	var t: Tower = TW.create(pl)
	t.choose(branch_id, not (free or B.attract))
	t.xp += float(Nb.do("Meta", "start_xp", [], 0.0))
	t.add_kills(float(Nb.do("Meta", "start_kills", [], 0.0)))
	B.stats.upgrades = int(B.stats.get("upgrades", 0)) + 1
	Bus.emit("towerBuilt", t)
	if not B.attract:
		Nb.do("Sfx", "play", ["build", {"x": t.x, "z": t.z}])
		KsU.fx(&"smoke", [t.x, t.y + 0.5, t.z, 12, 2.5, [0.55, 0.5, 0.45], 0.6, 1.4, 1.2])
	return t

## evolve or vow a tower (V6.2 Battle.upgrade)
func upgrade(t: Variant, id: String) -> bool:
	if t == null or not t.can_upgrade(): return false
	var lvl: int = t.level
	if not t.choose(id): return false
	var B := Nb.node("Battle")
	if B: B.stats.upgrades = int(B.stats.get("upgrades", 0)) + 1
	Bus.emit("towerUpgraded", t, lvl + 1)
	Nb.do("Sfx", "play", ["vow" if t.level == 4 else "upgrade", {"x": t.x, "z": t.z, "level": t.level}])
	if t.has_method("check_god"): t.check_god()
	return true

## V6.2 Tower.buyRepair
func repair(t: Variant) -> bool:
	if t == null or not t.form: return false
	if t.has_method("buy_repair"): return t.buy_repair()
	var c: float = t.repair_cost()
	if c <= 0 or not Nb.do("Loot", "spend", [c], false): return false
	t.repair(1e9)
	Nb.do("Sfx", "play", ["repair", {"x": t.x, "z": t.z}])
	Bus.emit("repaired", t)
	return true

func cycleTarget(t: Variant) -> void: cycle_target(t)
func cycle_target(t: Variant) -> void:
	if t == null or not t.form: return
	t.mode = TARGET_MODES[(TARGET_MODES.find(t.mode) + 1) % TARGET_MODES.size()]
	t.mode_set = true
	Nb.do("Sfx", "play", ["ui"])

func enhance(t: Variant) -> bool:
	if t == null or not t.form: return false
	if t.enhance(): return true
	Nb.do("Sfx", "play", ["deny"])
	Nb.do("Hud", "tell", ["Upgrade costs %d gold" % int(t.enhance_cost())])
	return false

func _real_opts(t: Variant) -> Array:
	var T: Dictionary = KsData.table("towers")
	var o: Array = t.options()
	if Nb.node("Units") == null: o = o.filter(func(id): return not (T.has(id) and T[id].st.get("kind") == "units"))
	return o

## the build cards for an empty plot (V6.2 Hud.renderPlotPanel / pickBuild): free, keys 1-2-3
func offer_build(pl: Variant) -> void:
	var B := Nb.node("Battle")
	var tw: Variant = Nb.v("UI", "tw")   # the UI port's tower cards (scripts/ui/tower_ui.gd) when present
	if B == null or pl == null: return
	if not bool(KsU.g(pl, &"open", false)):
		Nb.do("Hud", "tell", ["Locked plot · opens when you break the next warlord"]); return
	if B.sword_start and B.rights <= 0:
		var nk: int = B.next_unlock_kills()
		Nb.do("Hud", "tell", ["Break %d more foe%s to earn a tower" % [maxi(0, nk - int(B.stats.get("earn", 0))), "" if nk - int(B.stats.get("earn", 0)) == 1 else "s"] if nk else "Hold this wave to earn the next tower"])
		Nb.do("Sfx", "play", ["deny"]); return
	if tw is Object and tw.has_method("build"): tw.build(pl); return
	var cards := []
	var ids := ["heisha", "onmyo", "yagura"]
	for id in ids:
		var T: Dictionary = KsData.entry("towers", id)
		var br: Dictionary = Nb.v("UI", "BRANCH", {}).get(T.get("br", "A"), {})
		cards.append({"name": T.get("name", id), "jp": T.get("jp", ""), "desc": str(T.get("desc", "")).split("\n")[0], "col": br.get("color", "#d7b05a"), "pic": ["towers", id], "tag": br.get("name", "")})
	Nb.do("UI", "choice", ["Build a tower", "Free · pick one", cards, func(i):
		var t: Variant = raise_tower(pl, ids[i])
		if t != null: Nb.do("Hud", "done_hint", ["build"])
		_relock()])

## the upgrade cards (V6.2 pickUpgrade): the next forms, or at Tier III the vows
func offer_upgrade(t: Variant) -> void:
	if t == null or not t.form: return
	if not t.can_upgrade():
		Nb.do("Sfx", "play", ["deny"]); Nb.do("Hud", "tell", ["Not ready · this tower earns its next form by breaking foes"]); return
	var tw: Variant = Nb.v("UI", "tw")
	if tw is Object and tw.has_method("upgrade_choice"): tw.upgrade_choice(t); return
	var opts := _real_opts(t)
	if opts.is_empty(): return
	if t.level == 3:
		Nb.do("UI", "vows", [t, func(vid): upgrade(t, vid); _relock()]); return
	var cards := []
	for id in opts:
		var T: Dictionary = KsData.entry("towers", id)
		var br: Dictionary = Nb.v("UI", "BRANCH", {}).get(T.get("br", "A"), {})
		cards.append({"name": T.get("name", id), "jp": T.get("jp", ""), "desc": str(T.get("desc", "")).split("\n")[0], "col": br.get("color", "#d7b05a"), "pic": ["towers", id], "tag": "Tier %s" % ["", "I", "II", "III"][clampi(int(T.get("tier", 1)), 0, 3)]})
	Nb.do("UI", "choice", ["Evolve the tower", str(KsData.entry("towers", t.form).get("name", t.form)), cards, func(i): upgrade(t, opts[i]); _relock()])

## a menu closed: the mouse goes back to whoever drives (captain, possessed tower)
func _relock() -> void:
	if Nb.v("Captain", "ctl", false) or Nb.v("Possess", "active"): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

## the open plot in front of the captain, within reach of E, or null
func near_plot() -> Variant:
	var C := Nb.node("Captain"); var W := Nb.node("World")
	if C == null or W == null: return null
	var best: Variant = null; var bs := 1e9
	var f := Vector2(sin(C.cam_yaw), cos(C.cam_yaw))
	for pl in W.plots:
		if not pl.open or pl.tower != null: continue
		var d := Vector2(pl.x - C.x, pl.z - C.z)
		var dl := d.length()
		if dl > 7.5: continue
		var s := dl - d.dot(f) / maxf(dl, 1.0) * 3.0
		if s < bs: bs = s; best = pl
	return best

## the tower the upgrade keys act on: the possessed one, the selected one, or the one the captain faces
func u_tower() -> Variant:
	var P: Variant = Nb.v("Possess", "active")
	if P: return P
	var sel: Variant = Nb.v("Hud", "sel")
	if sel is Tower: return sel
	var C := Nb.node("Captain")
	if C and C.ctl and C.rig:   # beside it, not merely in leap range: anywhere else U is his own upgrades
		var t: Variant = C.interact_target(C.hop_range)
		if t != null and Vector2(t.x - C.x, t.z - C.z).length() <= 8.5: return t
	return null

# ================================================================================================= input (V6.2 Game.handleKeys)
func _unhandled_input(ev: InputEvent) -> void:
	if state != "battle" or get_tree().paused or story.on or cine.on: return
	var B := Nb.node("Battle")
	if B == null or not B.active or B.state == "breach": return
	if str(Nb.v("UI", "mode", "none")) != "none": return
	var C := Nb.node("Captain")
	var on_foot: bool = C != null and C.ctl
	var in_tower: bool = Nb.v("Possess", "active") != null or Nb.v("Keep", "active", false)
	if ev.is_action_pressed("g_call_wave"):
		if B.call_wave(): Nb.do("Sfx", "play", ["ui"])
		return _ok()
	if ev.is_action_pressed("g_auto"):
		B.set_auto(not bool(Save.settings().get("autoWave", false))); Nb.do("Sfx", "play", ["ui"]); return _ok()
	if ev.is_action_pressed("g_upgrade") and Nb.v("UI", "tw") == null:   # else the UI port's TowerMenu answers U
		var t: Variant = u_tower()
		if t != null: offer_upgrade(t)
		return _ok()
	# O = Castle Upgrades, I = Weapons from anywhere in battle (V6.2 batch 37b / 17), once the UI port has those screens
	if ev.is_action_pressed("g_castle"):
		if Nb.node("UI").has_method("openCastle"): Nb.do("Sfx", "play", ["ui"]); Nb.do("UI", "openCastle"); return _ok()
		if not on_foot and not in_tower and Nb.node("Hud"):   # until then: the castle panel (stage + the upgrades button)
			var cur: Variant = Nb.v("Hud", "sel")
			Nb.do("Hud", "select", [null if (cur is String and cur == "castle") else "castle"]); return _ok()
	if ev.is_action_pressed("g_weapons") and Nb.node("UI").has_method("openWeapons"): Nb.do("Sfx", "play", ["ui"]); Nb.do("UI", "openWeapons"); return _ok()
	if ev.is_action_pressed("g_speed"): Nb.do("Hud", "cycle_speed"); Nb.do("Hud", "tell", ["Game speed %d×" % speed]); return _ok()
	if in_tower: return   # possession and the keep read their own keys
	if on_foot:
		if ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode >= KEY_0 and ev.physical_keycode <= KEY_9:
			var pl: Variant = _plot_by_key(ev.physical_keycode)
			if pl != null and pl.tower != null and pl.tower.form:
				if Vector2(pl.tower.x - C.x, pl.tower.z - C.z).length() <= C.foot_reach(): _req(pl.tower)
				else: Nb.do("Sfx", "play", ["deny"]); Nb.do("Hud", "tell", ["Walk up to the tower first · you can only leap from tower to tower"])
			return _ok()
		if ev.is_action_pressed("g_enhance"):
			var t2: Variant = C.interact_target(C.hop_range)
			if t2 != null: enhance(t2)
			return _ok()
		if ev.is_action_pressed("g_target"):   # T on foot: repair the tower beside him (V6.2 batch 24)
			var t3: Variant = C.interact_target(C.hop_range)
			if t3 != null and t3.form and t3.dur < t3.dur_max and not repair(t3):
				Nb.do("Sfx", "play", ["deny"]); Nb.do("Hud", "tell", ["Not enough gold to repair"])
			return _ok()
		return
	# the castle menu: the panel, the tower bar, the plots in view (Captain._village_key: E, Q, F out; UI: Esc)
	var sel: Variant = Nb.v("Hud", "sel")
	if ev.is_action_pressed("g_pause"): Nb.do("UI", "toggle_pause"); return _ok()
	if ev.is_action_pressed("g_target") and sel is Tower: cycle_target(sel); return _ok()
	if ev.is_action_pressed("g_enhance") and sel is Tower: enhance(sel); return _ok()
	if ev.is_action_pressed("g_enhance") and sel is String and sel == "castle": Nb.do("Hud", "upgrade_all"); return _ok()   # E, G, E: in, every tower up, out
	if ev.is_action_pressed("g_repair") and sel is Tower and sel.dur < sel.dur_max:
		if not repair(sel): Nb.do("Sfx", "play", ["deny"]); Nb.do("Hud", "tell", ["Not enough gold to repair"])
		return _ok()
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode >= KEY_0 and ev.physical_keycode <= KEY_9:
		var pl: Variant = _plot_by_key(ev.physical_keycode)
		if pl == null or not pl.open: return
		var code := int(ev.physical_keycode)
		if pl.tower != null and last_key_t.get(code, -9.0) > real_t - 0.35 and C:
			_req(pl.tower); last_key_t[code] = -9.0
		else:
			last_key_t[code] = real_t
			_select_plot(pl)
		return _ok()
	# clicks on the field: a plot or tower is picked on release (a drag pans the camera instead)
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed: _down_at = ev.position
		elif ev.position.distance_to(_down_at) < 6.0:
			# V6.2 Hud.rallyMode: the click puts the selected barracks' squad there (or is refused)
			if Nb.v("Hud", "rally_mode", false) and sel is Tower:
				var gr: Variant = Nb.do("Cam", "ground_at", [ev.position.x, ev.position.y])
				if gr is Vector3 and Nb.do("Units", "set_rally", [sel, gr.x, gr.z], false):
					Nb.node("Hud").rally_mode = false; Nb.do("Sfx", "play", ["ui"])
				else: Nb.do("Sfx", "play", ["deny"])
				return _ok()
			var pl2: Variant = pick_plot(ev.position)
			if pl2 != null: _select_plot(pl2, ev.double_click); _ok()
			elif sel != null: Nb.do("Hud", "select", [null])

func _ok() -> void: get_viewport().set_input_as_handled()

## the player asks for a tower: the captain leaps to a near one or runs to a far one, and the view follows (V6.2 requestTower)
func _req(t: Variant) -> void:
	var C := Nb.node("Captain")
	if C == null: return
	if C.has_method("request_tower"): C.request_tower(t, {"player": true})
	else: C.start_leap(t, true)

func _plot_by_key(code: int) -> Variant:
	var i := (code - KEY_0 + 9) % 10   # 1..9, 0 -> plots 0..9
	var W := Nb.node("World")
	return W.plots[i] if W and i < W.plots.size() else null

func _select_plot(pl: Variant, dbl := false) -> void:
	if pl.tower != null and pl.tower.form:
		if dbl: _req(pl.tower)
		else: Nb.do("Hud", "select", [pl.tower])
	else:
		Nb.do("Hud", "select", [null])
		offer_build(pl)

## the plot under a screen point (towers count by their footprint)
func pick_plot(sp: Vector2) -> Variant:
	var g: Variant = Nb.do("Cam", "ground_at", [sp.x, sp.y])
	if not (g is Vector3): return null
	var W := Nb.node("World")
	var best: Variant = null; var bd := 4.5
	for pl in (W.plots if W else []):
		var d := Vector2(pl.x - g.x, pl.z - g.z).length()
		if d < bd: bd = d; best = pl
	return best

# ================================================================================================= headless sims
## V6.2 simulate(o): a whole realm played by the Bot at a fixed 1/30 s step, no saves touched.
## o: map, plan, seed, waves, max_time (sim seconds), wall (ms), free, possess, force. Returns a report Dictionary.
func simulate(o: Dictionary = {}) -> Dictionary:
	var S := Save.settings()
	var prev_auto: Variant = S.get("autoWave", false)
	S.autoWave = true
	var t0 := Time.get_ticks_msec()
	var B := Nb.node("Battle")
	_take_sim()
	B.attract = true
	var Cs := Nb.node("Castle")   # V6.2: the castle a player would have on reaching this realm (o.castle, o.stage)
	var sc: Variant = o.get("castle")
	if sc == null and Cs and Cs.has_method("expected_castle"): sc = Cs.expected_castle(int(o.get("map", 0)), false)
	if sc is Dictionary and o.has("stage") and "RELIC_DEFS" in Cs:
		sc.relics = Cs.RELIC_DEFS.slice(0, clampi(int(o.stage) - 1, 0, 87)).map(func(r): return r.id)
	B.sim_castle = sc
	B.start(int(o.get("map", 0)))
	B.sim_castle = null
	B.attract = true
	bot.enable(str(o.get("plan", "random")), int(o.get("seed", 1)))
	bot.continue_free = bool(o.get("free", false)); bot.force_opt = o.get("force"); bot.possess_sim = bool(o.get("possess", false))
	var dt := 1.0 / 30.0
	var steps := 0; var max_en := 0; var min_g := 1.0
	var max_steps := int(float(o.get("max_time", 3600.0)) / dt)
	var log := []
	var end := {"s": ""}
	var un1: Callable = Bus.on("waveStart", func(w = null, _b = null, _c = null): log.append({"w": w, "gate": B.gate, "t": roundi(B.stats.time), "en": Nb.v("Enemies", "count", 0), "ms": 0.0}))
	var un2: Callable = Bus.on("attractEnd", func(_a = null, _b = null, _c = null): end.s = B.state)
	var step_us := 0; var worst_us := 0
	_simulating = true; interp.clear()
	while steps < max_steps:
		var a := Time.get_ticks_usec()
		step_sim(dt)
		var us := Time.get_ticks_usec() - a
		step_us += us; worst_us = maxi(worst_us, us)
		steps += 1
		max_en = maxi(max_en, int(Nb.v("Enemies", "count", 0)))
		if not B.get("free") and B.gate_max > 0: min_g = minf(min_g, B.gate / B.gate_max)
		if end.s == "defeat": break
		if end.s == "victory":
			if not bot.continue_free: break
			B.state = "victory"; B.continue_free(); end.s = ""
		if o.has("waves") and B.wave >= int(o.waves) and B.state == "between": break
		if Time.get_ticks_msec() - t0 > int(o.get("wall", 600000)): break
	_simulating = false
	un1.call(); un2.call()
	bot.on = false; bot.possess_sim = false
	S.autoWave = prev_auto
	var towers := []
	for t in Nb.v("Towers", "list", []):
		if t.form: towers.append("%s%s*%d" % [t.form, "/" + str(t.vow) if t.vow else "", t.stars])
	var res := {"map": int(o.get("map", 0)), "plan": str(o.get("plan", "random")), "state": end.s if end.s != "" else B.state, "wave": B.wave, "waves_total": B.waves_total(),
		"gate": B.gate, "gate_max": B.gate_max, "min_gate": snappedf(min_g, 0.01), "sim_time": roundi(B.stats.time), "wall_ms": Time.get_ticks_msec() - t0,
		"steps": steps, "step_ms": float(step_us) / maxf(1, steps) / 1000.0, "worst_step_ms": worst_us / 1000.0, "max_enemies": max_en,
		"kills": B.stats.kills, "leaks": B.stats.leaks, "towers": towers, "log": log}
	B.cleanup()
	B.attract = false
	return res
