extends RefCounted
## Plucked and hammered strings (Karplus-Strong): pizzicato, upright bass, cimbalom, harp.
## A burst of noise circulates in a delay line one period long; a symmetric filter in the loop
## takes the highs away first, and an all-pass sets the exact pitch.

const Dsp := preload("res://src/audio/synth/dsp.gd")


## Renders one note. [param hard] is the louder, brighter layer.
static func render(inst: StringName, midi: float, hard: bool) -> PackedFloat32Array:
	var f := Dsp.hz(midi)
	match inst:
		&"bass":
			return _bass(f, hard)
		&"cimbalom":
			return _cimbalom(f, hard)
		&"harp":
			var ring := clampf(3.0 * pow(220.0 / f, 0.5), 0.9, 3.2)
			return Dsp.tail(Dsp.level(string(f, minf(ring * 0.7, 1.8), ring, 0.045, 5200.0 if hard else 3200.0, 0.32, 5)), 0.2)
	return _pizz(f, hard)


# Finger on a gut string: dead highs, a hollow body, gone in half a second.
static func _pizz(f: float, hard: bool) -> PackedFloat32Array:
	var ring := clampf(0.75 * pow(196.0 / f, 0.35), 0.3, 1.0)
	var s := string(f, minf(ring, 0.8), ring, 0.15, 4600.0 if hard else 2700.0, 0.22, 11)
	var body := Dsp.modes(0.14, Vector4(275.0, 460.0, 118.0, 0.0), Vector4(0.10, 0.06, 0.09, 0.0), Vector4(0.10, 0.07, 0.12, 1.0))
	return Dsp.tail(Dsp.level(Dsp.add(Dsp.level(s), body)), 0.08)


# Upright bass: a round fundamental under the string, and the thump of the finger.
static func _bass(f: float, hard: bool) -> PackedFloat32Array:
	var s := Dsp.level(string(f, 1.5, 2.2, 0.12, 2000.0 if hard else 1200.0, 0.18, 23))
	var round_tone := Dsp.modes(1.5, Vector4(f, f * 2.0, 0.0, 0.0), Vector4(0.55, 0.12, 0.0, 0.0), Vector4(1.6, 0.8, 1.0, 1.0))
	Dsp.add(s, round_tone)
	Dsp.add(s, Dsp.modes(0.1, Vector4(92.0, 171.0, 0.0, 0.0), Vector4(0.3, 0.12, 0.0, 0.0), Vector4(0.09, 0.05, 1.0, 1.0)))
	return Dsp.tail(Dsp.level(s), 0.25)


# Cotton-wrapped hammer on a pair of steel strings a hair apart.
static func _cimbalom(f: float, hard: bool) -> PackedFloat32Array:
	var ring := clampf(2.2 * pow(220.0 / f, 0.5), 0.6, 2.4)
	var cut := 6500.0 if hard else 4000.0
	var s := string(f * 0.9989, minf(ring * 0.7, 1.3), ring, 0.05, cut, 0.12, 31)
	Dsp.add(s, string(f * 1.0012, minf(ring * 0.7, 1.3), ring * 0.8, 0.05, cut, 0.12, 37))
	return Dsp.tail(Dsp.level(s), 0.15)


## The bare string. [param damp] 0..0.25 is the loss of highs per turn, [param cutoff] the softness of
## the plectrum, [param where] the plucking point as a fraction of the string.
static func string(f: float, seconds: float, t60: float, damp: float, cutoff: float, where: float, seed_offset: int) -> PackedFloat32Array:
	var period := Dsp.RATE / f
	var size := int(period - 1.3)
	var frac := period - 1.0 - size
	var ap := (1.0 - frac) / (1.0 + frac)
	var line := _excitation(size, cutoff, where, seed_offset)
	var g := pow(0.001, 1.0 / (f * t60))
	var mid := (1.0 - 2.0 * damp) * g
	var side := damp * g
	var out := Dsp.silence(seconds)
	var k := 0
	var x1 := 0.0
	var x2 := 0.0
	var a_in := 0.0
	var a_out := 0.0
	for i in out.size():
		var x := line[k]
		out[i] = x
		var y := side * (x + x2) + mid * x1
		x2 = x1
		x1 = x
		a_out = ap * (y - a_out) + a_in
		a_in = y
		line[k] = a_out
		k += 1
		if k == size:
			k = 0
	return out


# One period of filtered noise without its mean, with the notches of the plucking point.
static func _excitation(size: int, cutoff: float, where: float, seed_offset: int) -> PackedFloat32Array:
	var raw := Dsp.low(Dsp.low(Dsp.noise(float(size + 200) / Dsp.RATE, seed_offset), cutoff), cutoff * 1.5)
	var out := PackedFloat32Array()
	out.resize(size)
	var gap := maxi(1, int(size * where))
	var mean := 0.0
	for i in size:
		out[i] = raw[150 + i] - raw[150 + (i + size - gap) % size]
		mean += out[i]
	mean /= size
	for i in size:
		out[i] -= mean
	return out
