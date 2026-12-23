extends RefCounted
## Turns a written score into timed notes. A score (see src/audio/music/scores/) is a dictionary:
##   bpm, steps (per bar), beat (steps per beat), swing (0..0.4 of a step, late off-steps), swing_unit (steps),
##   gain (dB of the whole track), hall (reverb: size, decay seconds, damp 0..1, wet dB),
##   form ("I A B"), bars (section -> number of bars), parts (array).
## A part has inst, vol (dB), pan -1..1, send (dB into the hall), and one of
##   notes: section -> "d5/2 e5 f5/6 | c4,e4,g4/16": names, commas for chords, /steps (kept until changed), "-" rest,
##          "~" prolongs; after the length "!" accent, "?" soft, "'" short
##   over + arp: section -> chords in the same writing, and section -> "0.2.1.": which chord tone on each step
##   hits: section -> letters of a drum player, capital = loud, "." = rest
## Optional: shift (semitones), vel (0..1), loose (seconds of human error), lag (seconds behind the beat),
##   echo [steps, gain, count], strum (seconds between chord tones), long (true: overlaps the next note a little).
## A phrase shorter than its section is repeated to fill it.

const NAMES := {"c": 0, "d": 2, "e": 4, "f": 5, "g": 7, "a": 9, "b": 11}
const VEL := 0.72


## One sounding event, times in seconds.
class Note:
	var at: float
	var held: float
	var midi: int
	var vel: float
	var part: int
	var pan: float
	var letter: String


## Seconds per step.
static func step_time(score: Dictionary) -> float:
	return 60.0 / score.bpm / score.beat


## Seconds of the whole form.
static func length(score: Dictionary) -> float:
	var bars := 0
	for name: String in score.form.split(" "):
		bars += score.bars[name]
	return bars * score.steps * step_time(score)


## Every note of the score, parts in order.
static func notes(score: Dictionary) -> Array[Note]:
	var out: Array[Note] = []
	for p in score.parts.size():
		var first := 0
		for name: String in score.form.split(" "):
			var steps: int = score.bars[name] * score.steps
			_section(score, p, name, first, steps, out)
			first += steps
	return out


## The pitches sounding in a written phrase, as [step, steps, midis, mark]; used by the arpeggios and the checks.
static func parse(text: String) -> Array:
	var out := []
	var at := 0
	var size := 4
	for token: String in text.replace("|", " ").split(" ", false):
		var mark := ""
		while token[-1] in ["!", "?", "'"]:
			mark += token[-1]
			token = token.left(-1)
		var cut := token.find("/")
		if cut >= 0:
			size = int(token.substr(cut + 1))
			token = token.left(cut)
		if token == "~":
			out[-1][1] += size
		elif token != "-":
			var midis: Array[int] = []
			for name: String in token.split(","):
				midis.append(_midi(name))
			out.append([at, size, midis, mark])
		at += size
	out.append([at, 0, [] as Array[int], ""])  # the total length
	return out


static func _midi(name: String) -> int:
	var m: int = NAMES[name[0]]
	var k := 1
	while name[k] in ["b", "#"]:
		m += 1 if name[k] == "#" else -1
		k += 1
	return m + 12 * (int(name.substr(k)) + 1)


static func _section(score: Dictionary, p: int, name: String, first: int, steps: int, out: Array[Note]) -> void:
	var part: Dictionary = score.parts[p]
	if part.has("hits"):
		if part.hits.has(name):
			_hits(score, p, part.hits[name].replace(" ", "").replace("|", ""), first, steps, out)
	elif part.has("arp"):
		if part.arp.has(name):
			_arp(score, p, part.arp[name].replace(" ", "").replace("|", ""), parse(part.over[name]), first, steps, out)
	elif part.notes.has(name):
		var phrase := parse(part.notes[name])
		var span: int = phrase.pop_back()[0]
		for start in range(0, steps, span):
			for n: Array in phrase:
				if start + n[0] < steps:
					_chord(score, p, first + start + n[0], n[1], n[2], n[3], out)


static func _hits(score: Dictionary, p: int, row: String, first: int, steps: int, out: Array[Note]) -> void:
	for s in steps:
		var c := row[s % row.length()]
		if c != ".":
			var n := _note(score, p, first + s, 1, 0, 1.0 if c == c.to_upper() else 0.55, out)
			n.letter = c.to_lower()


static func _arp(score: Dictionary, p: int, row: String, chords: Array, first: int, steps: int, out: Array[Note]) -> void:
	var span: int = chords.pop_back()[0]
	var c := 0
	for s in steps:
		var here := s % span
		if here == 0:
			c = 0
		while c + 1 < chords.size() and chords[c + 1][0] <= here:
			c += 1
		var sign := row[s % row.length()]
		if sign == ".":
			continue
		var tones: Array = chords[c][2]
		var degree := int(sign)
		var midi: int = tones[degree % tones.size()] + 12 * (degree / tones.size())
		var gap := 1
		while gap < 8 and row[(s + gap) % row.length()] == ".":
			gap += 1
		_chord(score, p, first + s, gap, [midi], "?" if s % int(score.beat) != 0 else "", out)


static func _chord(score: Dictionary, p: int, step: int, size: int, midis: Array, mark: String, out: Array[Note]) -> void:
	var part: Dictionary = score.parts[p]
	var vel: float = part.get("vel", VEL)
	if mark.contains("!"):
		vel = minf(1.0, vel * 1.3)
	if mark.contains("?"):
		vel *= 0.72
	for k in midis.size():
		var n := _note(score, p, step, size, midis[k] + part.get("shift", 0), vel, out)
		n.at += k * part.get("strum", 0.0)
		if mark.contains("'"):
			n.held *= 0.5
		var echo: Array = part.get("echo", [0, 0.0, 0])
		for e in echo[2]:
			var r := _note(score, p, step + echo[0] * (e + 1), size, n.midi, n.vel * pow(echo[1], e + 1), out)
			r.held = n.held
			r.pan = clampf(-n.pan if e % 2 == 0 else n.pan, -0.8, 0.8)


# Places one note, late on the swung steps and never exactly on time, always the same way.
static func _note(score: Dictionary, p: int, step: int, size: int, midi: int, vel: float, out: Array[Note]) -> Note:
	var part: Dictionary = score.parts[p]
	var unit: int = score.get("swing_unit", 1)
	var tick := step_time(score)
	var late: float = score.get("swing", 0.0) * unit if posmod(step / unit, 2) == 1 and step % unit == 0 else 0.0
	var luck := hash([step, p, midi]) % 2001 / 1000.0 - 1.0
	var force := hash([p, midi, step, 7]) % 2001 / 1000.0 - 1.0
	var n := Note.new()
	n.at = (step + late) * tick + luck * part.get("loose", 0.006) + part.get("lag", 0.0)
	n.held = size * tick * (1.04 if part.get("long", false) else 0.94)
	n.midi = midi
	n.vel = clampf(vel * (1.0 + 0.07 * force), 0.05, 1.0)
	n.part = p
	n.pan = part.get("pan", 0.0)
	out.append(n)
	return n
