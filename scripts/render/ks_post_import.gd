@tool
extends EditorScenePostImport
## Import script for every exported V6.2 model (assets/models/**.glb): gives each mesh the vertex-PBR shader
## (shaders/ks_vertex_pbr.gdshader) instead of the placeholder glTF material, and keeps shadows on.

const KS_MAT := preload("res://shaders/ks_vertex_pbr.tres")
const TROOP_MAT := preload("res://shaders/ks_troop.tres")   # the automaton the captain pilots: the finish of the squad's own (Units._mat)

func _post_import(scene: Node) -> Object:
	var mat: Material = TROOP_MAT if get_source_file().contains("/models/pilot/") else KS_MAT
	for mi in scene.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = mi.mesh
		if m == null:
			continue
		for s in m.get_surface_count():
			m.surface_set_material(s, mat)
	return scene
