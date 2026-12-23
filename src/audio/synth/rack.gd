extends RefCounted
## The instrument rack: names every recording a note needs, renders it, and knows how each instrument
## is levelled and released. A recording is known by a text key, so tracks share them.

const Dsp := preload("res://src/audio/synth/dsp.gd")
const Mallets := preload("res://src/audio/synth/mallets.gd")
const Plucks := preload("res://src/audio/synth/plucks.gd")
const Winds := preload("res://src/audio/synth/winds.gd")
const Ensembles := preload("res://src/audio/synth/ensembles.gd")
const Drums := preload("res://src/audio/synth/drums.gd")

const MALLETS: Array[StringName] = [&"marimba", &"kalimba", &"celesta", &"vibes", &"bell"]
const PLUCKS: Array[StringName] = [&"pizz", &"bass", &"cimbalom", &"harp"]
const WINDS: Array[StringName] = [&"ocarina", &"bassoon", &"horn"]
const HELD: Array[StringName] = [&"strings", &"choir", &"choir_ah", &"tremolo", &"wings"]
const HARD_FROM := 0.7                 # velocity of the brighter layer
const ROOT_STEP := 3                   # held sections are recorded every three semitones

## Seconds a note takes to die once released; the others ring freely.
const RELEASE := {&"bass": 0.07, &"vibes": 0.5, &"bell": 0.3, &"harp": 0.5, &"cimbalom": 0.35}
## Attack and release of the held sections, in seconds.
const SWELL := {&"strings": [0.30, 0.55], &"choir": [0.45, 0.8], &"choir_ah": [0.22, 0.6], &"tremolo": [0.12, 0.3], &"wings": [0.5, 0.6]}


## Whether an instrument is a looped section.
static func is_held(inst: StringName) -> bool:
	return inst in HELD


## The recording that plays a note: instrument, pitch or letter, layer or take, and length for the winds.
static func key(inst: StringName, midi: int, letter: String, held: float, vel: float, nth: int) -> String:
	if letter != "":
		return "%s:%s:%d" % [inst, letter, nth % 3]
	if inst in HELD:
		return "%s:%d" % [inst, root_of(midi)]
	if inst in WINDS:
		return "%s:%d:%d:%d" % [inst, midi, int(vel >= HARD_FROM), roundi(held * 50.0)]
	return "%s:%d:%d" % [inst, midi, int(vel >= HARD_FROM)]


## The recorded pitch nearest to [param midi] for a held section.
static func root_of(midi: int) -> int:
	return roundi(float(midi) / ROOT_STEP) * ROOT_STEP


## Makes the recording: PackedFloat32Array, or PackedVector2Array for a held section.
static func render(sample_key: String) -> Variant:
	var k := sample_key.split(":")
	if StringName(k[0]) in HELD:
		return Ensembles.loop(k[0], float(k[1]))
	return Dsp.trim(_struck(k[0], k))


static func _struck(inst: StringName, k: PackedStringArray) -> PackedFloat32Array:
	if not k[1].is_valid_int():
		return Drums.stroke(inst, k[1], int(k[2]))
	var midi := float(k[1])
	var hard := k[2] == "1"
	if inst in MALLETS:
		return Mallets.render(inst, midi, hard)
	if inst in PLUCKS:
		return Plucks.render(inst, midi, hard)
	if inst in WINDS:
		return Winds.render(inst, midi, int(k[3]) / 50.0, hard)
	return Ensembles.stroke(midi, hard)
