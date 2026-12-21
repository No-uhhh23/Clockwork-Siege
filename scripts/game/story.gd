class_name KsStory
extends CanvasLayer
## V6.2 batch 35/51 StoryCine (game.js StoryCine): the opening story, once, at the start of realm 1's first battle (SAVE.story.intro).
## Seven shots from data/story_shots.json (the valley, the horizon with the lord's castle burning, the ruin caving in, the beasts on the
## ridge, the hamlet, the captain, the title), each line of words in and out, dips through black between cuts, the red tint, the clock
## ticks / bell tolls / horn / drums / blade / slam. Time is held the whole way (Game skips its sim while `on`); no skip, as in V6.2.
## The burning castle is V6.2's own dark silhouette (boxes and four-sided roofs) with flickering fire lights in its windows.

var on := false
var t := 0.0
var shots: Array = []
var shot := -1
var a := 0.0; var sx := 0.0; var sz := 1.0
var ruin: Dictionary = {}
var ruin_p: Variant = null
var decor: Array = []
var dc: Variant = null
var tick_n := 0; var toll_n := 0
var _txt: VBoxContainer
var _black: ColorRect
var _tint: ColorRect
var _flash: ColorRect
var _txt_out := false

func _ready() -> void:
	layer = 16
	process_mode = Node.PROCESS_MODE_ALWAYS
	shots = KsData.table("story_shots") if KsData.table("story_shots") is Array else []

func done() -> bool:
	var s: Variant = Save.data.get("story")
	return s is Dictionary and bool(s.get("intro", 0))

func want() -> bool:
	var B := Nb.node("Battle")
	return B != null and B.active and not B.attract and B.sword_start and B.map_idx == 0 and B.state == "prep" and B.wave == 0 \
		and not done() and get_parent().camera != null and not get_parent().bot.on and not get_parent().dev.on and shots.size() > 0

func dur() -> float:
	var d := 0.0
	for q in shots: d += float(q.d)
	return d

func start() -> void:
	on = true; t = 0.0; shot = -1; dc = null; tick_n = 0; toll_n = 0
	var G := get_parent()
	var gates: Array = Nb.do("Waves", "active_gates", [0, 1], [0])
	var sp: Vector2 = G.sector_point(int(gates[0]) if gates.size() else 0)
	a = atan2(sp.x, sp.y); sx = sin(a); sz = cos(a)
	var C := Nb.node("Captain")
	if C and C.ctl: C.release_control()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var K := Nb.node("Cam")
	if K: K.mode = "cine"
	G.cine.bars(true)
	_tint = _rect(Color(0.45, 0.04, 0.02, 0.0)); _black = _rect(Color(0, 0, 0, 1))
	_flash = _rect(Color(1, 0.95, 0.85, 0))
	_txt = Kit.vbox(6); _txt.set_anchors_preset(Control.PRESET_FULL_RECT); _txt.alignment = BoxContainer.ALIGNMENT_CENTER
	_txt.mouse_filter = Control.MOUSE_FILTER_IGNORE; _txt.theme = Kit.make_theme()
	add_child(_txt)
	create_tween().tween_property(_black, "color:a", 0.0, 2.2).set_delay(0.35)
	Nb.do("Sfx", "duck", [1.5, 0.55])

func _rect(c: Color) -> ColorRect:
	var r := ColorRect.new(); r.color = c; r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r); return r

## per frame (real seconds) from Game while on
func update(real_dt: float) -> void:
	if not on: return
	t += real_dt
	var tt := t; var i := 0
	while i < shots.size() - 1 and tt > float(shots[i].d): tt -= float(shots[i].d); i += 1
	var S: Dictionary = shots[i]
	var rem := float(S.d) - tt
	if i != shot: _cut(i, S)
	_sounds(S, tt)
	if S.get("fires") and not ruin.is_empty(): _burn(real_dt, S.cam == "ruin", tt)
	if not S.get("title") and _txt and not _txt_out and rem < 0.55:
		_txt_out = true; create_tween().tween_property(_txt, "modulate:a", 0.0, 0.45)
	if _black and i < shots.size() - 1: _black.color.a = clampf(1.0 - rem / 0.24, 0, 1) if rem < 0.24 else move_toward(_black.color.a, 0.0, real_dt * 4) if t > 2.6 else _black.color.a
	if _tint: _tint.color.a = move_toward(_tint.color.a, 0.22 if S.get("tint") else 0.0, real_dt * 0.6)
	if _flash: _flash.color.a = move_toward(_flash.color.a, 0.0, real_dt * 1.6)
	_camera(i, tt)
	if t >= dur(): finish()

func _cut(i: int, S: Dictionary) -> void:
	shot = i; tick_n = 0; toll_n = 0
	Kit.clear(_txt); _txt.modulate.a = 0.0; _txt_out = false
	_txt.alignment = BoxContainer.ALIGNMENT_END if S.get("pos") == "low" else (BoxContainer.ALIGNMENT_BEGIN if S.get("pos") == "high" else BoxContainer.ALIGNMENT_CENTER)
	var pad := Control.new(); pad.custom_minimum_size = Vector2(0, 120)
	if S.get("pos") == "high": _txt.add_child(pad)
	if S.get("title"):
		_txt.add_child(_c(Kit.hbox(14, [Kit.label("Clockwork Siege", 72, Kit.PAPER, Kit.serif), Kit.label("絡繰", 40, Kit.SHU2, Kit.jp)])))
		_txt.add_child(_c(Kit.label("Hold the wall. Break the beasts.", 22, Kit.DIM, Kit.serif)))
	else:
		if S.get("kick"): _txt.add_child(_c(Kit.label(str(S.kick).to_upper(), 15, Kit.GOLD2, Kit.serif)))
		var big := Kit.label(str(S.big), 40, Kit.PAPER, Kit.serif); big.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; big.custom_minimum_size = Vector2(1100, 0)
		_txt.add_child(_c(big))
		var sm := Kit.label(str(S.small), 20, Kit.DIM, Kit.serif); sm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_txt.add_child(_c(sm))
	if S.get("pos") == "low": pad.custom_minimum_size.y = 150; _txt.add_child(pad)
	create_tween().tween_property(_txt, "modulate:a", 1.0, 0.6).set_delay(0.12)
	if S.get("foes") and decor.is_empty(): _raise()
	if not S.get("foes") and decor.size() and i > 3: _clear_decor()
	if S.get("fires") and ruin.is_empty(): _build_ruin()
	if not S.get("fires") and not ruin.is_empty() and i > 2: _drop_ruin()
	match str(S.get("sfx", "")):
		"horn":
			_sfx("horn", {"possessed": true}); _sfx("drum", {"possessed": true}); Nb.do("Cam", "shake", [0.35])
		"boom":
			_sfx("boomBig", {"possessed": true, "gainK": 0.6})
			get_tree().create_timer(1.5).timeout.connect(func(): _sfx("boom", {"possessed": true, "gainK": 0.5}))
			get_tree().create_timer(2.6).timeout.connect(func(): _sfx("collapse", {"possessed": true, "gainK": 0.6, "big": true}))
		"drum":
			_sfx("drum", {"possessed": true}); get_tree().create_timer(0.42).timeout.connect(func(): _sfx("drum", {"possessed": true}))
		"blade": _sfx("storyBlade", {})
		"slam":
			_sfx("storySlam", {})
			get_tree().create_timer(0.56).timeout.connect(func(): if on: Nb.do("Cam", "shake", [0.55]); _flash.color.a = 0.85)

func _c(n: Control) -> Control:
	n.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return n

func _sfx(n: String, o: Dictionary) -> void: Nb.do("Sfx", "play", [n, o])

## the clock under the first shot (louder and louder), the bell under the second (three tolls, the last sagging out of tune)
func _sounds(S: Dictionary, tt: float) -> void:
	if S.get("sfx") == "tick":
		var n := int(tt / 0.5)
		while tick_n <= n and tick_n < 10:
			_sfx("clockTick", {"k": 0.15 + tick_n * 0.06, "tock": tick_n % 2 == 1, "possessed": true}); tick_n += 1
	if S.get("sfx") == "toll":
		var at := [0.15, 1.55, 2.95]
		while toll_n < 3 and tt >= at[toll_n]:
			_sfx("storyToll", {"f": 98, "bend": toll_n == 2})
			if toll_n == 2: Nb.do("Cam", "shake", [0.2])
			toll_n += 1

func _gy(x: float, z: float) -> float: return KsU.ground_y(x, z)

## each shot eases from its start pose to its end pose (V6.2 StoryCine.cam)
func _camera(i: int, tt: float) -> void:
	var cam: Camera3D = get_parent().camera
	if cam == null: return
	var k := KsCine._in_out_cubic(clampf(tt / float(shots[i].d), 0, 1))
	var L := func(p: float, q: float) -> float: return lerpf(p, q, k)
	var C := Nb.node("Captain")
	var cp := Vector3(C.x, C.y, C.z) if C and C.rig else Vector3(0, _gy(0, 6), 6)
	var pos := Vector3.ZERO; var look := Vector3.ZERO; var fov := 46.0
	match str(shots[i].cam):
		"ruin":
			var R: Dictionary = ruin_p if ruin_p is Dictionary else {"x": sx * 120, "y": 0.0, "z": sz * 120}
			var rx := -sz; var rz := sx; var d: float = L.call(62, 48); var o: float = L.call(-22, 14)
			pos = Vector3(R.x - sx * d + rx * o, 0, R.z - sz * d + rz * o)
			pos.y = maxf(_gy(pos.x, pos.z) + 4, float(R.y) + L.call(9, 6)); look = Vector3(R.x, float(R.y) + 8, R.z); fov = 40
		"valley":
			var ang: float = a + PI * 0.75 + L.call(0, 0.7); var r: float = L.call(124, 94)
			pos = Vector3(sin(ang) * r, L.call(52, 34), cos(ang) * r); look = Vector3(0, 4, 0)
		"horizon":
			var fx := sx * 40; var fz := sz * 40
			pos = Vector3(fx - sz * 6, _gy(fx, fz) + L.call(5, 7.5), fz + sx * 6)
			look = Vector3(ruin_p.x, float(ruin_p.y) + L.call(4, 10), ruin_p.z) if ruin_p is Dictionary else Vector3(sx * 150, _gy(sx * 90, sz * 90) + L.call(8, 20), sz * 150)
			fov = L.call(50, 40)
		"beasts":
			var D: Dictionary = dc if dc is Dictionary else {"x": sx * 72, "z": sz * 72}
			var dl := maxf(Vector2(D.x, D.z).length(), 1.0); var ox: float = D.x / dl; var oz: float = D.z / dl; var d2: float = L.call(17, 10)
			var px: float = D.x + ox * d2 - oz * 4; var pz: float = D.z + oz * d2 + ox * 4
			pos = Vector3(px, _gy(px, pz) + L.call(1.8, 2.8), pz); look = Vector3(0, 5, 0); fov = L.call(46, 40)
		"hamlet":
			var r2: float = L.call(62, 26)
			pos = Vector3(sx * r2 + sz * 8, L.call(36, 12), sz * r2 - sx * 8); look = Vector3(0, 3, 0)
		"captain":
			var ang2: float = a + L.call(-0.5, 0.35); var r3: float = L.call(5.5, 7.2)
			pos = cp + Vector3(sin(ang2) * r3, L.call(1.6, 2.4), cos(ang2) * r3); look = cp + Vector3(cos(ang2) * 1.3, 1.5, -sin(ang2) * 1.3); fov = 38
		_:
			var ang3: float = a + 0.35 + L.call(0, 0.25); var r4: float = L.call(7.2, 15)
			pos = cp + Vector3(sin(ang3) * r4, L.call(2.4, 6.5), cos(ang3) * r4)
			look = cp + Vector3(-sx * L.call(0, 6), L.call(2.6, 4.4), -sz * L.call(0, 6)); fov = L.call(38, 44)
	cam.global_position = pos
	if pos.distance_to(look) > 0.01: cam.look_at(look)
	cam.fov = fov

# ---- the lord's castle on the horizon, burning (batch 51)
func _build_ruin() -> void:
	var side := -0.22
	var dx := sx * cos(side) - sz * sin(side); var dz := sz * cos(side) + sx * sin(side)
	var x := dx * 122.0; var z := dz * 122.0; var y := _gy(x, z)
	var M := StandardMaterial3D.new(); M.albedo_color = Color("#1b1512"); M.roughness = 1.0
	var Mr := StandardMaterial3D.new(); Mr.albedo_color = Color("#120e0d"); Mr.roughness = 1.0
	var G := Node3D.new(); G.name = "StoryRuin"
	var box := func(w: float, h: float, d: float, p: Vector3) -> MeshInstance3D:
		var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(w, h, d); m.mesh = bm; m.material_override = M
		m.position = p; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; G.add_child(m); return m
	var roof := func(w: float, h: float, p: Vector3) -> MeshInstance3D:
		var m := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.0; cm.bottom_radius = w * 0.78; cm.height = h; cm.radial_segments = 4
		m.mesh = cm; m.material_override = Mr; m.rotation.y = PI / 4; m.scale = Vector3(1, 1, 0.82); m.position = p
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; G.add_child(m); return m
	box.call(26, 5, 22, Vector3(0, 2.5, 0))
	var ty := 5.0; var top: Node3D = null
	for wh in [[16, 5], [12, 4.2], [8, 3.6]]:
		box.call(wh[0], wh[1], wh[0] * 0.82, Vector3(0, ty + wh[1] / 2.0, 0)); ty += wh[1]
		top = roof.call(wh[0] * 1.2, 2.6, Vector3(0, ty + 0.6, 0)); ty += 1.6
	box.call(50, 3.2, 1.6, Vector3(0, 1.6, 15)); box.call(1.6, 3.2, 34, Vector3(-24, 1.6, -2)); box.call(1.6, 3.2, 34, Vector3(24, 1.6, -2))
	for px in [-24, 24]: box.call(4.4, 6, 4.4, Vector3(px, 3, 15)); roof.call(5, 2, Vector3(px, 7, 15))
	G.position = Vector3(x, y - 0.5, z); G.rotation.y = atan2(sx, sz) + PI; G.scale = Vector3.ONE * 1.15
	get_parent().scene.add_child(G)
	var fires := []
	for p in [[-5, 7, 6.6], [4, 8, 6.6], [0, 12.5, 5], [-3, 16.5, 3.3], [3, 10, -6.6], [-6.5, 9, 0], [6.5, 11, 0], [0, 19.5, 0], [-24, 6, 15], [12, 3.5, 15]]:
		var f := OmniLight3D.new(); f.light_color = Color(1.0, 0.45, 0.12); f.omni_range = 9.0; f.light_energy = 3.0; f.position = Vector3(p[0], p[1], p[2])
		var glow := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.9; sm.height = 1.8; glow.mesh = sm
		var gm := StandardMaterial3D.new(); gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; gm.albedo_color = Color(1.0, 0.55, 0.15); gm.emission_enabled = true; gm.emission = Color(1, 0.5, 0.1); gm.emission_energy_multiplier = 4.0
		glow.material_override = gm; f.add_child(glow)
		G.add_child(f); fires.append(f)
	ruin = {"G": G, "top": top, "fires": fires, "cave": 0.0, "b": 0.6}
	ruin_p = {"x": x, "y": y + 10.0, "z": z}

func _burn(dt: float, close: bool, tt: float) -> void:
	for f in ruin.fires:
		f.light_energy = (3.0 if close else 2.2) * (0.6 + 0.4 * sin(t * 13.0 + f.position.x) * sin(t * 7.3 + f.position.y)) + randf() * 0.6
		f.get_child(0).scale = Vector3.ONE * (0.7 + 0.5 * randf())
	var G: Node3D = ruin.G
	KsU.fx(&"fire", [G.global_position.x, G.global_position.y + 10, G.global_position.z, 2, 4.2, 1.3])
	if close:
		ruin.b -= dt
		if ruin.b <= 0: ruin.b = 0.9 + randf() * 0.8; Nb.do("Cam", "shake", [0.08])
		if tt > 2.3 and ruin.top:
			ruin.cave = minf(1.0, ruin.cave + dt * 1.3)
			ruin.top.position.y -= dt * 7.0 * ruin.cave; ruin.top.rotation.z += dt * 0.5 * ruin.cave

func _drop_ruin() -> void:
	if ruin.has("G") and is_instance_valid(ruin.G): ruin.G.queue_free()
	ruin = {}

# ---- the beasts on the ridge: realm 1's own foes stand at the first gate while time is held
func _raise() -> void:
	var W := Nb.node("Waves"); var B := Nb.node("Battle"); var E := Nb.node("Enemies")
	if W == null or B == null or E == null: return
	var wd: Dictionary = W.make(0, 8)
	var ids := []
	for g in wd.get("groups", []):
		if E.defs.has(g.id) and not (g.id in ids): ids.append(g.id)
	if ids.is_empty(): return
	var gates: Array = W.active_gates(0, 1)
	var path: GamePath = B.path_for(int(gates[0]) if gates.size() else 0)
	var o := GamePath.Out.new(); var s0 := 0.0
	var q := 0.0
	while q < path.L:
		path.at(q, 0.0, o)
		if Vector2(o.x, o.z).length() < 74.0: s0 = q; break
		q += 2.0
	for k in 7:
		var e: Variant = E.spawn(ids[k % ids.size()], path, s0 - 4 + k * 2.6, (k % 3 - 1) * 2.4, {"grown": true})
		if e != null: decor.append(e)
	if decor.size():
		var c := Vector2.ZERO
		for e in decor: c += Vector2(e.x, e.z)
		c /= decor.size(); dc = {"x": c.x, "z": c.y}

func _clear_decor() -> void:
	var E := Nb.node("Enemies")
	for e in decor:
		e.alive = false
		if E: E.list.erase(e)
	decor.clear()
	if E and E.has_method("render"): E.render()

func finish() -> void:
	on = false
	_clear_decor(); _drop_ruin()
	Save.data.get_or_add("story", {}).intro = 1
	Save.persist()
	# the First Steps lessons start on their own now (Hud.guide l_want: realm 1, wave 0, prep)
	for n in [_txt, _tint, _black, _flash]:
		if is_instance_valid(n):
			var tw := create_tween(); tw.tween_property(n, "modulate:a", 0.0, 0.7); tw.tween_callback(n.queue_free)
	_txt = null; _tint = null; _black = null; _flash = null
	var G := get_parent()
	G.cine.bars(false)
	var K := Nb.node("Cam")
	if K and K.mode == "cine": K.mode = "strategic"
	var C := Nb.node("Captain")
	if C and C.rig and C.alive(): C.take_control(G.camera)
