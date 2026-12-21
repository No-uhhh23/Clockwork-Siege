extends SceneTree
## Screenshots: the four siege engines on map 0, and the Long Shadow + the ten giants mid-swing (arms / heads / wings / tails up,
## the red telegraph rings where the blow will land), drawn by Bosses with their part pivots.
## Run (cloud): xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/bosses_shot.gd -- [--out=shots]

const ENGINES := ["kikkosha", "mannendokei", "kunikuzushi", "tekkosen"]
const GIANTS := ["kagebo", "gasha", "daidara", "nio", "raijin", "kagutsu", "karasu", "ushioni", "mukuro", "ozaru", "wanyudo"]

func _init() -> void:
	await process_frame
	var out := "shots"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.substr(6)
	var B: Node = root.get_node("Battle"); var E: Node = root.get_node("Enemies"); var Bo: Node = root.get_node("Bosses")
	B.manual = true; Bo.manual = true
	B.start(0)
	for n in ["Captain", "Possess"]: if root.has_node(n): root.get_node(n).process_mode = Node.PROCESS_MODE_DISABLED
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 46; cam.current = true; cam.far = 900
	root.size = Vector2i(1920, 1080)
	DirAccess.make_dir_recursive_absolute(out)
	var path: GamePath = B.path_for(0)
	# ---- the four engines in a row, facing the camera
	var placed := _row(E, Bo, path, ENGINES, 1.0, 24.0, 60.0, false)
	cam.look_at_from_position(Vector3(0, 14, 16), Vector3(0, 5, 60))
	await _frames(Bo, 6)
	root.get_texture().get_image().save_png(out.path_join("bosses_engines.png"))
	for e in placed: e.alive = false
	await _frames(Bo, 2); Bo.clear()
	# ---- the giants mid-swing, two rows
	placed = _row(E, Bo, path, GIANTS.slice(0, 6), 0.8, 30.0, 70.0, true)
	placed += _row(E, Bo, path, GIANTS.slice(6), 0.8, 30.0, 112.0, true)
	cam.look_at_from_position(Vector3(0, 30, 6), Vector3(0, 10, 86))
	await _frames(Bo, 8)
	root.get_texture().get_image().save_png(out.path_join("bosses_giants.png"))
	# ---- close: the Long Shadow and the Starving Bones with their blows coming down
	var k0: Foe = placed[0]; var g1: Foe = placed[1]
	var mid := Vector3((k0.x + g1.x) / 2, 0, (k0.z + g1.z) / 2)
	cam.look_at_from_position(mid + Vector3(-6, 10, -34), mid + Vector3(0, 9, 0))
	for e in placed:
		var W: Variant = e.boss_state.sw
		if W is Dictionary: W.t = W.wind * 0.97
	await _frames(Bo, 6)
	root.get_texture().get_image().save_png(out.path_join("bosses_giants_close.png"))
	print("SHOT saved bosses_engines.png, bosses_giants.png, bosses_giants_close.png (", Bo.inst.size(), " giants drawn, ", Bo.marks.items.size(), " telegraph rings)")
	quit()

## spawn the ids in a row across the view at depth z, facing the camera; giants are put into a swing (wound up, ring showing)
func _row(E: Node, Bo: Node, path: GamePath, ids: Array, sc: float, sp: float, z: float, swing: bool) -> Array:
	var L := []
	for i in ids.size():
		var e: Foe = E.spawn(ids[i], path, 10.0, 0.0, {"scale": sc})
		e.x = (i - (ids.size() - 1) / 2.0) * sp; e.z = z; e.y = KsU.ground_y(e.x, e.z); e.yaw = PI; e.dist = 3.0 + i
		if swing:
			var s: Dictionary = e.boss_state
			s.atk_cd = 99.0
			if e.id == "kagebo": Bo.kage_swing(e, s, "wall", null); s.sw.side = "AB"
			else: Bo.g_swing(e, s, "field", [{"x": e.x, "z": e.z - 12.0}])
			s.sw.t = s.sw.wind * 0.75
			for k in 3: Bo.g_warn(e, s.sw, 0.75, sc) if e.id != "kagebo" else Bo._ring(Bo.kage_impact(e, "AB").x, Bo.kage_impact(e, "AB").y + 0.15, Bo.kage_impact(e, "AB").z, 4.2 * sc * 1.15, Bo.GIANT_RED, 0.6)
		L.append(e)
	return L

func _frames(Bo: Node, n: int) -> void:
	for k in n:
		Bo.render()
		for it in Bo.marks.items: it.t = minf(it.t, it.life * 0.5)   # keep the rings alive while we look
		await process_frame
