extends Node
## Autoload `HeartBoss`: V6.2 batch 37b THE HEART A WARDEN WEARS (game.js 45612-45740). A faceted ruby heart floats over a heart
## warden's back, beating. When the warden falls the heart rises; at 2 s it pays out: a lost heart comes back (Battle.regain_heart),
## or with all three full it SHATTERS into ruby and diamond shards and rains gold (HEART_GOLD x decade x realm gold x 1.4).
## Battle calls HeartBoss.init(e, n) when a warden spawns; the drop listens to Bus 'foeDeath' (V6.2 Loot.onKill called drop; Loot.on_kill does too, drop() runs once).
## The close-up: Hud's FoeIntro holds the fight while the camera circles the rising heart (letterbox, "The warden falls" card);
## a skip pays out at once. Over it a "+gold" (or "+1" heart) tag counts up (batch 46). The gold is Loot coins flying home.

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")
@warning_ignore("shadowed_global_identifier") const FoeMath := preload("res://scripts/enemies/foe_math.gd")
@warning_ignore("shadowed_global_identifier") const Kit := preload("res://scripts/ui/kit.gd")

const HEART_GOLD := 1000
const CAP_HEARTS := 3
var list: Array = []     # {e, m, t, g_t}
var drops: Array = []
var shards: Array = []
var _geo: Mesh
var _mat: StandardMaterial3D
var _shard: Array = []   # [mesh, ruby mat, diamond mat]
var _orb: Array = []
var root3d: Node3D

func _ready() -> void:
	root3d = Node3D.new(); root3d.name = "Hearts"; add_child(root3d)
	Bus.on("foeDeath", func(e = null, _s = null, _c = null):
		if e is Foe and e.heart_boss: drop(e))

func attach(parent: Node) -> void:
	if root3d.get_parent(): root3d.get_parent().remove_child(root3d)
	parent.add_child(root3d)

## the heart: V6.2's bezier heart shape, extruded 0.42 m with a bevel-ish rim (flat shaded)
func geo() -> Mesh:
	if _geo: return _geo
	var pts := PackedVector2Array()
	var segs := [[Vector2(0, -0.95), Vector2(-0.2, -0.62), Vector2(-1.0, -0.34), Vector2(-1.0, 0.22)],
		[Vector2(-1.0, 0.22), Vector2(-1.0, 0.74), Vector2(-0.42, 1.02), Vector2(0, 0.56)],
		[Vector2(0, 0.56), Vector2(0.42, 1.02), Vector2(1.0, 0.74), Vector2(1.0, 0.22)],
		[Vector2(1.0, 0.22), Vector2(1.0, -0.34), Vector2(0.2, -0.62), Vector2(0, -0.95)]]
	for S in segs:
		for i in 7:
			var t := i / 7.0
			pts.append(S[0].bezier_interpolate(S[1], S[2], S[3], t))
	pts.reverse()   # counter-clockwise
	var tri := Geometry2D.triangulate_polygon(pts)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hz := 0.21 + 0.22   # depth/2 + bevel thickness
	for side in [1.0, -1.0]:
		for i in range(0, tri.size(), 3):
			var idx := [tri[i], tri[i + 1], tri[i + 2]] if side > 0 else [tri[i], tri[i + 2], tri[i + 1]]
			for j in idx: st.add_vertex(Vector3(pts[j].x * 1.18, pts[j].y * 1.18, hz * side * 0.55))
	var n := pts.size()
	for i in n:   # the rim: an outer band at mid depth, bevelled to the faces
		var a := pts[i] * 1.18; var b := pts[(i + 1) % n] * 1.18
		var ao := a * 1.0 + a.normalized() * 0.18; var bo := b + b.normalized() * 0.18
		for q in [[Vector3(a.x, a.y, hz * 0.55), Vector3(ao.x, ao.y, 0), Vector3(b.x, b.y, hz * 0.55), Vector3(bo.x, bo.y, 0)],
				[Vector3(ao.x, ao.y, 0), Vector3(a.x, a.y, -hz * 0.55), Vector3(bo.x, bo.y, 0), Vector3(b.x, b.y, -hz * 0.55)]]:
			st.add_vertex(q[0]); st.add_vertex(q[2]); st.add_vertex(q[1])
			st.add_vertex(q[1]); st.add_vertex(q[2]); st.add_vertex(q[3])
	st.generate_normals()
	_geo = st.commit()
	return _geo

func mat() -> StandardMaterial3D:
	if _mat: return _mat
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color("#b0102a"); _mat.emission_enabled = true; _mat.emission = Color("#ff1030"); _mat.emission_energy_multiplier = 0.9
	_mat.roughness = 0.2; _mat.metallic = 0.15; _mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _mat

func _mesh(m: Mesh, mt: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = mt
	root3d.add_child(mi)
	return mi

func beat(t: float) -> float:
	var p := fmod(t, 1.05)
	return exp(-pow(p / 0.07, 2.0)) + 0.6 * exp(-pow((p - 0.2) / 0.07, 2.0))

func init(e: Foe, n: int) -> void:
	var W: Node = FoeMath.sys("Waves"); var B: Node = FoeMath.sys("Battle")
	var H: Dictionary = W.heart_def(n, B.map_idx) if W else {"name": "Heart warden", "jp": "紅心"}
	e.heart_boss = n; e.relic = false; e.hunt_r = 0.0; e.flanker = false
	e.bar_name = "Heart warden · %s" % H.get("name", "")
	list.append({"e": e, "m": _mesh(geo(), mat()), "t": randf() * 3.0, "g_t": 0.0})
	var Hud: Node = FoeMath.sys("Hud")
	if B and not B.attract and Hud and Hud.get("root"):
		Hud.banner(H.get("jp", ""), H.get("name", ""), "A heart warden comes · break it and its heart is yours", "boss")
		KsU.sfx("heartCall")
	Bus.emit("heartSpawn", e)

func heart_y(e: Variant) -> float:
	var d: Dictionary = e.def; var k: float = e.scale
	return e.y + (float(d.get("center", 0.8)) + float(d.get("rad", 1.0)) * 1.15) * k + 2.0

func drop(e: Foe) -> void:
	if e.has_meta("heart_dropped"): return   # Loot.on_kill and Bus 'foeDeath' both ask
	e.set_meta("heart_dropped", true)
	var m: MeshInstance3D = null
	for i in list.size():
		if list[i].e == e: m = list[i].m; list.remove_at(i); break
	if m == null: m = _mesh(geo(), mat())
	var B: Node = FoeMath.sys("Battle"); var W: Node = FoeMath.sys("Waves")
	var y0 := heart_y(e)
	var hearts: int = B.hearts if B else CAP_HEARTS
	var rg: float = W.realm_gold(B.map_idx) if W and B else 1.0
	var D := {"m": m, "x": e.x, "z": e.z, "y0": y0, "t": 0.0, "done": false, "regain": hearts < CAP_HEARTS,
		"gold": roundi(HEART_GOLD * maxi(1, e.heart_boss) * rg * 1.4), "ft": 0.0, "hold": 2.6, "orb": null, "g_t": 0.0}
	m.position = Vector3(D.x, y0, D.z)
	drops.append(D)
	_closeup(D)
	KsU.sfx("relicDrop", {"possessed": true})
	Bus.emit("heartDrop", D)

func resolve(D: Dictionary) -> void:
	if D.done: return
	D.done = true
	var B: Node = FoeMath.sys("Battle"); var Hud: Node = FoeMath.sys("Hud")
	var y: float = (D.m as Node3D).position.y
	var hud_on: bool = Hud != null and Hud.get("root") != null
	if D.regain and B and B.active:
		B.regain_heart()
		if hud_on: Hud.toast("A heart regained · %d of %d" % [B.hearts, CAP_HEARTS])
		_tag(D)
		KsU.sfx("levelUp", {"possessed": true})
		KsU.fx(&"glow", [D.x, y, D.z, 9, [4, 0.6, 0.9], 0.7])
		var Bo: Node = FoeMath.sys("Bosses")
		if Bo: Bo._ring(D.x, y - 1.5, D.z, 6, [3.5, 0.6, 0.8], 0.8)
	elif B and B.active:
		if _shard.is_empty():
			var sm := SphereMesh.new(); sm.radius = 0.16; sm.height = 0.32; sm.radial_segments = 4; sm.rings = 2   # an octahedron
			var dm := StandardMaterial3D.new(); dm.albedo_color = Color("#dff6ff"); dm.emission_enabled = true; dm.emission = Color("#9fdcff"); dm.roughness = 0.05; dm.metallic = 0.2
			_shard = [sm, mat(), dm]
		for i in 18:
			var s := _mesh(_shard[0], _shard[2] if i % 3 == 0 else _shard[1]); s.position = Vector3(D.x, y, D.z)
			var a := randf() * TAU; var sp := 4.0 + randf() * 6.0
			shards.append({"m": s, "vx": cos(a) * sp, "vy": 4.0 + randf() * 7.0, "vz": sin(a) * sp, "t": 0.0, "r": randf() * TAU})
		var L: Node = FoeMath.sys("Loot")
		if L and L.has_method("drop_coins"):   # the coins fly home on their own (to the captain on foot, else the castle)
			var c0: int = L.coins.size()
			L.drop_coins(D.x, y, D.z, D.gold, 26)
			var C: Node = FoeMath.sys("Captain")
			var tgt: Variant = C if C and C.get("rig") and C.mode != "tower" and C.mode != "down" else "castle"
			for i in range(c0, L.coins.size()):
				var c: Variant = L.coins[i]; c.st = 2; c.tgt = tgt; c.half = false; c.t = 0.0
		elif L and L.has_method("add_gold"): L.add_gold(D.gold, D.x, D.z)
		if hud_on: Hud.toast("The heart shatters · +%d gold" % D.gold)
		_announce(D); _tag(D)
		KsU.sfx("boomBig", {"x": D.x, "z": D.z, "possessed": true}); KsU.sfx("gearGet", {"possessed": true})
		KsU.fx(&"glow", [D.x, y, D.z, 10, [4, 1.2, 1.4], 0.6])
	Bus.emit("heartResolved", D)

## V6.2 drop's FoeIntro branch: the close-up circles the heart (FoeIntro.cur.heart = D; its update() times it and finish() ends it)
func _intro() -> Control:
	var H: Node = FoeMath.sys("Hud")
	var I: Variant = H.get("intro") if H else null
	return I if I is Control and is_instance_valid(I) else null

func _closeup(D: Dictionary) -> void:
	var I := _intro()
	if I == null or not I.has_method("on") or not I.on() or I.cur != null: return
	var cine: Variant = Nb.v("Game", "cine")
	if cine != null and cine.on: return   # (a breach cinematic owns the camera)
	I.cur = {"id": "heart", "e": null, "heart": D, "t": 0.0, "dur": 3.8 if D.regain else 4.7}   # long enough to read the +gold
	I._hold(true)
	D.cine = true
	if Nb.v("Cam", "camera") != null:
		Nb.do("Cam", "show_spot", [{"x": D.x, "y": D.y0, "z": D.z, "r": 6.2, "cy": D.y0 + 2.6, "ly": D.y0 + 1.8, "fov": 42.0, "spin": 0.95, "center": true, "in_s": 0.5}])
	if I.big: I.big.queue_free()
	var B: Node = FoeMath.sys("Battle")
	var big := Kit.vbox(2); big.alignment = BoxContainer.ALIGNMENT_CENTER; big.mouse_filter = Control.MOUSE_FILTER_IGNORE
	big.anchor_left = 0.5; big.anchor_right = 0.5; big.anchor_top = 0.85; big.anchor_bottom = 0.85
	big.grow_horizontal = Control.GROW_DIRECTION_BOTH; big.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var rows := [["THE WARDEN FALLS", 13, Color("#ff9f80"), null], ["A heart regained" if D.regain else "The heart shatters", 48, Color("#fff3da"), Kit.serif],
		[("+1 heart · %d of %d" % [(B.hearts if B else 0) + 1, CAP_HEARTS]) if D.regain else ("Every heart is whole · it breaks into %d gold" % D.gold), 15, Color("#efe1ca"), null],
		["Click to skip", 11, Kit.DIM, null]]
	for r in rows:
		var l := Kit.label(r[0], r[1], r[2], r[3]); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if r[1] == 48: l.add_theme_color_override("font_outline_color", Color("#ff4a5e", 0.55)); l.add_theme_constant_override("outline_size", 10)
		big.add_child(l)
	I.add_child(big); I.big = big
	big.modulate.a = 0.0
	big.create_tween().tween_property(big, "modulate:a", 1.0, 0.55)

## is D's close-up still on (FoeIntro still showing it)?
func _in_closeup(D: Dictionary) -> bool:
	if not D.get("cine", false): return false
	var I := _intro()
	return I != null and I.cur is Dictionary and I.cur.get("heart") == D

## batch 46: the heart breaks open on a golden orb, and over it a great "+700" counts up in gold (a regained heart: "+1" in red)
func _tag(D: Dictionary) -> void:
	var H: Node = FoeMath.sys("Hud"); var B: Node = FoeMath.sys("Battle")
	if H == null or H.get("root") == null or (B and B.attract): return
	var l := Kit.label("+1" if D.regain else "+0", 64, Color("#ff4a5e") if D.regain else Color("#ffcf4a"), Kit.serif)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6)); l.add_theme_constant_override("outline_size", 12)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	H.root.add_child(l)
	D.tag = l

func _tag_step(D: Dictionary) -> void:
	var l: Variant = D.get("tag")
	if not (l is Label) or not is_instance_valid(l): return
	var f: float = D.ft; var T: float = D.hold
	var cam := get_viewport().get_camera_3d()
	var vs := get_viewport().get_visible_rect().size
	var p := Vector2(vs.x / 2, vs.y * 0.3)
	var wp := Vector3(D.x, (D.m as Node3D).position.y + 1.25 + 0.35 * minf(1.0, f), D.z)
	if cam and not cam.is_position_behind(wp):
		var q := cam.unproject_position(wp)
		if q.x > 80 and q.x < vs.x - 80 and q.y > vs.y * 0.14 and q.y < vs.y * 0.9: p = q
	var sc := (0.4 + 0.75 * (1.0 - pow(1.0 - f / 0.22, 3.0))) if f < 0.22 else (1.15 - 0.15 * (f - 0.22) / 0.14 if f < 0.36 else 1.0)
	l.pivot_offset = l.size / 2; l.scale = Vector2.ONE * sc
	l.position = p - Vector2(l.size.x / 2, l.size.y)
	l.modulate.a = maxf(0.0, (T - f) / 0.45) if f > T - 0.45 else 1.0
	if not D.regain:
		var n := roundi(D.gold * (1.0 - pow(1.0 - clampf(f / 0.9, 0.0, 1.0), 3.0)))
		if n != D.get("_n", -1):
			D._n = n; l.text = "+%d" % n
			if f - D.get("_ct", -1.0) > 0.07: D._ct = f; KsU.sfx("coin", {"n": D.gold / 12.0, "possessed": true})

func _untag(D: Dictionary) -> void:
	var l: Variant = D.get("tag")
	if l is Label and is_instance_valid(l): l.queue_free()
	D.tag = null

func _announce(D: Dictionary) -> void:
	if _orb.is_empty():
		var sm := SphereMesh.new(); sm.radius = 1.0; sm.height = 2.0; sm.radial_segments = 16; sm.rings = 8
		var om := StandardMaterial3D.new(); om.albedo_color = Color("#ffcf4a"); om.emission_enabled = true; om.emission = Color("#ffb020")
		om.emission_energy_multiplier = 0.75; om.roughness = 0.18; om.metallic = 1.0
		_orb = [sm, om]
	var o := _mesh(_orb[0], _orb[1]); o.position = (D.m as Node3D).position; o.scale = Vector3.ONE * 0.001
	D.orb = o

func _orb_step(D: Dictionary, dt: float) -> void:
	var o: Variant = D.orb
	if o == null: return
	var f: float = D.ft; var T: float = D.hold
	var k := (1.0 - pow(1.0 - f / 0.28, 3.0)) * 1.15 if f < 0.28 else (1.0 + 0.05 * sin(f * 6.0) if f < T - 0.4 else maxf(0.001, (T - f) / 0.4))
	(o as Node3D).scale = Vector3.ONE * maxf(0.001, 0.5 * k); (o as Node3D).rotation.y += dt * 1.6
	D.g_t -= dt
	if D.g_t <= 0.0 and f < T - 0.4:
		D.g_t = 0.16
		KsU.fx(&"glow", [D.x, o.position.y, D.z, 1.9, [1.1, 0.72, 0.18], 0.3]); KsU.fx(&"sparks", [D.x, o.position.y, D.z, 3, 4, [4, 2.8, 0.8], 0.4, 0.06])

func _process(dt: float) -> void:
	if list.is_empty() and drops.is_empty() and shards.is_empty(): return
	var paused := get_tree().paused
	var keep := []
	for H in list:
		var e: Foe = H.e
		if not e.alive: (H.m as Node).queue_free(); continue
		H.t += dt; H.g_t -= dt
		var k := (0.7 + 0.18 * e.scale) * (1.0 + 0.16 * beat(H.t)); var y := heart_y(e) + sin(H.t * 1.7) * 0.15
		var m: Node3D = H.m
		m.position = Vector3(e.x, y, e.z); m.rotation.y += dt * 1.1; m.scale = Vector3.ONE * k
		if H.g_t <= 0.0 and not paused:
			H.g_t = 0.3; KsU.fx(&"glow", [e.x, y, e.z, 2.2, [3.0, 0.12, 0.2], 0.35])
		keep.append(H)
	list = keep
	keep = []
	for D in drops:
		D.t += dt
		var r := minf(1.0, D.t / 1.2); var y: float = D.y0 + 2.2 * (1.0 - (1.0 - r) * (1.0 - r))
		var k := 1.05 * (1.0 + 0.22 * beat(D.t * 1.4))
		if D.done:
			D.ft += dt; _orb_step(D, dt); _tag_step(D)
			k *= (1.0 + D.ft * 2.5) if D.regain else maxf(0.0, 1.0 - D.ft * 6.0)
		var m: Node3D = D.m
		m.position = Vector3(D.x, y, D.z); m.rotation.y += dt * (1.2 + 3.0 * r)
		m.scale = Vector3.ONE * maxf(0.001, k * maxf(0.0, 1.0 - D.ft * 1.6) if (D.regain and D.done) else k)
		if D.orb: (D.orb as Node3D).position = Vector3(D.x, y, D.z)
		if not D.done and (D.t >= 2.0 and not (_in_closeup(D) and _intro().cur.t < 2.0) or D.get("cine", false) and not _in_closeup(D)): resolve(D)   # a skipped close-up pays out at once
		if D.done and D.ft > D.hold:
			m.queue_free(); _untag(D)
			if D.orb: (D.orb as Node).queue_free()
			continue
		keep.append(D)
	drops = keep
	keep = []
	for S in shards:
		S.t += dt; S.vy -= 14.0 * dt
		var m: Node3D = S.m
		m.position += Vector3(S.vx, S.vy, S.vz) * dt; m.rotation = Vector3(S.r + S.t * 7.0, S.t * 5.0, 0)
		m.scale = Vector3.ONE * maxf(0.001, 1.4 * (1.0 - S.t / 1.3))
		if S.t > 1.3: m.queue_free(); continue
		keep.append(S)
	shards = keep

func clear() -> void:
	var B: Node = FoeMath.sys("Battle")
	for D in drops:
		if not D.done and B and B.active and B.state != "defeat" and B.state != "breach": resolve(D)
	for D in drops: _untag(D)
	for o in list + drops + shards:
		if is_instance_valid(o.m): (o.m as Node).queue_free()
		if o.get("orb") and is_instance_valid(o.orb): (o.orb as Node).queue_free()
	list.clear(); drops.clear(); shards.clear()
