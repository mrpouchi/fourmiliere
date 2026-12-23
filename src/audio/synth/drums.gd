extends RefCounted
## Skins, wood, seeds and metal. Each player's strokes are letters, as in the scores (see [method stroke]);
## [param take] 0..2 gives three slightly different takes so that repeats never sound copied.

const Dsp := preload("res://src/audio/synth/dsp.gd")


## Renders one stroke of a player. Letters are lower case; the mixer handles loudness.
static func stroke(player: StringName, letter: String, take: int) -> PackedFloat32Array:
	var detune := 1.0 + 0.012 * (take - 1)
	var n := take * 37 + letter.unicode_at(0)
	match player:
		&"hand":
			return _hand(letter, detune, n)
		&"log":
			return _log(letter, detune, n)
		&"taiko":
			return _taiko(letter, detune, n)
		&"shaker":
			return _shaker(letter, n)
		&"cricket":
			return _cricket(letter, detune, n)
		&"drip":
			return _drip(letter, detune)
		&"plate":
			return _plate(letter, n)
	return _tick(letter, detune, n)


# Goatskin hand drum: b bass, t open tone, s slap.
static func _hand(letter: String, detune: float, n: int) -> PackedFloat32Array:
	if letter == "b":
		var low := _skin(0.5, 74.0 * detune, 0.42, 0.22, 0.05)
		return _finish(low, _contact(0.02, 500.0, n), 0.25)
	if letter == "t":
		var tone := _skin(0.34, 196.0 * detune, 0.24, 0.10, 0.4)
		return _finish(tone, _contact(0.02, 1500.0, n), 0.3)
	var ring := _skin(0.2, 268.0 * detune, 0.11, 0.06, 0.8)
	var crack := Dsp.band(Dsp.noise(0.12, n), 1700.0, 1300.0, 1.1)
	return _finish(ring, Dsp.pluck_env(crack, 0.0006, 0.07), 1.1)


# Hollow log with two tongues, h high and l low.
static func _log(letter: String, detune: float, n: int) -> PackedFloat32Array:
	var f := (330.0 if letter == "h" else 220.0) * detune
	var body := Dsp.modes(0.32, f * Vector4(1.0, 2.62, 4.7, 0.51), Vector4(1.0, 0.25, 0.08, 0.2), Vector4(0.26, 0.09, 0.04, 0.2))
	return _finish(body, _contact(0.015, 1300.0, n), 0.35)


# Barrel drum as tall as a man: d centre stroke, k stick on the rim.
static func _taiko(letter: String, detune: float, n: int) -> PackedFloat32Array:
	if letter == "k":
		var rim := Dsp.modes(0.16, Vector4(520.0, 1130.0, 1890.0, 2650.0) * detune, Vector4(0.8, 0.6, 0.35, 0.15), Vector4(0.10, 0.07, 0.05, 0.03))
		return _finish(rim, _contact(0.02, 2600.0, n), 0.5)
	var body := _skin(0.95, 61.0 * detune, 0.85, 0.5, 0.22)
	Dsp.add(body, _skin(0.4, 124.0 * detune, 0.3, 0.12, 0.3), 0.45)
	var hit := Dsp.low(Dsp.noise(0.09, n), 1600.0)
	return Dsp.level(Dsp.high(Dsp.warm(_finish(body, Dsp.pluck_env(hit, 0.001, 0.06), 0.6), 1.6), 24.0))


# Dry seeds in a gourd: x the accent, o the way back.
static func _shaker(letter: String, n: int) -> PackedFloat32Array:
	var accent := letter == "x"
	var seeds := Dsp.high(Dsp.band(Dsp.noise(0.11, n), 5200.0, 4600.0, 0.9), 2500.0)
	var corners := [[0.0, 0.0], [0.012, 1.0], [0.045, 0.25], [0.1, 0.0]] if accent else [[0.0, 0.0], [0.03, 1.0], [0.05, 0.4], [0.1, 0.0]]
	return Dsp.tail(Dsp.level(Dsp.shape(seeds, corners), 1.0 if accent else 0.7))


# A leg drawn along a row of teeth, the colony's own percussion: x long scrape, o short one.
static func _cricket(letter: String, detune: float, n: int) -> PackedFloat32Array:
	var long := letter == "x"
	var length := 0.17 if long else 0.07
	var out := Dsp.silence(length + 0.05)
	var teeth := 13 if long else 5
	for k in teeth:
		var x := float(k) / teeth
		var click := Dsp.modes(0.03, Vector4(1480.0 + 520.0 * x, 2730.0 + 700.0 * x, 4100.0, 0.0) * detune, Vector4(1.0, 0.6, 0.25, 0.0), Vector4(0.02, 0.014, 0.01, 1.0))
		Dsp.add(out, click, (0.35 + 0.65 * x) * (0.8 + 0.2 * Dsp.white[(n * 31 + k) & 0xFFFF]), length * pow(x, 0.85))
	return Dsp.tail(Dsp.level(Dsp.low(out, 5500.0)))


# A drop falling in still water: the bubble's pitch climbs as it closes. p small, q large.
static func _drip(letter: String, detune: float) -> PackedFloat32Array:
	var f := (880.0 if letter == "p" else 520.0) * detune
	var drop := Dsp.pluck_env(Dsp.glide(0.22, f * 0.82, f * 1.5, 0.07), 0.002, 0.13)
	Dsp.add(drop, Dsp.pluck_env(Dsp.glide(0.1, f * 1.9, f * 2.6, 0.03), 0.001, 0.05), 0.35, 0.055)
	return Dsp.tail(Dsp.level(drop))


# Thin bronze plate: c struck and left to ring, w brushed so that it swells.
static func _plate(letter: String, n: int) -> PackedFloat32Array:
	var swell := letter == "w"
	var seconds := 2.2
	var out := Dsp.gain(Dsp.high(Dsp.noise(seconds, n), 3200.0), 0.35)
	for k in 3:
		var f := Vector4(417.0, 683.0, 1131.0, 1709.0) * (1.0 + 0.37 * k)
		Dsp.add(out, Dsp.modes(seconds, f, Vector4(0.10, 0.14, 0.16, 0.14), Vector4(1.6, 1.9, 1.5, 1.2)))
	Dsp.low(out, 8200.0)
	if swell:
		Dsp.shape(out, [[0.0, 0.0], [0.9, 0.22], [1.55, 1.0], [2.2, 0.0]])
	else:
		Dsp.pluck_env(out, 0.002, 1.7)
	return Dsp.tail(Dsp.level(out), 0.3)


# Mandibles closing: h and l, two dry wooden clicks.
static func _tick(letter: String, detune: float, n: int) -> PackedFloat32Array:
	var f := (1240.0 if letter == "h" else 830.0) * detune
	var body := Dsp.modes(0.09, f * Vector4(1.0, 2.31, 3.9, 0.0), Vector4(1.0, 0.4, 0.15, 0.0), Vector4(0.06, 0.03, 0.02, 1.0))
	return _finish(body, _contact(0.008, 3500.0, n), 0.3)


# A round membrane: the pitch drops as the skin relaxes. [param over] is the level of its upper modes.
static func _skin(seconds: float, f: float, t60: float, upper_t60: float, over: float) -> PackedFloat32Array:
	var out := Dsp.pluck_env(Dsp.glide(seconds, f * 1.55, f, 0.022), 0.0015, t60)
	var upper := Dsp.modes(minf(seconds, upper_t60 * 1.2), f * Vector4(1.594, 2.136, 2.296, 2.653), over * Vector4(0.6, 0.4, 0.3, 0.3), upper_t60 * Vector4(1.0, 0.8, 0.7, 0.6))
	return Dsp.add(out, upper)


static func _contact(seconds: float, cutoff: float, n: int) -> PackedFloat32Array:
	return Dsp.level(Dsp.pluck_env(Dsp.low(Dsp.noise(seconds, n), cutoff), 0.0004, seconds * 0.8))


static func _finish(body: PackedFloat32Array, contact: PackedFloat32Array, loud: float) -> PackedFloat32Array:
	return Dsp.tail(Dsp.level(Dsp.add(Dsp.level(body), contact, loud)), 0.03)
