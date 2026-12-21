extends Node
## V6.2's Preview: a picture of any exported model (towers, vows, enemies, bosses, units, captain, relics) for cards and the
## codex, rendered once in an offscreen SubViewport and cached. UI.preview.get_tex("enemies", "kohitsuji", func(t): rect.texture = t)
## Renders one model a frame so a page of pictures never stalls. (No GPU in --headless: callbacks just never fire.)

const SIZE := 256
var vp: SubViewport
var cam: Camera3D
var holder: Node3D
var cache := {}
var waiting := {}
var queue: Array = []
var _busy := false

func _ready() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(SIZE, SIZE)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.7, 0.65)
	env.environment.ambient_light_energy = 0.6
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -35, 0)
	sun.light_energy = 1.6
	vp.add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, 150, 0)
	rim.light_energy = 0.7
	rim.light_color = Color(1.0, 0.8, 0.6)
	vp.add_child(rim)
	cam = Camera3D.new()
	cam.fov = 30
	vp.add_child(cam)
	holder = Node3D.new()
	vp.add_child(holder)

func get_tex(cat: String, id: String, cb: Callable, yaw := -0.55) -> void:
	var k := cat + "|" + id
	if cache.has(k):
		cb.call(cache[k]); return
	if not waiting.has(k):
		waiting[k] = []
		queue.append([cat, id, yaw])
	waiting[k].append(cb)

func _process(_dt: float) -> void:
	if _busy or queue.is_empty() or DisplayServer.get_name() == "headless":
		return
	_shoot(queue.pop_front())

static func aabb_of(n: Node) -> AABB:
	var out := AABB()
	var first := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null: continue
		var b: AABB = mi.global_transform * mi.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out

func _shoot(job: Array) -> void:
	_busy = true
	var k: String = job[0] + "|" + job[1]
	var path := KsU.mpath("res://assets/models/%s/%s.glb" % [job[0], job[1]])
	var ps := load(path) as PackedScene if ResourceLoader.exists(path) else null   # (not KsData.model: the codex would keep every model in memory)
	var tex: Texture2D = null
	if ps:
		var m := ps.instantiate() as Node3D
		holder.add_child(m)
		m.rotation.y = job[2]
		var bb := aabb_of(m)
		var c := bb.get_center()
		var r := maxf(bb.size.length() * 0.5, 0.2)
		var d := r / tan(deg_to_rad(cam.fov * 0.5)) * 0.78
		var dir := Vector3(0, 0.32, 1).normalized()
		cam.position = c + dir * d
		cam.look_at(c)
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var img := await _read_back()
		tex = ImageTexture.create_from_image(img)
		holder.remove_child(m)
		m.queue_free()
	cache[k] = tex
	for cb in waiting.get(k, []):
		if cb.is_valid(): cb.call(tex)
	waiting.erase(k)
	_busy = false

## The picture just drawn, without stalling the frame: get_image() makes the CPU wait for every frame the GPU still has in hand
## (a visible hitch when a wave's cards show new foes), so the pixels come back a few frames later instead.
func _read_back() -> Image:
	var rd := RenderingServer.get_rendering_device()
	var rid := RenderingServer.texture_get_rd_texture(vp.get_texture().get_rid()) if rd else RID()
	if rid.is_valid() and rd.texture_get_format(rid).format == RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM:
		var got := []
		if rd.texture_get_data_async(rid, 0, func(d: PackedByteArray): got.append(d)) == OK:
			for i in 30:
				await get_tree().process_frame
				if got.size(): break
			if got.size() and got[0].size() == SIZE * SIZE * 4:
				return Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGBA8, got[0])
	return vp.get_texture().get_image()
