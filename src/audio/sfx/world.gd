extends RefCounted
## Sounds of the place: earth, stone, doors, chests, explosions, falls.

const Dsp := preload("res://src/audio/synth/dsp.gd")
const Mallets := preload("res://src/audio/synth/mallets.gd")
const Ensembles := preload("res://src/audio/synth/ensembles.gd")
const Drums := preload("res://src/audio/synth/drums.gd")
const Winds := preload("res://src/audio/synth/winds.gd")


## Renders one take of a sound of this file.
static func make(sound: StringName, take: int) -> PackedFloat32Array:
	var size: float = [1.0, 0.92, 1.09, 0.96][take]
	match sound:
		&"step_dust":
			return Dsp.add(thump(0.07, 130.0 / size, 70.0, 0.05), grains(0.07, 900.0 / size, 4, take), 0.4)
		&"boom":
			return _boom(size, take)
		&"spores":
			return _spores(size, take)
		&"door_open":
			return _door_open(size, take)
		&"door_close":
			return _door_close(size, take)
		&"wall":
			return _wall(size, take)
		&"secret":
			return _secret()
		&"chest":
			return _chest(size, take)
		&"fall":
			return _fall()
		&"floor":
			return _floor()
		&"wave":
			return _wave()
		&"honeyrain":
			return _honey()
		&"target":
			return Drums.stroke(&"tick", "h", take)
	return Dsp.low(Drums.stroke(&"tick", "l", take), 900.0)


## A blow on earth: pitch falls from [param from] to [param to] hertz.
static func thump(seconds: float, from: float, to: float, t60: float) -> PackedFloat32Array:
	return Dsp.pluck_env(Dsp.glide(seconds, from, to, 0.028, 0.25), 0.0015, t60)


## Pebbles and crumbs: [param count] small stones over [param seconds], thinning out.
static func grains(seconds: float, f: float, count: int, n: int) -> PackedFloat32Array:
	var out := Dsp.silence(seconds)
	for k in count:
		var luck := Dsp.white[(n * 419 + k * 83) & 0xFFFF]
		var x := (k + 0.5 * luck) / count
		var stone := f * (1.0 + 0.45 * Dsp.white[(n * 211 + k * 59) & 0xFFFF])
		var bit := Dsp.modes(0.04, stone * Vector4(1.0, 1.73, 2.61, 0.0), Vector4(1.0, 0.6, 0.35, 0.0), Vector4(0.03, 0.02, 0.012, 1.0))
		Dsp.add(bit, Dsp.pluck_env(Dsp.low(Dsp.noise(0.02, n * 13 + k), stone * 1.6), 0.0005, 0.014), 0.9)
		out = Dsp.add(out, bit, (0.55 + 0.45 * absf(luck)) * (1.0 - 0.7 * maxf(x, 0.0)), seconds * maxf(0.0, x * x * 0.6 + x * 0.4))
	return out


# Heavy stone dragged on earth.
static func _drag(seconds: float, from: float, to: float, n: int) -> PackedFloat32Array:
	var out := Dsp.band(Dsp.noise(seconds, 200 + n), from, to, 0.8)
	var rough := 0.0
	for i in out.size():
		if i % 420 == 0:
			rough = 0.55 + 0.45 * Dsp.white[(n * 57 + i) & 0xFFFF]
		out[i] *= rough
	return Dsp.level(Dsp.low(out, 1400.0))


static func _boom(size: float, n: int) -> PackedFloat32Array:
	var out := thump(0.6, 150.0 / size, 41.0, 0.5)
	var blast := Dsp.low(Dsp.noise(0.55, 240 + n * 3), 1500.0 / size)
	Dsp.add(out, Dsp.level(Dsp.shape(blast, [[0.0, 0.2], [0.006, 1.0], [0.07, 0.42], [0.25, 0.13], [0.55, 0.0]])), 0.85)
	Dsp.add(out, grains(0.4, 1100.0 / size, 9, n + 5), 0.3, 0.09)
	return Dsp.warm(Dsp.level(out), 1.7)


static func _spores(size: float, n: int) -> PackedFloat32Array:
	var puff := Dsp.band(Dsp.noise(0.32, 260 + n), 700.0 / size, 1900.0 / size, 0.7)
	var out := Dsp.level(Dsp.shape(puff, [[0.0, 0.0], [0.02, 1.0], [0.1, 0.35], [0.32, 0.0]]))
	return Dsp.add(out, grains(0.28, 2300.0 / size, 8, n + 30), 0.18, 0.03)


# Stone slides aside, then the wooden bar drops: clac.
static func _door_open(size: float, n: int) -> PackedFloat32Array:
	var out := Dsp.shape(_drag(0.26, 260.0 / size, 420.0 / size, n), [[0.0, 0.0], [0.06, 0.6], [0.2, 0.75], [0.26, 0.0]])
	Dsp.add(out, Drums.stroke(&"log", "l", n), 0.9, 0.23)
	Dsp.add(out, Drums.stroke(&"log", "h", n), 0.8, 0.31)
	return Dsp.add(out, thump(0.12, 150.0, 70.0, 0.1), 0.6, 0.23)


static func _door_close(size: float, n: int) -> PackedFloat32Array:
	var out := Dsp.shape(_drag(0.13, 460.0 / size, 230.0 / size, n + 4), [[0.0, 0.3], [0.1, 0.8], [0.13, 0.0]])
	Dsp.add(out, thump(0.28, 175.0 / size, 52.0, 0.24), 1.1, 0.11)
	Dsp.add(out, Drums.stroke(&"log", "l", n), 0.55, 0.11)
	return Dsp.add(out, grains(0.18, 800.0, 4, n + 50), 0.25, 0.15)


static func _wall(size: float, n: int) -> PackedFloat32Array:
	var out := thump(0.13, 190.0 / size, 88.0, 0.1)
	var stone := Dsp.modes(0.1, Vector4(330.0, 702.0, 1180.0, 1950.0) / size, Vector4(1.0, 0.7, 0.5, 0.2), Vector4(0.07, 0.05, 0.03, 0.02))
	Dsp.add(out, stone, 0.6)
	return Dsp.add(out, grains(0.16, 1000.0 / size, 5, n + 70), 0.3, 0.03)


# The wall comes down, and something unknown shimmers behind it.
static func _secret() -> PackedFloat32Array:
	var out := Dsp.gain(_boom(1.25, 6), 0.8)
	Dsp.add(out, grains(0.6, 620.0, 14, 91), 0.55, 0.05)
	for k in 4:
		Dsp.add(out, Mallets.render(&"vibes", [62.0, 68.0, 74.0, 76.0][k], false), 0.34, 0.42 + 0.11 * k)
	return out


# Lid creaks, latch snaps, a glint inside.
static func _chest(size: float, n: int) -> PackedFloat32Array:
	var creak := Dsp.silence(0.24)
	var at := 0.0
	var k := 0
	while at < 0.2:  # wood sticks and slips faster and faster
		Dsp.add(creak, Dsp.modes(0.03, Vector4(520.0, 1240.0, 2050.0, 0.0) * (1.0 + at) / size, Vector4(1.0, 0.7, 0.3, 0.0), Vector4(0.02, 0.014, 0.01, 1.0)), 0.5 + at * 2.0, at)
		at += 0.021 - 0.045 * at + 0.002 * (k % 3)
		k += 1
	var out := Dsp.gain(Dsp.level(creak), 0.45)
	Dsp.add(out, Drums.stroke(&"log", "h", n), 0.9, 0.23)
	Dsp.add(out, thump(0.1, 160.0, 85.0, 0.08), 0.6, 0.23)
	Dsp.add(out, Mallets.render(&"celesta", 81.0, false), 0.3, 0.31)
	return Dsp.add(out, Mallets.render(&"celesta", 86.0, false), 0.3, 0.38)


static func _fall() -> PackedFloat32Array:
	var air := Dsp.band(Dsp.noise(0.95, 300), 1500.0, 260.0, 1.4)
	var out := Dsp.level(Dsp.shape(air, [[0.0, 0.0], [0.15, 0.8], [0.6, 1.0], [0.95, 0.0]]))
	var cry := Dsp.shape(Dsp.glide(0.9, 880.0, 190.0, 0.42, 0.3), [[0.0, 0.0], [0.05, 1.0], [0.6, 0.5], [0.9, 0.0]])
	for i in cry.size():
		cry[i] *= 0.8 + 0.2 * sin(TAU * 9.0 * i * Dsp.DT)
	Dsp.add(out, cry, 0.5)
	return Dsp.add(out, thump(0.2, 200.0, 80.0, 0.16), 0.8)


# Landing on a new floor: dust, then a low answer from the depths.
static func _floor() -> PackedFloat32Array:
	var out := thump(0.4, 165.0, 47.0, 0.34)
	Dsp.add(out, grains(0.4, 900.0, 9, 120), 0.3, 0.04)
	Dsp.add(out, choir(50.0, 1.7), 0.5, 0.12)
	Dsp.add(out, choir(57.0, 1.7), 0.4, 0.12)
	return Dsp.add(out, Mallets.render(&"bell", 74.0, false), 0.3, 0.16)


## A held section of the music in mono, with its own envelope (see [method Dsp.shape]).
static func held(inst: StringName, midi: float, corners: Array) -> PackedFloat32Array:
	var section := Ensembles.loop(inst, midi)
	var out := Dsp.silence(corners[-1][0])
	for i in out.size():
		var a := section[(i >> 1) & (Ensembles.LOOP - 1)]
		var b := section[((i >> 1) + (i & 1)) & (Ensembles.LOOP - 1)]
		out[i] = a.x + a.y + b.x + b.y
	return Dsp.level(Dsp.shape(out, corners))


## A swell of low voices on one note.
static func choir(midi: float, seconds: float) -> PackedFloat32Array:
	return held(&"choir_ah", midi, [[0.0, 0.0], [seconds * 0.25, 1.0], [seconds * 0.5, 0.7], [seconds, 0.0]])


# Challenge: two blows and a call.
static func _wave() -> PackedFloat32Array:
	var out := Drums.stroke(&"taiko", "d", 0)
	Dsp.add(out, Drums.stroke(&"taiko", "d", 1), 0.8, 0.18)
	Dsp.add(out, Drums.stroke(&"taiko", "d", 2), 1.0, 0.36)
	Dsp.add(out, Winds.render(&"horn", 50.0, 0.6, true), 0.5, 0.36)
	return Dsp.add(out, Winds.render(&"horn", 57.0, 0.6, true), 0.45, 0.36)


# Slow golden drops over a warm chord.
static func _honey() -> PackedFloat32Array:
	var out := Dsp.gain(choir(65.0, 1.5), 0.35)
	Dsp.add(out, choir(60.0, 1.5), 0.3)
	for k in 9:
		var f: float = [523.0, 440.0, 698.0, 587.0, 440.0, 880.0, 523.0, 698.0, 587.0][k]
		var drop := Dsp.pluck_env(Dsp.glide(0.16, f * 0.8, f * 1.12, 0.05, 0.15), 0.004, 0.14)
		Dsp.add(out, drop, 0.55 - 0.035 * k, 0.05 + 0.115 * k)
	return out
