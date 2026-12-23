class_name KsNetLink
extends Node
## The wire between two copies: ENet now (home network, or a VPN); a Steam peer can take its place, as every message goes through
## Godot's MultiplayerAPI. `lag` (seconds, one way) and `loss` (0..1) make a bad line on purpose, on the game's own clock.

signal joined
signal left
signal said(what: String, data: Variant)     # small messages, always arrive, in order
signal blob(kind: int, data: PackedByteArray)   # the fast stream: may be lost, the next one replaces it

var lag := 0.0
var loss := 0.0
var clock := 0.0
var up := false
var sent := 0             # bytes given to the wire (payload), and messages
var sent_n := 0
var got := 0
var _q: Array = []        # [when, fn]
var _safe_at := 0.0
var _rng := RandomNumberGenerator.new()

## where: "host" or "join:ADDRESS"
func open(where: String, port: int) -> Error:
	var p := ENetMultiplayerPeer.new()
	var e: Error
	if where.begins_with("join"): e = p.create_client(where.substr(5) if where.length() > 5 else "127.0.0.1", port)
	else: e = p.create_server(port, 1)
	if e != OK: push_warning("KsNetLink: " + error_string(e)); return e
	multiplayer.multiplayer_peer = p
	multiplayer.peer_connected.connect(_on_joined); multiplayer.peer_disconnected.connect(_on_left)   # (methods: they let go of a freed link by themselves)
	multiplayer.server_disconnected.connect(_on_left.bind(1)); multiplayer.connection_failed.connect(_on_failed)
	return OK

signal failed
func _on_failed() -> void: failed.emit()
func _on_joined(id: int) -> void:
	var e := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if e and e.get_peer(id): e.get_peer(id).set_timeout(0, 12000, 25000)   # a map that loads slowly is not a lost friend
	up = true; joined.emit()
func _on_left(_id: int) -> void:
	if not up: return
	up = false; left.emit()

func _exit_tree() -> void:
	up = false
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close(); multiplayer.multiplayer_peer = null

func say(what: String, data: Variant = null) -> void:
	if not up: return
	sent += var_to_bytes(data).size() + what.length() + 8; sent_n += 1
	if lag <= 0.0 and loss <= 0.0: _say.rpc(what, data); return
	var late := lag + (lag * 2.0 + 0.05 if _rng.randf() < loss else 0.0)   # a lost one is sent again: it comes a round trip later, and holds up those behind it
	_safe_at = maxf(_safe_at, clock + late)
	_q.append([_safe_at, func(): _say.rpc(what, data)])

func stream(kind: int, data: PackedByteArray) -> void:
	if not up: return
	sent += data.size() + 8; sent_n += 1
	if loss > 0.0 and _rng.randf() < loss: return
	if lag <= 0.0: _blob.rpc(kind, data); return
	_q.append([clock + lag, func(): _blob.rpc(kind, data)])

func tick(dt: float) -> void:
	clock += dt
	if _q.is_empty() or not up: return
	var keep := []
	for m in _q:
		if m[0] <= clock: m[1].call()
		else: keep.append(m)
	_q = keep

@rpc("any_peer", "call_remote", "reliable", 1) func _say(what: String, data: Variant) -> void: said.emit(what, data)
@rpc("any_peer", "call_remote", "unreliable", 2) func _blob(kind: int, data: PackedByteArray) -> void:
	got += data.size(); blob.emit(kind, data)
