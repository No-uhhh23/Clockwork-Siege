extends SceneTree
## How much danger a GOOD player is in, wave by wave (Noah, Dec 30: "I played for almost an hour and never felt like I was really in danger"). A measuring tool:
## towers as that wave would have them stand on the plots, and the captain either fires his weapon at the foe nearest the castle or sits in his strongest tower,
## aims well and lets go of its overcharge. Prints, for each wave: foes sent, most alive, most within 12 m of the wall, castle and captain at their lowest.
## godot --headless --path . --fixed-fps 60 --script tests/danger_play.gd -- [--realm=3 --wave=22 --n=4 --siege=6 --seed=1] [--line=bow --wlv=22 --clv=21] [--enh=3 --towers=8]
##   [--out=22: he starts on a road, that many m from the wall] [--seat: in a tower] [--od: with its overcharge] [--dodge: he rolls away from two rushes in three] [--idle: he does nothing] [--swarm=0: without Game.swarm] [--nohunt] [--ends=150 --n=1: ENDS PASS if the wave is over by then]
##   [--k=1: how strong the first swarm is]
const DT := 1.0 / 30.0
var o := {"realm": "3", "wave": "22", "n": "4", "siege": "6", "seed": "1", "line": "bow", "wlv": "22", "clv": "21", "enh": "3", "towers": "8"}
var B: Node; var C: Node; var E: Node; var P: Node; var TW: Node; var W: Node; var G: Node

func _init() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("="); o[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 3: await process_frame
	G = root.get_node("Game"); TW = root.get_node("Towers"); var Ar := root.get_node("Armory"); var Ca := root.get_node("Castle"); var S := root.get_node("Save"); var A := root.get_node("Arms")
	B = root.get_node("Battle"); C = root.get_node("Captain"); E = root.get_node("Enemies"); P = root.get_node("Possess"); W = root.get_node("Waves"); var T: Dictionary = root.get_node("KsData").table("towers")
	S.data.story = {"intro": 1}; S.settings().intros = false; S.settings().tips = false; S.settings().autoWave = true
	var mi := int(o.realm) - 1; var line := str(o.line); var w0 := int(o.wave)
	S.data.unlocked = mi + 1; S.data.castle = Ca.expected_castle(mi, false)
	A.S(); S.data.arms.got[line] = 1; S.data.arms.main = line; S.data.arms.lv[line] = int(o.wlv)
	S.data.capXp = 0.0
	for l in range(1, int(o.clv)): S.data.capXp += C.cap_lv_need(l)
	for s in S.data.gear.slots: S.data.gear.slots[s].u = 5; S.data.gear.slots[s].r = 2
	Ar._pw = null; seed(int(o.seed) * 101)
	G.start_battle(mi)
	if not C.alive(): C.spawn()
	C.player_input = false; C.set_process(false); A.sync(); C.refresh_stats(); C.hp = C.hp_max; C.x = 0.0; C.z = 16.0
	if o.has("out"):   # he stands on a road that far from the wall
		var p: GamePath = B.paths[0]; var q := p.at(p.L - float(o.out), 3.0, GamePath.Out.new()); C.x = q.x; C.z = q.z
	G.dares.on = false; G.gold_ram.on = false; G.swarm.on = o.get("swarm", "1") != "0"; G.swarm.k = float(o.get("k", "1")); G.swarm.hunt_on = not o.has("nohunt")
	# the towers a player has by then: tier 2 from wave 10, tier 3 from 20
	var tier := 3 if w0 >= 20 else 2 if w0 >= 10 else 1
	var forms := T.keys().filter(func(k): return T[k] is Dictionary and int(T[k].get("tier", 0)) == tier and T[k].get("br", "") != "A" and P.form_path(k).size() == tier and T.has(P.form_path(k)[0]))
	forms = forms.filter(func(k): return P.form_path(k)[0] in ["yagura", "onmyo"])
	if o.has("kinds"): forms = forms.filter(func(k): return T[k].get("st") is Dictionary and T[k].st.get("dtype", "") in o.kinds.split(","))   # --kinds=pierce,melee: only such towers (a castle of arrows and guns)
	forms.shuffle(); var n := 0
	for pl in root.get_node("World").plots:
		if n >= int(o.towers): break
		pl.open = true; var fp: Array = P.form_path(forms[n % forms.size()])
		var t: Object = G.raise_tower(pl, fp[0], true); t.no_anim = true
		for f in fp.slice(1): t.choose(f, false)
		t.no_anim = false; t.enh = int(o.enh); t.compute_stats(); n += 1
	print("DP towers ", TW.list.map(func(t): return "%s %.0f" % [t.form, t.god_dps()]), " dread dps %.0f" % W.dread.tower_dps(), " castle ", B.gate_max, " captain dmg ", C.dmg_base, " hp ", C.hp_max)
	B.wave = w0 - 1; W.siege.P = float(o.siege); B.next_wave = W.make(mi, w0); B.state = "between"; B.start_wave()
	var cam := root.get_viewport().get_camera_3d()
	if cam == null: cam = Camera3D.new(); main.add_child(cam); cam.make_current()
	var last := w0; var R := _row(); var t := 0.0; var ods := 0; var tp := {}; var see := 0.0; var face := 0.0; var was: float = C.hp; var dps := []; var us := []; var bus := root.get_node("Bus")
	var great := {}   # each titan: [came, last seen alive, nearest to the wall]
	var said := []; for ev in ["swarm", "swarmBroken"]: bus.on(ev, func(a = null, b = null, _c = null): said.append("%s@%.0f(%s,%s)" % [ev, t, a, b]))
	while t < float(o.get("ends", "600")) and B.active and B.wave < w0 + int(o.n):
		var tg: Object = null; var bd := 1e9; var near := 0; var oR: float = B.castle().outer_r()
		for e in E.list:
			if e.alive and (e.boss or e.titan): var bk := "%s %.2f" % [e.id, e.scale]; var bb: Array = great.get(bk, [t, t, 999.0, 0.0, 0.0]); great[bk] = [bb[0], t, minf(bb[2], Vector2(e.x, e.z).length() - B.castle().wall_r()), bb[3] if bb[3] > 0.0 or e.hp > e.max_hp * 0.97 else t, e.max_hp / e.dmg_taken_mul]
			if not e.alive or e.untargetable: continue
			var dc := Vector2(e.x, e.z).length()
			if dc < oR + 12.0: near += 1
			var from := Vector2(e.x - C.x, e.z - C.z).length()
			if not (o.has("seat") and P.active != null) and from < bd and dc < 75.0: bd = from; tg = e
			elif o.has("seat") and P.active != null and dc < bd and Vector2(e.x - P.active.x, e.z - P.active.z).length() < P.active.range_() * 1.3: bd = dc; tg = e
		if o.has("seat") and P.active == null and not C.mode == "down":
			var best: Object = null
			for x in TW.list: if x.form and not x.broken and (best == null or x.god_dps() > best.god_dps()): best = x
			if best: C.mode = "tower"; P.enter(best)
		if o.has("seat") and P.active:
			var act: Object = P.active; C.mode = "tower"; C.x = act.x; C.z = act.z
			if tg:
				var c: Vector3 = Vector3(tg.x, tg.y + 0.6, tg.z) - P.cam_pose(act); P.yaw = atan2(c.x, c.z); P.pitch = asin(c.normalized().y)
			P.fake_input = {"lmb": tg != null and fmod(t, 0.7) < 0.6}
			P.update(DT, DT)
			if o.has("od") and P.res >= 100.0 and P.od_t <= 0.0 and near >= 25: P.overdrive(); ods += 1
		elif not o.has("idle"):
			var I: Dictionary = C.inp; I.atk = false; I.atk_down = false; I.move = Vector2.ZERO; I.sprint = false; C.ctl = true
			if tg and C.mode != "down":
				var d := Vector2(tg.x - C.x, tg.z - C.z); 
				# a person's hands: a moment to see the next foe, a turn of so fast, a hand that sways (--perfect: none of it)
				var want := atan2(d.x, d.y); var lag: float = 0.0 if o.has("perfect") else 1.0
				if tp.get("e") != tg: see = t + 0.25 * lag
				if t >= see: face = rotate_toward(face, want, (4.2 if lag else 99.0) * DT)
				var sway := lag * Vector2(sin(t * 2.3) + sin(t * 5.1) * 0.5, sin(t * 3.1)) * 0.028; C.cam_yaw = face
				var tt: float = d.length() / 60.0; cam.position = Vector3(C.x, C.y + 2.2, C.z)
				var at := Vector3(tg.x, tg.y + float(tg.def.get("center", 0.6)) * tg.scale, tg.z)
				if tp.get("e") == tg: at += Vector3(tg.x - tp.x, 0, tg.z - tp.z) / DT * tt
				cam.look_at(at); cam.rotate_y(wrapf(face - want, -PI, PI) + sway.x); cam.rotate_object_local(Vector3.RIGHT, sway.y); C.camera = cam; C.aim_dir = -cam.global_basis.z; tp = {e = tg, x = tg.x, z = tg.z}
				I.atk = d.length() < 45.0 and absf(wrapf(face - want, -PI, PI)) < 0.25
				if d.length() > 40.0: I.move = Vector2(0, 1)
				elif d.length() < 9.0: I.move = Vector2(0.6, -1)   # he backs off and strafes, as a player does
			I.dodge_hit = false
			if o.has("dodge"):   # two rushes in three he sees coming, and rolls aside; held by a crowd, he rolls out
				if C.block.held.size() >= 6 and fmod(t, 1.0) < DT: I.dodge_hit = true; I.move = Vector2(0, -1)
				for e in G.swarm.hunters:
					var h: Dictionary = G.swarm.hunters[e]
					if h.get("rush", 0.0) > G.swarm.RUSH[3] and Vector2(e.x - C.x, e.z - C.z).length() < 4.5 and not h.has("seen"):
						h.seen = true
						if randf() < 0.67: I.dodge_hit = true; I.move = Vector2(1 if randf() < 0.5 else -1, 0)
					elif h.get("rush", 0.0) <= G.swarm.RUSH[3]: h.erase("seen")
			C.step(DT, DT)
		var h0 := 0.0
		var u := Time.get_ticks_usec(); G.step_sim(DT); us.append((Time.get_ticks_usec() - u) / 1000.0); t += DT
		R.alive = maxi(R.alive, E.list.size()); R.near = maxi(R.near, near); R.castle = minf(R.castle, B.gate / maxf(1.0, B.gate_max)); R.cap = minf(R.cap, C.hp / C.hp_max)
		if near >= 40: R.press += DT
		R.hunt = maxi(R.hunt, G.swarm.hunters.size()); R.held = maxi(R.held, C.block.held.size()); R.out += Vector2(C.x, C.z).length() * DT; R.t += DT
		for e in G.swarm.hunters: R.hd = minf(R.hd, Vector2(e.x - C.x, e.z - C.z).length())
		if C.hp < was: R.hurt += was - C.hp
		was = C.hp
		if C.mode == "down" and not R.dn: R.down += 1
		R.dn = C.mode == "down"
		if B.wave != last or B.state in ["breach", "defeat", "victory"]:
			us.sort()
			print("DP r%d w%d siege x%.1f sent %d | alive %d near %d (%.0f s of 40+) | castle low %.0f%% captain low %.0f%% hurt %.0f%% falls %d, hunted by %d (nearest %.1f m), held by %d, %.0f m out | %.0f s, overcharges %d, step ms median %.1f worst %.1f %s" % [mi + 1, last, R.P, R.sent, R.alive, R.near, R.press, R.castle * 100, R.cap * 100, R.hurt / C.hp_max * 100, R.down, R.hunt, R.hd, R.held, R.out / maxf(0.1, R.t), t - R.t0, ods, us[us.size() / 2], us[-1], " ".join(said) + (" SWARM " + str(G.swarm.log_.map(func(r): return "n%d k%.1f fronts %d reach %.0f%% lost %.0f%%" % [r.n, r.k, r.front, r.reach * 100, r.lost * 100])) if G.swarm.log_.size() else "")]); G.swarm.log_.clear()
			last = B.wave; R = _row(); R.t0 = t; ods = 0; us = []; said.clear()
			if B.state in ["breach", "defeat", "victory"]: break
		R.sent = maxi(R.sent, W.siege.sent) if B.state == "wave" else R.sent
		R.P = W.siege.P if B.state == "wave" else R.P
	if o.has("ends"): print("ENDS ", "PASS" if B.wave > w0 or B.state != "wave" else "FAIL: %d foes left, %d hunting" % [E.list.size(), G.swarm.hunters.size()])
	for bk in great: print("DP TITAN %s lived %.0f s, fought %.0f s, came within %.0f m of the wall, life %.0f" % [bk, great[bk][1] - great[bk][0], great[bk][1] - great[bk][3], great[bk][2], great[bk][4]])
	print("DP END wave %d state %s t %.0f" % [B.wave, B.state, t])
	quit()

func _row() -> Dictionary: return {"alive": 0, "near": 0, "press": 0.0, "castle": 1.0, "cap": 1.0, "hurt": 0.0, "down": 0, "dn": false, "sent": 0, "P": 0.0, "t0": 0.0, "hunt": 0, "held": 0, "hd": 99.0, "out": 0.0, "t": 0.0}
