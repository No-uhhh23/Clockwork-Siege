class_name KsNet
extends RefCounted
## Where the rest of the game looks to see whether a second player is there. Both stay null in the campaign, so every
## hook costs one null check, and no port is ever opened unless the player starts or joins such a battle:
##   `-- --coop=host` / `-- --coop=join:192.168.1.20`      two captains at one castle (scripts/net/coop.gd)
##   `-- --rival=host` / `--rival=join:ADDRESS` / `--rival=alone`   castle against castle (scripts/net/rival.gd)
const PORT := 27531
## (untyped on purpose: Tower and Battle look here, and a test that compiles them before the autoloads exist must not pull coop.gd and rival.gd in)
static var co = null
static var rival = null

static func from_args(game: Node) -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--"):
			var kv := s.substr(2).split("=", true, 1); a[kv[0]] = kv[1] if kv.size() > 1 else ""
	if a.has("coop"):
		co = load("res://scripts/net/coop.gd").new(); co.name = "KsCoop"; co.setup(str(a.coop), a); game.get_tree().root.add_child.call_deferred(co)
	elif a.has("rival"):
		rival = load("res://scripts/net/rival.gd").new(); rival.name = "KsRival"; rival.setup(str(a.rival), a); game.get_tree().root.add_child.call_deferred(rival)

## Rival Castles from the title screen. "alone": who to face is asked first; "host" or "join:ADDRESS": KsLobby
static func play_rival(game: Node, where := "alone") -> void:
	if rival or co: return
	rival = load("res://scripts/net/rival.gd").new(); rival.name = "KsRival"; rival.setup(where, {}); game.get_tree().root.add_child(rival)

## Boss Run from the title (scripts/net/boss_run.gd): it takes the place of a match, so all that holds for one holds for it
static func play_boss_run(game: Node) -> void:
	if rival or co: return
	rival = load("res://scripts/net/boss_run.gd").new(); rival.name = "KsBossRun"; rival.setup("alone", {}); game.get_tree().root.add_child(rival)

## a realm's trial, from its card on the campaign map (scripts/net/trial.gd)
static func play_trial(game: Node, mi: int) -> void:
	if rival or co: return
	rival = load("res://scripts/net/trial.gd").new(); rival.name = "KsTrial"; rival.setup("alone", {"realm": str(mi + 1)}); game.get_tree().root.add_child(rival)

## Two captains at one castle, from the title: "host" or "join:ADDRESS" (KsLobby)
static func play_coop(game: Node, where: String) -> void:
	if rival or co: return
	co = load("res://scripts/net/coop.gd").new(); co.name = "KsCoop"; co.menu = true; co.setup(where, {}); game.get_tree().root.add_child(co)

## a co-op guest shares the gold but not the castle: what is bought for it must be bought by the host. True = refused
static func not_his() -> bool:
	if not mirror(): return false
	Nb.sfx("deny"); Nb.do("Hud", "toast", ["Your ally runs the castle"]); return true

## another player's clock runs beside this one: nothing here may stop or slow the time
static func shared() -> bool: return (co != null and co.live) or (rival != null and rival.link != null)

## Is this copy only a mirror of the battle (the co-op guest), outside the moments the host's word is being carried out?
static func mirror() -> bool: return co != null and co.in_it and not co.truth
