class_name KsWeather
extends Node3D
## The weather turns: twice in a realm's fifty waves a front rolls in for four of them. Spring, autumn, jungle and ruins get rain with far thunder, the winter
## realms a blizzard, the fire realms an ashfall under red lightning. The sky closes and the light goes grey with it (KsDaylight.gloom), then it clears again.
## For the eye and the ear only: nothing of a battle hangs on it. The waves of the bosses at 25, 38 and 50 always have a clear sky; a titan of an earlier or later wave may come in the rain.
## Drops are one MultiMesh in a box that goes along with the camera (shaders/world/ks_rain.gdshader moves them; nothing is set per frame but the strength).
## World owns one for each realm it builds (World.wx).

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")
const LONG := 4            # waves a front stays
const ROLL := 16.0         # s it takes to close in, or to clear
const DROPS := 4200
const KIND := {"spring": "rain", "autumn": "rain", "jungle": "rain", "ruins": "rain", "winter": "snow", "ash": "ash", "volcano": "ash"}
const SHARE := {"ultra": 1.0, "high": 0.8, "medium": 0.55, "low": 0.3, "lite": 0.18}   # of the drops, by quality
const GLOOM := {"rain": 1.0, "snow": 1.0, "ash": 0.5}

var W: Node
var kind := ""
var k := 0.0               # how hard it comes down now, 0..1
var force := -1.0          # (films, tests, the photo mode: this hard, whatever the wave)
var flash := 0.0
var _t := 0.0
var _mi: MultiMeshInstance3D
var _mat: ShaderMaterial
var _bolt := 6.0           # s to the next lightning
var _far := -1.0           # s until its thunder is heard
var _far_k := 1.0
var _shown := 0.0          # the gloom the sky was last drawn with
var _bed: AudioStreamPlayer
var _ear := 0.0

func _init(world: Node) -> void:
	W = world; name = "Weather"; kind = KIND.get(world.region_key, "")

## how hard it comes down in this wave of realm mi: the fronts, the same for everyone
static func of_wave(mi: int, w: int, total: int) -> float:
	if total != 50: return 0.0   # (Trials, Boss Run and matches are too short for weather)
	w = (w - 1) % 50 + 1
	for from: int in [12 + (mi * 5) % 7, 28 + (mi * 3) % 5]:
		if w >= from and w < from + LONG: return 0.6 if w == from or w == from + LONG - 1 else 1.0
	return 0.0

## drawn for a few frames behind the load with no strength, so that the first front compiles nothing
var _warm := 0
func warm() -> void:
	if kind == "" or _mi != null: return
	_make(); _mat.set_shader_parameter("amount", 0.0); _mi.multimesh.visible_instance_count = 1; _warm = 4

func step(dt: float, B: Node) -> void:
	if kind == "": return
	if _warm > 0: _warm -= 1; return
	var to := 0.0
	if force >= 0.0: to = force
	elif B and B.active and not B.attract and not B.state in ["victory", "defeat", "breach"]: to = of_wave(int(B.map_idx), B.wave + (1 if B.state == "prep" or B.state == "between" else 0), B.day_waves())
	if force < 0.0 and W.day and W.day._fresh > 0.0: k = to   # (a battle taken up again in the middle of a front)
	k = move_toward(k, to, dt / ROLL)
	if k <= 0.0 and _shown <= 0.0:
		if _mi and _mi.visible: _mi.visible = false; _ear = 0.0; _hush(0.0)
		return
	if _mi == null: _make()
	_mi.visible = k > 0.01; _t = fmod(_t + dt, 3600.0); _mat.set_shader_parameter("clock", _t); _mat.set_shader_parameter("amount", smoothstep(0.1, 0.9, k)); _mi.multimesh.visible_instance_count = int(DROPS * float(SHARE.get(W.meadow_tier, 0.8)) * smoothstep(0.05, 0.85, k))
	if kind == "rain": _splash(dt); _ear = move_toward(_ear, sin(k * PI) if to > k else 0.0, dt / 5.0); _hush(_ear)   # (single drops, heard as the front closes in, then silence: no steady noise under a battle)
	_lightning(dt)
	var g: float = smoothstep(0.0, 0.75, k) * float(GLOOM[kind]) * (0.8 if W.region_key == "jungle" else 1.0); var D: Variant = W.day
	if D and (absf(g - _shown) > 0.004 or flash > 0.0 or (g == 0.0 and _shown > 0.0)):
		_shown = g; D.gloom = g; D.spark = flash; if D.hour > 0.0: D.show(D.hour)
	flash = maxf(0.0, flash - dt * 5.0)
	if flash < 0.02 and D and D.spark > 0.0: flash = 0.0; D.spark = 0.0; if D.hour > 0.0: D.show(D.hour)

## far off behind the hills: a bolt, the clouds light up, and its thunder rolls in later
func _lightning(dt: float) -> void:
	if kind == "snow": return
	if _far > 0.0:
		_far -= dt
		if _far <= 0.0: KsU.sfx("thunderFar", {"gainK": _far_k})
	if k < 0.7: return
	_bolt -= dt
	if _bolt > 0.0: return
	_bolt = randf_range(9.0, 24.0)
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null: return
	var f := -cam.global_basis.z; var a := atan2(f.z, f.x) + randf_range(-0.9, 0.9); var d := randf_range(190.0, 320.0)
	var x := cam.global_position.x + cos(a) * d; var z := cam.global_position.z + sin(a) * d; var y: float = W.height(x, z)
	KsU.fx(&"bolt", [x + randf_range(-30, 30), y + 95.0, z + randf_range(-30, 30), x, y, z, [6.0, 2.2, 1.2] if kind == "ash" else [3.0, 3.6, 5.5], 0.9, 0.22, 3])
	var S := KsU.node("Save"); flash = 0.0 if S and S.settings().get("reduceFlash", false) else randf_range(0.5, 0.9); _far = d / 150.0; _far_k = randf_range(0.6, 1.0)

## where drops strike near him
var _sp := 0.0
func _splash(dt: float) -> void:
	var F := KsU.node("FX"); var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if F == null or cam == null or W.meadow_tier in ["lite", "low"]: return
	_sp = minf(_sp + dt * 190.0 * k, 12.0); var c := cam.global_position - cam.global_basis.z * 9.0
	while _sp >= 1.0:
		_sp -= 1.0; var r := 13.0 * sqrt(randf()); var a := randf() * TAU; var x := c.x + cos(a) * r; var z := c.z + sin(a) * r; var y: float = W.ground_y(x, z)
		if absf(y - cam.global_position.y) > 14.0: continue
		F.alpha.add(x, y + 0.06, z, 0, 0.9, 0, 0.16, 0.03, 0.15 + randf() * 0.07, [0.72, 0.80, 0.90], 0.42, null, 4.0)

func _hush(v: float) -> void:
	if _bed == null:
		if v <= 0.0 or not ResourceLoader.exists("res://assets/sfx/world/rain_bed.ogg"): return
		_bed = AudioStreamPlayer.new(); var st: AudioStreamOggVorbis = load("res://assets/sfx/world/rain_bed.ogg"); st.loop = true; _bed.stream = st; _bed.bus = &"Amb" if AudioServer.get_bus_index(&"Amb") >= 0 else &"Master"; add_child(_bed)
	if v <= 0.01: _bed.stop(); return
	if not _bed.playing and is_inside_tree(): _bed.play(randf() * 5.0)
	_bed.volume_linear = v * v

func _make() -> void:
	var q := QuadMesh.new(); q.size = Vector2.ONE
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = DROPS
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	for i in DROPS: mm.set_instance_transform(i, Transform3D()); mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	_mat = ShaderMaterial.new(); _mat.shader = preload("res://shaders/world/ks_rain.gdshader"); _mat.set_shader_parameter("kind", ["rain", "snow", "ash"].find(kind))
	_mi = MultiMeshInstance3D.new(); _mi.multimesh = mm; _mi.material_override = _mat; _mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _mi.custom_aabb = AABB(Vector3(-900, -200, -900), Vector3(1800, 500, 1800)); add_child(_mi)
