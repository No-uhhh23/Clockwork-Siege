class_name KsLobby
extends RefCounted
## Playing with a friend: host or join, for Rival Castles ("rival") and two captains at one castle ("coop"). A port is opened only when the player presses one of the two buttons, and closed on the way out.

const Kit := preload("res://scripts/ui/kit.gd")

static var kind := "rival"

static func open(note := "", k := "") -> void:
	if k != "": kind = k
	if kind == "coop" and KsNet.co: _hosting(); return
	var v := _panel("Play a friend" if kind == "rival" else "Fight Together", UI.title)
	if kind == "coop": v.add_child(_words("Two captains at one castle. The host's campaign is played; the friend brings their own captain and keeps what the captain earns."))
	v.add_child(_words("Both need the same version of the game, and the same home network (or the same VPN)."))
	if note != "": v.add_child(_words(note, Color("#ff8f7a")))
	var host := Kit.btn("Host a match" if kind == "rival" else "Host your campaign", "m_castle", _host, "BtnRed", 22); host.custom_minimum_size.y = 60; v.add_child(host)
	var ed := LineEdit.new(); ed.name = "Address"; ed.placeholder_text = "Your friend's address, like 192.168.1.20"; ed.text = str(Save.settings().get("rivalAddr", ""))
	for f in ["normal", "focus"]: ed.add_theme_stylebox_override(f, Kit._box(Color(0.02, 0.012, 0.008, 0.85), Color(Kit.GOLD, 0.85 if f == "focus" else 0.4), 1, 6, Vector4(14, 8, 14, 8)))
	ed.max_length = 60; ed.custom_minimum_size.y = 56; ed.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ed.add_theme_font_size_override("font_size", Kit.fs(22))
	var go := func(): _join(ed.text.strip_edges())
	ed.text_submitted.connect(func(_t): go.call())
	var jb := Kit.btn("Join", "m_play", go, "", 22); jb.custom_minimum_size = Vector2(150, 56)
	v.add_child(Kit.hbox(12, [ed, jb]))
	v.add_child(UI.row([Kit.btn("Back  [Esc]", "", func(): UI.close_choice())]))

static func _host() -> void:
	Nb.sfx("confirm")
	var M := _start("host")
	M.lobby_said.connect(_said)
	if kind == "coop": _hosting(); return
	var v := _panel("Waiting for your friend", _off)
	_address(v)
	v.add_child(UI.row([Kit.btn("Cancel  [Esc]", "", func(): UI.close_choice())]))

## co-op: the host plays on, the friend drops in
static func _hosting() -> void:
	var v := _panel("Fight Together", UI.title)
	_address(v)
	v.add_child(_words("Play on: your friend can drop in at any time, also in mid-battle."))
	var b := Kit.btn("Choose a battle", "m_play", func(): UI.choice_back = Callable(); UI.choice_open = false; UI.campaign(), "BtnRed", 22); b.custom_minimum_size.y = 60; v.add_child(b)
	v.add_child(UI.row([Kit.btn("Stop hosting", "", _off), Kit.btn("Back  [Esc]", "", func(): UI.close_choice())]))

## the friend: connected, and the host is in no battle
static func waiting() -> void:
	var v := _panel("With your ally", _off)
	v.add_child(_words("Your ally is choosing a battle. You join as soon as it begins."))
	v.add_child(UI.row([Kit.btn("Leave  [Esc]", "", func(): UI.close_choice())]))

static func _address(v: VBoxContainer) -> void:
	var l := addresses()
	v.add_child(_words("This computer is on no home network, so a friend can't reach it yet." if l.is_empty() else "Your friend presses Join and types this address:" if l.size() < 2 else "Your friend presses Join and types one of these addresses:"))
	if l.size():
		var a := Kit.label("\n".join(l), 34, Kit.GOLD2); a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(a)
	v.add_child(_words("If Windows asks, allow the game on private networks.", Kit.DIM))

static func _join(ad: String) -> void:
	if ad == "": Nb.sfx("deny"); return
	Nb.sfx("confirm")
	Save.settings().rivalAddr = ad; Save.persist()
	var M := _start("join:" + ad)
	var v := _panel("Looking for your friend", _off)
	v.add_child(_words("Knocking at %s" % ad))
	v.add_child(UI.row([Kit.btn("Cancel  [Esc]", "", func(): UI.close_choice())]))
	M.lobby_said.connect(_said)
	var w: WeakRef = weakref(M)
	M.get_tree().create_timer(9.0, true, false, true).timeout.connect(func():
		var m = w.get_ref()
		if m and not m._met: m.lobby_said.emit("No answer from %s. Is your friend waiting as host?" % ad, true))

static func _now() -> Node: return KsNet.rival if kind == "rival" else KsNet.co
static func _start(where: String) -> Node:
	if kind == "coop": KsNet.play_coop(Game, where)
	else:
		if KsNet.co: KsNet.co.leave()
		KsNet.play_rival(Game, where)
	return _now()
static func _off() -> void:
	if _now(): _now().leave()
	open()
static func _said(t: String, bad: bool) -> void:
	var M := _now()
	if not bad or (M and M.begun()): return
	if M: M.leave()
	open(t)

## this machine's addresses on a home network or VPN, the likeliest first
static func addresses() -> PackedStringArray:
	var o: Array = []
	for a in IP.get_local_addresses():
		var p := a.split(".")
		if p.size() != 4: continue
		if a.begins_with("192.168."): o.append([0, a])
		elif a.begins_with("10."): o.append([1, a])
		elif p[0] == "172" and int(p[1]) >= 16 and int(p[1]) < 32: o.append([2, a])
		elif p[0] == "100" and int(p[1]) >= 64 and int(p[1]) < 128: o.append([1, a])   # (Tailscale and its like)
	o.sort()
	return PackedStringArray(o.slice(0, 3).map(func(x): return x[1]))

static func _panel(t: String, back: Callable) -> VBoxContainer:
	var v := UI.overlay(640); UI.mode = "choice"; UI.choice_open = true; UI._choice_n = 0; UI.choice_back = back
	v.add_theme_constant_override("separation", 16)
	var h := Kit.label(t, 32, Kit.PAPER, Kit.serif_b); h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(h)
	return v
static func _words(t: String, col := Color("#e6d6b8")) -> Label:
	var l := Kit.label(t, 20, col); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.custom_minimum_size.x = 580
	return l
