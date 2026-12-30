extends RefCounted
## What each boss throws, how it sends it off and where from: its own model (assets/models/boss_shots, tools/models/build_boss_shots.js), trail and
## landing. Bosses.gd owns the shots in flight (g_shots) and the wind-up (hurl); everything here is look and numbers. HANDOFF "Bosses' own shots".

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")

## where a shot leaves the body: [part, x, y, z] in that part's own metres ("" = the body). Several = they take turns; "mid" = halfway between two
const FROM := {
	"karasu": [["wing1", 13.0, -1.6, 0.0], ["wing2", -13.0, -1.6, 0.0], ["wing1", 8.0, -3.0, 0.0], ["wing2", -8.0, -3.0, 0.0], ["wing1", 16.5, -1.0, 0.0], ["wing2", -16.5, -1.0, 0.0]],
	"wanyudo": [["", 0.0, 15.4, 6.6]],
	"ushioni": [["ox", 0.0, -1.0, 5.9]],
	"ozaru": [["rock", 0.0, 0.0, 0.0]],
	"raijin": [["arm1", 4.2, 2.9, 7.0], ["arm2", -4.2, 2.9, 7.0]],
	"gasha": [["skull", 0.0, -1.2, 5.0]],
	"kagutsu": [["", 0.0, 12.0, 6.6]],
	"mukuro": [["blade", 0.0, -7.6, 10.6]],
	"kikkosha": [["", 0.0, 6.9, -0.2], ["", 1.7, 6.4, -1.0], ["", -1.7, 6.4, -1.0], ["", 1.2, 6.6, 1.1], ["", -1.2, 6.6, 1.1]],
	"tekkosen": [["turret", 0.0, 1.25, 6.5]],
	"kunikuzushi": [["gun", 0.0, 1.0, 4.5]],
}
## the shot at one who keeps far off (Boss Run): kind, how many, the pose, seconds of wind-up / strike / rest, when in the strike it leaves (0..1),
## how high it arcs (m), the sounds of the wind-up and of the send-off, and whether the body turns to him (the engines only turn a gun, or lob)
const FAR := {
	"karasu": {"kind": "feather", "n": 6, "style": "feathers", "wind": 0.6, "strike": 0.24, "rec": 0.5, "rel": 0.5, "arc": 2.0, "sfx": ["gust", "volley"], "turn": true},
	"wanyudo": {"kind": "wheel", "n": 1, "style": "shed", "wind": 0.65, "strike": 0.24, "rec": 0.5, "rel": 0.3, "arc": 5.0, "sfx": ["kageWind", "fireball"], "turn": true},
	"ushioni": {"kind": "venom", "n": 1, "style": "venom", "wind": 0.6, "strike": 0.22, "rec": 0.5, "rel": 0.8, "arc": 4.0, "sfx": ["kageWind", "gust"], "turn": true},
	"ozaru": {"kind": "boulder", "n": 1, "style": "throw", "wind": 0.8, "strike": 0.26, "rec": 0.6, "rel": 0.5, "arc": 7.0, "sfx": ["kageWind", "trebLaunch"], "turn": true},
	"raijin": {"kind": "thunder", "n": 1, "style": "bolt", "wind": 0.7, "strike": 0.2, "rec": 0.5, "rel": 0.85, "arc": 1.5, "sfx": ["kageWind", "thunder"], "turn": true},
	"gasha": {"kind": "skull", "n": 1, "style": "scream", "wind": 0.65, "strike": 0.2, "rec": 0.5, "rel": 0.9, "arc": 1.5, "sfx": ["kageWind", "wisp"], "turn": true},
	"kagutsu": {"kind": "slag", "n": 1, "style": "slag", "wind": 0.7, "strike": 0.24, "rec": 0.6, "rel": 0.5, "arc": 5.0, "sfx": ["kageWind", "fireball"], "turn": true},
	"mukuro": {"kind": "crescent", "n": 1, "style": "cleave", "wind": 0.7, "strike": 0.22, "rec": 0.6, "rel": 0.88, "arc": 0.0, "sfx": ["kageWind", "slashBig"], "turn": true},
	"kikkosha": {"kind": "spike", "n": 5, "style": "buck", "wind": 0.6, "strike": 0.2, "rec": 0.5, "rel": 0.7, "arc": 12.0, "sfx": ["shellClank", "volley"], "turn": false},
	"tekkosen": {"kind": "shell", "n": 1, "style": "gun", "wind": 0.7, "strike": 0.1, "rec": 0.5, "rel": 0.0, "arc": 3.0, "sfx": ["bossAim", "cannonBig"], "turn": false},
}
## size on the field = a * the boss's scale + b; spin: "" nose along the flight, "roll" a wheel, "tumble" a rock
const LOOK := {
	"feather": {"a": 0.95, "b": 0.45, "spin": ""}, "wheel": {"a": 1.7, "b": 0.5, "spin": "roll"}, "venom": {"a": 1.05, "b": 0.35, "spin": ""},
	"boulder": {"a": 1.0, "b": 0.0, "spin": "tumble"}, "thunder": {"a": 1.3, "b": 0.35, "spin": "twist"}, "skull": {"a": 1.35, "b": 0.35, "spin": ""},
	"slag": {"a": 1.5, "b": 0.4, "spin": "twist"}, "crescent": {"a": 3.0, "b": 0.7, "spin": ""}, "spike": {"a": 0.5, "b": 0.3, "spin": "twist"},
	"shell": {"a": 0.9, "b": 0.0, "spin": "twist"}, "breaker": {"a": 0.75, "b": 0.0, "spin": "twist"}}
## what glows while it winds up, at the place the shot will leave
const GLOW := {"thunder": [2.2, 3.4, 6.0], "skull": [0.8, 4.0, 2.2], "venom": [1.6, 3.6, 0.4], "slag": [5.0, 2.2, 0.5], "crescent": [1.2, 3.2, 6.0], "wheel": [5.0, 2.2, 0.6], "shell": [5.0, 2.4, 0.8]}

static func mesh_of(kind: String) -> Mesh:
	var _mesh: Dictionary = KsU.node("Bosses").shot_mesh   # (kept there: a static one would outlive the renderer when the game closes)
	if not _mesh.has(kind):
		var m: Mesh = null
		var ps := KsData.model("bosses", "ozaru") if kind == "boulder" else KsData.model("boss_shots", kind)   # the boulder is the rock out of his bucket
		if ps:
			var n := ps.instantiate()
			if kind == "boulder":
				var r := n.find_child("rock_mesh", true, false) as MeshInstance3D
				m = r.mesh if r else null
			else: m = (n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
			n.free()
		if m == null: m = SphereMesh.new()
		_mesh[kind] = m
	return _mesh[kind]

## a MultiMesh of one, like the towers' shots: their shader is warm by then, so the first shot costs no stall
static func node(kind: String, k: float) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh_of(kind); mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D.IDENTITY)
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3.ONE * -4.0, Vector3.ONE * 8.0)
	n.set_meta(&"s", float(LOOK[kind].a) * k + float(LOOK[kind].b))
	return n

## the turn of a shot t seconds into its flight along d
static func basis_of(kind: String, d: Vector3, t: float, s: float) -> Basis:
	var up := Vector3.UP if absf(d.normalized().y) < 0.99 else Vector3.RIGHT
	var b := Basis.looking_at(-d, up) if d.length_squared() > 1e-8 else Basis.IDENTITY   # +Z along the flight
	match LOOK[kind].spin:
		"roll": b = Basis(Vector3.UP, atan2(d.x, d.z)) * Basis(Vector3.RIGHT, t * 13.0)
		"tumble": b = b * Basis(Vector3(0.83, 0.0, 0.55).normalized(), t * 4.0)
		"twist": b = b * Basis(Vector3.BACK, t * 9.0)
	return b.scaled_local(Vector3.ONE * s)

## it swells to its size as it leaves (a skull out of a jaw, melt out of a door); what was whole before flies at full size
static func grown(kind: String, t: float) -> float: return 1.0 if kind in ["boulder", "feather", "spike"] else clampf(0.35 + t * 4.5, 0.35, 1.0)

## while it winds up: what gathers where the shot will leave. p = 0..1
static func charge(kind: String, at: Vector3, p: float, k: float) -> void:
	if GLOW.has(kind): KsU.fx(&"glow", [at.x, at.y, at.z, (0.8 + 2.2 * p) * (k + 0.3), GLOW[kind], 0.12])
	match kind:
		"thunder": KsU.fx(&"crackle", [at.x, at.y, at.z, [2, 3, 6], 3, 0.6 + 1.6 * p * k, 0.1])
		"skull": KsU.fx(&"lick_c", [at.x, at.y, at.z, 0.7 + 1.1 * p * k, 0.35, [0.3, 1.5, 0.85]])
		"venom": KsU.fx(&"sparks", [at.x, at.y - 0.4, at.z, 2, 1.6, [1.4, 3.2, 0.4], 0.4, 0.12, 0.0])
		"slag", "wheel": KsU.fx(&"fire", [at.x, at.y, at.z, 1, 0.7 + 0.9 * p * k, 0.35])
		"spike": KsU.fx(&"steam", [at.x + (randf() - 0.5) * 4.0, at.y - 0.6, at.z + (randf() - 0.5) * 4.0, 0.7])
		"shell": KsU.fx(&"sparks", [at.x, at.y, at.z, 2, 2.0, [5, 2.6, 0.8], 0.25, 0.07])

## the send-off: what bursts out with it, along its way d
static func off(kind: String, at: Vector3, d: Vector3, k: float) -> void:
	var n := d.normalized()
	match kind:
		"shell", "breaker":
			KsU.fx(&"muzzle", [at.x, at.y, at.z, n.x, n.y, n.z, 5.0 if kind == "breaker" else 4.0, [6, 3, 1]])
			KsU.fx(&"smoke", [at.x + n.x * 2.0, at.y + n.y * 2.0, at.z + n.z * 2.0, 7, 1.8, [0.3, 0.28, 0.27], 0.5, 1.6, 1.0])
		"thunder": KsU.fx(&"crackle", [at.x, at.y, at.z, [2, 3, 6], 9, 3.0 * k, 0.2]); KsU.fx(&"light", [at.x, at.y, at.z, 16.0 * k, [2.4, 3.4, 6], 0.2])
		"skull": KsU.fx(&"glow", [at.x, at.y, at.z, 5.0 * k, [0.8, 4, 2.2], 0.25]); KsU.fx(&"dir_sparks", [at.x, at.y, at.z, n.x, n.y, n.z, 12, 9.0, [0.8, 4, 2.2], 0.4, 0.13])
		"venom": KsU.fx(&"dir_sparks", [at.x, at.y, at.z, n.x, n.y, n.z, 16, 9.0, [1.4, 3.4, 0.4], 0.5, 0.16])
		"slag", "wheel": KsU.fx(&"fire", [at.x, at.y, at.z, 5, 1.8 * k, 0.5]); KsU.fx(&"dir_sparks", [at.x, at.y, at.z, n.x, n.y, n.z, 14, 11.0, [5, 2.4, 0.7], 0.45, 0.12])
		"spike": KsU.fx(&"steam", [at.x, at.y, at.z, 1.6]); KsU.fx(&"sparks", [at.x, at.y, at.z, 5, 6.0, [4, 2.6, 1.2], 0.3, 0.08])
		"feather": KsU.fx(&"sparks", [at.x, at.y, at.z, 3, 4.0, [2.4, 2.3, 2.2], 0.25, 0.06])
		"boulder": KsU.fx(&"smoke", [at.x, at.y, at.z, 5, 1.6 * k, [0.45, 0.4, 0.35], 0.4, 1.0, 0.4])
		"crescent": KsU.fx(&"glow", [at.x, at.y, at.z, 7.0 * k, [1.2, 3.2, 6], 0.25]); KsU.fx(&"dir_sparks", [at.x, at.y, at.z, n.x, n.y, n.z, 14, 13.0, [1.4, 3.4, 6], 0.35, 0.12])

## the trail, every few hundredths of a second
static func trail(kind: String, x: float, y: float, z: float, k: float) -> void:
	match kind:
		"wheel": KsU.fx(&"fire", [x, y, z, 2, 1.3 * k + 0.4, 0.45]); KsU.fx(&"sparks", [x, y, z, 1, 2.5, [5, 2.4, 0.7], 0.4, 0.09])
		"venom": KsU.fx(&"sparks", [x, y, z, 2, 1.4, [1.4, 3.4, 0.4], 0.5, 0.15, 0.0])
		"boulder": KsU.fx(&"smoke", [x, y, z, 1, 1.0 * k + 0.3, [0.45, 0.4, 0.35], 0.3, 0.8, 0.2])
		"thunder": KsU.fx(&"crackle", [x, y, z, [2, 3, 6], 2, 1.7 * k, 0.1]); KsU.fx(&"glow", [x, y, z, 3.0 * k, [1.6, 2.6, 5], 0.14])
		"skull": KsU.fx(&"lick_c", [x, y, z, 1.6 * k + 0.4, 0.5, [0.3, 1.5, 0.85]])
		"slag": KsU.fx(&"fire", [x, y, z, 1, 1.4 * k + 0.3, 0.45]); KsU.fx(&"smoke", [x, y, z, 1, 1.0 * k, [0.16, 0.14, 0.13], 0.4, 1.2, 0.8])
		"crescent": KsU.fx(&"glow", [x, y, z, 3.4 * k, [0.8, 2.4, 5], 0.16])
		"spike": KsU.fx(&"steam", [x, y, z, 0.3])
		"shell": KsU.fx(&"smoke", [x, y, z, 1, 1.1, [0.3, 0.28, 0.27], 0.45, 1.2, 0.5]); KsU.fx(&"fire", [x, y, z, 1, 0.8, 0.25])

## where it comes down (y = the ground or the tower's wall). lead = false: one of a volley that only looks the part
static func land(kind: String, x: float, y: float, z: float, r: float, k: float, d: Vector3, lead: bool) -> void:
	var at := {"x": x, "z": z}
	match kind:
		"boulder":
			KsU.fx(&"ring", [x, y + 0.2, z, r * 1.7, [0.7, 0.6, 0.5], 0.7, 1.6]); KsU.fx(&"smoke", [x, y + 0.6, z, 14, r * 0.9, [0.45, 0.4, 0.35], 0.55, 2.2, 1.4])
			for i in 16: KsU.fx(&"chunks", [x, y + 0.5, z, (randf() - 0.5) * 12 * k, 4 + randf() * 9 * k, (randf() - 0.5) * 12 * k, 0.3 + randf() * 0.6 * k, [0.42, 0.4, 0.37], 2, 8])
			KsU.shake(0.7, x, z); _s("siegeHit", at, "XXL"); _s("boomBig", at, "XXL"); _mark("crack", x, z, r * 0.8)
		"feather":
			KsU.fx(&"sparks", [x, y + 0.5, z, 10 if lead else 4, 6, [3, 2.8, 2.4], 0.35, 0.08]); KsU.fx(&"smoke", [x, y + 0.4, z, 4 if lead else 2, r * 0.6 if lead else 0.7, [0.4, 0.36, 0.33], 0.5, 1.2, 0.8])
			if lead: _s("siegeHit", at, "XXL"); _mark("crack", x, z, r * 0.6)
		"spike":
			KsU.fx(&"sparks", [x, y + 0.4, z, 7, 7, [4, 2.6, 1.2], 0.35, 0.09]); KsU.fx(&"smoke", [x, y + 0.4, z, 3, 1.1, [0.42, 0.38, 0.33], 0.5, 1.2, 0.8])
			for i in 3: KsU.fx(&"chunks", [x, y + 0.3, z, (randf() - 0.5) * 7, 3 + randf() * 5, (randf() - 0.5) * 7, 0.2 + randf() * 0.25, [0.3, 0.24, 0.18], 2, 8])
			if lead: _s("siegeHit", at, "XL"); KsU.shake(0.35, x, z)
			_mark("crack", x, z, r * (0.7 if lead else 0.35))
		"venom":
			KsU.fx(&"disc", [x, y + 0.06, z, r * 1.2, [1.2, 3.2, 0.5], 0.8, 0.7]); KsU.fx(&"sparks", [x, y + 0.4, z, 18, 6, [1.4, 3.4, 0.4], 0.5, 0.17]); _s("siegeHit", at, "XL")
		"wheel":
			KsU.fx(&"fire", [x, y + 0.5, z, 8, r * 0.6, 0.7]); KsU.fx(&"sparks", [x, y + 0.6, z, 16, 9, [5, 2.4, 0.7], 0.5, 0.11]); KsU.fx(&"ring", [x, y + 0.2, z, r, [5, 2.2, 0.6], 0.4, 1.4])
			for i in 9: KsU.fx(&"chunks", [x, y + 0.6, z, d.x * 4 + (randf() - 0.5) * 9, 4 + randf() * 6, d.z * 4 + (randf() - 0.5) * 9, 0.25 + randf() * 0.35, [0.2, 0.12, 0.07], 2, 8])
			_s("fireball", at, "XL"); _s("siegeHit", at, "XL"); _mark("char", x, z, r * 0.8); KsU.shake(0.45, x, z)
		"thunder":
			KsU.fx(&"crackle", [x, y + 0.6, z, [2, 3, 6], 10, r, 0.24]); KsU.fx(&"glow", [x, y + 1.0, z, r * 2.0, [2.4, 3.2, 6], 0.25]); KsU.fx(&"ring", [x, y + 0.2, z, r * 1.2, [1.6, 2.4, 5], 0.5, 1.4])
			KsU.fx(&"smoke", [x, y + 0.4, z, 5, r * 0.6, [0.3, 0.3, 0.34], 0.5, 1.4, 1.0]); _s("thunder", at, "XL"); _mark("char", x, z, r * 0.7); KsU.shake(0.45, x, z)
		"skull":
			for i in 9: var a := i / 9.0 * TAU; KsU.fx(&"lick_c", [x + sin(a) * r * 0.5, y + 0.3, z + cos(a) * r * 0.5, 1.7, 0.6, [0.3, 1.5, 0.85]])
			KsU.fx(&"glow", [x, y + 1.0, z, r * 1.8, [0.8, 4, 2.2], 0.3]); KsU.fx(&"ring", [x, y + 0.2, z, r * 1.1, [0.7, 3.4, 1.9], 0.5, 1.4])
			for i in 8: KsU.fx(&"chunks", [x, y + 0.6, z, (randf() - 0.5) * 9, 4 + randf() * 6, (randf() - 0.5) * 9, 0.2 + randf() * 0.25, [0.75, 0.7, 0.55], 2, 8])
			_s("siegeHit", at, "XL"); _mark("crack", x, z, r * 0.7); KsU.shake(0.4, x, z)
		"slag":
			KsU.fx(&"fire", [x, y + 0.4, z, 10, r * 0.6, 0.8]); KsU.fx(&"sparks", [x, y + 0.5, z, 22, 9, [5, 2.4, 0.6], 0.7, 0.14]); KsU.fx(&"disc", [x, y + 0.06, z, r, [5, 1.9, 0.4], 0.9, 0.7])
			for i in 9: KsU.fx(&"chunks", [x, y + 0.5, z, (randf() - 0.5) * 9, 3 + randf() * 6, (randf() - 0.5) * 9, 0.25 + randf() * 0.35, [0.09, 0.07, 0.06], 2, 8])
			_s("fireball", at, "XXL"); _s("siegeHit", at, "XL"); _mark("char", x, z, r * 0.9); KsU.shake(0.5, x, z)
		"crescent":
			var n := Vector3(d.x, 0, d.z).normalized() * r
			KsU.fx(&"streak", [x - n.x, y + 0.4, z - n.z, x + n.x, y + 0.4, z + n.z, [1.4, 3.4, 6], 90, 0.2, 0.5]); KsU.fx(&"glow", [x, y + 1.0, z, r * 1.8, [1.4, 3.4, 6], 0.25]); KsU.fx(&"ring", [x, y + 0.2, z, r, [1.4, 3.4, 6], 0.4, 1.4])
			KsU.fx(&"smoke", [x, y + 0.4, z, 7, r * 0.6, [0.42, 0.38, 0.34], 0.5, 1.4, 1.0])
			for i in 8: KsU.fx(&"chunks", [x, y + 0.4, z, n.x + (randf() - 0.5) * 7, 4 + randf() * 6, n.z + (randf() - 0.5) * 7, 0.2 + randf() * 0.3, [0.3, 0.24, 0.18], 2, 8])
			_s("siegeHit", at, "XL"); _mark("crack", x, z, r * 0.8); KsU.shake(0.45, x, z)
		"shell", "breaker":
			KsU.fx(&"explosion", [x, y + 0.4, z, 4.0 if kind == "breaker" else maxf(2.4, r * 0.8), "fire"]); _s("boomBig", at, "XXL"); _s("siegeHit", at, "XL"); KsU.shake(0.8 if kind == "breaker" else 0.5, x, z)
			_mark("crack", x, z, maxf(2.0, r * 0.8))

static func _s(n: String, at: Dictionary, size: String) -> void: KsU.sfx(n, {"x": at.x, "z": at.z, "size": size})
static func _mark(kind: String, x: float, z: float, r: float) -> void: KsU.call_sys("Ground", &"mark", [kind, x, z, r, {"life": 12}])
