extends SceneTree
## Runs the real audio node without the game: times the launch, then plays a crowded fight over each
## requested track and records what leaves the master bus. Use HOME=/some/empty/dir for a first launch.
##   godot --headless --path . -s res://tools/audio/play_audio.gd -- /abs/out.wav [floor1,boss]

const Lib := preload("res://tools/audio/lib.gd")
const GameAudio := preload("res://src/audio/audio.gd")
const FIGHT := [
	[&"spit", {"kind": "", "big": false}, 0.24], [&"hit", {"kind": "termite"}, 0.21], [&"acid", {}, 0.24], [&"hit", {"kind": "beetle"}, 0.33],
	[&"kill", {"kind": "termite"}, 0.9], [&"glue", {"kind": "glue"}, 0.7], [&"pickup", {"kind": "food"}, 0.45], [&"dash", {}, 1.1],
	[&"worker_hurt", {}, 0.8], [&"hurt", {}, 2.3], [&"boom", {}, 1.7], [&"slam", {}, 1.9], [&"kill", {"kind": "wasp"}, 1.3]]

var _audio: GameAudio
var _start := 0
var _worst := 0


func _initialize() -> void:
	await process_frame
	_start = Time.get_ticks_msec()
	_audio = GameAudio.new()
	root.add_child(_audio)
	_audio.setup()
	_audio.music(&"title")
	print("setup took %d ms" % (Time.get_ticks_msec() - _start))
	_audio._bank.track_ready.connect(func(t: StringName) -> void: print("%6.2f s  %s" % [(Time.get_ticks_msec() - _start) / 1000.0, t]))
	while not _audio.is_ready():
		await _frame()
	print("%6.2f s  everything; longest frame %.1f ms; %d sounds; %.0f MB" % [(Time.get_ticks_msec() - _start) / 1000.0, _worst / 1000.0,
		_audio._bank.sounds.size(), OS.get_static_memory_usage() / 1048576.0])
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		await _record(args[0], args[1].split(","))
	quit()


func _frame() -> void:
	var t := Time.get_ticks_usec()
	await process_frame
	_worst = maxi(_worst, Time.get_ticks_usec() - t)


func _record(path: String, tracks: PackedStringArray) -> void:
	var tape := AudioEffectCapture.new()
	tape.buffer_length = 2.0
	AudioServer.add_bus_effect(0, tape)
	var out := PackedVector2Array()
	for track in tracks:
		_audio.music(StringName(track))
		var due := []
		due.resize(FIGHT.size())
		due.fill(3.0)
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 9000:
			var t := (Time.get_ticks_msec() - t0) / 1000.0
			for k in FIGHT.size():
				if t > due[k]:
					due[k] = t + FIGHT[k][2]
					_audio.cue(FIGHT[k][0], Vector2(20.0 + 19.0 * k, 70.0), FIGHT[k][1])
			await process_frame
			out.append_array(tape.get_buffer(tape.get_frames_available()))
	var bytes := PackedByteArray()
	bytes.resize(out.size() * 4)
	for i in out.size():
		bytes.encode_s16(i * 4, int(clampf(out[i].x, -1.0, 1.0) * 32767.0))
		bytes.encode_s16(i * 4 + 2, int(clampf(out[i].y, -1.0, 1.0) * 32767.0))
	Lib.save(path, bytes, 2, int(AudioServer.get_mix_rate()))
