class_name KsDress extends RefCounted
## V6.2 Tower.buildModules (batch 9/28/41/44): what a tower wears grows with every reinforcement and vow star (vpw, max 24).
## Barracks / traps / auras: war banners ring the plot, torches or braziers, a great standard, a palisade. Shrines (branch B):
## spirit gems orbit the head (they turn), crystals rise round the shrine, a gold halo. Guns (branch C): only the barrel is dressed
## (rope and bolt boxes on a tier-1 crossbow; ammo drums at +4, a mantlet at +8, heat vents at +16). A small mesh builder mirrors
## V6.2's MB calls (t / rx / ry / rz / box / cyl / cone / tube / torus / gem) so the numbers stay V6.2's.
## (The batch-39 rotor was retired in V6.2 batch 41, so there is none.)

const GOLD := "#e8b84a"
const NAMED := {"woodDark": ["#2a1a10", 0.8, 0.0, 0.0], "iron": ["#3b3936", 0.58, 0.86, 0.0], "stone": ["#8c8a83", 0.95, 0.0, 0.0],
	"hwood": ["#5e3a22", 0.86, 0.0, 0.0], "hwoodD": ["#3a2414", 0.88, 0.0, 0.0], "hrope": ["#a88c58", 0.95, 0.0, 0.0]}
static var _mats: Dictionary = {}

var m := Transform3D.IDENTITY
var stack: Array[Transform3D] = []
var surf: Dictionary = {}   # material key -> SurfaceTool
var cur := ""

func mat(v: Variant) -> KsDress:
	var a: Array = NAMED[v] if v is String else v
	cur = "%s|%s|%s|%s" % [a[0], a[1], a[2], a[3]]
	if not _mats.has(cur):
		var sm := StandardMaterial3D.new(); sm.albedo_color = Color(str(a[0])); sm.roughness = float(a[1]); sm.metallic = float(a[2])
		if float(a[3]) > 0: sm.emission_enabled = true; sm.emission = Color(str(a[0])); sm.emission_energy_multiplier = float(a[3])
		_mats[cur] = sm
	if not surf.has(cur): var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); surf[cur] = st
	return self
func push() -> KsDress: stack.append(m); return self
func pop() -> KsDress: m = stack.pop_back(); return self
func t(x: float, y: float, z: float) -> KsDress: m = m * Transform3D(Basis(), Vector3(x, y, z)); return self
func rx(a: float) -> KsDress: m = m * Transform3D(Basis(Vector3(1, 0, 0), a), Vector3.ZERO); return self
func ry(a: float) -> KsDress: m = m * Transform3D(Basis(Vector3(0, 1, 0), a), Vector3.ZERO); return self
func rz(a: float) -> KsDress: m = m * Transform3D(Basis(Vector3(0, 0, 1), a), Vector3.ZERO); return self

func _tri(a: Vector3, b: Vector3, c: Vector3) -> void:
	var st: SurfaceTool = surf[cur]
	var A := m * a; var B := m * b; var C := m * c
	var n := (B - A).cross(C - A).normalized()   # three's CCW front faces; Godot's front faces wind clockwise
	for p in [A, C, B]: st.set_normal(n); st.add_vertex(p)
func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void: _tri(a, b, c); _tri(a, c, d)

func box(w: float, h: float, d: float) -> KsDress:
	var x := w / 2; var y := h / 2; var z := d / 2
	var P := [Vector3(-x, -y, -z), Vector3(x, -y, -z), Vector3(x, y, -z), Vector3(-x, y, -z), Vector3(-x, -y, z), Vector3(x, -y, z), Vector3(x, y, z), Vector3(-x, y, z)]
	for f in [[4, 5, 6, 7], [1, 0, 3, 2], [5, 1, 2, 6], [0, 4, 7, 3], [7, 6, 2, 3], [0, 1, 5, 4]]: _quad(P[f[0]], P[f[1]], P[f[2]], P[f[3]])
	return self
## r0 at the bottom, r1 at the top (V6.2 MB.cyl)
func cyl(r0: float, r1: float, h: float, n := 8) -> KsDress:
	var y := h / 2
	for i in n:
		var a0 := float(i) / n * TAU; var a1 := float(i + 1) / n * TAU
		var p00 := Vector3(cos(a0) * r0, -y, sin(a0) * r0); var p01 := Vector3(cos(a1) * r0, -y, sin(a1) * r0)
		var p10 := Vector3(cos(a0) * r1, y, sin(a0) * r1); var p11 := Vector3(cos(a1) * r1, y, sin(a1) * r1)
		if r1 > 1e-5: _quad(p00, p10, p11, p01); _tri(Vector3(0, y, 0), p11, p10)
		else: _tri(p00, p10, p01)
		if r0 > 1e-5: _tri(Vector3(0, -y, 0), p00, p01)
	return self
func cone(r: float, h: float, n := 8) -> KsDress: return cyl(r, 0, h, n)
func tube(ro: float, ri: float, h: float, n := 12) -> KsDress:
	var y := h / 2
	for i in n:
		var a0 := float(i) / n * TAU; var a1 := float(i + 1) / n * TAU
		var c0 := cos(a0); var s0 := sin(a0); var c1 := cos(a1); var s1 := sin(a1)
		_quad(Vector3(c0 * ro, -y, s0 * ro), Vector3(c0 * ro, y, s0 * ro), Vector3(c1 * ro, y, s1 * ro), Vector3(c1 * ro, -y, s1 * ro))
		_quad(Vector3(c1 * ri, -y, s1 * ri), Vector3(c1 * ri, y, s1 * ri), Vector3(c0 * ri, y, s0 * ri), Vector3(c0 * ri, -y, s0 * ri))
		_quad(Vector3(c0 * ri, y, s0 * ri), Vector3(c1 * ri, y, s1 * ri), Vector3(c1 * ro, y, s1 * ro), Vector3(c0 * ro, y, s0 * ro))
		_quad(Vector3(c0 * ro, -y, s0 * ro), Vector3(c1 * ro, -y, s1 * ro), Vector3(c1 * ri, -y, s1 * ri), Vector3(c0 * ri, -y, s0 * ri))
	return self
func torus(R: float, r: float, seg_r := 12, seg_t := 5) -> KsDress:
	var P := func(i: int, j: int) -> Vector3:
		var u := float(i) / seg_r * TAU; var v := float(j) / seg_t * TAU; var rr := R + cos(v) * r
		return Vector3(cos(u) * rr, sin(v) * r, sin(u) * rr)
	for i in seg_r: for j in seg_t: _quad(P.call(i, j), P.call(i, j + 1), P.call(i + 1, j + 1), P.call(i + 1, j))
	return self
func gem(r: float, h: float) -> KsDress:
	var tp := Vector3(0, h, 0); var bt := Vector3(0, -h, 0); var q := [Vector3(r, 0, 0), Vector3(0, 0, r), Vector3(-r, 0, 0), Vector3(0, 0, -r)]
	for i in 4: _tri(tp, q[(i + 1) % 4], q[i]); _tri(bt, q[i], q[(i + 1) % 4])
	return self

func mesh() -> ArrayMesh:
	if surf.is_empty(): return null
	var am := ArrayMesh.new()
	for k in surf:
		(surf[k] as SurfaceTool).commit(am)
		am.surface_set_material(am.get_surface_count() - 1, _mats[k])
	return am

static func _node(b: KsDress, parent: Node3D, name: String) -> Node3D:
	var am := b.mesh()
	if am == null: return null
	var g := Node3D.new(); g.name = name
	var mi := MeshInstance3D.new(); mi.mesh = am; g.add_child(mi)
	parent.add_child(g)
	return g

## builds the dressing for tower t into its model; returns {mods, mods2, spin}
static func build(t: Tower) -> Dictionary:
	var md: Dictionary = t.model
	var P := mini(24, t.vpw())
	var pal: Dictionary = md.palette; var out: Dictionary = md.out
	var kind: String = t.st.get("kind", "")
	var ground: bool = kind in ["units", "traps", "aura"]
	var B := KsDress.new(); var B2 := KsDress.new()
	var glow: String = pal.get("glow", "#ffd27a")
	if P > 0:
		if ground:
			# war banners ring the barracks (1 per level up to 10), then braziers, a great standard and a palisade
			var nb := mini(10, P)
			for i in nb:
				var a := (i / 10.0) * TAU + 0.3
				B2.mat("woodDark").push().t(cos(a) * 2.5, 1.6, sin(a) * 2.5).cyl(0.04, 0.05, 3.2, 5).pop()
				B2.mat([pal.get("lac", "#8a1d15") if i % 2 else pal.get("metal", "#c4923e"), 0.85, 0, 0.05]).push().t(cos(a) * 2.5, 2.4, sin(a) * 2.5).ry(-a).t(0.28, 0, 0).box(0.5, 1.4, 0.03).pop()
			if P >= 4:
				for i in mini(4, 1 + (P - 4) / 2):
					var a := (i / 4.0) * TAU + PI / 4
					if t.level <= 1:   # batch 28: a militia camp lights torches
						B2.mat("hwoodD").push().t(cos(a) * 3.3, 0.8, sin(a) * 3.3).cyl(0.06, 0.08, 1.6, 5).pop()
						B2.mat("hrope").push().t(cos(a) * 3.3, 1.62, sin(a) * 3.3).cyl(0.12, 0.09, 0.18, 6).pop()
						B2.mat(["#ff9a3a", 0.4, 0, 3.2]).push().t(cos(a) * 3.3, 1.85, sin(a) * 3.3).cone(0.16, 0.42, 6).pop()
					else:
						B2.mat("iron").push().t(cos(a) * 3.3, 0.45, sin(a) * 3.3).cyl(0.08, 0.12, 0.9, 6).pop()
						B2.mat("iron").push().t(cos(a) * 3.3, 0.95, sin(a) * 3.3).cyl(0.42, 0.22, 0.28, 8).pop()
						B2.mat(["#ff9a3a", 0.4, 0, 3.2]).push().t(cos(a) * 3.3, 1.25, sin(a) * 3.3).cone(0.3, 0.7, 6).pop()
			if P >= 10:
				B2.mat("woodDark").push().t(0, 3, -2.2).cyl(0.08, 0.1, 6, 6).pop()
				B2.mat([GOLD, 0.3, 1, 0.4]).push().t(0, 6.1, -2.2).cyl(0.12, 0.04, 0.5, 6).pop()
				B2.mat([pal.get("lac", "#8a1d15"), 0.8, 0, 0.1]).push().t(0.75, 4.6, -2.2).box(1.4, 2.6, 0.04).pop()
				B2.mat([GOLD, 0.3, 1, 0.8]).push().t(0.75, 4.8, -2.17).rx(PI / 2).cyl(0.45, 0.45, 0.03, 16).pop()
			if P >= 14:
				for i in 18:
					var a := (i / 18.0) * TAU
					B2.mat("woodDark").push().t(cos(a) * 3.9, 0.55, sin(a) * 3.9).rz(cos(a) * 0.25).rx(-sin(a) * 0.25).cyl(0.07, 0.02, 1.3, 5).pop()
		elif t.branch == "B":
			# spirit gems orbit the head (two rings), then great crystals rise from the ground around the shrine
			var ng := mini(12, P)
			for i in ng:
				var ring := 0 if i < 6 else 1; var k := i - 6 if ring else i; var cnt := maxi(1, ng - 6) if ring else mini(6, ng)
				var a := (float(k) / cnt) * TAU + ring * 0.5; var r := float(out.get("gemR", 1.5)) + ring * 0.6
				var y := float(out.get("gunY", 1)) + 0.4 + ring * 0.7 + sin(a * 2) * 0.2   # batch 44: outside an aiming core's swing
				B.mat([glow, 0.3, 0, 2.2 + ring]).push().t(cos(a) * r, y, sin(a) * r).gem(0.16 + ring * 0.05, 0.28 + ring * 0.08).pop()
			for i in mini(8, P / 2):
				var a := (i / 8.0) * TAU + 0.2; var h := 1.1 + (i % 3) * 0.45 + P * 0.04; var rr := 2.7 + (i % 2) * 0.35
				B2.mat("stone").push().t(cos(a) * rr, 0.12, sin(a) * rr).cyl(0.42, 0.5, 0.24, 7).pop()
				B2.mat([glow, 0.25, 0, 1.6 + P * 0.06]).push().t(cos(a) * rr, 0.25 + h, sin(a) * rr).rz(cos(a) * 0.12).rx(-sin(a) * 0.12).gem(0.26, h).pop()
				if i % 2 == 0: B2.mat([glow, 0.25, 0, 2]).push().t(cos(a) * (rr + 0.3), 0.6, sin(a) * (rr + 0.3)).rz(0.5).gem(0.14, 0.5).pop()
			if P >= 15 and t.level > 1: B.mat([GOLD, 0.3, 1, 1.2]).push().t(0, float(out.get("gunY", 1)) + float(out.get("haloY", 1.6)), 0).torus(1.15, 0.05, 24, 5).pop()
		else:
			# the gun's own barrel only (batch 41), dressed as it grows
			var base: Array = out.get("_baseMuzzles", out.muzzles)
			var mz := Vector3.ZERO
			for q in base: mz += Vector3(q[0], q[1], q[2])
			mz /= maxf(1, base.size())
			gun_dress(B, mz, P, pal, t.level <= 1)
	var parent: Node3D = md.group if ground else (md.headG if t.branch == "B" else md.gunG)
	return {"mods": _node(B, parent, "mods"), "mods2": _node(B2, md.group, "mods2"), "spin": t.branch == "B" and not ground}

static func gun_dress(B: KsDress, mz: Vector3, P: int, pal: Dictionary, rustic: bool) -> void:
	if rustic:   # batch 28: a tier-1 wooden crossbow gains rope and bolt boxes
		if P >= 2: B.mat("hrope").push().t(mz.x, mz.y, mz.z - 0.7).rx(PI / 2).tube(0.36, 0.3, 0.06, 10).pop()
		if P >= 4: for sx in [-1.0, 1.0]: B.mat("hwood").push().t(mz.x + sx * 0.6, mz.y - 0.15, mz.z - 1.2).box(0.22, 0.3, 0.4).pop()
		return
	var rr := 0.42; var back := mz.z - 1.0
	if P >= 4: for sx in [-1.0, 1.0]:   # ammunition drums riding on the gun
		B.mat("iron").push().t(mz.x + sx * 0.2, mz.y + rr + 0.16, mz.z - 1.3).rz(PI / 2).cyl(0.2, 0.2, 0.3, 12).pop()
		B.mat([GOLD, 0.3, 1, 0.1]).push().t(mz.x + sx * 0.37, mz.y + rr + 0.16, mz.z - 1.3).rz(PI / 2).cyl(0.13, 0.13, 0.04, 12).pop()
	if P >= 8:   # an iron mantlet with a gold rim round the barrel
		B.mat([pal.get("lac", "#2c3035"), 0.6, 0.4, 0]).push().t(mz.x, mz.y - 0.04, back - 0.25).rx(PI / 2).cyl(0.4, 0.44, 0.1, 14).pop()
		B.mat([GOLD, 0.3, 1, 0.2]).push().t(mz.x, mz.y - 0.04, back - 0.25).rx(PI / 2).tube(0.46, 0.38, 0.14, 16).pop()
	if P >= 16: for i in 3:   # glowing heat vents behind the drums
		B.mat(["#ff7a2a", 0.4, 0, 3.5]).push().t(mz.x, mz.y + rr + 0.06, back - 0.62 - i * 0.18).box(0.42, 0.04, 0.07).pop()
