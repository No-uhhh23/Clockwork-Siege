class_name CastleSrc
extends RefCounted
## A damage source for the castle's own guns (V6.2 Castle.src / fangSrc): damage counts in the battle stats; Enemies scales
## damage from Castle.src by Castle.auto_mul (CASTLE_AUTO x autoK x workshop x last stand).

var id := "castle"
var dmg_scale := 1.0
var possessed := false
var over_t := 0.0
var muzzle_x := 0.0
var muzzle_y := 4.0
var muzzle_z := 0.0
var fx: Variant = null
var st := {}

func _init(i := "castle") -> void:
	id = i

func credit(d: float, _e: Variant = null, _dot: Variant = null) -> void:
	var b := KsU.node("Battle")
	if b and b.get("stats") is Dictionary:
		b.stats.dmg = float(b.stats.get("dmg", 0)) + d

func on_kill(_e: Variant = null) -> void:
	pass
