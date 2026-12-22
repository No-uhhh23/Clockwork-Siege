class_name KsBot
extends RefCounted
## V6.2 section 30 `Bot`: plays the strategic layer for headless sims and balance checks. Raises a tower on every open plot,
## evolves any tower that has earned its next form, buys repairs and enhancements with spare gold, optionally keeps the strongest
## tower possessed (multipliers only, no aim), and calls the next wave. Driven by Game.step_sim while `on`.

@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")

var on := false
var plan := "random"       # random | A | B | C | mix
var rng: Callable
var t := 0.0
var possess_sim := false
var continue_free := false
var force_opt: Variant = null   # Array of option ids to prefer
var economy := true

func enable(plan_ := "random", seed_ := 1) -> void:
	on = true; plan = plan_; rng = FoeMath.mulberry32(seed_); t = 0.0

func r() -> float: return float(rng.call()) if rng.is_valid() else randf()

func pick_branch(i: int) -> String:
	if Nb.node("Units") == null:   # barracks (heisha) only field troops: skip them until the Units port lands
		return "onmyo" if plan == "B" else "yagura" if plan == "C" else ["yagura", "onmyo"][i % 2] if plan == "mix" else ["onmyo", "yagura"][int(r() * 2) % 2]
	if plan in ["A", "B", "C"]: return {"A": "heisha", "B": "onmyo", "C": "yagura"}[plan]
	if plan == "mix": return ["yagura", "onmyo", "heisha"][i % 3]
	return ["heisha", "onmyo", "yagura"][int(r() * 3) % 3]

func update(dt: float, game: Node) -> void:
	t += dt
	if t < 0.5: return
	t = 0.0
	var B := Nb.node("Battle")
	if B == null or not B.active: return
	if B.state == "victory" and continue_free: B.continue_free(); return
	var W := Nb.node("World")
	var plots: Array = W.plots if W and W.get("plots") is Array else []
	for pl in plots:
		if pl.open and pl.tower == null: game.raise_tower(pl, pick_branch(int(pl.i)))
	var TW := Nb.node("Towers")
	var towers: Array = TW.list if TW else []
	var T: Dictionary = KsData.table("towers")
	for tw in towers:
		if tw.can_upgrade():
			var opts: Array = tw.options()
			# troops (kind 'units') wait for the Units port: skip them while it is missing
			if Nb.node("Units") == null: opts = opts.filter(func(id): return not (T.has(id) and T[id].st.get("kind") == "units"))
			if opts.is_empty(): continue
			var pick: String = opts[int(r() * opts.size()) % opts.size()]
			if force_opt is Array:
				for o in opts:
					if o in force_opt: pick = o; break
			game.upgrade(tw, pick)
	if economy:
		var V := Nb.node("Villagers")
		if V and V.has_method("idle") and V.has_method("assign"):
			for tw in towers:
				if tw.form and tw.engineer == null and V.idle().size(): V.assign(tw, true)
		if V and V.has_method("can_train") and V.can_train() and float(Nb.v("Loot", "gold", 0.0)) > float(V.train_cost()) * 1.5: V.train()
		for tw in towers:
			if tw.form and tw.broken: game.repair(tw)
		var low: Variant = null
		for tw in towers:
			if tw.form and (low == null or tw.enh < low.enh): low = tw
		if low != null and float(Nb.v("Loot", "gold", 0.0)) >= low.enhance_cost() + 20: low.enhance()
	if possess_sim:
		var best: Variant = null
		var E := Nb.node("Enemies")
		var big: Variant = null
		if E:
			for e in E.list:
				if e.alive and e.boss: big = e; break
			if big == null:
				for e in E.list:
					if e.alive and e.warlord: big = e; break
		if big != null:
			var bd := 1e9
			for tw in towers:
				if not tw.form or tw.st.get("kind") == "units": continue
				var d: float = Vector2(tw.x - big.x, tw.z - big.z).length() - tw.range_()
				if d < bd: bd = d; best = tw
		if best == null:
			for tw in towers:
				if tw.form and (best == null or tw.dmg_total > best.dmg_total): best = tw
		for tw in towers:
			if tw.possessed and tw != best: tw.set_possessed(false)
		if best != null and not best.possessed: best.set_possessed(true)
	if B.state == "prep" or (B.state == "between" and not bool(Save.settings().get("autoWave", false))): B.call_wave()
