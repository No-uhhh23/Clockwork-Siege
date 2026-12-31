extends SceneTree
## Puts the four ward spires (ward_<n>.glb from tools/models/build_boss_shots.js ... ward) into assets/castle/ward.scn, drawn like the castle's other
## pieces. usage: copy the .glb files to assets/castle/, godot --headless --path . --import, then --script tools/models/pack_ward.gd (it removes them)
func _init() -> void:
	var root := Node3D.new(); root.name = "ward"
	for w in [1, 4, 7, 10]:
		var f := "res://assets/castle/ward_%d.glb" % w
		var s := (load(f) as PackedScene).instantiate()
		var src := s.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var m := (src.mesh as ArrayMesh).duplicate(true) as ArrayMesh; m.shadow_mesh = null; m.resource_path = ""
		m.surface_set_material(0, load("res://shaders/ks_castle_piece.tres"))
		var mi := MeshInstance3D.new(); mi.name = "ward_%d" % w; mi.mesh = m; root.add_child(mi); mi.owner = root; s.free()
	var ps := PackedScene.new(); ps.pack(root)
	print("ward.scn: ", error_string(ResourceSaver.save(ps, "res://assets/castle/ward.scn", ResourceSaver.FLAG_COMPRESS)))
	for w in [1, 4, 7, 10]: for e in [".glb", ".glb.import"]: DirAccess.remove_absolute("res://assets/castle/ward_%d%s" % [w, e])
	quit()
