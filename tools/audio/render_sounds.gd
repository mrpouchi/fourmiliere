extends SceneTree
## Renders every sound of the catalogue to WAV:
##   godot --headless --path . -s res://tools/audio/render_sounds.gd -- /abs/dir [name,name]

const Lib := preload("res://tools/audio/lib.gd")
const Catalog := preload("res://src/audio/sfx/catalog.gd")
const Dsp := preload("res://src/audio/synth/dsp.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var names: Array = Catalog.SOUNDS.keys() if args.size() < 2 else Array(args[1].split(","))
	var spent := 0
	for name: String in names:
		for take: int in Catalog.SOUNDS[StringName(name)].takes:
			var t := Time.get_ticks_msec()
			var data := Dsp.to_wav(Catalog.render(name, take)).data
			spent += Time.get_ticks_msec() - t
			Lib.save("%s/%s_%d.wav" % [args[0], name, take], data, 1)
	print("%d sounds in %.1f s" % [names.size(), spent / 1000.0])
	quit()
