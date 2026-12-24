extends SceneTree
## Every sound the scripts play by a fixed name is in the sound list: an unknown name is silent without a word (Rival Castles ended in silence so).
##   godot --headless --path . --script tests/sound_names_test.gd
var names := {}
func scan(dir: String) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() != "gd" or f == "story.gd": continue   # (the story has a player of its own)
		var s := FileAccess.get_file_as_string(dir + "/" + f)
		for m in call_re.search_all(s):
			for q in name_re.search_all(m.get_string(1) + m.get_string(2)): names.get_or_add(q.get_string(1) + q.get_string(2), {})[f] = 1
	for d in DirAccess.get_directories_at(dir):
		scan(dir + "/" + d)
## the first argument of a play call: "name", or "a" if x else "b"
var call_re := RegEx.create_from_string('(?:\\bsnd|\\bsfx|\\bcut_snd|\\b_sfx|Sfx\\.play)\\(([^(){},\\n]*)|"Sfx", &?"play", \\[([^\\],{\\n]*)')
var name_re := RegEx.create_from_string('^&?"(\\w+)"|else "(\\w+)"')
func _init() -> void:
	await process_frame
	var S := root.get_node("Sfx"); var bad := []
	scan("res://scripts")
	for n: String in names:
		if not S.has_sound(n): bad.append("%s (%s)" % [n, ", ".join(names[n].keys())])
	print("SOUND NAMES %d, unknown: %s" % [names.size(), bad]); print("SOUND NAMES PASS" if bad.is_empty() and names.size() > 100 else "SOUND NAMES FAIL"); quit(bad.size())
