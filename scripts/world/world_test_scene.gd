extends Node3D
## scenes/world/world_test.tscn: loads one map (user arg --map=N, default 0) with the strategic camera. Keys 1-9, 0, -, = pick a map.

func _ready() -> void:
	var m := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--map="):
			m = int(a.substr(6))
	load_map(m)

func load_map(m: int) -> void:
	World.build(m, 0, self)
	if Cam.camera == null:
		Cam.attach()
	Cam.reset(0, 4)

func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed:
		var keys := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0, KEY_MINUS, KEY_EQUAL]
		var i := keys.find(e.keycode)
		if i >= 0:
			load_map(i)

func _process(_dt: float) -> void:
	if World.built_ok:
		World.update_plots(Time.get_ticks_msec() / 1000.0)
