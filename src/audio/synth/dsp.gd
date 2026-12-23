extends RefCounted
## Building blocks of the synthesiser: noise, filters, envelopes and buffer arithmetic.
## Every function works on whole mono buffers at [constant RATE] and is safe on worker threads.

const RATE := 32000
const DT := 1.0 / RATE
const WHITE_SIZE := 65536

## Shared white noise, -1..1. Read it from different offsets instead of calling a random generator.
static var white := _make_white()


static func _make_white() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(WHITE_SIZE)
	var x := 48271
	for i in WHITE_SIZE:
		x = (x * 48271) % 2147483647
		out[i] = x / 1073741823.5 - 1.0
	return out


## Frequency in hertz of a MIDI note number; fractions are allowed.
static func hz(midi: float) -> float:
	return 440.0 * pow(2.0, (midi - 69.0) / 12.0)


## A silent buffer of [param seconds].
static func silence(seconds: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(seconds * RATE))
	return out


## White noise of [param seconds]; [param offset] picks another stretch of it.
static func noise(seconds: float, offset: int) -> PackedFloat32Array:
	var out := silence(seconds)
	var k := (offset * 7919) % WHITE_SIZE
	var source := white
	for i in out.size():
		out[i] = source[(k + i) & 0xFFFF]
	return out


## Adds [param src] times [param gain] to [param dst], starting [param at] seconds in; grows dst if needed.
static func add(dst: PackedFloat32Array, src: PackedFloat32Array, gain := 1.0, at := 0.0) -> PackedFloat32Array:
	var from := int(at * RATE)
	if dst.size() < from + src.size():
		dst.resize(from + src.size())
	for i in src.size():
		dst[from + i] += src[i] * gain
	return dst


## Applies a percussive envelope: linear rise over [param rise] seconds, then a fall of 60 dB in [param t60].
static func pluck_env(buf: PackedFloat32Array, rise: float, t60: float) -> PackedFloat32Array:
	var up := maxi(1, int(rise * RATE))
	var fall := pow(0.001, DT / t60)
	var e := 1.0
	for i in buf.size():
		if i < up:
			buf[i] *= float(i) / up
		else:
			buf[i] *= e
			e *= fall
	return buf


## Applies an envelope given as [seconds, level] corners, joined by smooth curves.
static func shape(buf: PackedFloat32Array, corners: Array) -> PackedFloat32Array:
	var n := buf.size()
	for c in range(1, corners.size()):
		var a: int = mini(n, int(corners[c - 1][0] * RATE))
		var b: int = mini(n, int(corners[c][0] * RATE))
		var va: float = corners[c - 1][1]
		var vb: float = corners[c][1]
		for i in range(a, b):
			var k := float(i - a) / (b - a)
			buf[i] *= va + (vb - va) * k * k * (3.0 - 2.0 * k)
	var end := mini(n, int(corners[-1][0] * RATE))
	for i in range(end, n):
		buf[i] *= corners[-1][1]
	return buf


## One-pole low-pass, 6 dB per octave.
static func low(buf: PackedFloat32Array, cutoff: float) -> PackedFloat32Array:
	var a := 1.0 - exp(-TAU * cutoff * DT)
	var y := 0.0
	for i in buf.size():
		y += a * (buf[i] - y)
		buf[i] = y
	return buf


## One-pole high-pass, 6 dB per octave.
static func high(buf: PackedFloat32Array, cutoff: float) -> PackedFloat32Array:
	var a := 1.0 - exp(-TAU * cutoff * DT)
	var y := 0.0
	for i in buf.size():
		y += a * (buf[i] - y)
		buf[i] -= y
	return buf


## Resonant band-pass whose centre glides from [param f0] to [param f1] over the buffer. Unit gain at the centre.
static func band(buf: PackedFloat32Array, f0: float, f1: float, q: float) -> PackedFloat32Array:
	var lo := 0.0
	var mid := 0.0
	var n := buf.size()
	var damp := 1.0 / q
	var w := 2.0 * sin(PI * minf(f0, RATE * 0.16) * DT)
	var w_step := pow(2.0 * sin(PI * minf(f1, RATE * 0.16) * DT) / w, 1.0 / maxi(1, n))
	for i in n:
		lo += w * mid
		mid += w * (buf[i] - lo - damp * mid)
		buf[i] = mid * damp
		w *= w_step
	return buf


## Rounds peaks with a smooth curve; [param drive] above 1 adds warmth.
static func warm(buf: PackedFloat32Array, drive: float) -> PackedFloat32Array:
	var k := 1.0 / tanh(drive)
	for i in buf.size():
		buf[i] = tanh(buf[i] * drive) * k
	return buf


## Drops the end of a dying sound once it stays under [param floor_level], in blocks of 256 samples.
static func trim(buf: PackedFloat32Array, floor_level := 0.0025) -> PackedFloat32Array:
	var end := buf.size()
	while end > 1024:
		var loud := false
		for i in range(end - 256, end, 3):
			if absf(buf[i]) > floor_level:
				loud = true
				break
		if loud:
			break
		end -= 256
	return tail(buf.slice(0, end), 0.02) if end < buf.size() else buf


## Scales the buffer so its highest peak is [param peak].
static func level(buf: PackedFloat32Array, peak := 1.0) -> PackedFloat32Array:
	var top := maxf(buf[0], -buf[0])
	for x in buf:
		top = maxf(top, absf(x))
	if top > 0.0:
		var g := peak / top
		for i in buf.size():
			buf[i] *= g
	return buf


## Multiplies the whole buffer.
static func gain(buf: PackedFloat32Array, g: float) -> PackedFloat32Array:
	for i in buf.size():
		buf[i] *= g
	return buf


## Fades the last [param seconds] to zero so that no sound ends on a step.
static func tail(buf: PackedFloat32Array, seconds := 0.01) -> PackedFloat32Array:
	var n := mini(buf.size(), int(seconds * RATE))
	var from := buf.size() - n
	for i in n:
		buf[from + i] *= 1.0 - float(i + 1) / n
	return buf


## A tone whose pitch glides exponentially from [param f0] to [param f1] with time constant [param glide].
## [param colour] bends the sine: 0 pure, 0.5 reedy.
static func glide(seconds: float, f0: float, f1: float, glide_time: float, colour := 0.0) -> PackedFloat32Array:
	var out := silence(seconds)
	var ph := 0.0
	var f := f0
	var k := 1.0 - exp(-DT / glide_time)
	for i in out.size():
		f += (f1 - f) * k
		ph += TAU * f * DT
		out[i] = sin(ph + colour * sin(ph))
	return out


## Up to four damped modes of a struck body. The vectors hold one mode per component:
## frequency in hertz, level, and seconds to fall by 60 dB.
static func modes(seconds: float, freq: Vector4, amp: Vector4, t60: Vector4) -> PackedFloat32Array:
	var out := silence(seconds)
	var co := Vector4.ZERO
	var si := Vector4.ZERO
	for m in 4:
		if freq[m] <= 0.0 or freq[m] > RATE * 0.45 or amp[m] == 0.0:
			continue
		var r := pow(0.001, DT / t60[m])
		co[m] = r * cos(TAU * freq[m] * DT)
		si[m] = r * sin(TAU * freq[m] * DT)
	var re := amp
	var im := Vector4.ZERO
	for i in out.size():
		var next := re * co - im * si
		im = re * si + im * co
		re = next
		out[i] = im.x + im.y + im.z + im.w
	return out


## One period of a harmonic tone as a table of 4096 samples; [param amps] holds the level of each harmonic.
## Phases are spread so that the peaks stay low.
static func table(amps: PackedFloat32Array) -> PackedFloat32Array:
	var size := 4096
	var out := PackedFloat32Array()
	out.resize(size)
	for h in amps.size():
		var a := amps[h]
		if absf(a) < 0.0005:
			continue
		var ph := 1.7 * h * h
		var c := cos(TAU * (h + 1) / size)
		var s := sin(TAU * (h + 1) / size)
		var x := cos(ph) * a
		var y := sin(ph) * a
		for i in size:
			out[i] += y
			var nx := x * c - y * s
			y = x * s + y * c
			x = nx
	return out


## Response of a sound body: a bell curve at each [centre, width, level], in hertz, over a floor.
static func formant(f: float, peaks: Array, floor_level: float) -> float:
	var g := floor_level
	for p: Array in peaks:
		var d: float = (f - p[0]) / p[1]
		g += p[2] / (1.0 + d * d)
	return g


## Packs a mono buffer as 16-bit audio.
static func to_wav(buf: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(buf.size() * 2)
	for i in buf.size():
		data.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 32767.0))
	return wav(data, false)


## Wraps raw 16-bit samples in a stream; a stereo one loops from end to end.
static func wav(data: PackedByteArray, looped: bool) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = looped
	w.data = data
	if looped:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = data.size() >> 2
	return w


## Level in dB of the strongest 80 ms, with the bass discounted as the ear does.
static func loudness(buf: PackedFloat32Array) -> float:
	var a := 1.0 - exp(-TAU * 160.0 * DT)
	var y := 0.0
	var block := int(0.02 * RATE)
	var last4 := [0.0, 0.0, 0.0, 0.0]
	var best := 0.0
	var energy := 0.0
	var n := 0
	for i in buf.size() + block:
		var x := buf[i] if i < buf.size() else 0.0
		y += a * (x - y)
		energy += (x - 0.75 * y) * (x - 0.75 * y)
		n += 1
		if n == block:
			last4[(i / block) & 3] = energy
			best = maxf(best, (last4[0] + last4[1] + last4[2] + last4[3]) / (4 * block))
			energy = 0.0
			n = 0
	return linear_to_db(sqrt(best) + 1e-6)
