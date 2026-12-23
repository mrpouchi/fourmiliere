extends RefCounted
## Struck bars and tines: marimba, kalimba, celesta, vibraphone, muted bell.
## Each is a handful of damped modes plus the short noise of the stick, thumb or hammer.

const Dsp := preload("res://src/audio/synth/dsp.gd")


## Renders one note. [param hard] is the louder, brighter layer.
static func render(inst: StringName, midi: float, hard: bool) -> PackedFloat32Array:
	match inst:
		&"marimba":
			return _marimba(midi, hard)
		&"kalimba":
			return _kalimba(midi, hard)
		&"celesta":
			return _celesta(midi, hard)
		&"vibes":
			return _vibes(midi, hard)
	return _bell(midi, hard)


# Rosewood bar tuned so that its second mode sits two octaves up, over a tube that feeds the fundamental.
static func _marimba(midi: float, hard: bool) -> PackedFloat32Array:
	var f := Dsp.hz(midi)
	var ring := clampf(2.0 * pow(130.0 / f, 0.62), 0.3, 2.2)
	var length := minf(ring * 0.85, 1.6)
	var amp := Vector4(1.0, 0.36, 0.17, 0.06) if hard else Vector4(1.0, 0.2, 0.07, 0.02)
	var bar := Dsp.modes(length, f * Vector4(1.0, 3.98, 9.4, 16.2), amp, ring * Vector4(1.0, 0.3, 0.1, 0.05))
	return _strike(bar, 1500.0 if hard else 700.0, 0.35 if hard else 0.2, 0.0025)


# Steel tine on a small wooden box: a bright, very short upper mode and a knock of the box.
static func _kalimba(midi: float, hard: bool) -> PackedFloat32Array:
	var f := Dsp.hz(midi)
	var ring := clampf(1.7 * pow(300.0 / f, 0.4), 0.6, 2.4)
	var amp := Vector4(1.0, 0.14, 0.3 if hard else 0.2, 0.11 if hard else 0.07)
	var tine := Dsp.modes(minf(ring * 0.85, 1.7), f * Vector4(1.0, 2.003, 5.9, 11.3), amp, ring * Vector4(1.0, 0.5, 0.2, 0.08))
	var box := Dsp.modes(0.12, Vector4(214.0, 341.0, 590.0, 0.0), Vector4(0.2, 0.16, 0.07, 0.0), Vector4(0.07, 0.05, 0.04, 1.0))
	Dsp.add(tine, box)
	return _strike(tine, 4500.0, 0.22 if hard else 0.14, 0.001)


# Felt hammer on a steel plate over a resonator box.
static func _celesta(midi: float, hard: bool) -> PackedFloat32Array:
	var f := Dsp.hz(midi)
	var ring := clampf(2.4 * pow(520.0 / f, 0.45), 0.7, 2.6)
	var amp := Vector4(1.0, 0.26, 0.2 if hard else 0.13, 0.08)
	var plate := Dsp.modes(minf(ring * 0.8, 1.9), f * Vector4(1.0, 2.0, 4.02, 6.7), amp, ring * Vector4(1.0, 0.55, 0.35, 0.15))
	return _strike(plate, 3200.0, 0.12, 0.001)


# Aluminium bar with turning discs in the tubes: a slow swell of the level.
static func _vibes(midi: float, hard: bool) -> PackedFloat32Array:
	var f := Dsp.hz(midi)
	var bar := Dsp.modes(2.6, f * Vector4(1.0, 4.0, 10.1, 0.0), Vector4(1.0, 0.28 if hard else 0.16, 0.05, 0.0), Vector4(3.4, 1.1, 0.3, 1.0))
	for i in bar.size():
		bar[i] *= 0.86 - 0.14 * cos(TAU * 4.3 * i * Dsp.DT)
	return _strike(bar, 1200.0, 0.1, 0.003)


# Small bronze bell held in the hand: inharmonic and damped early.
static func _bell(midi: float, hard: bool) -> PackedFloat32Array:
	var f := Dsp.hz(midi)
	var body := Dsp.modes(0.9, f * Vector4(1.0, 2.74, 5.38, 0.502), Vector4(0.8, 0.42 if hard else 0.22, 0.14, 0.35), Vector4(0.9, 0.45, 0.2, 1.1))
	return _strike(body, 3000.0, 0.12, 0.001)


# Adds the contact noise, rounds the very first samples, normalises and closes the tail.
static func _strike(body: PackedFloat32Array, cutoff: float, loud: float, rise: float) -> PackedFloat32Array:
	body = Dsp.level(body, 1.0)
	var knock := Dsp.low(Dsp.noise(0.03, int(cutoff)), cutoff)
	knock = Dsp.level(Dsp.pluck_env(knock, 0.0008, 0.022), loud)
	Dsp.add(body, knock)
	var up := int(rise * Dsp.RATE)
	for i in up:
		body[i] *= float(i) / up
	return Dsp.tail(body, 0.12)
