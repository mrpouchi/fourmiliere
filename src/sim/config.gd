extends RefCounted
## Tuning values, read once from res://data/config.json. One entry per value: value, min, max, step.
## Every number of the rules lives there, grouped by the first word of its key:
## queen dash acid legion bullet fire silk (the ants and their weapons), item (what items change),
## worker soldier kamikaze nurse carrier swarm (the swarm), familiar, termite nasute beetle spider
## wasp gnat worm roller foe (enemies), centi rhino tqueen mantis wqueen boss (bosses), budget cost
## weight challenge spawn (encounters), plan rooms trap (floors), drop pickup chest price offer
## (loot), shake hitstop slowmo (feel, read by the view), time (transitions), hint, score, unlock.
## Lengths are in simulation units (16 = one tile), times in seconds, angles in radians.

const PATH := "res://data/config.json"

static var _values: Dictionary[StringName, float] = {}


## Reads the file. Called by the first [method v]; safe to call again.
static func load_config() -> void:
	if not _values.is_empty():
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not parsed is Dictionary:
		push_error("config: cannot read %s" % PATH)
		return
	for key: String in parsed:
		_values[StringName(key)] = float(parsed[key].value)


## The tuning value called [param key]; 0 and an error when there is none.
static func v(key: StringName) -> float:
	var value: float = _values.get(key, NAN)
	return _late(key) if is_nan(value) else value


## The first value asked for loads the file; after that a missing one is a mistake.
static func _late(key: StringName) -> float:
	load_config()
	if _values.has(key):
		return _values[key]
	push_error("config: no value called %s" % key)
	return 0.0


## The same value as a whole number.
static func n(key: StringName) -> int:
	return int(v(key))


## Changes a value for this session only: live tuning and tests.
static func override(key: StringName, value: float) -> void:
	load_config()
	_values[key] = value


## Forgets every [method override].
static func reload() -> void:
	_values.clear()
	load_config()
