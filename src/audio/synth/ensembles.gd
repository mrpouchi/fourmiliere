extends RefCounted
## Sections of several players: string pad, choir, tremolo strings, wing drone, and short bowed strokes.
## The held ones are stereo loops of [constant LOOP] samples at half rate (they have nothing above 7 kHz):
## every voice, vibrato and flutter makes a whole number of turns in the loop, so it repeats without a
## seam. The mixer shapes their envelope.

const Dsp := preload("res://src/audio/synth/dsp.gd")

const HALF := 16000
const LOOP := 32768                    # 2.05 s
const TURN := 4096.0 / LOOP            # table steps per sample for one turn of the loop
const VIOL := [[260.0, 120.0, 0.9], [480.0, 180.0, 1.0], [1150.0, 380.0, 0.45], [2600.0, 700.0, 0.2]]
const AH := [[620.0, 110.0, 1.0], [1050.0, 140.0, 0.5], [2600.0, 260.0, 0.12]]
const OO := [[330.0, 90.0, 1.0], [760.0, 130.0, 0.32], [2400.0, 240.0, 0.04]]
const WING := [[420.0, 160.0, 0.8], [980.0, 240.0, 1.0], [2100.0, 420.0, 0.35]]


## One stereo loop of a held section.
static func loop(inst: StringName, midi: float) -> PackedVector2Array:
	match inst:
		&"choir":
			return _section(midi, _spectrum(midi, OO, 0.7, 0.02), 11.0, 0.0065, 0.0, 5)
		&"choir_ah":
			return _section(midi, _spectrum(midi, AH, 0.6, 0.025), 11.0, 0.0065, 0.0, 5)
		&"tremolo":
			return _section(midi, _spectrum(midi, VIOL, 0.4, 0.1), 9.0, 0.0015, 0.75, 27)
		&"wings":
			return _section(midi, _spectrum(midi, WING, 0.35, 0.05), 23.0, 0.012, 0.5, 47)
	return _section(midi, _spectrum(midi, VIOL, 0.55, 0.09), 10.0, 0.0038, 0.0, 9)


## A short bow stroke by a low section, about a quarter of a second.
static func stroke(midi: float, hard: bool) -> PackedFloat32Array:
	var tab := Dsp.table(_spectrum(midi, VIOL, 0.3 if hard else 0.55, 0.1))
	var step := Dsp.hz(midi) * Dsp.DT * 4096.0 * Vector4(0.9965, 0.9991, 1.0014, 1.0038)
	var ph := Vector4(300.0, 1500.0, 2600.0, 3700.0)
	var out := Dsp.silence(0.42)
	for i in out.size():
		ph += step
		out[i] = tab[int(ph.x) & 4095] + tab[int(ph.y) & 4095] + tab[int(ph.z) & 4095] + tab[int(ph.w) & 4095]
	Dsp.level(out)
	var bow := Dsp.band(Dsp.noise(0.09, int(midi) * 3), 1900.0, 1500.0, 1.2)
	Dsp.add(out, Dsp.pluck_env(bow, 0.004, 0.07), 0.55 if hard else 0.3)
	Dsp.shape(out, [[0.0, 0.0], [0.012, 1.0], [0.13, 0.62], [0.24, 0.16], [0.42, 0.0]])
	return Dsp.tail(Dsp.level(out), 0.02)


# Harmonic levels of a voice: a falling slope heard through a body.
static func _spectrum(midi: float, body: Array, slope: float, floor_level: float) -> PackedFloat32Array:
	var f := Dsp.hz(midi)
	var amps := PackedFloat32Array()
	for h in range(1, mini(40, int(6600.0 / f)) + 1):
		amps.append(Dsp.formant(f * h, body, floor_level) / pow(h, slope))
	return amps


# Six players spread from left to right. [param spread] is their detuning in cents, [param vibrato] its
# depth as a ratio, [param flutter] the depth of the bow or wing beat and [param beat] its turns per loop.
static func _section(midi: float, amps: PackedFloat32Array, spread: float, vibrato: float, flutter: float, beat: int) -> PackedVector2Array:
	var tab := Dsp.table(amps)
	var out := PackedVector2Array()
	out.resize(LOOP)
	var turns := Dsp.hz(midi) * LOOP / HALF
	var peak := 0.0001
	for v in 6:
		var cents: float = [-1.0, 0.55, -0.35, 0.9, 0.1, -0.7][v] * spread
		var whole := roundf(turns * pow(2.0, cents / 1200.0))
		var step := whole * TURN
		var ph := 683.0 * v
		var pan := Vector2(cos((v + 0.5) / 6.0 * PI * 0.5), sin((v + 0.5) / 6.0 * PI * 0.5))
		var rate: int = 9 + [2, 0, 3, 1, 4, 2][v]
		var swing := vibrato * whole * TURN
		var vib_step := TAU * rate / LOOP
		var beats: int = beat + [0, 2, 1, 3, -1, 1][v]
		var beat_step := TAU * beats / LOOP
		# the pitch and the beat move slowly, so they are refreshed every 32 samples only
		for block in range(0, LOOP, 32):
			var s := step + swing * sin(vib_step * block + v)
			var g := pan * (1.0 - flutter * (0.5 + 0.5 * sin(beat_step * block + 2.1 * v)))
			for i in range(block, block + 32):
				ph += s
				out[i] += tab[int(ph) & 4095] * g
	for i in range(0, LOOP, 7):
		peak = maxf(peak, maxf(absf(out[i].x), absf(out[i].y)))
	for i in LOOP:
		out[i] /= peak
	return out
