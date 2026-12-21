extends SceneTree
## A cinematic trailer shot of real play on Crimson Bridges (realm 10): a big castle, a full ring of towers, a horde on the east
## roads, the captain fighting, Raijin walking in. One shot per run (camera on scripted rails, HUD hidden), under Movie Maker
## so the game's own sound is rendered offline with the frames:
##   xvfb-run -a godot --rendering-driver vulkan --path . --write-movie /tmp/tr/s1/f.png --fixed-fps 30 \
##     --resolution 1920x804 --script tests/trailer.gd -- --shot=1
## Prints "TRAILER_START <frame>" (the first frame of the shot; earlier frames are setup) and "TRAILER_END <frame>".
## Shots (frames at 30 fps, cut on the bars of Gears of the Shogun at 105 bpm): 1 aerial over the march (137) | 2 low tracking
## beside the horde (69) | 3 towers firing (69) | 4 captain katana flurry (69) | 5 captain hammer leap slam (69) |
## 6 Raijin low-angle push-in (69) | 7 castle crane-up (69).

const FPS := 30.0
const MAP := 9
const LEN := {1: 137, 2: 69, 3: 69, 4: 69, 5: 69, 6: 69, 7: 69}
const EAST := [7, 8, 9]   # the east roads' path indices on Crimson Bridges

var shot := 1
var t := 0.0        # seconds into the shot
var n := 0          # frames into the shot
var cam: Camera3D
var G: Node; var E: Node; var C: Node; var B: Node; var W: Node
var boss: Variant = null
var _done := {}
var _fr := 0
var stills := ""

func at(sec: float, key: String) -> bool:
	if t >= sec and not _done.has(key):
		_done[key] = true
		return true
	return false

func _init() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="): shot = int(a.substr(7))
		if a.begins_with("--stills="): stills = a.substr(9)
	seed(1000 + shot)
	var S: Dictionary = root.get_node("Save").settings()
	S.quality = "ultra"; S.intros = false; S.tips = false
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	G = root.get_node("Game"); E = root.get_node("Enemies"); C = root.get_node("Captain"); B = root.get_node("Battle")
	W = root.get_node("World")
	for i in 20: await _frame()
	G.dev_enter(MAP)
	for i in 20: await _frame()
	G.dev.opts.wall = true; G.dev.opts.god = true
	root.get_node("Castle").set_stage(46)
	seed(77)
	G.dev.act("fill")
	seed(1000 + shot)
	C.player_input = false
	G.dev.act("look", [10])
	var mi := AudioServer.get_bus_index("MusicMix")
	if mi >= 0: AudioServer.set_bus_mute(mi, true)
	cam = Camera3D.new(); root.add_child(cam); cam.fov = 38.0; cam.near = 0.1; cam.far = 5000.0
	_hide_ui()
	_quality()
	await _setup()
	_hide_ui()
	print("TRAILER_START ", _fr)
	while n < LEN[shot]:
		_drive()
		_camera()
		cam.current = true
		E.render()
		await _frame()
		if stills != "" and n in [0, LEN[shot] / 2, LEN[shot] - 1]:
			root.get_texture().get_image().save_jpg("%s/s%d_%03d.jpg" % [stills, shot, n], 0.85)
		t += 1.0 / FPS; n += 1
	print("TRAILER_END ", _fr)
	quit()

func _frame() -> Signal:
	_fr += 1
	return process_frame

func _hide_ui() -> void:
	for l in root.find_children("*", "CanvasLayer", true, false):
		if l.name != "Screen": l.visible = false

## the best the renderer has: 4x MSAA + 1.5x supersampling, a soft bloom on the hot bits (muzzle flashes, fire, sparks)
func _quality() -> void:
	var vp := root.get_viewport()
	vp.msaa_3d = Viewport.MSAA_4X
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = 1.5
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	var env: Environment = W.env.environment if W.get("env") else null
	if env:
		env.glow_enabled = true
		env.glow_intensity = 0.35
		env.glow_strength = 0.9
		env.glow_bloom = 0.0
		env.glow_hdr_threshold = 1.15
		env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE

# ------------------------------------------------------------------------------------------------- the field
func _horde(paths: Array, per: int, s0: float, s1: float, kinds: Array, brutes := 0.12) -> void:
	for pi in paths:
		var p: GamePath = B.paths[pi]
		for i in per:
			var s := lerpf(s0, s1, (i + randf()) / per)
			var o := {"grown": true}
			if randf() < brutes: o = {"grown": true, "brute": true, "scale": 2.2}
			var e: Variant = E.spawn(kinds[randi() % kinds.size()], p, s, randf_range(-2.6, 2.6), o)
			if e != null: e.wave_idx = 30

func _sim(sec: float) -> void:
	var k := int(sec * 60.0)
	for i in k:
		G.step_sim(1.0 / 60.0)
		if i % 60 == 59: await _frame()

func _setup() -> void:
	var kinds := ["kohitsuji", "ne", "inu", "usagi", "hitsuji", "uma", "tora", "ushi", "inoshishi", "saru", "komainu"]
	match shot:
		1:
			_horde(EAST, 28, 0.0, 120.0, kinds)
			_horde([0, 12, 14], 14, 20.0, 110.0, kinds)
			await _sim(3.0)
		2:
			_horde([9], 40, 20.0, 110.0, kinds, 0.18)
			await _sim(2.0)
		3:
			_horde(EAST, 22, 60.0, 150.0, kinds)
			await _sim(6.0)
		4, 5:
			_place_captain(Vector3(58, 0, 0))
			_horde([9, 8], 22, 95.0, 135.0, kinds, 0.08)
			await _sim(1.0)
			_face_foes(9.0 if shot == 4 else 11.0)
		6:
			_horde(EAST, 14, 40.0, 120.0, kinds)
			boss = E.spawn("raijin", B.paths[9], 70.0, 0.0, {})
			await _sim(2.0)
		7:
			_horde(EAST + [0, 1, 3, 10, 12, 14], 14, 95.0, 165.0, kinds)
			await _sim(4.0)

func _place_captain(p: Vector3) -> void:
	C.x = p.x; C.z = p.z; C.y = C.ground_y(p.x, p.z)
	C.yaw = -PI / 2.0; C.cam_yaw = C.yaw

## stand d m in front of the nearest foes, facing them
func _face_foes(d: float) -> void:
	var f: Array = E.nearest_n(C.x, C.z, 400, 1)
	if f.is_empty(): return
	var tgt := Vector3(f[0].x, 0, f[0].z)
	var dir := (tgt - Vector3(C.x, 0, C.z)).normalized()
	C.x = tgt.x - dir.x * d; C.z = tgt.z - dir.z * d
	C.y = C.ground_y(C.x, C.z)
	C.yaw = atan2(dir.x, dir.z); C.cam_yaw = C.yaw

func _aim_at_foes() -> void:
	var f: Array = E.nearest_n(C.x, C.z, 60, 1)
	if f.size(): C.cam_yaw = atan2(f[0].x - C.x, f[0].z - C.z)

func _click() -> void:
	C.inp.atk_down = true; C.inp.atk = true; C.inp.atk_held = 0.0

## the captain's hands, per shot
func _drive() -> void:
	if shot != 4 and shot != 5: return
	var I: Dictionary = C.inp
	if I.atk and I.atk_held >= 0.0 and not _holding(): I.atk = false
	_aim_at_foes()
	if shot == 4:
		I.move = Vector2(0, 1) if t < 0.5 else Vector2.ZERO
		for k in 5:
			if at(0.45 + k * 0.36, "cut%d" % k): _click()
	else:
		if at(0.0, "hammer"): C.arms.set_main(C, "hammer", 0)
		if at(0.1, "hcharge"): _click()
		if t > 0.1 and t < 1.35: I.atk = true; I.atk_held += 1.0 / FPS
		if at(1.35, "hgo"): I.atk = false

func _holding() -> bool:
	return shot == 5 and t > 0.1 and t < 1.35

# ------------------------------------------------------------------------------------------------- the camera rails
static func _ease(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return lerpf(x, x * x * (3.0 - 2.0 * x), 0.6)

func _gy(x: float, z: float) -> float: return W.height(x, z)

func _put(pos: Vector3, look: Vector3, fov := 38.0) -> void:
	# a breath of hand-held drift
	var h := Vector3(sin(t * 1.7 + shot) * 0.06, sin(t * 2.3 + shot * 2.0) * 0.05, cos(t * 1.3) * 0.06)
	cam.fov = fov
	cam.global_position = pos + h
	cam.look_at(look, Vector3.UP)

func _camera() -> void:
	var k := _ease(t / (LEN[shot] / FPS))
	match shot:
		1:   # high over the east road, gliding in behind the march toward the castle
			var p := Vector3(165, 48, -48).lerp(Vector3(72, 16, -26), k)
			var l := Vector3(70, 0, -12).lerp(Vector3(0, 10, 0), k)
			_put(p, l, 40.0)
		2:   # at the horde's shoulder, low, tracking with them; the castle beyond
			var f := _follow([9], 2)
			var side := Vector3(-0.25, 0, 1).normalized()
			var p := f + side * lerpf(6.0, 5.0, k) + Vector3(lerpf(2.0, -2.0, k), 0, 0)
			p.y = maxf(_gy(p.x, p.z), _gy(f.x, f.z)) + 2.2
			var l := f.lerp(Vector3(0, 6, 0), 0.25) + Vector3(0, 1.0, 0)
			_put(p, l, 32.0)
		3:   # in the killing ground by the east road as the towers open up
			var p := Vector3(52, 0, -14).lerp(Vector3(47, 0, -12), k)
			p.y = _gy(p.x, p.z) + lerpf(4.0, 4.6, k)
			var l := Vector3(50, 3, 2).lerp(Vector3(54, 3, 2), k)
			_put(p, l, 38.0)
		4, 5:   # side-on, close, drifting round him
			var cp := Vector3(C.x, C.y, C.z)
			var fwd := Vector3(sin(C.yaw), 0, cos(C.yaw))
			var rt := fwd.cross(Vector3.UP)
			var a := lerpf(0.75, 0.35, k) if shot == 4 else lerpf(0.5, 0.15, k)
			var off := (rt * cos(a) - fwd * sin(a)) * (7.0 if shot == 4 else 8.0)
			var p := cp + off + Vector3(0, 5.5 if shot == 4 else 2.6, 0)
			var l := cp + fwd * (2.0 if shot == 4 else 3.0) + Vector3(0, 1.2, 0)
			cam.near = 1.0
			_put(p, l, 36.0)
		6:   # under Raijin, pushing in as he comes
			var b := Vector3(boss.x, 0, boss.z) if boss != null and boss.alive else Vector3(60, 0, 2)
			b.y = _gy(b.x, b.z)
			var dir := (Vector3(0, b.y, 0) - b).normalized()
			var p := b + dir * lerpf(36.0, 25.0, k) - dir.cross(Vector3.UP) * 9.0
			p.y = _gy(p.x, p.z) + 1.2
			_put(p, b + Vector3(0, lerpf(7.0, 8.5, k), 0), 40.0)
		7:   # from the foot of the walls up over the castle, the field burning all round
			var p := Vector3(48, 5, 52).lerp(Vector3(88, 40, 80), k)
			var l := Vector3(0, 14, 0).lerp(Vector3(0, 6, 0), k)
			_put(p, l, 42.0)

## the middle of the foes on these paths nearest the castle side of the column (the shot-2 dolly)
func _follow(paths: Array, _skip: int) -> Vector3:
	var acc := Vector3.ZERO; var cnt := 0
	for e in E.list:
		if not e.alive: continue
		if not (B.paths.find(e.path) in paths): continue
		if e.x < 55.0 or e.x > 95.0: continue
		acc += Vector3(e.x, 0, e.z); cnt += 1
	if cnt == 0: return Vector3(75, 0, -5)
	return acc / cnt
