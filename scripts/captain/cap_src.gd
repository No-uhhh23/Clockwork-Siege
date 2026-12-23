class_name CapSrc
extends RefCounted
## The captain's damage source (V6.2 Captain.src). An Object, not a Dictionary: Combat's Proj.src is typed Object, so a dictionary
## source made every captain shot and throw fail in the real game. Read fields with KsU.g / .get like any other source.

var kind := "captain"
var id := "captain"
var dmg_scale := 1.0
var dmgScale := 1.0
var possessed := false
var over_t := 0.0
var fx: Variant = null
var st := {}

func credit(d: float, e: Variant = null, _dot: Variant = null) -> void:
	if e != null and Game.dares and Game.dares.id == "great": Game.dares.hurt(e, d)
	var b := KsU.node("Battle")
	if b and b.get("stats") is Dictionary:
		b.stats.dmg = float(b.stats.get("dmg", 0)) + d

func on_kill(e: Variant = null) -> void:
	var c := KsU.node("Captain")
	if c and e != null: c.credit_kill(e)
