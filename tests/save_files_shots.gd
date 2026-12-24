extends SceneTree
## Pictures of the save files' screen, the title with its button, and the name box. ALWAYS with a HOME of its own (real files).
##   HOME=$(mktemp -d) xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/save_files_shots.gd -- --real-save --out=DIR [--size=1920x1080] [--ui=1]
var out := "shots"
func shot(n: String) -> void:
	for i in 14: await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [out, n]); print("shot ", n)
func _init() -> void:
	var size := Vector2i(1920, 1080); var ui := 1.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--ui="): ui = float(a.substr(5))
		if a.begins_with("--size="): size = Vector2i(int(a.substr(7).get_slice("x", 0)), int(a.get_slice("x", 1)))
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	root.size = size; var S := root.get_node("Save"); var U := root.get_node("UI"); var K := root.get_node("KsData")
	S.settings().ui = ui; U.apply_scale(); await create_timer(1.0).timeout
	U.title(); await shot("title_new")
	var d: Dictionary = S.data; d.unlocked = 6; d.capXp = 9000; d.rank = 14; d.castle.relics = K.table("relic_defs").slice(0, 20).map(func(r): return r.id)
	for m in U.MAPS.slice(0, 5): d.maps[m.id] = {"won": true, "best": 50}
	d.run = {"v": 4, "map": 5, "wave": 22}; d.label = "My long way to the castle"
	S.persist(); S.flush(); S.create(2); S.data.unlocked = 9; S.data.capXp = 30000; S.data.label = "Two thirds"
	for m in U.MAPS.slice(0, 8): S.data.maps[m.id] = {"won": true, "best": 50}
	S.create(3); S.play(1)
	var f := FileAccess.open(S.path_of(5), FileAccess.WRITE); f.store_string("{"); f.close()
	U.title(); await shot("title"); U.Saves.open(); await shot("files"); U.Saves._rename(1, S.title_of(1, S.data)); await shot("name"); U.Saves._erase(2, "Two thirds"); await shot("erase"); quit()
