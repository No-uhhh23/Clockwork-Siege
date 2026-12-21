extends Node
## V6.2 Walls (batch 37b): the castle's own wall in 8 segments. Blows at the wall wear its segment down; a broken segment is a
## breach that small foes pour through (Castle.stop_off sends them on to the keep, where blows land x1.35). Engineers mend a
## breach while no foe stands in it; masons patch the segments after every wave; gold rebuilds every breach at once.
## The see-through gap in the castle mesh and the rubble heap are FX/look work (see HANDOFF); the state here is complete.

const WALLSEG := {"share": 0.16, "inside": 1.35, "closeAt": 0.4, "mend": 0.0035, "mendVil": 0.0015, "big": 1.7, "boss": 0.6}
const R_WALL := 9.6

var segs: Array = []
var chk_t := 0.0

func _c() -> Node: return KsU.node("Castle")
func _b() -> Node: return KsU.node("Battle")

func max_hp() -> float:
	var b := _b()
	var gm: float = b.gate_max if b and b.gate_max > 0 else 100.0
	return maxf(1.0, gm * WALLSEG.share * (1.0 + _c().shop_fx("masonHp", _c().shop("masonry"))))

func reset() -> void:
	var m := max_hp()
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
	s.hp -= dmg * (WALLSEG.boss if e and KsU.g(e, &"boss", false) else 1.0)
	if s.hp <= 0.0: open(s)

func open(s: Dictionary) -> void:
	s.hp = 0.0; s.hole = true
	var r := wall_r()
	var x := cos(s.a) * r
	var z := sin(s.a) * r
	if not KsU.g(_b(), &"attract", false):
		KsU.fx(&"smoke", [x, _c().y + _c().wall_h * 0.6, z, 22, 4, [0.55, 0.5, 0.45], 0.6, 2.2, 1.6])
		KsU.shake(0.7, x, z)
		KsU.sfx("gateBreak", {"x": x, "z": z}); KsU.sfx("boomBig", {"x": x, "z": z})
		KsU.call_sys("Hud", &"banner", ["Foes pour into the courtyard", "The wall is breached", "Rebuild it: [key]O[/key] Castle upgrades"])
	KsU.emit("wallBreach", s)

func close(s: Dictionary, paid: bool) -> void:
	s.hole = false
	s.hp = maxf(s.hp, s.max * (1.0 if paid else WALLSEG.closeAt))
	if not KsU.g(_b(), &"attract", false): KsU.sfx("build", {"x": cos(s.a) * wall_r(), "z": sin(s.a) * wall_r()})
	KsU.emit("wallMended", s)

func rebuild_all() -> bool:
	var H := holes()
	if H.is_empty(): return false
	var c := cost() * H.size()
	var lt := KsU.node("Loot")
	if not (lt and lt.spend(c)):
		KsU.sfx("deny"); return false
	for s in H: close(s, true)
	KsU.sfx("enhance")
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
	if H.size() and b and b.state == "wave" and not b.get("attract"):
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
			else: s.hp = clampf(float(v), 0.0, 1.0) * s.max
