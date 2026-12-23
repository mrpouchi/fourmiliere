extends RefCounted
## Tuned sounds: interface, pickups, items, transformations. They use the instruments of the music, and
## the best moments quote the colony's theme (D E F A G E, or its major form).

const Dsp := preload("res://src/audio/synth/dsp.gd")
const Mallets := preload("res://src/audio/synth/mallets.gd")
const Plucks := preload("res://src/audio/synth/plucks.gd")
const Winds := preload("res://src/audio/synth/winds.gd")
const Drums := preload("res://src/audio/synth/drums.gd")
const Creatures := preload("res://src/audio/sfx/creatures.gd")
const World := preload("res://src/audio/sfx/world.gd")


## Renders one take of a sound of this file.
static func make(sound: StringName, take: int) -> PackedFloat32Array:
	match sound:
		&"ui_move":
			return Dsp.add(Drums.stroke(&"tick", "l", take), Mallets.render(&"kalimba", 69.0, false).slice(0, 4000), 0.3)
		&"ui_confirm":
			return _line(&"kalimba", [[74, 0.0, 0.8], [81, 0.07, 1.0]])
		&"ui_back":
			return _line(&"kalimba", [[74, 0.0, 0.9], [69, 0.07, 0.8]])
		&"ui_start":
			return _start()
		&"room_clear":
			return Dsp.add(_line(&"marimba", [[69, 0.0, 0.8], [74, 0.09, 0.9], [76, 0.18, 0.9], [81, 0.27, 1.0]]), Mallets.render(&"celesta", 86.0, false), 0.35, 0.27)
		&"room_treasure":
			return _line(&"celesta", [[78, 0.0, 0.6], [81, 0.09, 0.7], [85, 0.18, 0.8], [88, 0.27, 0.9]])
		&"room_secret":
			return _line(&"vibes", [[62, 0.0, 0.8], [68, 0.12, 0.8], [73, 0.24, 0.8], [76, 0.36, 0.9]])
		&"room_curse":
			return _curse()
		&"food":
			return _food(take)
		&"bigfood":
			return Dsp.add(_line(&"kalimba", [[76, 0.0, 0.8], [81, 0.06, 0.9], [88, 0.12, 1.0]]), Drums.stroke(&"tick", "h", 0), 0.5)
		&"heart":
			return _heart()
		&"egg":
			return Dsp.add(Creatures.make(&"lay", 0), Mallets.render(&"marimba", 77.0, false), 0.6, 0.12)
		&"key":
			return _line(&"bell", [[86, 0.0, 0.8], [93, 0.055, 0.7], [90, 0.12, 0.5]])
		&"heal":
			return _line(&"celesta", [[77, 0.0, 0.8], [81, 0.08, 0.8], [84, 0.16, 0.9]])
		&"gold":
			return _gold()
		&"buy":
			return Dsp.add(_gold(), _line(&"marimba", [[72, 0.0, 0.9], [79, 0.09, 1.0]]), 0.8, 0.12)
		&"denied":
			return Dsp.low(_line(&"marimba", [[50, 0.0, 1.0], [49, 0.11, 0.9]]), 900.0)
		&"unlock":
			return _line(&"celesta", [[74, 0.0, 0.7], [78, 0.08, 0.7], [81, 0.16, 0.8], [86, 0.24, 0.9], [90, 0.34, 1.0]])
		&"shield":
			return _glass([[69, 0.0, 0.8], [76, 0.05, 0.8], [81, 0.1, 0.9], [88, 0.15, 1.0]], true)
		&"shield_end":
			return _glass([[88, 0.0, 0.8], [81, 0.07, 0.7], [76, 0.14, 0.6]], false)
		&"call":
			return _call()
		&"win":
			return _win()
	if sound.begins_with("transform_"):
		return _transform(sound.trim_prefix("transform_"))
	return _item(int(sound.right(1)))


# A phrase on a mallet instrument: [pitch, seconds, level] for each note.
static func _line(inst: StringName, notes: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array([0.0])
	for note: Array in notes:
		out = Dsp.add(out, Mallets.render(inst, note[0], note[2] > 0.75), note[2], note[1])
	return out


# The six notes of the theme, starting on [param root]; [param major] turns it to the light.
static func _theme(root: int, major: bool, beat: float, count: int) -> Array:
	var steps := [0, 2, 4 if major else 3, 7, 5, 2]
	var times := [0.0, 1.0, 2.0, 4.0, 5.0, 7.0]
	var out := []
	for k in count:
		out.append([root + steps[k], times[k] * beat, 0.75 + 0.05 * k])
	return out


static func _start() -> PackedFloat32Array:
	var out := Drums.stroke(&"taiko", "d", 0)
	Dsp.add(out, _line(&"kalimba", _theme(74, false, 0.075, 4)), 0.8, 0.02)
	return Dsp.add(out, _line(&"marimba", _theme(62, false, 0.075, 4)), 0.6, 0.02)


# Crumbs: each one a little higher than the last, so that a handful makes a rising run.
static func _food(take: int) -> PackedFloat32Array:
	var note := Mallets.render(&"marimba", [76.0, 79.0, 81.0, 84.0, 88.0][take], false).slice(0, 6400)
	var out := Dsp.gain(Dsp.tail(note, 0.1), 0.8)
	return Dsp.add(out, Drums.stroke(&"tick", "h", take % 3), 0.45)


# Two beats of a heart, then warmth.
static func _heart() -> PackedFloat32Array:
	var out := World.thump(0.16, 130.0, 62.0, 0.13)
	Dsp.add(out, World.thump(0.2, 115.0, 55.0, 0.17), 0.85, 0.13)
	return Dsp.add(out, _line(&"celesta", [[74, 0.0, 0.7], [78, 0.09, 0.75], [81, 0.18, 0.8]]), 0.6, 0.13)


# Seeds poured in a cup.
static func _gold() -> PackedFloat32Array:
	var out := PackedFloat32Array([0.0])
	for k in 6:
		out = Dsp.add(out, Mallets.render(&"bell", [86.0, 90.0, 93.0, 88.0, 95.0, 98.0][k], false), 0.6 - 0.04 * k, 0.045 * k)
		Dsp.add(out, Drums.stroke(&"tick", "h", k % 3), 0.3, 0.045 * k + 0.01)
	return out


static func _curse() -> PackedFloat32Array:
	var out := Dsp.gain(World.choir(45.0, 1.8), 0.8)
	Dsp.add(out, World.choir(51.0, 1.8), 0.6)
	return Dsp.add(out, Mallets.render(&"bell", 58.0, false), 0.4, 0.05)


# Rarity 0 to 4: more of the theme, then more players.
static func _item(rarity: int) -> PackedFloat32Array:
	var out := _line(&"kalimba", _theme(74, true, 0.085, 2 + mini(4, rarity + 1)))
	Dsp.add(out, _line(&"marimba", [[62, 0.0, 0.9], [69, 0.17, 0.8]]), 0.55)
	if rarity >= 1:
		Dsp.add(out, _line(&"celesta", _theme(86, true, 0.085, 2 + mini(4, rarity + 1))), 0.3, 0.02)
	if rarity >= 2:
		Dsp.add(out, Plucks.render(&"harp", 50.0, true), 0.6)
		Dsp.add(out, Plucks.render(&"harp", 57.0, true), 0.5, 0.04)
	if rarity >= 3:
		Dsp.add(out, World.choir(62.0, 1.6), 0.4, 0.1)
		Dsp.add(out, World.choir(69.0, 1.6), 0.35, 0.1)
	if rarity >= 4:
		Dsp.add(out, Drums.stroke(&"taiko", "d", 0), 0.7)
		Dsp.add(out, Winds.render(&"horn", 62.0, 0.9, true), 0.4, 0.34)
		Dsp.add(out, Winds.render(&"horn", 66.0, 0.9, true), 0.35, 0.34)
		Dsp.add(out, Drums.stroke(&"plate", "c", 0), 0.2, 0.34)
	return out


# Glass and breath, going up when the shield forms and down when it goes.
static func _glass(notes: Array, rising: bool) -> PackedFloat32Array:
	var out := _line(&"celesta", notes)
	Dsp.add(out, _line(&"bell", notes), 0.35, 0.01)
	var air := Dsp.band(Dsp.noise(0.4, 330), 1200.0 if rising else 3600.0, 3600.0 if rising else 1200.0, 2.0)
	return Dsp.add(out, Dsp.level(Dsp.shape(air, [[0.0, 0.0], [0.15, 1.0], [0.4, 0.0]])), 0.22)


# The swarm is called: a horn, and feet that arrive.
static func _call() -> PackedFloat32Array:
	var out := Winds.render(&"horn", 57.0, 0.14, true)
	Dsp.add(out, Winds.render(&"horn", 62.0, 0.5, true), 1.0, 0.17)
	for k in 8:
		Dsp.add(out, Drums.stroke(&"tick", "l" if k % 2 == 0 else "h", k % 3), 0.2 + 0.05 * k, 0.12 + 0.06 * k)
	return Dsp.add(out, Drums.stroke(&"hand", "b", 0), 0.7, 0.17)


# A new body: tension, a blow, then the theme in full light. Each family adds its own matter.
static func _transform(family: String) -> PackedFloat32Array:
	var rise := Dsp.band(Dsp.noise(0.55, 350), 300.0, 2600.0, 1.8)
	var out := Dsp.gain(Dsp.level(Dsp.shape(rise, [[0.0, 0.0], [0.5, 1.0], [0.55, 0.0]])), 0.4)
	for k in 9:
		match family:
			"venin":
				Dsp.add(out, Drums.stroke(&"drip", "q" if k % 2 == 0 else "p", k % 3), 0.45, 0.06 * k)
			"vol":
				Dsp.add(out, Creatures.make(&"dash", k % 3), 0.3, 0.055 * k)
			_:
				Dsp.add(out, Drums.stroke(&"tick", "l" if k % 2 == 0 else "h", k % 3), 0.2 + 0.05 * k, 0.06 * k)
	Dsp.add(out, Drums.stroke(&"taiko", "d", 0), 1.0, 0.55)
	Dsp.add(out, Drums.stroke(&"plate", "c", 1), 0.25, 0.55)
	for note: Array in _theme(62, true, 0.11, 4):
		Dsp.add(out, Winds.render(&"horn", note[0], 0.9 if note[0] == 69 else 0.1 if note[0] < 66 else 0.2, true), 0.6, 0.55 + note[1])
	for midi: float in [50.0, 57.0, 66.0]:
		Dsp.add(out, World.choir(midi, 1.9), 0.4, 0.55)
	return Dsp.add(out, _line(&"celesta", _theme(86, true, 0.11, 4)), 0.35, 0.55)


# The last blow of the run: the whole theme, rising to the major chord.
static func _win() -> PackedFloat32Array:
	var out := Drums.stroke(&"taiko", "d", 0)
	Dsp.add(out, Drums.stroke(&"plate", "c", 0), 0.3)
	Dsp.add(out, _line(&"kalimba", _theme(74, true, 0.12, 4)), 0.7)
	for note: Array in [[62, 0.0, 0.11], [64, 0.12, 0.11], [66, 0.24, 0.22], [69, 0.48, 1.1]]:
		Dsp.add(out, Winds.render(&"horn", note[0], note[2], true), 0.6, note[1])
	for midi: float in [50.0, 57.0, 62.0, 66.0]:
		Dsp.add(out, World.choir(midi, 2.2), 0.35, 0.48)
	Dsp.add(out, Drums.stroke(&"taiko", "d", 1), 0.9, 0.48)
	return Dsp.add(out, _line(&"celesta", [[86, 0.0, 0.8], [90, 0.08, 0.8], [93, 0.16, 0.9], [98, 0.24, 0.9]]), 0.4, 0.5)
