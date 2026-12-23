extends RefCounted
## A simple captain for the two-copy tests: runs to the foe nearest the castle (leaving the ones nearer an ally to him) and keeps cutting.
static func drive(C: Node, E: Node, tap: float, mate := Vector2(9999, 9999), turn := 0.15) -> void:
	var I: Dictionary = C.inp
	I.atk = false; I.atk_down = false; I.move = Vector2.ZERO; I.sprint = false
	if not C.ctl and C.alive() and C.mode in ["idle", "move"]: C.take_control()
	var tg = null; var bd := 1e9
	for e in E.list:
		if not e.alive or e.untargetable or e.kite: continue
		var p := Vector2(e.x, e.z); var dd := p.distance_to(Vector2(C.x, C.z))
		var k := p.length() * 0.5 + dd + (14.0 if p.distance_to(mate) < dd else 0.0)
		if dd < 4.5: k = dd - 1000.0
		if p.length() < 70.0 and k < bd: bd = k; tg = e
	if tg == null or C.mode == "down": return
	var d := Vector2(tg.x - C.x, tg.z - C.z)
	C.cam_yaw = lerp_angle(C.cam_yaw, atan2(d.x, d.y), turn)
	var near: float = d.length() - float(tg.def.get("rad", 1.0)) * tg.scale
	if near > 1.8: I.move = Vector2(0, 1); I.sprint = near > 8.0
	if near < 3.0 and tap <= 0.0: I.atk_down = true; I.atk = true; I.atk_held = 0.0
