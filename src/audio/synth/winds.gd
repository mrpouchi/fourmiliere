extends RefCounted
## Blown instruments, rendered for the exact length of each note so that breath, swell and vibrato
## follow the phrase: ocarina, bassoon, low horns. Pitch and level move slowly, so they are worked out
## once per block of samples; only the waveform itself is read at full rate.

const Dsp := preload("res://src/audio/synth/dsp.gd")

const BLOCK := 32
const TABLE := 4096.0
const BASSOON_BODY := [[470.0, 130.0, 1.0], [1180.0, 260.0, 0.42], [2500.0, 500.0, 0.2]]
const HORN_BODY := [[340.0, 260.0, 1.0], [760.0, 420.0, 0.5], [1900.0, 700.0, 0.14]]
const SHADES := 8                      # horn tables from dark to open


## Renders a note held for [param held] seconds, release included after it.
static func render(inst: StringName, midi: float, held: float, hard: bool) -> PackedFloat32Array:
	match inst:
		&"ocarina":
			return _ocarina(midi, held, hard)
		&"bassoon":
			return _bassoon(midi, held, hard)
	return _horn(midi, held, hard)


# Clay flute: almost pure, a breath of air around the note, a scoop up at the start, late vibrato.
static func _ocarina(midi: float, held: float, hard: bool) -> PackedFloat32Array:
	var f := Dsp.hz(midi)
	var tab := Dsp.table(PackedFloat32Array([1.0, 0.24 if hard else 0.16, 0.11 if hard else 0.07, 0.03, 0.02]))
	var out := Dsp.silence(held + 0.16)
	var air := _breath(out.size(), f, int(midi * 911.0 + held * 5000.0))
	var ph := 0.0
	var from := 0.0
	for block in range(0, out.size(), BLOCK):
		var t := block * Dsp.DT
		var vib := clampf((t - 0.22) * 3.0, 0.0, 1.0) * sin(TAU * 5.1 * t)
		var step := f * pow(2.0, (-0.45 * exp(-t * 34.0) + 0.13 * vib) / 12.0) * Dsp.DT * TABLE
		var to := smoothstep(0.0, 0.045, t) * (0.86 + 0.14 * exp(-t * 5.0)) * (0.92 + 0.08 * vib)
		if t > held:
			to *= exp((held - t) / 0.035)
		var puff := 1.0 + 4.0 * exp(-t * 26.0)
		var slope := (to - from) / BLOCK
		for i in range(block, mini(block + BLOCK, out.size())):
			ph += step
			from += slope
			out[i] = (tab[int(ph) & 4095] + air[i] * puff) * from
		from = to
	return Dsp.tail(Dsp.gain(out, 0.8), 0.02)


# Air around a note: a narrow band that carries its pitch, and a little of everything above.
static func _breath(size: int, f: float, seed_offset: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(size)
	var w := 2.0 * sin(PI * minf(f * 1.01, 5000.0) * Dsp.DT)
	var lo := 0.0
	var mid := 0.0
	var last := 0.0
	var source := Dsp.white
	for i in size:
		var white := source[(seed_offset + i) & 0xFFFF]
		lo += w * mid
		mid += w * (white - lo - 0.22 * mid)
		out[i] = mid * 0.035 + (white - last) * 0.007
		last = white
	return out


# Double reed through a long wooden tube: nasal, quick to speak, comic when short.
static func _bassoon(midi: float, held: float, hard: bool) -> PackedFloat32Array:
	var f := Dsp.hz(midi)
	var amps := PackedFloat32Array()
	for h in range(1, mini(32, int(8000.0 / f)) + 1):
		amps.append(Dsp.formant(f * h, BASSOON_BODY, 0.06) / pow(h, 0.3 if hard else 0.5))
	var tab := Dsp.table(amps)
	var out := Dsp.silence(held + 0.09)
	var ph := 0.0
	var from := 0.0
	for block in range(0, out.size(), BLOCK):
		var t := block * Dsp.DT
		var vib := clampf((t - 0.25) * 3.0, 0.0, 1.0) * sin(TAU * 5.6 * t)
		var step := f * (1.0 + 0.004 * vib - 0.012 * exp(-t * 60.0)) * Dsp.DT * TABLE
		var to := smoothstep(0.0, 0.014, t) * (0.72 + 0.28 * exp(-t * 12.0))
		if t > held:
			to *= exp((held - t) / 0.022)
		var slope := (to - from) / BLOCK
		for i in range(block, mini(block + BLOCK, out.size())):
			ph += step
			from += slope
			out[i] = tab[int(ph) & 4095] * from
		from = to
	return Dsp.tail(Dsp.level(out), 0.02)


# Three low horns in a hall: the tone opens as the breath grows and never becomes shrill.
static func _horn(midi: float, held: float, hard: bool) -> PackedFloat32Array:
	var f := Dsp.hz(midi)
	var shades := _horn_shades(f)
	var out := Dsp.silence(held + 0.24)
	var swell := 0.035 if hard else 0.08
	var top := 0.95 if hard else 0.55
	var ph := Vector3(0.1, 0.45, 0.78) * TABLE
	var step := f * Dsp.DT * TABLE * Vector3(0.9982, 1.0003, 1.0021)
	var from := 0.0
	for block in range(0, out.size(), BLOCK):
		var t := block * Dsp.DT
		var to := (1.0 - exp(-t / swell)) * (0.8 + 0.2 * exp(-maxf(0.0, t - 0.12) * 6.0))
		if t > held:
			to *= exp((held - t) / 0.055)
		var tab: PackedFloat32Array = shades[mini(SHADES - 1, int(to * top * SHADES))]
		var move := step * (1.0 + 0.003 * sin(TAU * 4.7 * t) * minf(t * 1.5, 1.0) - 0.02 * exp(-t * 40.0))
		var slope := (to - from) / BLOCK
		for i in range(block, mini(block + BLOCK, out.size())):
			ph += move
			from += slope
			out[i] = (tab[int(ph.x) & 4095] + tab[int(ph.y) & 4095] + tab[int(ph.z) & 4095]) * from
		from = to
	return Dsp.tail(Dsp.level(out), 0.04)


# Tables between the covered tone and the open one. The harmonics keep their phases, so changing
# table in the middle of a note makes no click.
static func _horn_shades(f: float) -> Array:
	var dark := PackedFloat32Array()
	var open := PackedFloat32Array()
	for h in range(1, mini(30, int(7000.0 / f)) + 1):
		dark.append(Dsp.formant(f * h, HORN_BODY, 0.02) / pow(h, 1.4))
		open.append(Dsp.formant(f * h, HORN_BODY, 0.26) / pow(h, 0.45))
	var soft := Dsp.table(dark)
	var bright := Dsp.table(open)
	var out := []
	for k in SHADES:
		var mix := float(k) / (SHADES - 1)
		var tab := PackedFloat32Array()
		tab.resize(soft.size())
		for i in tab.size():
			tab[i] = lerpf(soft[i], bright[i], mix)
		out.append(tab)
	return out
