extends "res://tests/support/suite.gd"
## The tuning file: complete, well formed, and with the values that must not move.


func _file() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(Config.PATH))


func test_every_entry_has_a_value_inside_its_range() -> void:
	var file := _file()
	check(file.size() > 500, "the file holds every number of the rules")
	for key: String in file:
		var e: Dictionary = file[key]
		check(e.has_all(["value", "min", "max", "step"]) and e.size() == 4, "%s has value, min, max and step" % key)
		check(e.min <= e.value and e.value <= e.max and e.min < e.max, "%s: %s is within %s to %s" % [key, e.value, e.min, e.max])
		check(e.step > 0.0, "%s has a step" % key)


func test_values_the_player_asked_to_keep() -> void:
	var pinned := {
		&"budget_start": 4.0, &"budget_per_room": 1.6, &"soldier_damage": 0.4, &"soldier_bite": 0.6,
		&"kamikaze_damage": 4.5, &"termite_hp": 4.0, &"nasute_hp": 3.0,
	}
	for key: StringName in pinned:
		same(Config.v(key), pinned[key], key)


func test_every_key_read_by_the_code_exists() -> void:
	var file := _file()
	var call := RegEx.create_from_string("Config\\.[vn]\\(([^()]*)\\)|by_phase\\(([^()]*)\\)")
	var name := RegEx.create_from_string("&\"([a-z0-9_]+)\"")
	var seen := {}
	for path in _sources("res://src/sim"):
		for found in call.search_all(FileAccess.get_file_as_string(path)):
			for key in name.search_all(found.get_string()):
				seen[key.get_string(1)] = path
	check(seen.size() > 300, "the search finds the keys (%d)" % seen.size())
	for key: String in seen:
		check(file.has(key), "%s, read by %s, is in the file" % [key, seen[key]])


func _sources(folder: String) -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			found.append(folder.path_join(file))
	for sub in DirAccess.get_directories_at(folder):
		found.append_array(_sources(folder.path_join(sub)))
	return found


func test_override_lasts_until_reload() -> void:
	Config.override(&"queen_speed", 5.0)
	same(Config.v(&"queen_speed"), 5.0, "overridden")
	Config.reload()
	same(Config.v(&"queen_speed"), 80.0, "after reload")


func test_a_whole_number_is_cut_not_rounded() -> void:
	Config.override(&"queen_speed", 5.9)
	same(Config.n(&"queen_speed"), 5, "n")


func test_an_unknown_key_reports_an_error() -> void:
	same(Config.v(&"no_such_key"), 0.0, "value")
	same(errors().size(), 1, "errors reported")
