extends SceneTree
## Puts the bays of the spike ring (g0..g4.glb from tools/castle/spikes.js, each with its shapes l0, l1, l2) into assets/castle/spikes.scn: one mesh per
## grade, l1 and l2 as its distance shapes. usage: godot --headless --path . --script tools/castle/spikes_pack.gd -- --src=/tmp/sp
const AT := [0.014, 0.045]   # how coarse a shape may be on screen before the next takes over (m): about 14 m and 45 m off at 1080p

func _init() -> void:
	var src := "/tmp/sp"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--src="): src = a.substr(6)
	var root := Node3D.new(); root.name = "spikes"
	for g in 5:
		var doc := GLTFDocument.new(); var st := GLTFState.new()
		if doc.append_from_file("%s/g%d.glb" % [src, g], st) != OK: push_error("no g%d" % g); quit(1); return
		var s := doc.generate_scene(st)
		var all: Array = []; all.resize(Mesh.ARRAY_MAX)
		var ix: Array[PackedInt32Array] = []
		var n := 0
		for l in 3:
			var arr: Array = (s.find_child("l%d*" % l, true, false) as MeshInstance3D).mesh.surface_get_arrays(0)
			var t := PackedInt32Array(arr[Mesh.ARRAY_INDEX])
			for i in t.size(): t[i] += n
			ix.append(t); n += arr[Mesh.ARRAY_VERTEX].size()
			for c in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
				if all[c] == null: all[c] = arr[c]
				else: all[c].append_array(arr[c])
		all[Mesh.ARRAY_INDEX] = ix[0]
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all, [], {AT[0]: ix[1], AT[1]: ix[2]}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		m.surface_set_material(0, load("res://shaders/ks_spikes.tres"))
		var mi := MeshInstance3D.new(); mi.name = "g%d" % g; mi.mesh = m; root.add_child(mi); mi.owner = root; s.free()
		print("g%d: %d / %d / %d triangles, %s" % [g, ix[0].size() / 3, ix[1].size() / 3, ix[2].size() / 3, m.get_aabb()])
	var ps := PackedScene.new(); ps.pack(root)
	print("spikes.scn: ", error_string(ResourceSaver.save(ps, "res://assets/castle/spikes.scn", ResourceSaver.FLAG_COMPRESS)), " ", FileAccess.get_file_as_bytes("res://assets/castle/spikes.scn").size() / 1024, " KB")
	quit()
