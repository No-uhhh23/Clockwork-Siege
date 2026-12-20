extends Node3D
## The game's start scene (scenes/main.tscn): the 3D root every battle draws under and the one camera the systems share.
## Everything else is the Game autoload (scripts/game/game.gd): boot -> title (an attract battle behind the menus) ->
## campaign -> battle -> results -> next realm.

func _ready() -> void:
	var cam := Camera3D.new()
	cam.name = "Camera"
	add_child(cam)
	var game := get_node_or_null("/root/Game")
	if game: game.boot.call_deferred(self, cam)
