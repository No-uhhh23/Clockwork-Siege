extends SceneTree
## Frac.boss: two siege engines and two giants die on map 0; their own bodies fall and break open (four moments).
## Run: xvfb-run -a godot --rendering-driver vulkan --path . --script tests/frac_boss_shot.gd [-- --out=shots/fx]

const IDS := ["kikkosha", "tekkosen", "nio", "ushioni"]

func _init() -> void:
	await process_frame
	var out := "shots/fx"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.substr(6)
	var B: Node = root.get_node("Battle"); var E: Node = root.get_node("Enemies"); var Bo: Node = root.get_node("Bosses")
	var FX: Node = root.get_node("FX"); var FR: Node = root.get_node("Frac")
	B.manual = true; Bo.manual = true; FX.manual = true
	B.start(0)
	E.process_mode = Node.PROCESS_MODE_DISABLED   # they stand where they are put
	for n in ["Captain", "Possess"]: if root.has_node(n): root.get_node(n).process_mode = Node.PROCESS_MODE_DISABLED
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 46; cam.current = true; cam.far = 900
	root.size = Vector2i(1600, 900)
	DirAccess.make_dir_recursive_absolute(out)
	var path: GamePath = B.path_for(0)
	var L := []
	for i in IDS.size():
		var e: Foe = E.spawn(IDS[i], path, 10.0 + i * 24.0, 0.0, {"scale": 0.8})
		e.dist = 3.0 + i
		e.boss_state.atk_cd = 99.0
		L.append(e)
	for k in 4: Bo.render(); FX.update(1.0 / 60); await process_frame
	var mid := Vector3.ZERO
	for e in L: mid += Vector3(e.x, e.y, e.z) / L.size()
	var far: Foe = L[0]; var dir := Vector3(far.x - mid.x, 0, far.z - mid.z).normalized().cross(Vector3.UP)
	cam.look_at_from_position(mid + dir * 70.0 + Vector3(0, 34, 0), mid + Vector3(0, 6, 0))
	print("cam ", root.get_viewport().get_camera_3d().global_position, " bosses ", Bo.inst.size(), " at ", L.map(func(e): return Vector3(e.x, e.y, e.z)))
	var t0 := Time.get_ticks_msec()
	for k in 40: FX.update(0.05)   # the cuts run on worker threads (Bus bossSpawn)
	for e in L: e.alive = false
	Bo.render()
	print("Frac.boss: ", FR.big.size(), " bodies in pieces (", Time.get_ticks_msec() - t0, " ms incl. cutting), cut kinds ", FR.BK.keys())
	var shots := [[30, "boss_a.png"], [100, "boss_b.png"], [180, "boss_c.png"], [260, "boss_d.png"]]
	var f := 0
	for s in shots:
		while f < s[0]:
			FX.update(1.0 / 60); await process_frame; f += 1
		root.get_texture().get_image().save_png(out.path_join(s[1]))
	print("FRAC BOSS SHOT saved ", out)
	quit()
