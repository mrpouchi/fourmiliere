extends SceneTree
## Reads every score as a musician would and prints what is wrong: bars that do not add up, clashes between
## the tune and the other parts, notes out of an instrument's range. Then lists each tune.
##   godot --headless --path . -s res://tools/audio/check_scores.gd -- [title,boss]

const Lib := preload("res://tools/audio/lib.gd")
const Score := preload("res://src/audio/music/score.gd")
const NAMES := ["c", "c#", "d", "eb", "e", "f", "f#", "g", "g#", "a", "bb", "b"]
const RANGE := {&"ocarina": [69, 89], &"bassoon": [46, 70], &"horn": [38, 75], &"bass": [27, 50], &"pizz": [36, 77],
	&"bows": [33, 62], &"marimba": [43, 90], &"kalimba": [52, 92], &"celesta": [64, 100], &"vibes": [53, 86], &"harp": [36, 90],
	&"cimbalom": [38, 86], &"bell": [64, 96], &"strings": [36, 84], &"tremolo": [36, 90], &"choir": [40, 84], &"choir_ah": [40, 84], &"wings": [36, 60]}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for name: String in (Lib.TRACKS if args.is_empty() else Array(args[0].split(","))):
		_check(name, Lib.score(name))
	quit()


func _check(name: String, s: Dictionary) -> void:
	print("\n== %s: %.1f s" % [name, Score.length(s)])
	for part: Dictionary in s.parts:
		_bars(s, part)
	_clashes(s)


func _bars(s: Dictionary, part: Dictionary) -> void:
	for section: String in s.form.split(" "):
		var steps: int = s.bars[section] * s.steps
		if part.has("hits") and part.hits.has(section):
			var row: String = part.hits[section]
			for bar in row.split(" ", false):
				if bar.length() != s.steps:
					print("  BAR %s %s: '%s' has %d steps" % [part.name, section, bar, bar.length()])
			continue
		var source: Dictionary = part.get("over", part.get("notes", {}))
		if part.has("arp") and part.arp.has(section) and part.arp[section].length() != s.steps:
			print("  ARP %s %s has %d steps" % [part.name, section, part.arp[section].length()])
		if not source.has(section):
			continue
		var at := 0
		var size := 4
		var bar := 0
		for text: String in source[section].split("|"):
			bar += 1
			var before := at
			for token in text.split(" ", false):
				var cut := token.find("/")
				if cut >= 0:
					size = int(token.substr(cut + 1))
				at += size
			if (at - before) % int(s.steps) != 0:
				print("  BAR %s %s %d has %d steps: %s" % [part.name, section, bar, at - before, text])
		if steps % at != 0:
			print("  LENGTH %s %s: %d steps in a section of %d" % [part.name, section, at, steps])


# Semitone and tritone rubs held longer than a quaver between any two pitched parts, bass clashes first.
func _clashes(s: Dictionary) -> void:
	var tick := Score.step_time(s)
	var all := Score.notes(s).filter(func(n: Score.Note) -> bool: return n.letter == "")
	var seen := {}
	for n: Score.Note in all:
		var inst: StringName = s.parts[n.part].inst
		if RANGE.has(inst) and (n.midi < RANGE[inst][0] or n.midi > RANGE[inst][1]):
			seen["  RANGE %s %s" % [s.parts[n.part].name, _name(n.midi)]] = true
	for i in all.size():
		var a: Score.Note = all[i]
		for j in range(i + 1, all.size()):
			var b: Score.Note = all[j]
			var together := minf(a.at + a.held, b.at + b.held) - maxf(a.at, b.at)
			if together < tick * 2.6:
				continue
			var gap := absi(a.midi - b.midi)
			if gap == 1 or gap == 13:
				var bar := int((maxf(a.at, b.at) + 0.02) / tick / s.steps) + 1
				seen["  RUB bar %d: %s %s / %s %s (%d), %.1f steps" % [bar, s.parts[a.part].name, _name(a.midi), s.parts[b.part].name, _name(b.midi), gap, together / tick]] = true
	for line: String in seen:
		print(line)


func _name(midi: int) -> String:
	return NAMES[midi % 12] + str(floori(midi / 12.0) - 1)
