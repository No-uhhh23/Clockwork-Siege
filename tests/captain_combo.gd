extends SceneTree
## A rendered clip of the captain fighting on realm 1 with every sound and effect of brief 12: the katana flurry, the iai draw,
## jump + double jump, a dodge, foes' telegraphed blows (and his parries), the hammer's charged leap slam, the axes' bites and
## whirlwind, the musket's shots and reload, a shuriken throw. Run under Movie Maker so the audio is rendered offline:
##   xvfb-run -a godot --rendering-driver opengl3 --path . --write-movie /tmp/combo.avi --fixed-fps 30 --resolution 960x540 \
##     --script tests/captain_combo.gd
##   ffmpeg -i /tmp/combo.avi -c:v libx264 -crf 26 -pix_fmt yuv420p -c:a aac -b:a 160k combo.mp4
## Timeline (s): 0 run in | 2 katana flurry | 4.5 iai | 6.5 jump, double jump | 8 dodge | 8.5 foes swing at him |
## 11 hammer charge + leap slam | 14.5 axes: bites + whirlwind | 18.5 musket shots + reloads | 22 shuriken | 24 end

const FPS := 30.0
var C: Node
var t := 0.0
var _done := {}

func at(sec: float, key: String) -> bool:
	if t >= sec and not _done.has(key):
		_done[key] = true
		return true
	return false

func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	var G: Node = root.get_node("Game")
	for i in 30: await process_frame
	G.dev_enter(0)
	for i in 20: await process_frame
	C = root.get_node("Captain")
	C.player_input = false
	G.dev.act("n", [8]); G.dev.opts.wall = false
	for k in ["kohitsuji", "inu", "inu", "usagi", "hitsuji", "ne"]: G.dev.act("s", [k])
	for i in 150: await process_frame   # the wave walks in
	_face_foes(10.0)
	while t < 24.0:
		await process_frame
		t += 1.0 / FPS
		_drive()
	quit()

## stand d m in front of the nearest foes, facing them
func _face_foes(d: float) -> void:
	var E: Node = root.get_node("Enemies")
	var f: Array = E.nearest_n(C.x, C.z, 400, 1)
	if f.is_empty(): return
	var tgt := Vector3(f[0].x, 0, f[0].z)
	var dir := (tgt - Vector3(C.x, 0, C.z)).normalized()
	C.x = tgt.x - dir.x * d; C.z = tgt.z - dir.z * d
	C.y = C.ground_y(C.x, C.z)
	C.yaw = atan2(dir.x, dir.z); C.cam_yaw = C.yaw

func _aim_at_foes() -> void:
	var E: Node = root.get_node("Enemies")
	var f: Array = E.nearest_n(C.x, C.z, 60, 1)
	if f.size(): C.cam_yaw = atan2(f[0].x - C.x, f[0].z - C.z)

func _click() -> void:
	C.inp.atk_down = true; C.inp.atk = true; C.inp.atk_held = 0.0

func _drive() -> void:
	var I: Dictionary = C.inp
	if t < 8.5: _aim_at_foes()
	I.move = Vector2(0, 1) if t < 1.2 or (t > 9.5 and t < 10.3) else Vector2.ZERO
	I.sprint = t < 1.2
	if I.atk and I.atk_held >= 0.0 and not _holding(): I.atk = false
	# the katana flurry
	for k in 5:
		if at(2.0 + k * 0.38, "cut%d" % k): _click()
	# the iai: hold 1.1 s, let go
	if at(4.4, "iai"): _click()
	if t > 4.4 and t < 5.5: I.atk = true; I.atk_held += 1.0 / FPS
	if at(5.5, "iai_go"): I.atk = false
	if at(6.4, "tengu"):   # the double jump is the gear's Tengu Hop (V6.2): lend it for the clip
		var Ar: Node = root.get_node("Armory")
		Ar.power("tenguHop"); Ar._pw["tenguHop"] = 1.0
	if at(6.5, "jump"): I.jump_hit = true
	if at(6.85, "jump2"): I.jump_hit = true
	if at(8.0, "dodge"): I.dodge_hit = true; I.move = Vector2(1, 0)
	# 8.5-10.8: he stands his ground; the foes' blows come (a cut now and then for the parries' ripostes)
	if at(9.2, "c1"): _click()
	if at(10.4, "c2"): _click()
	# the hammer: charge to level 2+, the leap slam
	if at(11.0, "hammer"): C.arms.set_main(C, "hammer", 0); _aim_at_foes()
	if at(11.3, "hcharge"): _click()
	if t > 11.3 and t < 12.6: I.atk = true; I.atk_held += 1.0 / FPS
	if at(12.6, "hgo"): I.atk = false
	# the axes: three bites, then the whirlwind, then a throw
	if at(14.5, "axe"): C.arms.set_main(C, "axe", 0); _aim_at_foes(); _face_foes(2.6)
	for k in 3:
		if at(14.8 + k * 0.45, "bite%d" % k): _click()
	if at(16.3, "whirl"): _click()
	if t > 16.3 and t < 17.6: I.atk = true; I.atk_held += 1.0 / FPS
	if at(17.6, "wgo"): I.atk = false
	if at(18.0, "axthrow"): I.aim_down = true
	# the musket (bow line, second form): three shots, each reload heard step by step
	if at(18.6, "musket"): C.arms.set_main(C, "bow", 1); _face_foes(14.0)
	if t > 18.6 and t < 22.0: _aim_at_foes(); I.atk = fmod(t - 19.0, 1.0) < 0.1 and t > 19.0
	if at(22.2, "throw"): C.arms.set_main(C, "blade", 0); C.throws.pouch_fill(); C.throws.thr = "shuriken"; I.throw_hit = true

func _holding() -> bool:
	return (t > 4.4 and t < 5.5) or (t > 11.3 and t < 12.6) or (t > 16.3 and t < 17.6) or (t > 18.6 and t < 22.0)
