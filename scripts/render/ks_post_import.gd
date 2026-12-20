@tool
extends EditorScenePostImport
## Import script for every exported V6.2 model (assets/models/**.glb): gives each mesh the vertex-PBR shader
## (shaders/ks_vertex_pbr.gdshader) instead of the placeholder glTF material, and keeps shadows on.

const KS_MAT := preload("res://shaders/ks_vertex_pbr.tres")

func _post_import(scene: Node) -> Object:
	for mi in scene.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = mi.mesh
		if m == null:
			continue
		for s in m.get_surface_count():
			m.surface_set_material(s, KS_MAT)
	return scene
