extends SceneTree
## Writes single notes of every tuned instrument as dir/<instrument>_<midi>.wav, for measure.py --tune.
##   godot --headless --path . -s res://tools/audio/render_notes.gd -- /abs/dir

const Lib := preload("res://tools/audio/lib.gd")
const Rack := preload("res://src/audio/synth/rack.gd")
const Dsp := preload("res://src/audio/synth/dsp.gd")
const NOTES := {&"marimba": [48, 69, 84], &"kalimba": [60, 76, 88], &"celesta": [72, 84, 96], &"vibes": [60, 80], &"bell": [74, 90],
	&"pizz": [38, 57, 74], &"bass": [28, 33, 43], &"cimbalom": [40, 64, 83], &"harp": [45, 65, 86], &"ocarina": [72, 81, 88],
	&"bassoon": [48, 65], &"horn": [38, 50, 69], &"bows": [33, 50], &"strings": [48, 69], &"choir": [57, 75], &"tremolo": [48, 75], &"wings": [39, 51]}


func _initialize() -> void:
	var dir := OS.get_cmdline_user_args()[0]
	for inst: StringName in NOTES:
		for midi: int in NOTES[inst]:
			var made: Variant = Rack.render(Rack.key(inst, midi, "", 1.2, 0.8, 0))
			var path := "%s/%s_%d.wav" % [dir, inst, midi]
			if made is PackedVector2Array:
				var mono := PackedFloat32Array()
				for s: Vector2 in made:
					mono.append((s.x + s.y) * 0.4)
				Lib.save(path, Dsp.to_wav(mono).data, 1, 16000)
			else:
				Lib.save(path, Dsp.to_wav(made).data, 1)
	quit()
