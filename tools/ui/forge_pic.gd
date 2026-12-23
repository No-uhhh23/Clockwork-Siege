extends SceneTree
## The Forge's pictures: assets/ui/forge/smithy.webp (hearth, anvil, bucket, tongs) and hammer.webp (see-through), built from meshes here and
## photographed with real light. Needs Vulkan:   godot --path . --script tools/ui/forge_pic.gd

var R := RandomNumberGenerator.new()

static func mat(c: String, rough := 0.8, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = Color(c); m.roughness = rough; m.metallic = metal
	if glow > 0.0: m.emission_enabled = true; m.emission = Color(c); m.emission_energy_multiplier = glow
	return m

static func grain(m: StandardMaterial3D, scale: float, bump: float, dark := 0.35) -> StandardMaterial3D:
	var n := FastNoiseLite.new(); n.frequency = 0.02; n.fractal_octaves = 5
	var t := NoiseTexture2D.new(); t.noise = n; t.seamless = true; t.as_normal_map = true; t.bump_strength = bump; t.width = 512; t.height = 512
	var g := Gradient.new(); g.colors = PackedColorArray([Color(1 - dark, 1 - dark, 1 - dark), Color.WHITE]); var a := NoiseTexture2D.new(); a.noise = n; a.seamless = true; a.color_ramp = g
	m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * scale; m.normal_enabled = true; m.normal_texture = t; m.normal_scale = 0.8; m.albedo_texture = a
	return m

## a smooth skin over loops of equally many points
static func loft(loops: Array, m: Material) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(0); var n: int = loops[0].size()
	var c0 := Vector3.ZERO; for v in loops[0]: c0 += v / n
	var c1 := Vector3.ZERO; for v in loops[-1]: c1 += v / n
	if Plane(loops[0][0], loops[0][n / 4], loops[0][n / 2]).normal.dot(c1 - c0) > 0.0: loops = loops.duplicate(); loops.reverse()   # the skin looks outwards
	for j in loops.size() - 1:
		for i in n:
			var k := (i + 1) % n; var a: Vector3 = loops[j][i]; var b: Vector3 = loops[j][k]; var c: Vector3 = loops[j + 1][k]; var d: Vector3 = loops[j + 1][i]
			for v in [a, c, b, a, d, c]: st.add_vertex(v)
	for e in 2:
		var l: Array = loops[0] if e == 0 else loops[-1]; var c := Vector3.ZERO; for v in l: c += v / n
		st.set_smooth_group(e + 1)
		for i in n: for v in ([c, l[i], l[(i + 1) % n]] if e == 0 else [c, l[(i + 1) % n], l[i]]): st.add_vertex(v)
	st.generate_normals(); var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = m
	return mi

## a rounded rectangle, half sizes a and b, q = how square; ax: 1 = lying flat at height t, 0 = standing across x at t
static func ring(t: float, a: float, b: float, q := 6.0, off := Vector2.ZERO, ax := 1, n := 64) -> Array:
	var l := []
	for i in n:
		var g := TAU * i / n; var c := cos(g); var s := sin(g); var u := signf(c) * pow(absf(c), 2.0 / q) * a + off.x; var v := signf(s) * pow(absf(s), 2.0 / q) * b + off.y
		l.append(Vector3(u, t, v) if ax == 1 else Vector3(t, v, -u))
	return l

func prim(m: PrimitiveMesh, mt: Material, at: Vector3, e := Vector3.ZERO, s := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = mt; mi.position = at; mi.rotation = e; mi.scale = s; return mi

func _init() -> void:
	R.seed = 4
	await process_frame
	var vp := SubViewport.new(); vp.size = Vector2i(1360, 600); vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_8X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(vp)
	var we := WorldEnvironment.new(); var E := Environment.new(); we.environment = E; vp.add_child(we)
	E.background_mode = Environment.BG_COLOR; E.background_color = Color("#0a0605"); E.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; E.ambient_light_color = Color("#4a3a44"); E.ambient_light_energy = 0.55
	E.tonemap_mode = Environment.TONE_MAPPER_FILMIC; E.glow_enabled = true; E.glow_intensity = 0.7; E.glow_bloom = 0.05; E.glow_hdr_threshold = 1.1; E.ssao_enabled = true
	var cam := Camera3D.new(); cam.fov = 26; vp.add_child(cam); cam.look_at_from_position(Vector3(0, 1.75, 6.6), Vector3(0, 0.98, 0))
	var scene := Node3D.new(); vp.add_child(scene)
	var steel := grain(mat("#8d8a88", 0.36, 0.92), 1.6, 1.4, 0.5); var worn := grain(mat("#c9c4bc", 0.24, 0.95), 2.6, 0.5, 0.18); var iron := grain(mat("#3c3634", 0.55, 0.8), 2.0, 2.0)
	var stone := grain(mat("#5a4c46", 0.95), 0.9, 6.0, 0.5); var wood := grain(mat("#6a4227", 0.85), 0.8, 3.0, 0.5)
	# the anvil on its block
	var L := []
	for q in [[0.78, 0.50, 0.29], [0.80, 0.515, 0.305], [0.88, 0.515, 0.305], [0.93, 0.48, 0.28], [0.98, 0.34, 0.20], [1.06, 0.255, 0.155], [1.15, 0.24, 0.15], [1.23, 0.28, 0.17], [1.29, 0.42, 0.20], [1.335, 0.56, 0.225], [1.36, 0.575, 0.235], [1.56, 0.575, 0.235], [1.578, 0.560, 0.222]]:
		L.append(ring(q[0], q[1], q[2], 7.0 if q[0] > 1.25 or q[0] < 0.95 else 3.4))
	scene.add_child(loft(L, steel)); scene.add_child(loft([ring(1.578, 0.560, 0.222, 7.0), ring(1.584, 0.553, 0.216, 7.0)], worn))
	var H := []   # the horn
	for i in 22: var t := i / 21.0; var r := pow(1.0 - t, 0.62); H.append(ring(-0.54 - 0.66 * t, maxf(0.012, 0.205 * r), maxf(0.012, 0.125 * r), 2.2, Vector2(0, 1.445 + 0.095 * t * t), 0, 40))
	H.reverse(); scene.add_child(loft(H, steel))
	scene.add_child(loft([ring(0.52, 0.215, 0.09, 6.0, Vector2(0, 1.475), 0, 48), ring(0.82, 0.19, 0.055, 6.0, Vector2(0, 1.515), 0, 48), ring(0.835, 0.18, 0.045, 6.0, Vector2(0, 1.515), 0, 48)], steel))
	var B := []; for i in 9: var t := i / 8.0; B.append(ring(-0.10 + 0.88 * t, 0.66 - 0.07 * t + 0.02 * sin(t * 9.0), 0.52 - 0.05 * t, 2.1)); 
	scene.add_child(loft(B, wood))
	for y in [0.12, 0.62]: var tm := TorusMesh.new(); tm.inner_radius = 0.60; tm.outer_radius = 0.66; scene.add_child(prim(tm, iron, Vector3(0, y, 0), Vector3.ZERO, Vector3(1.03 - y * 0.05, 1.3, 0.82)))
	# the hearth behind it: a wall of field stones round a low arch full of embers
	for row in 9:
		var x := -4.6 + R.randf() * 0.3
		while x < 4.6:
			var w := R.randf_range(0.34, 0.66); var c := Vector2(x + w * 0.5, 0.12 + row * 0.33); var d := Vector2(c.x / 1.72, maxf(0.0, c.y - 0.72) / 1.36).length()
			if d > 1.02 or (c.y < 0.55):
				var sl := []; var hx := w * 0.5; var wob := R.randf() * 6.0
				for i in 9: var t := -0.96 + 1.92 * i / 8.0; var k := pow(1.0 - pow(absf(t), 4.0), 0.25); sl.append(ring(t * 0.165, (hx - 0.012) * k, 0.24 * k, 5.0, Vector2(0.012 * sin(t * 3.0 + wob), 0)))
				var st: StandardMaterial3D = stone.duplicate(); st.albedo_color = Color("#5a4c46").lerp(Color("#75604f"), R.randf()).darkened(R.randf() * 0.3)
				var sn := loft(sl, st); sn.position = Vector3(c.x, c.y, -2.1 + R.randf() * 0.08); sn.rotation = Vector3(0, R.randf_range(-0.05, 0.05), R.randf_range(-0.025, 0.025)); scene.add_child(sn)
			x += w
	var arch := BoxMesh.new(); arch.size = Vector3(9.4, 3.4, 0.1); scene.add_child(prim(arch, mat("#120b09", 1.0), Vector3(0, 1.5, -2.15 - 0.9)))
	for i in 700:
		var a := R.randf_range(-1.55, 1.55); var heap := 0.76 + 0.62 * (1.0 - pow(absf(a) / 1.6, 2.0)); var z := R.randf_range(-2.9, -2.12); var hot := clampf(1.1 - absf(a) * 0.5 + R.randf_range(-0.5, 0.35), 0.0, 1.0); var s := R.randf_range(0.07, 0.15)
		var bm := SphereMesh.new(); bm.radius = 0.5; bm.height = 1.0; bm.radial_segments = 9; bm.rings = 5
		var em := mat("#1b1210", 0.95); em.emission_enabled = true; em.emission = Color("#ff2a04").lerp(Color("#ff7a1c"), hot * hot); em.emission_energy_multiplier = 0.06 + 1.5 * hot * hot * hot
		scene.add_child(prim(bm, em, Vector3(a, heap - (-2.12 - z) * -0.12 - R.randf() * 0.16, z), Vector3(R.randf() * 6, R.randf() * 6, 0), Vector3(s, s * 0.8, s * 1.1)))
	# a bucket of water and tongs leaning on the wall
	var K := []; for i in 7: var t := i / 6.0; K.append(ring(-0.1 + 0.78 * t, 0.30 + 0.07 * t, 0.30 + 0.07 * t, 2.0, Vector2(2.35, -0.6)))
	scene.add_child(loft(K, wood))
	for y in [0.08, 0.5]: var tm := TorusMesh.new(); tm.inner_radius = 0.30 + y * 0.08; tm.outer_radius = 0.34 + y * 0.08; scene.add_child(prim(tm, iron, Vector3(2.35, y, -0.6)))
	var wt := CylinderMesh.new(); wt.top_radius = 0.33; wt.bottom_radius = 0.33; wt.height = 0.02; scene.add_child(prim(wt, mat("#20303a", 0.05, 0.3), Vector3(2.35, 0.685, -0.6)))
	for q in [[-2.35, 0.10, 2.0], [-2.12, -0.07, 1.8], [-1.90, 0.05, 1.9]]:
		var cy := CylinderMesh.new(); cy.top_radius = 0.028; cy.bottom_radius = 0.034; cy.height = q[2]; scene.add_child(prim(cy, iron, Vector3(q[0], q[2] * 0.5 + 0.1, -1.55), Vector3(-0.12, 0, q[1])))
		var tm := TorusMesh.new(); tm.inner_radius = 0.05; tm.outer_radius = 0.10; scene.add_child(prim(tm, iron, Vector3(q[0] - q[1] * q[2] * 0.5, q[2] + 0.12, -1.66), Vector3(PI * 0.5, 0, 0)))
	var fl := PlaneMesh.new(); fl.size = Vector2(16, 10); scene.add_child(prim(fl, grain(mat("#3a2c25", 0.95), 0.6, 5.0), Vector3(0, -0.1, 0)))
	var fire := OmniLight3D.new(); fire.position = Vector3(0, 1.7, -1.35); fire.light_color = Color("#ff7a30"); fire.light_energy = 4.5; fire.omni_range = 7.0; fire.shadow_enabled = true; vp.add_child(fire)
	var work := OmniLight3D.new(); work.position = Vector3(0.05, 1.95, 0.45); work.light_color = Color("#ffb066"); work.light_energy = 0.8; work.omni_range = 3.2; vp.add_child(work)   # the hot piece on the anvil
	var key := SpotLight3D.new(); vp.add_child(key); key.look_at_from_position(Vector3(-2.6, 4.2, 3.6), Vector3(0, 1.2, 0)); key.light_color = Color("#a8c0e8"); key.light_energy = 10.0; key.spot_range = 12.0; key.spot_angle = 26.0; key.shadow_enabled = true
	for i in 30: await process_frame
	await RenderingServer.frame_post_draw
	var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.save_webp("res://assets/ui/forge/smithy.webp", true, 0.9)
	# the hammer by itself
	scene.free(); E.background_mode = Environment.BG_CLEAR_COLOR; E.glow_enabled = false; vp.transparent_bg = true; vp.size = Vector2i(384, 384)
	scene = Node3D.new(); vp.add_child(scene); var ham := Node3D.new(); scene.add_child(ham); ham.rotation = Vector3(0.35, 0.5, -0.72)
	var hd := []; for q in [[-0.36, 0.16], [-0.34, 0.175], [-0.20, 0.175], [-0.16, 0.14], [0.10, 0.14], [0.14, 0.165], [0.30, 0.165], [0.33, 0.15]]: hd.append(ring(q[0], q[1], q[1], 3.6, Vector2(0, 0.62), 0, 48))
	ham.add_child(loft(hd, steel)); var hh := []; for i in 14: var t := i / 13.0; hh.append(ring(-0.95 + 1.78 * t, 0.055 + 0.018 * sin(t * 5.0 + 0.4), 0.045 + 0.012 * sin(t * 5.0 + 0.4), 2.4, Vector2.ZERO, 1, 28)); 
	ham.add_child(loft(hh, grain(mat("#8a5a32", 0.6), 0.9, 1.2)))
	cam.fov = 24; cam.look_at_from_position(Vector3(0, 0, 5.4), Vector3.ZERO); work.position = Vector3(-1.2, -1.4, 1.4); work.light_energy = 2.5; fire.position = Vector3(0.8, 0.5, -2.0); key.look_at_from_position(Vector3(-2.0, 3.2, 3.6), Vector3.ZERO); E.ambient_light_energy = 0.9
	for i in 12: await process_frame
	await RenderingServer.frame_post_draw
	im = vp.get_texture().get_image(); im.save_webp("res://assets/ui/forge/hammer.webp", true, 0.92)
	print("forge pictures made"); quit()
