extends SceneTree
## Bakes the break-apart copies of every foe and boss (FracGen's cuts, V6.2 batch 47) into assets/fx/frac/, so the game only
## loads them, on a loader thread, instead of cutting each kind when a wave brings it (15-50 ms on the main thread per kind, a GPU
## read-back, and up to 0.2 s of worker CPU each: the stutter at wave starts).
##   <id>_lo.res / <id>_hi.res  an ArrayMesh, meta "bb" = the pieces' box        boss_<id>.bin  zstd var_to_bytes of Frac._boss_cut
## Run again after re-exporting any enemy / boss model or changing FRAC.pieces / loK / gutsAt (Frac cuts live when a file is missing):
##   godot --headless --path . --script scripts/render/frac_bake.gd [-- --ids=kohitsuji,ne]   (only these; default all)
const OUT := "res://assets/fx/frac/"

func _init() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var F := root.get_node("Frac"); var E := root.get_node("Enemies"); var Bo := root.get_node("Bosses")
	F.use_baked = false
	var only: PackedStringArray = []
	for a in OS.get_cmdline_user_args(): if a.begins_with("--ids="): only = a.substr(6).split(",")
	for id in only: if not E.defs.has(id): push_error("frac_bake: no foe called " + id); quit(1); return
	var n := 0; var bytes := 0; var bad := []
	for id: String in E.defs:
		if E.defs[id].get("boss", false) or (only.size() and not only.has(id)): continue
		for w in ["lo", "hi"]:
			var i: Dictionary = F._cut_input(id, w)
			var R := FracGen.gen(i.A, i.N, i.opt) if not i.is_empty() else {}
			if R.is_empty(): bad.append(id + " " + w); continue
			var m := FracGen.to_mesh(FracGen.weld(R)); m.set_meta("bb", R.aabb)
			var p := OUT + "%s_%s.res" % [id, w]
			if ResourceSaver.save(m, p, ResourceSaver.FLAG_COMPRESS) != OK: bad.append(p); continue
			n += 1; bytes += FileAccess.get_file_as_bytes(p).size()
	for id: String in E.defs:
		if not E.defs[id].get("boss", false) or (only.size() and not only.has(id)): continue
		var e := Foe.new(); e.id = id; e.def = E.defs[id]; e.uid = 900000 + n
		Bo._make_inst(e)
		var bi: Dictionary = F._boss_input(id)
		var R: Dictionary = F._boss_cut(bi) if not bi.is_empty() else {}
		if R.is_empty(): bad.append("boss " + id); continue
		R.body = FracGen.weld(R.body)
		for k in R.parts: R.parts[k] = FracGen.weld(R.parts[k])
		var buf := var_to_bytes(R)
		var f := FileAccess.open(OUT + "boss_%s.bin" % id, FileAccess.WRITE)
		f.store_64(buf.size()); f.store_buffer(buf.compress(FileAccess.COMPRESSION_ZSTD)); bytes += f.get_length(); f.close()
		n += 1
	print("FRAC BAKE %d files, %.1f MB" % [n, bytes / 1048576.0])
	for b in bad: print("FAILED ", b)
	quit(1 if bad.size() else 0)
