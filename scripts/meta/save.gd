extends Node
## Autoload `Save`: V6.2's SAVE (section 01 CORE "save data"), same shape and same rules, so a save code exported from the
## browser game ("KRKR1:...") imports here unchanged and the other way round.
##   Save.data            the SAVE object (Dictionary). Save.settings() is Save.data.settings.
##   Save.persist()       write it (user://karakuri.save.v1.json). Skipped while Save.dev_on (Developer Mode).
##   Save.export_code() / Save.import_code(s) / Save.reset() / Save.new_game_plus() / Save.ngp() / Save.codex_add(kind, id)
## Emits Bus "saveSwapped" after a reset / import / New Game+ (V6.2's saveSwapped(): systems that cache powers forget them).

const SAVE_PATH := "user://karakuri.save.v1.json"
const SETTINGS_REV := 2
const SLOTS := ["weapon", "armor", "helmet", "banner", "boots"]

var data: Dictionary = {}
var dev_on := false
var default_settings: Dictionary = {}
var _ngp_k: Dictionary = {}

func _init() -> void:
	default_settings = _json("res://data/default_settings.json", {})
	_ngp_k = _json("res://data/ngp.json", {"hp": 0.35, "budget": 0.25, "batter": 0.3, "gold": 2})
	# headless test scripts (--script) play on a fresh, memory-only save, so one test's rank-ups and charms never leak into
	# the next (pass --real-save to a script to use the real one)
	var args := OS.get_cmdline_args()
	if args.has("--script") and not OS.get_cmdline_user_args().has("--real-save"):
		dev_on = true
		data = fresh_save()
	else:
		data = load_save()

static func _json(p: String, fb: Variant) -> Variant:
	if not FileAccess.file_exists(p):
		return fb
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
	return v if v != null else fb

func settings() -> Dictionary:
	return data.settings

func now_ms() -> float:
	return floor(Time.get_unix_time_from_system() * 1000.0)

static func fresh_gear() -> Dictionary:
	var sl := {}
	for s in SLOTS:
		sl[s] = {"r": -1, "u": 0, "tok": 0}
	return {"v": 2, "slots": sl, "found": {}}

func fresh_castle() -> Dictionary:
	return {"v": 1, "gv": 2, "relics": [], "buffs": {}, "works": {}, "asc": {}, "shop": {}, "seen": {}, "boon": {}, "luck": {}, "rlv": 0, "keep": {"tree": null, "picks": {}}}

func fresh_save() -> Dictionary:
	var st: Dictionary = default_settings.duplicate(true)
	st.rev = SETTINGS_REV
	return {
		"v": 1, "rank": 1, "cxp": 0, "unlocked": 1,
		"maps": {}, "relics": {"owned": [], "equipped": []}, "mastery": {},
		"gear": fresh_gear(), "seen": {},
		"codex": {"enemies": [], "forms": [], "vows": [], "intro": []},
		"stats": {"kills": 0, "playTime": 0, "battles": 0, "wins": 0, "bossKills": 0, "possessTime": 0, "overdrives": 0, "bestFree": 0},
		"tutorial": {}, "guide": {"done": {}}, "run": null, "checks": {}, "capXp": 0, "created": now_ms(), "castle": fresh_castle(),
		"settings": st,
	}

static func _num(v: Variant, fb: float = 0.0) -> float:
	if v is int or v is float:
		return float(v) if is_finite(float(v)) else fb
	if v is bool:
		return 1.0 if v else 0.0
	if v is String and v.is_valid_float():
		return v.to_float()
	return fb

static func _arr_str(v: Variant) -> Array:
	var out := []
	if v is Array:
		for x in v:
			if x is String:
				out.append(x)
	return out

## V6.2 sanitizeSave(): fills gaps, clamps numbers, drops what can't be trusted, converts old gear.
func sanitize(d: Variant) -> Dictionary:
	var out := fresh_save()
	if not (d is Dictionary):
		return out
	for k in d:
		out[k] = d[k]
	var st: Dictionary = default_settings.duplicate(true)
	if d.get("settings") is Dictionary:
		for k in d.settings:
			st[k] = d.settings[k]
	out.settings = st
	if _num(st.get("rev"), 1) < SETTINGS_REV:
		st.autoWave = false; st.fullscreen = true; st.rev = SETTINGS_REV
	out.rank = clampi(int(floor(_num(out.rank, 1))), 1, 99) if _num(out.rank, 1) >= 1 else 1
	out.cxp = maxf(0.0, _num(out.cxp))
	out.capXp = maxf(0.0, _num(out.get("capXp")))
	out.ngp = clampi(int(floor(_num(out.get("ngp")))), 0, 99)
	out.ngReady = bool(out.get("ngReady", false))
	out.unlocked = clampi(int(floor(_num(out.unlocked, 1))), 1, 12) if _num(out.unlocked, 1) >= 1 else 1
	if not (out.maps is Dictionary): out.maps = {}
	if not (out.relics is Dictionary): out.relics = {"owned": [], "equipped": []}
	if not (out.relics.get("owned") is Array): out.relics.owned = []
	if not (out.relics.get("equipped") is Array): out.relics.equipped = []
	if not (out.mastery is Dictionary): out.mastery = {}
	out.gear = convert_gear(out.gear if out.gear is Dictionary else {})
	if not (out.seen is Dictionary): out.seen = {}
	var cx: Dictionary = out.codex if out.codex is Dictionary else {}
	out.codex = {"enemies": cx.get("enemies") if cx.get("enemies") is Array else [], "forms": cx.get("forms") if cx.get("forms") is Array else [],
		"vows": cx.get("vows") if cx.get("vows") is Array else [], "intro": _arr_str(cx.get("intro"))}
	for id in out.codex.intro:   # until Dec 24 no foe ever got its page: those he was introduced to have been met
		if not out.codex.enemies.has(id): out.codex.enemies.append(id)
	var stats: Dictionary = fresh_save().stats
	if out.stats is Dictionary:
		for k in out.stats:
			stats[k] = out.stats[k]
	for k in stats:
		stats[k] = maxf(0.0, _num(stats[k]))
	out.stats = stats
	if not (out.tutorial is Dictionary): out.tutorial = {}
	if not (out.guide is Dictionary) or not (out.guide.get("done") is Dictionary): out.guide = {"done": {}}
	if out.run != null and (not (out.run is Dictionary) or _num(out.run.get("v")) != 4):
		out.run = null   # runs from before the castle carried over can't resume
	var cks: Dictionary = out.checks if out.get("checks") is Dictionary else {}   # (Battle.check_wave)
	out.checks = {}
	for k in cks:
		if cks[k] is Dictionary and _num(cks[k].get("v")) == 4 and cks[k].get("stats") is Dictionary and _num(cks[k].get("wave")) > 0: out.checks[k] = cks[k]
	# batch 3: the castle grows across the whole campaign, so older campaigns start over (gear, rank and stats stay)
	var cs: Variant = d.get("castle") if d.get("castle") is Dictionary else null
	if cs == null:
		out.unlocked = 1; out.maps = {}; out.run = null; out.checks = {}
	var c := {"v": 1, "relics": _arr_str(cs.get("relics")) if cs else [], "buffs": {}, "works": {}, "asc": {}, "shop": {}, "seen": {}, "boon": {}, "luck": {},
		"rlv": maxf(0.0, _num(cs.get("rlv")) if cs else 0.0)}
	var tree: Variant = null
	var picks := {}
	if cs and cs.get("keep") is Dictionary:
		var kp: Dictionary = cs.keep
		if kp.get("tree") in ["gun", "tesla", "throne"]:
			tree = kp.tree
		if kp.get("picks") is Dictionary:
			for tr in ["gun", "tesla", "throne"]:
				if kp.picks.get(tr) is Dictionary:
					picks[tr] = {}
					for k in ["2", "3", "4", "5"]:
						if kp.picks[tr].get(k) in ["a", "b"]:
							picks[tr][k] = kp.picks[tr][k]
	c.keep = {"tree": tree, "picks": picks}
	for k in ["buffs", "works", "asc", "shop", "seen", "boon", "luck"]:
		if cs and cs.get(k) is Dictionary:
			for id in cs[k]:
				var v := int(floor(_num(cs[k][id])))
				if v > 0:
					c[k][id] = v
	# batch 35: Gap Cannons went from 4-8 guns a level to 2: an old save keeps exactly the guns it had
	if not (cs and _num(cs.get("gv")) >= 2) and c.asc.get("gun", 0) > 0:
		var L := mini(12, c.asc.gun)
		c.asc.gun = (mini(L, 4) * 4 + mini(maxi(L - 4, 0), 6) * 8 + mini(maxi(L - 10, 0), 2) * 8) / 2
	c.gv = 2
	c.posts = clampi(int(floor(_num(cs.get("posts")) if cs else 0.0)), 0, 16)
	out.castle = c
	return out

## V6.2 convertGear(): v2 gear is clamped; old named gear becomes rarity unlocks + tokens (nothing wasted).
## (V6.2 clamped u to 60 on load although GEAR_MAX is 300 since batch 37, so New Game+ levels past +60 were lost on reload; kept here up to GEAR_MAX.)
func convert_gear(gr: Dictionary) -> Dictionary:
	var out := fresh_gear()
	var gmax := int(_json("res://data/gear_max.json", 300))
	if _num(gr.get("v")) == 2 and gr.get("slots") is Dictionary:
		for s in out.slots:
			var o: Dictionary = gr.slots.get(s) if gr.slots.get(s) is Dictionary else {}
			var r := -1 if o.get("r") == null else clampi(int(_num(o.r)), -1, 4)
			out.slots[s] = {"r": r, "u": clampi(int(_num(o.get("u"))), 0, gmax), "tok": maxi(0, int(_num(o.get("tok")))), "tq": clampi(int(_num(o.get("tq"))), 0, 9999)}
		if gr.get("found") is Dictionary:
			for m in gr.found:
				var f: Variant = gr.found[m]
				if not (f is Dictionary) or not (m is String) or m.length() > 24:
					continue
				out.found[m] = {}
				for s in out.slots:
					var v := int(_num(f.get(s)))
					if v > 0:
						out.found[m][s] = clampi(v, 0, 9)
		return out
	var OLD := {"kurogane": "weapon|2", "tsukiba": "weapon|2", "reikyu": "weapon|2", "raiko": "weapon|3", "hyakushi": "weapon|3", "kagutsuchi": "weapon|4",
		"urushido": "armor|2", "kozane": "armor|2", "shinobi": "armor|2", "karakurido": "armor|3", "kamiori": "armor|3", "ryurin": "armor|4",
		"mikazuki": "helmet|2", "kuwagata": "helmet|2", "tabigasa": "helmet|2", "onimen": "helmet|3", "tengumen": "helmet|3", "kinshachi": "helmet|4",
		"senbata": "banner|2", "noren": "banner|2", "senbazuru": "banner|2", "furinkazan": "banner|3", "hachiman": "banner|3", "saigo": "banner|4"}
	for id in (gr.get("owned") if gr.get("owned") is Array else []):
		if not OLD.has(id):
			continue
		var p: PackedStringArray = OLD[id].split("|")
		var r := int(p[1])
		var S: Dictionary = out.slots[p[0]]
		S.r = maxi(S.r, r)
		S.tok += [1, 1, 2, 4, 6][r]
	return out

func load_save() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return fresh_save()
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	return sanitize(d) if d is Dictionary else fresh_save()

func persist() -> bool:
	if dev_on:
		if KsNet.co: KsNet.co.bank_soon()   # (a co-op guest plays on a copy: his earnings go into his own save)
		return true
	var s := JSON.stringify(data)
	_mx.lock()
	_pending = s
	var idle := not _writing
	_writing = true
	_mx.unlock()
	if idle:
		if _task >= 0: WorkerThreadPool.wait_for_task_completion(_task)   # (the last one has already finished: this only lets go of it)
		_task = WorkerThreadPool.add_task(_write_loop, true, "save")
	return true

## The disk part runs on a worker: the game saves as every wave starts, and a slow disk, OneDrive or a virus scanner would hold
## up that frame. Only the newest text is written; saves made meanwhile replace the waiting one.
var _mx := Mutex.new()
var _pending := ""
var _writing := false
var _task := -1
func _write_loop() -> void:
	while true:
		_mx.lock()
		var s := _pending
		_pending = ""
		if s == "": _writing = false
		_mx.unlock()
		if s == "": return
		var f := FileAccess.open(SAVE_PATH + ".tmp", FileAccess.WRITE)
		if f == null:
			push_warning("Save: can't write " + SAVE_PATH); continue
		f.store_string(s)
		var ok := f.get_error() == OK
		f.close()
		if not ok or DirAccess.rename_absolute(SAVE_PATH + ".tmp", SAVE_PATH) != OK:   # never a half-written save
			push_warning("Save: write failed")

## wait until the last save is on disk (quitting)
func flush() -> void:
	if _task >= 0: WorkerThreadPool.wait_for_task_completion(_task); _task = -1

func _exit_tree() -> void: flush()

## Same code as V6.2's exportSave(): "KRKR1:" + base64(UTF-8 JSON).
func export_code() -> String:
	return "KRKR1:" + Marshalls.utf8_to_base64(JSON.stringify(data))

func import_code(code: String) -> bool:
	var s := code.strip_edges()
	if s.begins_with("KRKR1:"):
		s = s.substr(6)
	var txt := Marshalls.base64_to_raw(s).get_string_from_utf8()
	var j := JSON.new()
	var d: Variant = j.data if txt != "" and j.parse(txt) == OK else null
	if not (d is Dictionary) or not (d.get("rank") is float or d.get("rank") is int):
		return false
	data = sanitize(d)
	persist()
	swapped()
	return true

func reset() -> void:
	var keep: Dictionary = data.settings.duplicate(true)
	data = fresh_save()
	data.settings = keep
	persist()
	swapped()

func swapped() -> void:
	Bus.emit("saveSwapped")

# ---- batch 30: New Game+ ----
func ngp() -> int:
	return int(data.get("ngp", 0))

## true when NG+ applies (not in the title attract)
func ngp_on() -> bool:
	var B := get_node_or_null("/root/Battle")
	return ngp() > 0 and not (B != null and B.get("attract"))

func ngp_k(k: String) -> float:
	return 1.0 + float(_ngp_k.get(k, 0)) * ngp() if ngp_on() else 1.0

func new_game_plus() -> void:
	data.ngp = ngp() + 1; data.ngReady = false
	data.unlocked = 1; data.maps = {}; data.run = null; data.checks = {}; data.capXp = 0
	data.castle = fresh_castle()
	persist()
	swapped()

func codex_add(kind: String, id: String) -> bool:
	var arr: Variant = data.codex.get(kind)
	if arr is Array and not arr.has(id):
		arr.append(id)
		return true
	return false
