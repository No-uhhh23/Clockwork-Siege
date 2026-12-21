extends Node
## Fake battle neighbours for the HUD screenshot / test: Battle, Castle, Loot, Captain, Enemies, Towers, plus a camera.

class FakeE:
	var x: float; var z: float; var y := 0.0; var alive := true; var hp: float; var maxHp: float; var plates := 0.0; var platesMax := 0.0
	var boss := false; var warlord := false; var at_wall := false; var smoke := false; var reveal_t := 0.0; var untargetable := false; var brute := false; var heart_boss := 0; var size := "S"; var max_hp := 100.0; var plate_max := 0.0; var def: Dictionary; var name := ""; var scale := 1.0
class FakeT:
	var x: float; var z: float; var form: String; var tier := 1; var possessed := false; var broken := false; var hp := 80.0; var hpMax := 100.0

func make(src: String) -> Node:
	var s := GDScript.new(); s.source_code = "extends Node\n" + src; s.reload()
	var n := Node.new(); n.set_script(s); return n

func install(root: Window) -> void:
	var B := make("var active := true\nvar attract := false\nvar state := 'between'\nvar wave := 17\nvar free := false\nvar gate := 212.0\nvar gateMax := 300.0\nvar ascDue := 7\nvar betweenT := 74.0\nvar betweenMax := 120.0\nvar bonusT := 9.0\nvar bonusMax := 20.0\nvar prepStarted := true\nvar nextWave := {'warlord': true}\nvar swordStart := true\nvar mapIdx := 4\nvar map: Dictionary\nvar stats := {'kills': 1832, 'gear': 2}\nvar gate_max := 300.0\nvar between_t := 74.0\nvar next_wave := {'warlord': true}\nvar prep_started := true\nvar sword_start := true\nvar map_idx := 4\n")
	B.name = "Battle"; B.map = root.get_node("KsData").table("maps")[4]
	var L := make("var gold := 1265.0\nvar popAmt := 48.0\nvar relics := []\nvar gears := []\nfunc carried(): return null\n"); L.name = "Loot"
	var C := make("var g := true\nvar hp := 132.0\nvar hpMax := 180.0\nvar mode := 'run'\nvar downT := 0.0\nvar stage := 4\nvar x := 14.0\nvar z := 8.0\nfunc stageName(): return 'Ronin'\nfunc inVillage(): return false\nvar ctl := false\nvar cam_yaw := 0.6\nvar arms = null\nvar act = null\nfunc interact_target(): return {'x': 16.0, 'z': 10.0}\n")
	C.arms = CapArms.new(); C.name = "Captain"
	var E := make("var list := []\n"); E.name = "Enemies"
	var T := make("var list := []\n"); T.name = "Towers"
	var defs: Array = root.get_node("KsData").table("enemy_defs")
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	for k in 260:   # a horde from the north-east, stragglers everywhere, two giants
		var e := FakeE.new()
		var d: Dictionary = defs[rng.randi() % 12]
		e.def = d; e.size = str(d.get("size", "S")); e.maxHp = 100; e.hp = rng.randf_range(20, 100)
		if k < 180: e.x = 40 + rng.randf_range(-7, 7); e.z = -38 + rng.randf_range(-7, 7)
		else: var a := rng.randf() * TAU; var r := rng.randf_range(20, 70); e.x = cos(a) * r; e.z = sin(a) * r
		E.list.append(e)
	for k in 2:
		var g := FakeE.new(); g.def = {"size": "XXL", "name": "Iron Ankylosaur"}; g.boss = k == 0; g.warlord = k == 1
		g.name = ["The Shell That Walks", "Warlord of the Ford"][k]; g.maxHp = 9000; g.max_hp = 9000; g.size = "XXL"; g.plate_max = 800; g.hp = [5200, 7100][k]; g.platesMax = 800; g.plates = [300, 640][k]
		g.x = [-30, 25][k]; g.z = [42, 30][k]; E.list.append(g)
	for f in ["heisha", "nagae", "bushi", "yumi", "teppo", "enjutsu", "kaminari"]:
		var t := FakeT.new(); t.form = f if root.get_node("KsData").entry("towers", f) else "heisha"
		t.tier = int(root.get_node("KsData").entry("towers", t.form).tier); var a := randf() * TAU
		t.x = cos(a) * 22; t.z = sin(a) * 22; T.list.append(t)
	for n in [B, L, C, E, T]:
		var old := root.get_node_or_null(NodePath(n.name))
		if old: root.remove_child(old); old.queue_free()   # the real systems step aside for the fakes
		root.add_child(n)
	var cam := Camera3D.new(); cam.position = Vector3(0, 60, 60); add_child(cam); cam.look_at(Vector3.ZERO); cam.current = true
	var env := WorldEnvironment.new(); env.environment = Environment.new(); env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#2d3b26"); add_child(env)
	var H: Node = root.get_node("Hud")
	H.build()
	H.select(T.list[1])
	H.toast("[ico=m_rank][b]Rank 13[/b] · Bannerman", "good")
	H.note("[ico=m_up][b]Tower earned[/b] · build it on any glowing plot")
	H.gear_card("tok_helmet")
