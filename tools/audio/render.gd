extends SceneTree
## Renders tracks to WAV for the measuring scripts:
##   godot --headless --path . -s res://tools/audio/render.gd -- /abs/dir [title,boss] [stems]
## With "stems" every part is also written alone, as dir/<track>.<part>.wav.

const Lib := preload("res://tools/audio/lib.gd")
const Jobs := preload("res://src/kit/jobs.gd")


func _initialize() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var names: Array = Lib.TRACKS if args.size() < 2 or args[1] == "all" else Array(args[1].split(","))
	var ids := []
	for name: String in names:
		ids.append(Jobs.run(_track.bind(args[0], name, args.size() > 2)))
	for id: int in ids:
		while not Jobs.is_done(id):
			await process_frame
		Jobs.wait(id)
	quit()


static func _track(dir: String, name: String, stems: bool) -> void:
	var s := Lib.score(name)
	var samples := {}
	var t := Time.get_ticks_msec()
	Lib.save("%s/%s.wav" % [dir, name], Lib.render(s, samples), 2)
	print("%s: %.1f s of music in %.1f s, %d recordings" % [name, Lib.Score.length(s), (Time.get_ticks_msec() - t) / 1000.0, samples.size()])
	if stems:
		for p in s.parts.size():
			if Jobs.stopping:
				return
			Lib.save("%s/%s.%s.wav" % [dir, name, s.parts[p].name.replace(" ", "_")], Lib.render(s, samples, p), 2)
