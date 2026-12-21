extends Node3D
## Captain test ground (scenes/captain/captain_test.tscn): a flat field, three towers in leap range, practice dummies, and the captain
## in your hands. Its own small stand-ins for Enemies, Towers, Combat and a flat World are always used here (Captain.overrides), so the
## test behaves the same once the real systems exist. Play it: WASD, Shift, Space (twice = flip), V, LMB (hold = iai), RMB, F (leap to a tower / hop out), Z (arms).

class StubEnemies extends Node:
	var list := []
	func forRadius(x: float, z: float, r: float, fn: Callable) -> void:
		for e in list:
			if e.alive and Vector2(e.x - x, e.z - z).length() < r + e.def.rad:
				fn.call(e)
	func damage(e, amt: float, _t = null, _s = null, _o = null) -> void:
		e.hp -= amt
		e.hits += 1
		if e.hp <= 0.0:
			e.alive = false
			if e.node: e.node.visible = false
	var flung := 0
	## the Enemies.fling contract: a stand-in that just slides the dummy along (dx, dz)
	func fling(e, dx: float, dz: float, dist: float, _h: float, o := {}) -> bool:
		flung += 1
		e.x += dx * dist * 0.3; e.z += dz * dist * 0.3
		if e.node: e.node.position = Vector3(e.x, e.y, e.z)
		if o.get("kill", false): damage(e, 1e9)
		return true

class StubTowers extends Node:
	var list := []

class StubWorld extends Node:
	func height(_x: float, _z: float) -> float: return 0.0

class StubCombat extends Node:
	var shots := []
	func fire(s: Dictionary) -> void:
		shots.append(s)

var enemies: StubEnemies
var tower_stub: StubTowers
var combat: StubCombat
var cam: Camera3D
@export var playable := true

func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_SKY
	env.environment.sky = Sky.new()
	env.environment.sky.sky_material = ProceduralSkyMaterial.new()
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 35, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(160, 160)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.33, 0.47, 0.24)
	ground.material_override = gm
	add_child(ground)
	cam = Camera3D.new()
	cam.fov = 71
	cam.position = Vector3(0, 4, 12)
	add_child(cam)
	cam.current = true
	_stubs()
	Captain.player_input = playable
	Captain.look_from_gear = false   # the test ground keeps the stage looks (set_look)
	Captain.spawn(self, Vector3(0, 0, 0), 3)
	Captain.shadow.always = true   # no battle here: keep his contact shadow
	Captain.take_control(cam)

## this ground's own stand-ins (always used here, even once the real autoloads exist, so the test stays the same)
func _stubs() -> void:
	enemies = StubEnemies.new()
	tower_stub = StubTowers.new()
	combat = StubCombat.new()
	var world := StubWorld.new()
	for n in [enemies, tower_stub, combat, world]: add_child(n)
	Captain.overrides = { Enemies = enemies, Towers = tower_stub, Combat = combat, World = world }
	for i in 8:
		var a := -0.6 + i * 0.17
		add_dummy(Vector3(sin(a) * (5.0 + (i % 3) * 1.6), 0, cos(a) * (5.0 + (i % 3) * 1.6)))
	for p in [Vector3(-14, 0, 18), Vector3(16, 0, 14), Vector3(0, 0, -22)]:
		add_tower(p)

func add_dummy(p: Vector3) -> Dictionary:
	var e := { x = p.x, y = p.y, z = p.z, alive = true, hp = 400.0, hits = 0, scale = 1.0, def = { rad = 0.7, center = 0.7, size = "M" }, node = null }
	var m := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.45; cm.height = 1.6
	m.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.35, 0.2)
	m.material_override = mat
	m.position = p + Vector3(0, 0.8, 0)
	add_child(m)
	e.node = m
	enemies.list.append(e)
	return e

func add_tower(p: Vector3) -> Dictionary:
	var t := { x = p.x, y = p.y, z = p.z, form = "test", topY = 7.0, branch = "B", captainIn = false }
	var m := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.8; cm.bottom_radius = 2.4; cm.height = 7.0
	m.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.5, 0.47, 0.43)
	m.material_override = mat
	m.position = p + Vector3(0, 3.5, 0)
	add_child(m)
	tower_stub.list.append(t)
	return t
