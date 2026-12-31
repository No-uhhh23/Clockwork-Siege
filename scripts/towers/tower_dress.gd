class_name KsDress extends RefCounted
## V6.2 Tower.buildModules (batch 9/28/41/44): what a tower wears grows with every reinforcement and vow star (vpw, max 24).
## Barracks / traps / auras: war banners ring the plot, torches or braziers, a great standard, a palisade. Shrines (branch B):
## spirit blades wheel round the head, spires rise round the shrine (hooked iron with live fire,
## storm rods, or black blades, by its school; they were gems and crystals until Noah asked for none, Dec 30, 2026), a gold halo. Guns (branch C): only the barrel is dressed
## (rope and bolt boxes on a tier-1 crossbow; ammo drums at +4, a mantlet at +8, heat vents at +16). The places are V6.2's; the pieces are
## the meshes of assets/models/towers/dress.glb (tools/models/towers/dress.js), one MultiMesh per kind, in the tower's own material.
## (The batch-39 rotor was retired in V6.2 batch 41, so there is none.)

static var _parts: Dictionary = {}   # piece -> Mesh
static var from := ""                 # tests/tower_shot.gd: a folder with a dress.glb not imported yet

static func part(n: String) -> Mesh:
	if _parts.is_empty():
		var s := Tower._scene("towers", "dress", from)
		if s == null: push_error("KsDress: no dress model"); return null
		for mi: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false): _parts[str(mi.name)] = mi.mesh
		s.free()
	return _parts.get(n)

## what burns on a piece (a torch, a brazier)
static func fires_of(n: String) -> Array: return Tower._meta("towers", "dress", from).get("fires", {}).get(n, [])

var at: Dictionary = {}   # piece -> Array[Transform3D]
func put(n: String, p: Vector3, b := Basis()) -> void:
	if not at.has(n): at[n] = []
	at[n].append(Transform3D(b, p))

func node(parent: Node3D, name: String, mat: Material) -> Node3D:
	if at.is_empty(): return null
	var g := Node3D.new(); g.name = name
	for n: String in at:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = part(n); mm.instance_count = at[n].size()
		for i in at[n].size(): mm.set_instance_transform(i, at[n][i])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mat; g.add_child(mi)
		TowerFire.light(g, fires_of(n), Color(1, 0.5, 0.2), at[n])
	parent.add_child(g)
	return g

## what stands round a shrine: its school's own spire
static func school(t: Tower) -> String: return "spire_fire" if FIRE.has(t.form) else "spire_storm" if STORM.has(t.form) else "spire_void"
const FIRE := ["kaen", "kagutsuchi", "kitsunebi", "hoo"]
const STORM := ["raiden", "raijin", "fujin", "ikazuchi"]

static func _tilt(x: float, z: float) -> Basis: return Basis(Vector3(0, 0, 1), x) * Basis(Vector3(1, 0, 0), z)

## builds the dressing for tower t into its model; returns {mods, mods2, spin}
static func build(t: Tower, force := -1) -> Dictionary:
	var md: Dictionary = t.model
	var P := mini(24, t.vpw() if force < 0 else force)
	var out: Dictionary = md.out
	var kind: String = t.st.get("kind", "")
	var ground: bool = kind in ["units", "traps", "aura"]
	var B := KsDress.new(); var B2 := KsDress.new()
	if P > 0:
		if ground:
			# war banners ring the barracks (1 per level up to 10), then braziers, a great standard and a palisade
			for i in mini(10, P):
				var a := (i / 10.0) * TAU + 0.3
				B2.put("banner_a" if i % 2 else "banner_b", Vector3(cos(a) * 2.5, 0, sin(a) * 2.5), Basis(Vector3.UP, -a))
			if P >= 4:
				for i in mini(4, 1 + (P - 4) / 2):
					var a := (i / 4.0) * TAU + PI / 4
					B2.put("torch" if t.level <= 1 else "brazier", Vector3(cos(a) * 3.3, 0, sin(a) * 3.3), Basis(Vector3.UP, i * 1.3))   # batch 28: a militia camp lights torches
			if P >= 10: B2.put("standard", Vector3(0, 0, -2.2))
			if P >= 14:
				for i in 18:
					var a := (i / 18.0) * TAU
					B2.put("stake", Vector3(cos(a) * 3.9, -0.05, sin(a) * 3.9), _tilt(-cos(a) * 0.25, sin(a) * 0.25) * Basis(Vector3.UP, i * 2.1))
		elif t.branch == "B":
			# spirit blades wheel round the head (two rings), then spires of the shrine's own school rise from the ground around it
			var spire := school(t)
			var ng := mini(12, P)
			for i in ng:
				var ring := 0 if i < 6 else 1; var k := i - 6 if ring else i; var cnt := maxi(1, ng - 6) if ring else mini(6, ng)
				var a := (float(k) / cnt) * TAU + ring * 0.5; var r := float(out.get("gemR", 1.5)) + ring * 0.6
				var y := float(out.get("gunY", 1)) + 0.4 + ring * 0.7 + sin(a * 2) * 0.2   # batch 44: outside an aiming core's swing
				B.put("blade", Vector3(cos(a) * r, y, sin(a) * r), Basis(Vector3.UP, -a).scaled(Vector3.ONE * (1.1 + ring * 0.3)))
			for i in mini(8, P / 2):
				var a := (i / 8.0) * TAU + 0.2; var h := 1.1 + (i % 3) * 0.45 + P * 0.04; var rr := 2.7 + (i % 2) * 0.35
				B2.put(spire, Vector3(cos(a) * rr, 0, sin(a) * rr), _tilt(-cos(a) * 0.12, sin(a) * 0.12) * Basis(Vector3.UP, i * 2.4).scaled(Vector3(1, h, 1)))
			if P >= 15 and t.level > 1: B.put("halo", Vector3(0, float(out.get("gunY", 1)) + float(out.get("haloY", 1.6)), 0))
		else:
			# the gun's own barrel only (batch 41), dressed as it grows
			var base: Array = out.get("_baseMuzzles", out.muzzles)
			var mz := Vector3.ZERO
			for q in base: mz += Vector3(q[0], q[1], q[2])
			_gun(B, mz / maxf(1, base.size()), P, t.level <= 1)
	var parent: Node3D = md.group if ground else (md.headG if t.branch == "B" else md.gunG)
	return {"mods": B.node(parent, "mods", md.mat), "mods2": B2.node(md.group, "mods2", md.mat), "spin": t.branch == "B" and not ground}

static func _gun(B: KsDress, mz: Vector3, P: int, rustic: bool) -> void:
	if rustic:   # batch 28: a tier-1 wooden crossbow gains rope and bolt boxes
		if P >= 2: B.put("rope", mz + Vector3(0, -0.08, -0.7))
		if P >= 4: for sx in [-1.0, 1.0]: B.put("bolts", mz + Vector3(sx * 0.2, -0.16, -1.2))
		return
	var rr := 0.42; var back := mz.z - 1.0
	if P >= 4: for sx in [-1.0, 1.0]: B.put("ammo", mz + Vector3(sx * 0.2, rr + 0.16, -1.3))   # ammunition drums riding on the gun
	if P >= 8: B.put("mantlet", Vector3(mz.x, mz.y - 0.04, back - 0.25))   # an iron mantlet with a gold rim round the barrel
	if P >= 16: B.put("vent", Vector3(mz.x, mz.y + rr + 0.04, back - 0.8))   # glowing heat vents behind the drums
