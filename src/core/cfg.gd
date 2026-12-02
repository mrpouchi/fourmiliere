class_name Cfg
extends RefCounted
## Tuning values, loaded from res://data/config.json (one entry per value: value, min, max, step).
## Gameplay code reads them through Cfg.v("name") every time it needs one.

static var _data: Dictionary = {}


## Loads the config file once. Safe to call again.
static func load_config(path := "res://data/config.json") -> void:
	if not _data.is_empty():
		return
	var text := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(text)
	if typeof(parsed) == TYPE_DICTIONARY:
		_data = parsed
	else:
		push_error("Cfg: could not read %s" % path)


## Returns the tuning value called [param key]; 0.0 and an error when it is missing.
static func v(key: String) -> float:
	if _data.is_empty():
		load_config()
	var entry = _data.get(key)
	if entry == null:
		push_error("Cfg: no value called %s" % key)
		return 0.0
	return float(entry.get("value", 0.0))
