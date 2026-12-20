extends Node3D
## Placeholder start scene for the Godot port. Replaced once the real title screen and
## battle scenes are converted (see HANDOFF.md, OPEN WORK).

func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_SKY
	env.environment.sky = Sky.new()
	env.environment.sky.sky_material = ProceduralSkyMaterial.new()
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.shadow_enabled = true
	add_child(sun)

	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(80, 80)
	ground.mesh = plane
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.36, 0.55, 0.27)
	ground.material_override = gmat
	add_child(ground)

	# A stand-in "castle": a stone base with a red keep.
	var base := MeshInstance3D.new()
	base.mesh = BoxMesh.new()
	base.scale = Vector3(6, 2, 6)
	base.position.y = 1
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.55, 0.52, 0.48)
	base.material_override = smat
	add_child(base)
	var keep := MeshInstance3D.new()
	keep.mesh = BoxMesh.new()
	keep.scale = Vector3(3, 3, 3)
	keep.position.y = 3.5
	var kmat := StandardMaterial3D.new()
	kmat.albedo_color = Color(0.72, 0.2, 0.16)
	keep.material_override = kmat
	add_child(keep)

	var cam := Camera3D.new()
	cam.position = Vector3(0, 12, 22)
	add_child(cam)
	cam.look_at(Vector3(0, 2, 0))

	var label := Label.new()
	label.text = "Clockwork Siege: Godot port (skeleton)"
	label.position = Vector2(24, 20)
	label.add_theme_font_size_override("font_size", 28)
	add_child(label)
