@tool
extends EditorScenePostImport
## Import script for every exported V6.2 model (assets/models/**.glb): gives each mesh the vertex-PBR shader
## (shaders/ks_vertex_pbr.gdshader) instead of the placeholder glTF material, and keeps shadows on.

const KS_MAT := preload("res://shaders/ks_vertex_pbr.tres")
const TROOP_MAT := preload("res://shaders/ks_troop.tres")   # the automaton the captain pilots: the finish of the squad's own (Units._mat)
const CAPTAIN := "res://shaders/ks_captain.tres"   # the HD captain, his katanas and first-person arms ("hd" in their .json) carry their own

func _post_import(scene: Node) -> Object:
	var src := get_source_file()
	var mat: Material = TROOP_MAT if src.contains("/models/pilot/") else KS_MAT
	if src.get_base_dir().get_file() in ["looks", "weapons", "fpv", "story"] and FileAccess.get_file_as_string(src.get_basename() + ".json").contains("\"hd\""): mat = load(CAPTAIN)
	for mi in scene.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = mi.mesh
		if m == null:
			continue
		for s in m.get_surface_count():
			m.surface_set_material(s, mat)
	return scene
