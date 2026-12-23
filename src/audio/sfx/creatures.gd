extends RefCounted
## Sounds of bodies: spit, bites, shells that crack, small voices. All are layered from a wet or hard
## contact, a body that resonates, and a pitch that moves; takes differ in size, not only in pitch.

const Dsp := preload("res://src/audio/synth/dsp.gd")
const Mallets := preload("res://src/audio/synth/mallets.gd")
const Drums := preload("res://src/audio/synth/drums.gd")


## Renders one take of a sound of this file.
static func make(sound: StringName, take: int) -> PackedFloat32Array:
	var size: float = [1.0, 0.93, 1.08, 0.97, 1.13, 0.89][take]
	match sound:
		&"spit":
			return _spit(size, 0.075, 620.0, 250.0, take)
		&"spit_big":
			return Dsp.add(_spit(size * 1.5, 0.16, 430.0, 120.0, take + 9), _thud(0.12, 120.0 / size, 62.0, 0.09), 0.7)
		&"spit_fire":
			return _flame(size, take)
		&"acid":
			return _fizz(0.09 * size, 3800.0 / size, take, 5)
		&"acid_big":
			return Dsp.add(_fizz(0.22, 3000.0 / size, take, 11), _drop(0.09, 300.0 / size, 130.0), 0.6)
		&"dash":
			return _dash(size, take)
		&"hurt":
			return _hurt(size, take)
		&"rage":
			return _rage()
		&"lay":
			return _lay(size, take)
		&"hatch":
			return _hatch(size, take)
		&"worker_hurt":
			return Dsp.add(_voice(0.06, 1150.0 / size, 860.0 / size, 0.5), _click(1900.0 / size, take), 0.5)
		&"worker_died":
			return _worker_died(size, take)
		&"death":
			return _death()
		&"hit":
			return _hit(size, take)
		&"hit_shell":
			return _hit_shell(size, take)
		&"kill":
			return _crunch(size, take, 5, 0.8)
		&"kill_soft":
			return _burst(size, take)
		&"kill_wing":
			return _wings_down(size, take)
	return _champion(size, take)


# ---- Building blocks ----------------------------------------------------------------------
# A drop leaving wet lips: a falling bubble and a short spray.
static func _spit(size: float, seconds: float, from: float, to: float, n: int) -> PackedFloat32Array:
	var out := _drop(seconds, from / size, to / size)
	var spray := Dsp.band(Dsp.noise(seconds * 0.9, 40 + n * 3), 2700.0 / size, 1100.0 / size, 1.6)
	Dsp.add(out, Dsp.level(Dsp.pluck_env(spray, 0.004, seconds * 0.75)), 0.5)
	return Dsp.add(out, _click(980.0 / size, n), 0.35)


static func _drop(seconds: float, from: float, to: float) -> PackedFloat32Array:
	return Dsp.pluck_env(Dsp.glide(seconds, from, to, seconds * 0.3, 0.35), 0.003, seconds * 0.95)


# Low body of an impact.
static func _thud(seconds: float, from: float, to: float, t60: float) -> PackedFloat32Array:
	return Dsp.pluck_env(Dsp.glide(seconds, from, to, seconds * 0.16, 0.2), 0.0015, t60)


# One dry contact of chitin.
static func _click(f: float, n: int) -> PackedFloat32Array:
	var wobble := 1.0 + 0.06 * Dsp.white[(n * 131) & 0xFFFF]
	return Dsp.modes(0.035, f * wobble * Vector4(1.0, 2.17, 3.71, 5.3), Vector4(1.0, 0.55, 0.3, 0.12), Vector4(0.028, 0.018, 0.012, 0.008))


# A few tiny bubbles bursting one after the other.
static func _fizz(seconds: float, f: float, n: int, count: int) -> PackedFloat32Array:
	var out := Dsp.gain(Dsp.pluck_env(Dsp.band(Dsp.noise(seconds, 70 + n), f, f * 0.6, 0.8), 0.002, seconds * 0.8), 1.4)
	for k in count:
		var luck := Dsp.white[(n * 977 + k * 61) & 0xFFFF]
		var pop := _drop(0.02, f * (0.45 + 0.2 * luck), f * (0.6 + 0.2 * luck))
		Dsp.add(out, pop, 0.5, seconds * 0.7 * k / count)
	return out


# A small voice: two formants on a buzzing cord that slides.
static func _voice(seconds: float, from: float, to: float, reed: float) -> PackedFloat32Array:
	var cord := Dsp.glide(seconds, from, to, seconds * 0.45, 0.6 + reed)
	return Dsp.shape(Dsp.level(cord), [[0.0, 0.0], [seconds * 0.12, 1.0], [seconds * 0.6, 0.7], [seconds, 0.0]])


# Several cracks of different sizes, closer and closer to silence.
static func _cracks(size: float, n: int, count: int, spread: float) -> PackedFloat32Array:
	var out := PackedFloat32Array([0.0])
	for k in count:
		var luck := Dsp.white[(n * 733 + k * 197) & 0xFFFF]
		var crack := _click((760.0 + 420.0 * luck + 150.0 * k) / size, n * 7 + k)
		Dsp.add(crack, Dsp.level(Dsp.pluck_env(Dsp.band(Dsp.noise(0.03, n * 11 + k), 2200.0 / size, 1500.0 / size, 0.9), 0.0005, 0.022)), 0.8)
		out = Dsp.add(out, crack, pow(0.8, k), spread * (k + 0.35 * luck) / count if k > 0 else 0.0)
	return out


# ---- The queen ----------------------------------------------------------------------------
static func _flame(size: float, n: int) -> PackedFloat32Array:
	var puff := Dsp.band(Dsp.noise(0.2, 90 + n), 420.0 / size, 900.0 / size, 0.7)
	puff = Dsp.level(Dsp.shape(puff, [[0.0, 0.0], [0.03, 1.0], [0.09, 0.5], [0.2, 0.0]]))
	for k in 4:
		Dsp.add(puff, _click(2300.0 + 300.0 * k, n * 5 + k), 0.16, 0.03 + 0.03 * k + 0.01 * Dsp.white[n * 17 + k])
	return puff


static func _dash(size: float, n: int) -> PackedFloat32Array:
	var up := Dsp.band(Dsp.noise(0.08, 20 + n), 500.0 / size, 2300.0 / size, 1.3)
	var down := Dsp.band(Dsp.noise(0.17, 23 + n), 2300.0 / size, 480.0 / size, 1.3)
	var out := Dsp.shape(up, [[0.0, 0.0], [0.08, 1.0]])
	Dsp.add(out, Dsp.shape(down, [[0.0, 1.0], [0.06, 0.55], [0.17, 0.0]]), 1.0, 0.08)
	# her wings beat five times
	for i in out.size():
		out[i] *= 0.72 + 0.28 * cos(TAU * 38.0 * i * Dsp.DT)
	return Dsp.add(out, _thud(0.09, 170.0 / size, 80.0, 0.07), 0.25)


static func _hurt(size: float, n: int) -> PackedFloat32Array:
	var out := _thud(0.3, 190.0 / size, 58.0, 0.24)
	Dsp.add(out, Dsp.level(_cracks(1.5 * size, n + 40, 3, 0.05)), 0.5)
	Dsp.add(out, Dsp.low(_voice(0.24, 560.0 / size, 235.0 / size, 0.5), 1900.0), 0.55, 0.012)
	return Dsp.add(out, Dsp.low(_voice(0.24, 597.0 / size, 249.0 / size, 0.5), 1900.0), 0.4, 0.012)


static func _rage() -> PackedFloat32Array:
	var out := Dsp.gain(Drums.stroke(&"taiko", "d", 0), 0.9)
	Dsp.add(out, Drums.stroke(&"taiko", "d", 1), 1.0, 0.13)
	var growl := Dsp.glide(0.7, 82.0, 164.0, 0.3, 1.3)
	for i in growl.size():
		growl[i] *= 0.65 + 0.35 * sin(TAU * 31.0 * i * Dsp.DT)
	growl = Dsp.shape(Dsp.band(growl, 480.0, 1500.0, 0.8), [[0.0, 0.0], [0.3, 0.7], [0.52, 1.0], [0.7, 0.0]])
	return Dsp.add(out, Dsp.level(growl), 1.1)


static func _death() -> PackedFloat32Array:
	var out := _hurt(1.35, 3)
	Dsp.add(out, Drums.stroke(&"taiko", "d", 2), 1.0, 0.02)
	# the first notes of the theme, broken: the last one falls away
	var notes := [[74, 0.42], [76, 0.62], [77, 0.84], [81, 1.18]]
	for note: Array in notes:
		Dsp.add(out, Mallets.render(&"kalimba", note[0], false), 0.4, note[1])
	var fall := Dsp.shape(Dsp.glide(0.9, 784.0, 220.0, 0.35, 0.1), [[0.0, 0.0], [0.04, 1.0], [0.4, 0.45], [0.9, 0.0]])
	Dsp.add(out, fall, 0.28, 1.55)
	return Dsp.add(out, Drums.stroke(&"taiko", "d", 0), 0.55, 2.1)


# ---- Eggs and workers ----------------------------------------------------------------------
static func _lay(size: float, n: int) -> PackedFloat32Array:
	var out := Dsp.shape(Dsp.glide(0.15, 210.0 / size, 430.0 / size, 0.07, 0.3), [[0.0, 0.0], [0.05, 1.0], [0.11, 0.7], [0.15, 0.0]])
	Dsp.add(out, _drop(0.05, 760.0 / size, 420.0 / size), 0.7, 0.125)
	return Dsp.add(out, Dsp.level(_fizz(0.08, 2400.0, n, 3)), 0.14, 0.11)


static func _hatch(size: float, n: int) -> PackedFloat32Array:
	var out := Dsp.gain(Dsp.level(_cracks(0.62 * size, n + 60, 4, 0.13)), 0.8)
	Dsp.add(out, _voice(0.07, 900.0 / size, 1350.0 / size, 0.1), 0.45, 0.15)
	return Dsp.add(out, _voice(0.09, 1130.0 / size, 1700.0 / size, 0.1), 0.5, 0.235)


static func _worker_died(size: float, n: int) -> PackedFloat32Array:
	var out := Dsp.gain(Dsp.level(_cracks(0.8 * size, n + 20, 3, 0.05)), 0.6)
	Dsp.add(out, _voice(0.1, 1020.0 / size, 820.0 / size, 0.2), 0.6, 0.03)
	return Dsp.add(out, _voice(0.2, 800.0 / size, 430.0 / size, 0.2), 0.55, 0.14)


# ---- Enemies -------------------------------------------------------------------------------
static func _hit(size: float, n: int) -> PackedFloat32Array:
	var out := _click(620.0 / size, n)
	Dsp.add(out, Dsp.level(Dsp.pluck_env(Dsp.band(Dsp.noise(0.05, 130 + n), 1500.0 / size, 800.0 / size, 1.2), 0.001, 0.04)), 0.65)
	return Dsp.add(out, _thud(0.05, 240.0 / size, 130.0, 0.045), 0.8)


static func _hit_shell(size: float, n: int) -> PackedFloat32Array:
	var shell := Dsp.modes(0.13, Vector4(410.0, 1033.0, 1690.0, 2710.0) / size, Vector4(1.0, 0.7, 0.4, 0.2), Vector4(0.11, 0.07, 0.045, 0.03))
	return Dsp.add(shell, _click(1500.0 / size, n + 5), 0.6)


static func _crunch(size: float, n: int, count: int, weight: float) -> PackedFloat32Array:
	var out := Dsp.level(_cracks(size, n + 80, count, 0.11))
	Dsp.add(out, _thud(0.15, 210.0 / size, 66.0 / size, 0.13), weight)
	return Dsp.add(out, Dsp.level(_burst(size, n)), 0.35, 0.02)


# Something soft gives way.
static func _burst(size: float, n: int) -> PackedFloat32Array:
	var wet := Dsp.band(Dsp.noise(0.19, 160 + n), 1500.0 / size, 380.0 / size, 1.5)
	var out := Dsp.level(Dsp.shape(wet, [[0.0, 0.0], [0.008, 1.0], [0.06, 0.5], [0.09, 0.62], [0.19, 0.0]]))
	Dsp.add(out, _drop(0.13, 420.0 / size, 105.0 / size), 0.85)
	return Dsp.add(out, _drop(0.05, 330.0 / size, 560.0 / size), 0.4, 0.1)


# A flyer's drone chokes and drops.
static func _wings_down(size: float, n: int) -> PackedFloat32Array:
	var buzz := Dsp.glide(0.3, 245.0 / size, 70.0 / size, 0.12, 1.5)
	for i in buzz.size():
		var t := i * Dsp.DT
		buzz[i] *= 0.6 + 0.4 * sin(TAU * (46.0 - 90.0 * t) * t)
	buzz = Dsp.shape(Dsp.band(buzz, 900.0 / size, 420.0 / size, 0.8), [[0.0, 1.0], [0.1, 0.8], [0.3, 0.0]])
	return Dsp.add(Dsp.gain(Dsp.level(buzz), 0.7), _crunch(size * 0.8, n + 3, 3, 0.6), 0.75)


static func _champion(size: float, n: int) -> PackedFloat32Array:
	var out := _crunch(1.45 * size, n + 9, 7, 1.0)
	Dsp.add(out, Drums.stroke(&"taiko", "d", n), 0.9)
	return Dsp.add(out, Mallets.render(&"bell", 62.0, true), 0.22, 0.03)
