extends SceneTree
## The screen's flashes go away by themselves: a real overdrive in a tower and a heavy blow on the captain, in play, at x3 and on pause.
##   godot --headless --path . --script tests/flash_test.gd   (~20 s). In a window add -- --out=<dir> for before / flash / after pictures.
var bad := 0
func ok(what: String, good: bool) -> void:
	print("  %s  %s" % ["ok  " if good else "FAIL", what])
	if not good: bad += 1

## real seconds, and enough frames for them (a step is at most 0.1 s: a slow software renderer needs longer)
func wait(s: float) -> void:
	var f0 := Engine.get_process_frames()
	await create_timer(s, true, false, true).timeout
	while Engine.get_process_frames() - f0 < s * 10.0 + 1.0: await process_frame

var out := ""
func shot(n: String) -> void:
	if out == "": return
	await process_frame
	root.get_texture().get_image().save_png(out.path_join(n + ".png"))

func _init() -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.trim_prefix("--out=")
	await process_frame
	root.add_child(load("res://scenes/main.tscn").instantiate())
	var G := root.get_node("Game"); var P := root.get_node("Possess"); var L = root.get_node("FX").look; var C := root.get_node("Captain")
	for i in 10: await process_frame
	G.dev_enter(0)
	for i in 10: await process_frame
	var pl = root.get_node("World").plots[0]; pl.open = true
	var id := ""
	for k in root.get_node("KsData").table("towers"): if root.get_node("KsData").table("towers")[k].br != "A": id = k; break
	var t = G.raise_tower(pl, P.form_path(id)[0], true)
	P.enter(t)
	await wait(2.0)
	await shot("before")
	P.overdrive()
	ok("an overdrive flashes (%.2f)" % L.flash, L.flash > 0.05)
	await process_frame
	await shot("flash")
	await wait(2.5)
	ok("the flash is gone 2.5 s later (%.3f)" % L.flash, L.flash == 0.0)
	ok("the picture is told so (%s)" % L._scr.material.get_shader_parameter("flash"), float(L._scr.material.get_shader_parameter("flash")) == 0.0)
	await shot("after")
	P.exit(true)
	C._hurt_flash(0.8)
	await wait(3.0)
	ok("a heavy blow's red edge is gone 3 s later (%.3f)" % L.hurt, L.hurt == 0.0)
	Engine.time_scale = 3.0; L.flash = 0.35
	await wait(0.1)
	ok("at x3 the flash still lasts its real time (%.2f)" % L.flash, L.flash > 0.05)
	Engine.time_scale = 1.0
	L.flash = 0.35; L.hurt = 0.8; paused = true
	await wait(3.0)
	ok("both fade while the game is paused (%.3f, %.3f)" % [L.flash, L.hurt], L.flash == 0.0 and L.hurt == 0.0)
	paused = false
	print("FLASH TEST %s" % ("PASS" if bad == 0 else "FAIL"))
	quit(1 if bad else 0)
