extends Node
## V6.2 Walls (batch 37b): the castle's own wall in 8 segments. Blows at the wall wear its segment down; a broken segment is a
## breach that small foes pour through (Castle.stop_off sends them on to the keep, where blows land x1.35). Engineers mend a
## breach while no foe stands in it; masons patch the segments after every wave; gold rebuilds every breach at once.
## The see-through gap in the castle mesh and the rubble heap are FX/look work (see HANDOFF); the state here is complete.

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")

const WALLSEG := {"share": 0.16, "inside": 1.35, "closeAt": 0.4, "mend": 0.0035, "mendVil": 0.0015, "big": 1.7, "boss": 0.6}
const R_WALL := 9.6

var segs: Array = []
var chk_t := 0.0
var s_told := -99.0      # battle time of the last "The wall is breached"

func _c() -> Node: return KsU.node("Castle")
func _b() -> Node: return KsU.node("Battle")

func max_hp() -> float:
	var b := _b()
	var gm: float = b.gate_max if b and b.gate_max > 0 else 100.0
	return maxf(1.0, gm * WALLSEG.share * (1.0 + _c().shop_fx("masonHp", _c().shop("masonry"))))

func reset() -> void:
	var m := max_hp()
	s_told = -99.0
	clear_rubble()
	segs = []
	for j in 8: segs.append({"j": j, "a": j * TAU / 8.0, "hp": m, "max": m, "hole": false, "open": 0.0, "gate": false, "blocked": false})
	sync_gates()

func sync_gates() -> void:
	var G: Array = _c().gate_angles
	for s in segs:
		s.gate = G.any(func(g): return absf(KsU.ang_diff(float(g), s.a)) < 0.25)

func refit() -> void:
	var m := max_hp()
	for s in segs:
		var f: float = s.hp / s.max if s.max > 0 else 1.0
		s.max = m
		s.hp = minf(f * m, m * WALLSEG.closeAt * 0.99) if s.hole else f * m

func holes() -> Array: return segs.filter(func(s): return s.hole)
func hole(j: int) -> bool: return j < segs.size() and segs[j].hole
func cost() -> float:
	var mi := int(KsU.g(_b(), &"map_idx", 0))
	var c := _c()
	return maxf(10.0, c.nice_num((60.0 + 12.0 * c.stage()) * (1.0 + 0.2 * mi) * (1.0 - c.shop_fx("masonCut", c.shop("masonry")))))
func wall_r() -> float: return _c().wall_r() * 0.875
func keep_r() -> float: return (3.4 if _c().level <= 2 else 4.7) * _c()._k
## how far past its path's end (the old wall line) a foe that came through a hole walks: on to the keep
func keep_off() -> float: return -(R_WALL - keep_r() - 0.5)

func hit(j: int, dmg: float, e: Variant) -> void:
	if j >= segs.size(): return
	var s: Dictionary = segs[j]
	if s.hole: return
	if KsNet.mirror(): return   # (a co-op guest: the host says how the wall stands, KsCoop._walls)
	s.hp -= dmg * (WALLSEG.boss if e and KsU.g(e, &"boss", false) else 1.0)
	if s.hp <= 0.0: open(s)

func open(s: Dictionary) -> void:
	s.hp = 0.0; s.hole = true
	rubble(s)
	var r := wall_r()
	var x := cos(s.a) * r
	var z := sin(s.a) * r
	if not KsU.g(_b(), &"attract", false):
		var y: float = _c().y
		var H: float = _c().wall_h if _c().wall_h else 3.0
		KsU.fx(&"smoke", [x, y + H * 0.6, z, 22, 4, [0.55, 0.5, 0.45], 0.6, 2.2, 1.6])
		var col := [0.4, 0.27, 0.15] if int(_c().level) <= 2 else [0.56, 0.53, 0.49]
		for i in 30:   # the wall bursts: flying chunks
			var aa: float = s.a + (randf() - 0.5) * 0.5
			var rr := r + (randf() - 0.3) * 2
			KsU.fx(&"chunks", [cos(aa) * rr, y + randf() * H, sin(aa) * rr, (randf() - 0.5) * 7 + cos(s.a) * 3, 3 + randf() * 5, (randf() - 0.5) * 7 + sin(s.a) * 3, 0.2 + randf() * 0.3, col, 1.6, 12])
		KsU.shake(0.7, x, z)
		KsU.sfx("gateBreak", {"x": x, "z": z}); KsU.sfx("boomBig", {"x": x, "z": z})
		if absf(KsU.g(_b(), &"total_time", 0.0) - s_told) > 20.0:   # (one title for sections that fall together)
			s_told = KsU.g(_b(), &"total_time", 0.0)
			KsU.call_sys("Hud", &"banner", ["Foes pour into the courtyard", "The wall is breached", "Rebuild it: [key]O[/key] Castle upgrades"])
	KsU.emit("wallBreach", s)

func close(s: Dictionary, paid: bool) -> void:
	s.hole = false
	s.hp = maxf(s.hp, s.max * (1.0 if paid else WALLSEG.closeAt))
	if not KsU.g(_b(), &"attract", false):
		var x := cos(s.a) * wall_r()
		var z := sin(s.a) * wall_r()
		var y: float = _c().y
		KsU.fx(&"ring", [x, y + 0.3, z, 4, [3.2, 2.8, 2.2], 0.7]); KsU.fx(&"smoke", [x, y + 1, z, 10, 2.5, [0.62, 0.58, 0.52], 0.5, 1.4, 1.0])
		KsU.sfx("build", {"x": x, "z": z})
	KsU.emit("wallMended", s)

func rebuild_all() -> bool:
	var H := holes()
	if H.is_empty(): return false
	var c := cost() * H.size()
	var lt := KsU.node("Loot")
	if KsNet.co and lt and lt.gold >= c and KsNet.co.ask("walls", []): return true
	if not (lt and lt.spend(c)):
		KsU.sfx("deny"); KsU.call_sys("Hud", &"tell", ["Rebuilding the wall costs %d gold" % roundi(c)]); return false
	for s in H: close(s, true)
	KsU.sfx("enhance")
	KsU.call_sys("Hud", &"tell", ["The breach is walled up" if H.size() == 1 else "The breaches are walled up", "good"])
	return true

## after a wave: cracked segments are patched like the castle; bots and the title screen get their holes back for free
func wave_end(free: bool) -> void:
	var W := KsU.node("Waves")
	var m: float = (float(W.siege.SURGE.mend) if W and W.get("siege") else 0.05) + _c().shop_val("masons")
	for s in segs:
		if s.hole:
			if free: close(s, true)
		else: s.hp = minf(s.max, s.hp + s.max * m)

func update(dt: float) -> void:
	if segs.is_empty(): return
	var b := _b()
	var H := holes()
	if H.size() and b and b.state == "wave" and not b.get("attract") and not KsNet.mirror():
		chk_t -= dt
		if chk_t <= 0.0:
			chk_t = 0.5
			var r := wall_r()
			for s in H:
				var n := 0
				for e in Enemies.in_radius(cos(s.a) * r, sin(s.a) * r, 3.6):
					if not e.kite: n += 1
				s.blocked = n > 0
		var vil_n := KsU.node("Villagers")
		var vil: int = mini(4, ceili(float(vil_n.total) / 3.0)) if vil_n and vil_n.get("total") != null else 0
		var rate: float = (WALLSEG.mend + WALLSEG.mendVil * vil) * (1.0 + _c().shop_fx("masonMend", _c().shop("masonry")))
		for s in H:
			if not s.blocked:
				s.hp += s.max * rate * dt
				if s.hp >= s.max * WALLSEG.closeAt: close(s, false)
	for s in segs:
		var want: float = 1.0 - 0.45 * clampf(s.hp / (s.max * WALLSEG.closeAt), 0.0, 1.0) if s.hole else 0.0
		s.open = minf(want, s.open + dt * 4.0) if want > s.open else maxf(want, s.open - dt * 0.8)
		var rb: Variant = s.get("rub")
		if rb and is_instance_valid(rb):
			s.rub_k = minf(1.0, s.rub_k + dt * 3.0) if s.hole else maxf(0.0, s.rub_k - dt * 0.8)
			(rb as Node3D).scale = Vector3.ONE * maxf(0.01, s.rub_k)
			if not s.hole and s.rub_k <= 0.0: drop_rubble(s)
	push()

# ------------------------------------------------------------------------------------------------- the gap and the rubble
const HOLES_MAT := preload("res://shaders/ks_castle_holes.tres")
const FIN := {"wood": ["#4a2f1c", 0.78, 0.0], "woodDark": ["#2a1a10", 0.8, 0.0], "paper": ["#efe4cc", 0.92, 0.0], "stone": ["#8c8a83", 0.95, 0.0], "stoneDark": ["#5b5a56", 0.95, 0.0]}

## V6.2 Walls.push: each sector's openness (+10 where a gatehouse stands) and the wall band, into the castle's holes material
func push() -> void:
	var v: Array = []
	var any := false
	for j in 8:
		var s: Variant = segs[j] if j < segs.size() else null
		var o: float = s.open + (10.0 if s.gate else 0.0) if s and s.open > 0.001 else 0.0
		if o > 0: any = true
		v.append(o)
	var c := _c()
	var S: float = c._S if c else 1.0
	var wr := wall_r()
	HOLES_MAT.set_shader_parameter("holes_a", Vector4(v[0], v[1], v[2], v[3]))
	HOLES_MAT.set_shader_parameter("holes_b", Vector4(v[4], v[5], v[6], v[7]))
	HOLES_MAT.set_shader_parameter("hole_r", Vector3(wr - 0.55 * S, wr + 1.05 * S, (c.wall_h + 0.45) if any else -1.0))
	var view: Node3D = c.get("view") if c else null
	HOLES_MAT.set_shader_parameter("hole_o", view.global_position if view and view.is_inside_tree() else Vector3(0, c.castle_h() - 0.05 if c else 0.0, 0))

## a heap of broken wall spilling both ways out of the gap (one mesh, scaled in from the gap's middle; V6.2 Walls.rubble)
func rubble(s: Dictionary) -> void:
	drop_rubble(s)
	var c := _c()
	var view: Node3D = c.get("view")
	if view == null: return
	var S: float = c._S
	var H: float = c.wall_h if c.wall_h else 3.0
	var r := wall_r()
	var woody: bool = c.level <= 2
	var rnd := KsMath.mulberry32(int(s.j) * 977 + c.stage() * 31 + 7)
	var ca := cos(s.a)
	var sa := sin(s.a)
	var half := 0.3 * 0.785 * r
	var at := func(u: float, v: float) -> Vector2: return Vector2(-sa * u + ca * v, ca * u + sa * v)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 46:
		var big := i < 6
		var u: float = (rnd.call() * 2 - 1) * half * 1.1
		var v: float = (rnd.call() * 2 - 0.85) * 2.6 * S
		var mound := maxf(0.0, 1.0 - absf(v) / (2.8 * S)) * (1.0 - 0.5 * absf(u) / half)
		var p: Vector2 = at.call(u, v)
		var w: float = ((0.55 + rnd.call() * 0.35) if big else (0.16 + rnd.call() * 0.34)) * S
		var hgt: float = mound * H * 0.3 * (0.4 + 0.6 * rnd.call())
		var mt: String = ("wood" if rnd.call() < 0.55 else "woodDark") if woody else (("stone" if rnd.call() < 0.55 else "stoneDark") if rnd.call() < 0.86 else "paper")
		var ry: float = rnd.call() * TAU
		var rx: float = (rnd.call() - 0.5) * (1.1 if big else 0.8)
		var rz: float = (rnd.call() - 0.5) * (1.1 if big else 0.8)
		var sy: float = w * (0.45 + rnd.call() * 0.45)
		var sz: float = w * (0.6 + rnd.call() * 0.7)
		_box(st, Transform3D(Basis.from_euler(Vector3(rx, ry, rz), EULER_ORDER_YXZ), Vector3(p.x, hgt + w * 0.25, p.y)), Vector3(w, sy, sz), mt)
	for i in 3:
		var u: float = (rnd.call() * 2 - 1) * half * 0.8
		var p: Vector2 = at.call(u, (rnd.call() - 0.2) * 1.2 * S)
		var w: float = (0.9 + rnd.call() * 0.6) * S
		var ry: float = -s.a + (rnd.call() - 0.5) * 0.6
		var rz: float = (-1.0 if rnd.call() < 0.5 else 1.0) * (0.5 + rnd.call() * 0.5)
		_box(st, Transform3D(Basis.from_euler(Vector3(0, ry, rz), EULER_ORDER_YXZ), Vector3(p.x, 0.45 * S, p.y)), Vector3(w, 0.22 * S, w * 0.7), "wood" if woody else "stoneDark")
	for i in 4:
		var u: float = (rnd.call() * 2 - 1) * half
		var v: float = (rnd.call() - 0.4) * 2 * S
		var p: Vector2 = at.call(u, v)
		var L: float = (1.4 + rnd.call() * 1.6) * S
		var ry: float = rnd.call() * TAU
		var rz: float = 1.25 + (rnd.call() - 0.5) * 0.6
		_box(st, Transform3D(Basis.from_euler(Vector3(0, ry, rz), EULER_ORDER_YXZ), Vector3(p.x, 0.35 * S, p.y)), Vector3(0.19 * S, L, 0.19 * S), "woodDark")
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = preload("res://shaders/ks_vertex_pbr.tres")
	mi.position = Vector3(ca * r, 0.05, sa * r)
	mi.scale = Vector3.ONE * 0.01
	view.add_child(mi)
	s.rub = mi; s.rub_k = 0.01

func drop_rubble(s: Dictionary) -> void:
	var rb: Variant = s.get("rub")
	if rb and is_instance_valid(rb): (rb as Node).queue_free()
	s.rub = null; s.rub_k = 0.0

func clear_rubble() -> void:
	for s in segs: drop_rubble(s)

## a box (V6.2 MB.box: the xyz order three.js uses for .rx/.ry/.rz pushes is applied by the caller's basis), flat-shaded
static func _box(st: SurfaceTool, xf: Transform3D, sz: Vector3, mt: String) -> void:
	var f: Array = FIN[mt]
	var col := Color(f[0])
	var h := sz * 0.5
	var c := [Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, h.y, -h.z), Vector3(-h.x, h.y, -h.z), Vector3(-h.x, -h.y, h.z), Vector3(h.x, -h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z)]
	for q in [[4, 5, 6, 7], [1, 0, 3, 2], [5, 1, 2, 6], [0, 4, 7, 3], [7, 6, 2, 3], [0, 1, 5, 4]]:
		for t in [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]:
			for k in t:
				st.set_smooth_group(-1)
				st.set_color(col); st.set_uv(Vector2(f[1], f[2])); st.set_uv2(Vector2(0, -1)); st.add_vertex(xf * c[k])

func save() -> Array:
	return segs.map(func(s): return -1 if s.hole else roundf(100.0 * clampf(s.hp / s.max, 0.0, 1.0)) / 100.0)

func restore(a: Variant) -> void:
	if not (a is Array): return
	for s in segs:
		if s.j >= a.size(): continue
		var v: Variant = a[s.j]
		if v is float or v is int:
			if v == -1:
				s.hole = true; s.hp = 0.0; s.open = 1.0
				rubble(s); s.rub_k = 1.0
				if s.rub: s.rub.scale = Vector3.ONE
			else: s.hp = clampf(float(v), 0.0, 1.0) * s.max
