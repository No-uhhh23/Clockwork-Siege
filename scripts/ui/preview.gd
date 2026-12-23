extends Node
## V6.2's Preview: a picture of any exported model (towers, vows, enemies, bosses, units, captain, relics) for cards and the
## codex, rendered once in an offscreen SubViewport and cached. UI.preview.get_tex("enemies", "kohitsuji", func(t): rect.texture = t)
## Renders one model a frame so a page of pictures never stalls. (No GPU in --headless: callbacks just never fire.)

const SIZE := 384   # drawn a little loose, then cut to the model
const SIZE_CAP := 640   # the captain's portrait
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

## the captain in his guard with his weapon ("t5:w7"), not the bare model with its arms out
func _captain(id: String) -> Node3D:
	CapMoves.load_all()
	var rig := CapRig.new()
	rig.load_look(5, id.get_slice(":", 1) if id.contains(":") else "", "looks", id.get_slice(":", 0))
	holder.add_child(rig.root)
	for i in 3: rig.apply(CapMoves.CP["guard"], Vector3.ZERO, 0.0)
	rig.settle(0.8)
	return rig.root

func _shoot(job: Array) -> void:
	_busy = true
	var k: String = job[0] + "|" + job[1]
	if job[0] == "looks":
		vp.size = Vector2i(SIZE_CAP, SIZE_CAP)
		var man := _captain(job[1])
		var sc: float = man.get_node("g").scale.x
		var at := Vector3(0, 1.2 * sc, 0)
		cam.position = at + Vector3(sin(0.35), 0.06, cos(0.35)) * (0.86 * sc / tan(deg_to_rad(cam.fov * 0.5)))
		cam.look_at(at)
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		_done(k, ImageTexture.create_from_image(await _read_back()))
		holder.remove_child(man)
		man.queue_free()
		vp.size = Vector2i(SIZE, SIZE)
		return
	var m: Node3D = null
	if job[0] in ["towers", "vows"]:   # a tower is put together from its body, head and gun (its own file holds only the odd pieces)
		var V: Variant = KsData.entry("vows", job[1]) if job[0] == "vows" else null
		var md := Tower.load_model(str(V.form) if V is Dictionary else job[1], job[1] if job[0] == "vows" else null)
		m = md.get("root")
	else:
		var path := KsU.mpath("res://assets/models/%s/%s.glb" % [job[0], job[1]])
		var ps := load(path) as PackedScene if ResourceLoader.exists(path) else null   # (not KsData.model: the codex would keep every model in memory)
		if ps: m = ps.instantiate() as Node3D
	var tex: Texture2D = null
	if m:
		holder.add_child(m)
		m.rotation.y = job[2]
		var bb := aabb_of(m)
		var c := bb.get_center()
		var dir := Vector3(0, 0.32, 1).normalized()
		# as near as its box allows: every corner stays inside the picture
		var up := Vector3(0, dir.z, -dir.y); var tn := tan(deg_to_rad(cam.fov * 0.5)) * 0.97; var d := 0.4
		for i in 8:
			var q := bb.get_endpoint(i) - c
			d = maxf(d, maxf(absf(q.x), absf(q.dot(up))) / tn + q.dot(dir))
		cam.position = c + dir * d
		cam.look_at(c)
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		var img := await _read_back()
		var u := img.get_used_rect()
		if u.size.x > 8 and u.size.y > 8:   # fill the card: a square round what was really drawn
			var side := mini(ceili(maxi(u.size.x, u.size.y) * 1.05), SIZE)
			img = img.get_region(Rect2i((u.get_center() - Vector2i(side, side) / 2).clampi(0, SIZE - side), Vector2i(side, side)))
		tex = ImageTexture.create_from_image(img)
		holder.remove_child(m)
		m.queue_free()
	_done(k, tex)

func _done(k: String, tex: Texture2D) -> void:
	cache[k] = tex
	for cb in waiting.get(k, []):
		if cb.is_valid(): cb.call(tex)
	waiting.erase(k)
	_busy = false

## The picture just drawn, without stalling the frame: get_image() makes the CPU wait for every frame the GPU still has in hand
## (a visible hitch when a wave's cards show new foes), so the pixels come back a few frames later instead.
## Never wait for RenderingServer.frame_post_draw in the game: it comes from the render thread, and what follows the await then runs
## there too, changing the scene behind the main thread's back (a crash now and then).
func _read_back() -> Image:
	for i in 2: await get_tree().process_frame   # the frame that draws it has been handed over
	var got := []; var here := Semaphore.new()
	RenderingServer.call_on_render_thread(_fetch.bind(vp.get_viewport_rid(), vp.size, got, here))
	while not here.try_wait(): await get_tree().process_frame
	return got[0]

## on the render thread, after that frame
static func _fetch(view: RID, size: Vector2i, got: Array, here: Semaphore) -> void:
	var tex := RenderingServer.viewport_get_texture(view)
	var rd := RenderingServer.get_rendering_device()
	var rid := RenderingServer.texture_get_rd_texture(tex) if rd else RID()
	if rid.is_valid() and rd.texture_get_format(rid).format == RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM:
		if rd.texture_get_data_async(rid, 0, func(d: PackedByteArray):
			got.append(Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, d) if d.size() == size.x * size.y * 4 else RenderingServer.texture_2d_get(tex))
			here.post()) == OK: return
	got.append(RenderingServer.texture_2d_get(tex)); here.post()
