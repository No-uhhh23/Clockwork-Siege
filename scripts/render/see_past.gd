extends Node
## What stands between the eye and the captain dissolves in a cone towards him (shaders/ks_see_past.gdshaderinc): great engines and giants, the
## pieces they fall into, and the castle's walls, banners and roofs while he is close to it. A child of Captain, so it also runs while a close-up
## holds him still: there everything stands whole.

@warning_ignore("shadowed_global_identifier") const FoeMath := preload("res://scripts/enemies/foe_math.gd")
@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")
const CASTLE := [preload("res://shaders/ks_castle_holes.tres"), preload("res://shaders/ks_castle_piece.tres"), preload("res://shaders/ks_spikes.tres")]
const NEAR := 14.0       # m from the outer wall: farther off no part of the castle can come between
const FADE := 5.0        # 1 / s
var k := 0.0
var inside := 0.0        # 1 while he fights within the castle wall (a breach)
var near := 0.0          # 1 while he is close to the castle, outside its outer wall: the eye may be among the wall's guns
var _was := false
var _castle := false

func _ready() -> void: process_mode = Node.PROCESS_MODE_ALWAYS   # (a tower's or the castle's menu stops time and shows them whole)

func _process(dt: float) -> void:
	var menu := Cam.menu_shown() or Cam.photo
	if get_tree().paused and not menu: return
	var C: Node = get_parent(); var cam := get_viewport().get_camera_3d() if get_viewport() else null
	var I: Variant = KsU.g(FoeMath.sys("Hud"), &"intro", null)
	var seen: bool = C.rescue != null and C.rescue.on
	_part_horde(seen)
	# a weapon found in the castle's courtyard: the garden, the houses and the wall make room for its close-up too
	var find: bool = I != null and I.cur != null and I.cur.id == "find" and Vector2(I.cur.x, I.cur.z).length() < Castle.wall_r()
	var on: bool = cam != null and (C.ctl or C.chase or seen or find) and not C.mode in ["tower", "keep"] and (I == null or I.cur == null or find) and not menu
	k = move_toward(k, 1.0 if on else 0.0, dt * FADE) if cam else 0.0
	if k == 0.0 and not _was: return
	_was = k > 0.0
	var at := Vector4(I.cur.x, I.cur.y + 0.9, I.cur.z, k) if find else Vector4(C.x, C.y + 1.1, C.z, k)
	var B := FoeMath.sys("Bosses"); var F := FoeMath.sys("Frac"); var Ca := FoeMath.sys("Castle")
	if B: for own in B._pmat: B._pmat[own].set_shader_parameter("clear_at", at)
	if _horde:   # over 1: those who stand on him make room (ks_mob.gdshaderinc)
		_room = move_toward(_room, 1.0, dt * 1.4); FoeMath.sys("Enemies")._mat.set_shader_parameter("clear_at", Vector4(at.x, at.y, at.z, at.w * (1.0 + _room)))
	if F and F.mat: F.mat.set_shader_parameter("clear_at", at if not F.big.is_empty() else Vector4.ZERO)   # (small foes' debris hides nobody)
	var by: bool = _was and Ca != null and Vector2(C.x, C.z).length() < Ca.outer_r() + NEAR
	inside = move_toward(inside, k if by and Vector2(at.x, at.z).length() < Ca.wall_r() + 0.5 else 0.0, dt * FADE)
	near = move_toward(near, k if by and (int(Ca.work("walls")) == 0 or Vector2(at.x, at.z).length() > Ca.outer_r()) and cam != null and cam.global_position.distance_to(Vector3(C.x, C.y + 1.1, C.z)) > 1.6 else 0.0, dt * FADE)   # (not down the sights: the eye is his own)
	if by or _castle:
		for m: ShaderMaterial in CASTLE: m.set_shader_parameter("clear_at", at if by else Vector4.ZERO); m.set_shader_parameter("clear_in", inside if by else 0.0); m.set_shader_parameter("clear_near", near if by else 0.0)
	_castle = by

## his fall is watched through the crowd that struck him down (CapRescue): for those seconds the common foes wear the giants' shader, which can
## dissolve. All the rest of the time they must not: `discard` slows a horde down. (KsWarm has compiled it for their meshes.)
var _horde := false
var _room := 0.0
func _part_horde(want: bool) -> void:
	if want == _horde: return
	var E := FoeMath.sys("Enemies")
	if E == null or E.get("_mat") == null: return
	_horde = want; _room = 0.0; E._mat.shader = load("res://shaders/ks_mob_big.gdshader" if want else "res://shaders/ks_mob.gdshader")
