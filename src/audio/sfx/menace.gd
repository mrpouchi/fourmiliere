extends RefCounted
## Sounds that say "move": enemy shots, wind-ups, blows, and the entrance of each boss.
## Enemy sounds are nasal and fall in pitch; the queen's are round. The ear tells them apart in a crowd.

const Dsp := preload("res://src/audio/synth/dsp.gd")
const Mallets := preload("res://src/audio/synth/mallets.gd")
const Winds := preload("res://src/audio/synth/winds.gd")
const Drums := preload("res://src/audio/synth/drums.gd")
const World := preload("res://src/audio/sfx/world.gd")
const Creatures := preload("res://src/audio/sfx/creatures.gd")


## Renders one take of a sound of this file.
static func make(sound: StringName, take: int) -> PackedFloat32Array:
	var size: float = [1.0, 0.92, 1.09, 0.96][take]
	match sound:
		&"glue":
			return _shot(size, 980.0, 360.0, take)
		&"venom":
			return Dsp.add(_shot(size, 640.0, 210.0, take + 5), Dsp.level(Creatures.make(&"acid", take)), 0.35, 0.04)
		&"tell":
			return _tell(size, take)
		&"slam":
			return _slam(size, take)
		&"burrow":
			return _dig(size, take, false)
		&"emerge":
			return _dig(size, take, true)
		&"web":
			return _web(size, take)
		&"leap":
			return _leap(size, take)
		&"land":
			return Dsp.add(World.thump(0.16, 170.0 / size, 72.0, 0.13), World.grains(0.14, 1100.0 / size, 5, take + 140), 0.35, 0.01)
		&"roll_bounce":
			return Dsp.add(Creatures.make(&"hit_shell", take), World.thump(0.15, 230.0 / size, 96.0, 0.12), 0.9)
		&"boss_centi":
			return _centipede()
		&"boss_rhino":
			return _rhino()
		&"boss_tqueen":
			return _termite_queen()
		&"boss_mantis":
			return _mantis()
		&"boss_wqueen":
			return _wasp_queen()
	return _boss_down()


# A reed that drops, spat through the nose.
static func _shot(size: float, from: float, to: float, n: int) -> PackedFloat32Array:
	var reed := Dsp.glide(0.15, from / size, to / size, 0.045, 1.5)
	var out := Dsp.level(Dsp.pluck_env(Dsp.band(reed, 1900.0 / size, 800.0 / size, 1.1), 0.003, 0.15))
	return Dsp.add(out, Dsp.level(Dsp.pluck_env(Dsp.band(Dsp.noise(0.06, 380 + n), 3000.0, 1600.0, 1.4), 0.001, 0.05)), 0.4)


# Two quick scrapes that climb: the warning before a blow.
static func _tell(size: float, n: int) -> PackedFloat32Array:
	var out := PackedFloat32Array([0.0])
	for k in 9:
		var f := (1050.0 + 115.0 * k) / size
		var tooth := Dsp.modes(0.035, f * Vector4(1.0, 1.52, 2.83, 0.0), Vector4(1.0, 0.7, 0.35, 0.0), Vector4(0.028, 0.02, 0.012, 1.0))
		out = Dsp.add(out, tooth, 0.45 + 0.06 * k, 0.017 * k + (0.05 if k > 3 else 0.0) + 0.0015 * Dsp.white[n * 7 + k])
	return out


static func _slam(size: float, n: int) -> PackedFloat32Array:
	var out := Dsp.gain(Drums.stroke(&"taiko", "d", n), 0.9)
	Dsp.add(out, World.thump(0.42, 210.0 / size, 40.0, 0.36), 1.0)
	# the crack of the ground, which small speakers can play
	Dsp.add(out, Dsp.level(Dsp.pluck_env(Dsp.band(Dsp.noise(0.16, 390 + n), 950.0 / size, 380.0 / size, 0.8), 0.001, 0.12)), 0.85)
	Dsp.add(out, World.grains(0.36, 760.0 / size, 11, n + 160), 0.6, 0.015)
	return Dsp.warm(Dsp.level(out), 1.5)


static func _dig(size: float, n: int, rising: bool) -> PackedFloat32Array:
	var earth := Dsp.band(Dsp.noise(0.42, 400 + n), 240.0 / size, 640.0 / size, 0.9) if rising else Dsp.band(Dsp.noise(0.42, 404 + n), 620.0 / size, 200.0 / size, 0.9)
	for i in earth.size():
		earth[i] *= 0.6 + 0.4 * sin(TAU * 19.0 * i * Dsp.DT)
	var out := Dsp.level(Dsp.shape(earth, [[0.0, 0.0], [0.27, 1.0], [0.42, 0.0]] if rising else [[0.0, 0.0], [0.04, 1.0], [0.42, 0.0]]))
	Dsp.add(out, World.grains(0.32, 900.0 / size, 10, n + 180), 0.5, 0.2 if rising else 0.02)
	return Dsp.add(out, World.thump(0.22, 190.0 / size, 66.0, 0.18), 0.9, 0.25 if rising else 0.0)


# Silk drawn out until it sticks.
static func _web(size: float, n: int) -> PackedFloat32Array:
	var thread := Dsp.glide(0.24, 420.0 / size, 1250.0 / size, 0.13, 0.9)
	for i in thread.size():
		thread[i] *= 0.55 + 0.45 * Dsp.white[(n * 97 + i / 90) & 0xFFFF]
	var out := Dsp.gain(Dsp.shape(thread, [[0.0, 0.0], [0.05, 0.6], [0.19, 1.0], [0.24, 0.0]]), 0.6)
	return Dsp.add(Dsp.low(out, 3200.0), Creatures.make(&"spit", n), 0.8, 0.2)


static func _leap(size: float, n: int) -> PackedFloat32Array:
	var air := Dsp.band(Dsp.noise(0.22, 420 + n), 380.0 / size, 1700.0 / size, 1.5)
	var out := Dsp.level(Dsp.shape(air, [[0.0, 0.0], [0.05, 1.0], [0.22, 0.0]]))
	return Dsp.add(out, Creatures.make(&"hit", n), 0.7)


# ---- Entrances ----------------------------------------------------------------------------
# Centipede: hundreds of feet arrive from one side, faster and faster, over a dry growl.
static func _centipede() -> PackedFloat32Array:
	var out := World.held(&"tremolo", 38.0, [[0.0, 0.0], [1.1, 0.8], [1.5, 1.0], [2.1, 0.0]])
	out = Dsp.gain(out, 0.5)
	var at := 0.0
	var k := 0
	while at < 1.45:
		var x := at / 1.45
		Dsp.add(out, Drums.stroke(&"tick", "l" if k % 3 == 0 else "h", k % 3), 0.12 + 0.5 * x, at)
		at += lerpf(0.085, 0.024, x) + 0.004 * Dsp.white[k * 31]
		k += 1
	Dsp.add(out, Drums.stroke(&"cricket", "x", 0), 0.7, 1.45)
	Dsp.add(out, Drums.stroke(&"cricket", "x", 1), 0.8, 1.64)
	return Dsp.add(out, Drums.stroke(&"taiko", "d", 0), 1.0, 1.5)


# Rhinoceros beetle: three steps that shake the floor, a snort, a horn.
static func _rhino() -> PackedFloat32Array:
	var out := _slam(1.2, 0)
	Dsp.add(out, _slam(1.1, 1), 0.9, 0.42)
	Dsp.add(out, _slam(1.25, 2), 1.1, 0.84)
	var breath := Dsp.band(Dsp.noise(0.34, 440), 900.0, 420.0, 1.0)
	Dsp.add(out, Dsp.level(Dsp.shape(breath, [[0.0, 0.0], [0.05, 1.0], [0.16, 0.4], [0.2, 0.9], [0.34, 0.0]])), 0.5, 1.1)
	Dsp.add(out, Winds.render(&"horn", 38.0, 0.85, true), 0.7, 0.86)
	return Dsp.add(out, Winds.render(&"horn", 45.0, 0.85, true), 0.5, 0.86)


# Termite queen: a huge wet body turns over, and a low choir a semitone apart.
static func _termite_queen() -> PackedFloat32Array:
	var groan := Dsp.glide(1.5, 118.0, 61.0, 0.5, 1.4)
	for i in groan.size():
		groan[i] *= 0.7 + 0.3 * sin(TAU * 17.0 * i * Dsp.DT)
	var out := Dsp.level(Dsp.shape(Dsp.band(groan, 520.0, 260.0, 0.7), [[0.0, 0.0], [0.25, 1.0], [0.9, 0.7], [1.5, 0.0]]))
	for k in 7:
		Dsp.add(out, Creatures.make(&"kill_soft", k % 4), 0.32, 0.12 + 0.17 * k)
	Dsp.add(out, World.choir(45.0, 2.1), 0.6, 0.1)
	Dsp.add(out, World.choir(46.0, 2.1), 0.5, 0.1)
	return Dsp.add(out, Drums.stroke(&"taiko", "d", 1), 0.8, 0.05)


# Mantis: silence, two blades drawn one after the other, a held breath of strings.
static func _mantis() -> PackedFloat32Array:
	var out := Dsp.gain(World.held(&"tremolo", 75.0, [[0.0, 0.0], [0.5, 0.35], [1.35, 1.0], [1.5, 0.0]]), 0.4)
	for k in 2:
		var edge := Dsp.band(Dsp.noise(0.34, 460 + k), 1700.0, 4600.0, 3.0)
		Dsp.add(out, Dsp.level(Dsp.shape(edge, [[0.0, 0.0], [0.24, 1.0], [0.34, 0.0]])), 0.5, 0.25 + 0.42 * k)
		Dsp.add(out, Mallets.render(&"bell", 81.0 + k, true), 0.4, 0.55 + 0.42 * k)
	Dsp.add(out, Drums.stroke(&"taiko", "k", 0), 0.8, 1.45)
	Dsp.add(out, Drums.stroke(&"taiko", "k", 1), 0.8, 1.55)
	return Dsp.add(out, Drums.stroke(&"taiko", "d", 2), 1.0, 1.66)


# Wasp queen: wings that fill the room, then the crushed theme on horns.
static func _wasp_queen() -> PackedFloat32Array:
	var out := Dsp.gain(World.held(&"wings", 45.0, [[0.0, 0.0], [0.9, 1.0], [1.6, 0.8], [2.4, 0.0]]), 0.7)
	Dsp.add(out, World.held(&"wings", 51.0, [[0.0, 0.0], [1.0, 1.0], [1.7, 0.7], [2.4, 0.0]]), 0.5)
	for note: Array in [[50, 0.8, 0.13], [51, 0.95, 0.13], [53, 1.1, 0.24], [56, 1.36, 0.8]]:
		Dsp.add(out, Winds.render(&"horn", note[0], note[2], true), 0.75, note[1])
	Dsp.add(out, Drums.stroke(&"taiko", "d", 0), 1.0, 0.8)
	Dsp.add(out, Drums.stroke(&"taiko", "d", 1), 1.0, 1.36)
	return Dsp.add(out, Drums.stroke(&"plate", "c", 1), 0.3, 1.36)


# The shell splits, the body falls, and the chord finally opens.
static func _boss_down() -> PackedFloat32Array:
	var out := Dsp.gain(Dsp.level(Creatures.make(&"kill_champ", 0)), 0.8)
	Dsp.add(out, Dsp.level(Creatures.make(&"kill", 2)), 0.6, 0.2)
	Dsp.add(out, Dsp.level(Creatures.make(&"kill", 4)), 0.6, 0.33)
	Dsp.add(out, World.make(&"boom", 2), 1.0, 0.5)
	Dsp.add(out, World.grains(0.7, 700.0, 16, 210), 0.35, 0.6)
	for midi: int in [50, 57, 62, 66]:
		Dsp.add(out, Winds.render(&"horn", midi, 1.3, false), 0.4, 0.62)
		Dsp.add(out, World.choir(midi, 2.2), 0.25, 0.6)
	return out
