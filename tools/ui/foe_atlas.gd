extends SceneTree
## Small pictures of every foe and boss in one atlas (assets/ui/foes/atlas.png + data/foe_atlas.json: id -> cell), for "what comes next" in the
## break (scripts/hud/next_wave.gd): one texture, so nothing is rendered or loaded in the middle of a battle. Run again when a foe's model changes:
##   xvfb-run -a godot --rendering-driver vulkan --path . --script tools/ui/foe_atlas.gd      then --headless --import
const CELL := 128
const COLS := 10
func _init() -> void:
	await process_frame
	var UI := root.get_node("UI"); var KD := root.get_node("KsData")
	for i in 5: await process_frame
	var jobs := []
	for d in KD.table("enemy_defs"): jobs.append(["enemies", d.id])
	for id in KD.table("boss_defs"): jobs.append(["bosses", id])
	var got := {}
	for j in jobs: UI.preview.get_tex(j[0], j[1], func(t): got[j[1]] = t)
	while got.size() < jobs.size(): await process_frame
	var A := Image.create_empty(COLS * CELL, ceili(jobs.size() / float(COLS)) * CELL, false, Image.FORMAT_RGBA8)
	var at := {}; var bad := 0
	for i in jobs.size():
		var id: String = jobs[i][1]; at[id] = i
		if got[id] == null: print("none: ", id); bad += 1; continue
		var img: Image = got[id].get_image(); img.convert(Image.FORMAT_RGBA8); img.resize(CELL - 6, CELL - 6, Image.INTERPOLATE_LANCZOS)
		A.blit_rect(img, Rect2i(0, 0, CELL - 6, CELL - 6), Vector2i(i % COLS, i / COLS) * CELL + Vector2i(3, 3))
	A.save_png("res://assets/ui/foes/atlas.png")
	var f := FileAccess.open("res://data/foe_atlas.json", FileAccess.WRITE); f.store_string(JSON.stringify({"cols": COLS, "cell": CELL, "at": at})); f.close()
	print("ATLAS %d pictures, %d missing" % [jobs.size(), bad]); quit()
