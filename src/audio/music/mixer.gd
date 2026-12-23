extends RefCounted
## Turns a score into sound in pieces that can be made at the same time on several threads.
## [method cut] shares the notes between pieces, [method piece] plays one piece with its reverb tail,
## [method finish] adds the tails that reach a piece (the last ones wrap to the start, which makes the
## loop seamless), rounds the peaks and packs 16-bit stereo.

const Dsp := preload("res://src/audio/synth/dsp.gd")
const Rack := preload("res://src/audio/synth/rack.gd")
const Score := preload("res://src/audio/music/score.gd")
const Hall := preload("res://src/audio/music/hall.gd")
const Jobs := preload("res://src/kit/jobs.gd")

const RATE := Dsp.RATE
const HALF := Hall.HALF
const KNEE := 0.5                      # peaks above this bend softly towards 1
const CEILING := 0.9
const TOUCH := 1.4                     # how much louder a hard note is: level = velocity ^ TOUCH


## What one piece sounds like before it is joined to the others.
class Piece:
	var start: int                     # first sample in the track
	var dry: PackedVector3Array        # left, right, send to the hall
	var soft: PackedVector2Array       # held sections and reverb, at half rate


## Samples in the whole loop, always even.
static func total(score: Dictionary) -> int:
	return int(Score.length(score) * HALF) * 2


## First sample of piece [param k] of [param count], always even.
static func edge(score: Dictionary, k: int, count: int) -> int:
	return int(float(total(score)) * k / count / 2.0) * 2


## Shares the notes between [param count] pieces by their start. The few that human error places before
## the first beat wrap to the end of the loop.
static func cut(score: Dictionary, count: int) -> Array:
	var out := []
	for k in count:
		out.append([] as Array[Score.Note])
	var length := float(total(score)) / RATE
	for n in Score.notes(score):
		n.at = fposmod(n.at, length)
		out[mini(count - 1, int(n.at / length * count))].append(n)
	return out


## The recording that plays one note.
static func key_of(score: Dictionary, n: Score.Note) -> String:
	return Rack.key(score.parts[n.part].inst, n.midi, n.letter, n.held, n.vel, int(n.at * 7.0))


## Plays the notes of piece [param k] of [param count] with [param samples], a dictionary of recordings by key.
static func piece(score: Dictionary, notes: Array, k: int, count: int, samples: Dictionary) -> Piece:
	var out := Piece.new()
	out.start = edge(score, k, count)
	var last := float(edge(score, k + 1, count)) / RATE
	for n: Score.Note in notes:
		last = maxf(last, n.at + _ring(score, n, samples))
	var halves := int((last - float(out.start) / RATE + score.hall.decay * 1.1) * HALF) + 2
	var soft := PackedVector3Array()
	out.dry.resize(halves * 2)
	soft.resize(halves)
	for n: Score.Note in notes:
		if Jobs.stopping:
			return out
		_play(score, n, samples[key_of(score, n)], out, soft)
	var send := PackedFloat32Array()
	send.resize(halves)
	out.soft.resize(halves)
	var dry := out.dry
	for i in halves:
		var s := soft[i]
		out.soft[i] = Vector2(s.x, s.y)
		send[i] = s.z + (dry[i * 2].z + dry[i * 2 + 1].z) * 0.5
	if not Jobs.stopping:
		Hall.add(send, out.soft, score.hall)
	return out


## Joins everything that sounds during piece [param k] and packs it as 16-bit stereo.
static func finish(score: Dictionary, pieces: Array, k: int) -> PackedByteArray:
	var count := pieces.size()
	var whole := total(score)
	var from := edge(score, k, count)
	var size := edge(score, k + 1, count) - from
	var dry := PackedVector3Array()
	var soft := PackedVector2Array()
	dry.resize(size)
	soft.resize((size >> 1) + 1)
	for p: Piece in pieces:
		var shift := from - p.start
		if shift < 0:
			shift += whole
		while shift < p.dry.size():
			_add3(dry, p.dry, shift)
			_add2(soft, p.soft, shift >> 1)
			shift += whole
	return _pack(dry, soft, db_to_linear(score.gain))


static func _add3(into: PackedVector3Array, from: PackedVector3Array, shift: int) -> void:
	for i in mini(into.size(), from.size() - shift):
		into[i] += from[shift + i]


static func _add2(into: PackedVector2Array, from: PackedVector2Array, shift: int) -> void:
	for i in mini(into.size(), from.size() - shift):
		into[i] += from[shift + i]


static func _pack(dry: PackedVector3Array, soft: PackedVector2Array, gain: float) -> PackedByteArray:
	var out := PackedInt32Array()
	out.resize(dry.size())
	for h in dry.size() >> 1:
		var s0 := soft[h]
		var s1 := (s0 + soft[h + 1]) * 0.5
		var a := dry[h * 2]
		var b := dry[h * 2 + 1]
		out[h * 2] = _frame((a.x + s0.x) * gain, (a.y + s0.y) * gain)
		out[h * 2 + 1] = _frame((b.x + s1.x) * gain, (b.y + s1.y) * gain)
	return out.to_byte_array()


# One stereo sample: 16 bits left, 16 bits right.
static func _frame(x: float, y: float) -> int:
	if x > KNEE or x < -KNEE:
		x = signf(x) * (KNEE + (1.0 - KNEE) * tanh((absf(x) - KNEE) / (1.0 - KNEE)))
	if y > KNEE or y < -KNEE:
		y = signf(y) * (KNEE + (1.0 - KNEE) * tanh((absf(y) - KNEE) / (1.0 - KNEE)))
	return (int(x * CEILING * 32767.0) & 0xFFFF) | (int(y * CEILING * 32767.0) << 16)


# Seconds during which a note sounds.
static func _ring(score: Dictionary, n: Score.Note, samples: Dictionary) -> float:
	var inst: StringName = score.parts[n.part].inst
	if Rack.is_held(inst):
		return n.held + Rack.SWELL[inst][1]
	return float(samples[key_of(score, n)].size()) / RATE


static func _play(score: Dictionary, n: Score.Note, sample: Variant, out: Piece, soft: PackedVector3Array) -> void:
	var part: Dictionary = score.parts[n.part]
	var g := db_to_linear(part.vol) * pow(n.vel, TOUCH)
	var angle := (n.pan + 1.0) * PI * 0.25
	var mix := Vector3(cos(angle) * g, sin(angle) * g, g * db_to_linear(part.send))
	if Rack.is_held(part.inst):
		_play_held(n, part.inst, sample, mix, int(n.at * HALF) - (out.start >> 1), soft)
	else:
		_play_struck(n, Rack.RELEASE.get(part.inst, 0.0), sample, mix, int(n.at * RATE) - out.start, out.dry)


static func _play_struck(n: Score.Note, release: float, sample: PackedFloat32Array, mix: Vector3, at: int, dry: PackedVector3Array) -> void:
	var size := sample.size()
	if release <= 0.0:
		for i in size:
			dry[at + i] += sample[i] * mix
		return
	var off := mini(size, int(n.held * RATE))
	for i in off:
		dry[at + i] += sample[i] * mix
	var damp := exp(-3.0 * Dsp.DT / release)
	for i in range(off, mini(size, off + int(release * 2.0 * RATE))):
		mix *= damp
		dry[at + i] += sample[i] * mix


static func _play_held(n: Score.Note, inst: StringName, sample: PackedVector2Array, mix: Vector3, at: int, soft: PackedVector3Array) -> void:
	var swell: Array = Rack.SWELL[inst]
	var off := int(n.held * HALF)
	var up := mini(int(swell[0] * HALF), off / 2)
	var size := off + int(swell[1] * HALF)
	var step := pow(2.0, (n.midi - Rack.root_of(n.midi)) / 12.0)
	var mask := sample.size() - 1
	var read := float((n.midi * 4099 + int(n.at * 1000.0) * 17) & mask)
	var level := 0.0
	for block in range(0, size, 16):
		if block < up:
			level = sin(float(block) / up * PI * 0.5)
		elif block >= off:
			level = 0.5 + 0.5 * cos(float(block - off) / (size - off) * PI)
		else:
			level = 1.0
		var m := mix * level
		for i in range(at + block, at + mini(block + 16, size)):
			var k := int(read)
			var s := sample[k & mask].lerp(sample[(k + 1) & mask], read - k)
			soft[i] += Vector3(s.x * m.x, s.y * m.y, (s.x + s.y) * m.z)
			read += step
