class_name KsLoading
extends CanvasLayer
## The loading screen of a start: the boot picture (assets/ui/boot_splash.png, the same one Godot shows before the first frame) with
## a bar that fills while the title comes together. Game.boot shows it, builds the title behind it, then calls reveal().
## reveal() lets the 3D view in a few looks at a time: the first start after an update has the graphics driver compile some 130
## pipelines (3 to 8 s on Noah's PC), and all of them on one frame looked like a hang. Once they are cached it is over in a few frames.
## The first battle of a session does the same (Game._cover): its own looks, and every look again for each MSAA setting Auto may pick
## (KsWarm), froze its first second after an update. The battle stands still meanwhile (busy()).

const SLOW := 40.0     # ms: a frame over this and half as long again as the last had something to compile: fewer looks on the next
signal in_view         # the screen starts to fade: what is under it is seen from here on

const BAR := Vector2(420, 6)

var at := 0.0          # how full the bar should be, 0..1
var frames := 0        # frames reveal() took, and the longest (tests/boot_marks.gd prints them)
var worst := 0.0
var _shown := 0.0
var _fading := false
var _box: Control
var _bar: Control

## Tests and shot scripts bring their own main loop: they get the title at once, unless they ask with `-- --loading`
static func wanted(tree: SceneTree) -> bool:
	return DisplayServer.get_name() != "headless" and (tree.get_script() == null or OS.get_cmdline_user_args().has("--loading"))

## still over the screen: nothing moves under it yet
func busy() -> bool: return not _fading

func _ready() -> void:
	layer = 100
	get_viewport().disable_3d = true   # the picture first: the 3D view's own passes are the first big thing to compile
	process_mode = Node.PROCESS_MODE_ALWAYS
	_box = Control.new(); _box.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(_box)
	var bg := ColorRect.new(); bg.color = ProjectSettings.get_setting("application/boot_splash/bg_color"); bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_box.add_child(bg)
	var pic := TextureRect.new(); pic.texture = load("res://assets/ui/boot_splash.png"); pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_box.add_child(pic)
	_bar = Control.new(); _bar.set_anchors_preset(Control.PRESET_FULL_RECT); _bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(_draw_bar); _box.add_child(_bar)

func _draw_bar() -> void:
	var k := minf(_bar.size.x / 1920.0, _bar.size.y / 1080.0)   # the picture's own scale
	var r := Rect2(_bar.size * 0.5 + Vector2(-BAR.x * 0.5, 262.0) * k, BAR * k)
	_bar.draw_rect(r, Color(0.94, 0.86, 0.71, 0.16))
	_bar.draw_rect(Rect2(r.position, Vector2(r.size.x * _shown, r.size.y)), Color(0.94, 0.72, 0.36))

func _process(dt: float) -> void:
	_shown = minf(at, _shown + maxf(at - _shown, 0.05) * minf(1.0, dt * 14.0))
	_bar.queue_redraw()

func _input(_ev: InputEvent) -> void: get_viewport().set_input_as_handled()   # nothing under it answers yet

func step(to: float) -> void:
	at = to
	await get_tree().process_frame
	await get_tree().process_frame   # (that frame is on the screen before the next long piece of work)

## the 3D view with an empty field, then its sky, then everything under the given nodes, one look (material + vertex layout) after
## another, then what KsWarm has to draw; then the screen fades out. For a battle (warm given) the sky's own step is left out: the
## title has drawn it already
func reveal(under: Array, warm: KsWarm = null) -> void:
	var looks := {}
	for r: Variant in under:
		if not (r is Node): continue
		for n: GeometryInstance3D in r.find_children("*", "GeometryInstance3D", true, false):
			if n.layers == 0: continue
			var k := _look(n)
			if not looks.has(k): looks[k] = []
			looks[k].append([n, n.layers])
			n.layers = 0
	await step(0.3)
	var W: Variant = Nb.v("World", "env"); var e: Environment = W.environment if W is WorldEnvironment else null
	if warm == null and e and e.background_mode == Environment.BG_SKY:
		var was := [e.background_mode, e.ambient_light_source, e.reflected_light_source]
		e.background_mode = Environment.BG_COLOR; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
		get_viewport().disable_3d = false
		await step(0.4)
		e.background_mode = was[0]; e.ambient_light_source = was[1]; e.reflected_light_source = was[2]
	get_viewport().disable_3d = false
	if warm == null: await step(0.5)
	var todo: Array = looks.values(); var total := todo.size(); var some := 1 if warm == null else 3
	var t := Time.get_ticks_usec(); var last := SLOW
	while todo.size():
		for i in mini(some, todo.size()):
			for g: Array in todo.pop_back(): if is_instance_valid(g[0]): g[0].layers = g[1]
		at = lerpf(0.5, 1.0, 1.0 - float(todo.size()) / total)
		await get_tree().process_frame
		var ms := (Time.get_ticks_usec() - t) / 1000.0; t = Time.get_ticks_usec()
		some = some + 1 if ms < maxf(SLOW, last * 1.5) else maxi(1, some / 2)
		last = ms
		frames += 1; worst = maxf(worst, ms)
	if warm:
		warm.hold = false
		while not warm.drawn():
			t = Time.get_ticks_usec()
			await get_tree().process_frame
			frames += 1; worst = maxf(worst, (Time.get_ticks_usec() - t) / 1000.0)
	await step(1.0)
	_fading = true
	in_view.emit()
	var tw := create_tween(); tw.set_ignore_time_scale(true)
	tw.tween_property(_box, "modulate:a", 0.0, 0.2)
	await tw.finished
	queue_free()

func _look(n: GeometryInstance3D) -> Array:
	var m: Mesh = null
	if n is MeshInstance3D: m = n.mesh
	elif n is MultiMeshInstance3D and n.multimesh: m = n.multimesh.mesh
	var mat: Material = n.material_override
	if mat == null and m and m.get_surface_count(): mat = m.surface_get_material(0)
	var sh: Variant = (mat as ShaderMaterial).shader if mat is ShaderMaterial else mat
	return [sh, m.surface_get_format(0) if m is ArrayMesh and m.get_surface_count() else 0, n is MultiMeshInstance3D, n.cast_shadow]
