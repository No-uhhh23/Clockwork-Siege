extends SceneTree
## Measures every foe's drawn body into data/foe_bodies.json: what a shot fired by hand can strike (Combat.sight / hand_sweep) and where its head is
## (Enemies.head_pos). Run it again after a foe's model changes:
##   godot --headless --path . --script scripts/render/foe_bodies.gd
## id -> [x0, x1, y0, y1, z0, z1, head x, y, z, r, wind-up key x, y, z, r] in the model's own space (forward +z). The box leaves out the outer 3 % of the surface at each
## side (banners, horn tips). The head is V6.2's headFromGeo: the highest cluster of glowing eyes in the front third, else the upper front.

## heads the eye rule puts in a lantern, a mace or a banner (looked at one by one, Dec 2026)
const HEADS := { uma = [0, 1.83, 0.45, 0.34], tinder = [0, 2.02, 0.08, 0.4], kirin = [0, 3.6, 0.05, 0.44], marauder = [0, 3.0, 0.75, 0.55], aerosentinel = [0, 0.45, 0.05, 0.32],
	ironmace = [0, 3.9, 0.0, 0.8], uwabami = [0, 1.2, 1.7, 0.8], ryu = [0, 2.4, 3.0, 1.5], bellglider = [0, 0.65, 0.5, 0.5], tori = [0, 0.1, 0.36, 0.24],
	kenryu = [0, 1.2, 2.2, 0.55], genbu = [0, 1.8, 3.6, 0.85], oinoshishi = [0, 2.05, 1.05, 0.62], tessotrain = [0, 3.9, 1.9, 1.2] }

func _init() -> void:
	await process_frame
	var D := root.get_node("KsData"); var E := root.get_node("Enemies")
	var out := {}
	var boss: Dictionary = D.table("boss_defs")
	for id in D.table("enemy_defs"):
		var df: Dictionary = id if id is Dictionary else D.table("enemy_defs")[id]; var key: Array = df.get("keyPos", [0, 1, 0]); key = key.slice(0, 3) + [maxf(0.3, float(df.rad) * 0.35)]
		var m: Mesh = E._load_mesh("enemies", id if id is String else id.id)
		var k: String = id if id is String else id.id
		if m: out[k] = _box(_tris(m, Transform3D.IDENTITY)) + (HEADS[k] if HEADS.has(k) else _head(m)) + key
	for id in boss:
		var ps: PackedScene = D.model("bosses", id)
		if ps == null: continue
		var parts: Dictionary = D.model_meta("bosses", id).get("parts", {})
		var r := ps.instantiate(); var T: Array = []
		for mi: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
			var xf := Transform3D.IDENTITY; var n: Node = mi
			while n != null and n != r:   # (a moving part stands where its "parts" entry says: Bosses._make_inst)
				var q: Transform3D = (n as Node3D).transform if n is Node3D else Transform3D.IDENTITY
				if parts.has(String(n.name)): var p: Array = parts[String(n.name)]; q.origin = Vector3(p[0], p[1], p[2])
				xf = q * xf; n = n.get_parent()
			T.append_array(_tris(mi.mesh, xf))
		r.free()
		if T.size(): out[id] = _box(T)   # (great bosses have no head to shoot: they are fought on their hull and seals)
	var f := FileAccess.open("res://data/foe_bodies.json", FileAccess.WRITE)
	var L: Array = []
	for id in out: L.append("\"%s\": %s" % [id, JSON.stringify(out[id].map(func(v): return snappedf(v, 0.001)))])
	f.store_string("{\n" + ",\n".join(L) + "\n}\n"); f.close()
	print("foe_bodies: ", out.size())
	quit()

## [middle of a triangle, its area]
func _tris(m: Mesh, xf: Transform3D) -> Array:
	var out: Array = []
	for si in m.get_surface_count():
		var a := m.surface_get_arrays(si); var P: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var I: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(P.size()))
		for i in range(0, I.size() - 2, 3):
			var p := xf * P[I[i]]; var q := xf * P[I[i + 1]]; var r := xf * P[I[i + 2]]
			out.append([(p + q + r) / 3.0, (q - p).cross(r - p).length() * 0.5])
	return out

func _box(T: Array) -> Array:
	var sum := 0.0
	for t in T: sum += t[1]
	var out: Array = []
	for ax in 3:
		T.sort_custom(func(a, b): return a[0][ax] < b[0][ax])
		var lo := 0.0; var hi := 0.0; var acc := 0.0; var got := false
		for t in T:
			acc += t[1]
			if not got and acc >= sum * 0.03: lo = t[0][ax]; got = true
			if acc <= sum * 0.97: hi = t[0][ax]
		out.append_array([lo, hi])
	return out

func _head(m: Mesh) -> Array:
	var P := PackedVector3Array(); var G := PackedFloat32Array()
	for si in m.get_surface_count():
		var a := m.surface_get_arrays(si); P.append_array(a[Mesh.ARRAY_VERTEX])
		var U: Variant = a[Mesh.ARRAY_TEX_UV2]
		for i in (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(): G.append(U[i].x if U != null else 0.0)
	var lo := P[0]; var hi := P[0]
	for p in P: lo = lo.min(p); hi = hi.max(p)
	var L := maxf(0.2, hi.z - lo.z); var H := maxf(0.2, hi.y - lo.y); var zf := hi.z - L * 0.36; var zs := hi.z - L * 0.24
	var s0 := Vector2(1e9, 1e9); var s1 := -s0; var cx := 0.0; var cn := 0   # the front slice of the body: how big a head it carries
	for p in P: if p.z > zs: s0 = s0.min(Vector2(p.x, p.y)); s1 = s1.max(Vector2(p.x, p.y)); cx += p.x; cn += 1
	var w := s1.x - s0.x; var h := s1.y - s0.y
	var r := clampf(0.42 * maxf(minf(w, 2.2 * h), h * 0.7), 0.2, maxf(0.32, minf(L, H) * 0.3))
	var top := -1e9
	for i in P.size(): if G[i] >= 0.5 and P[i].z > zf: top = maxf(top, P[i].y)
	var g := Vector3.ZERO; var gn := 0
	for i in P.size(): if G[i] >= 0.5 and P[i].z > zf and P[i].y > top - maxf(0.25, H * 0.18): g += P[i]; gn += 1
	if gn >= 3: g /= gn; return [g.x * 0.5, g.y - r * 0.15, g.z - r * 0.45, r]
	return [cx / cn * 0.5 if cn else 0.0, s0.y + h * 0.62, hi.z - minf(r, L * 0.15), r]
