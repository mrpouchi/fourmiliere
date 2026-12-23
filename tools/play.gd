extends SceneTree
## Drives the real game for pictures and measurements; see tools/play.sh for the options.

const Bot := preload("res://tools/bot.gd")

var opt := {"mode": "play", "char": "cracheuse", "seed": "7", "at": "60", "prefix": "/tmp/play"}
var main: Node
var bot := Bot.new()
var _worst := 0.0
var _sum := 0.0
var _count := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var i := a.find("=")
		if i > 0:
			opt[a.substr(2, i - 2)] = a.substr(i + 1)
		else:
			opt[a.trim_prefix("--")] = "1"
	await process_frame
	main = load("res://src/main.tscn").instantiate()
	main.save_path = "user://play_tool_save.json"
	root.add_child(main)
	while main.mode == 0:
		await process_frame
	match opt.mode:
		"title":
			pass
		"choose":
			main.char_index = maxi(0, main.Content.CHAR_IDS.find(opt.char))
			main._choose()
		_:
			_play()
	var stops := Array(opt.at.split(",")).map(func(x: String) -> int: return int(x))
	for f in range(1, stops.max() + 1):
		var t0 := Time.get_ticks_usec()
		await process_frame
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		if f > 20:
			_worst = maxf(_worst, ms)
			_sum += ms
			_count += 1
		if opt.has("god") and main.run != null:
			main.run.queen.hp = main.run.queen.max_hp
		if f in stops:
			await RenderingServer.frame_post_draw
			var path := "%s-%d.png" % [opt.prefix, f]
			root.get_texture().get_image().save_png(path)
			print("saved ", path)
	if _count > 0:
		print("frames %d, average %.2f ms, worst %.2f ms, draw calls %d, triangles %d" % [_count, _sum / _count, _worst,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	quit()


func _play() -> void:
	main.start_run(opt.char, int(opt.seed))
	var run = main.run
	if opt.has("floor"):
		run._dig_floor(int(opt.floor))
	if opt.has("items"):
		for id: String in opt.items.split(","):
			load("res://src/sim/items.gd").grant(run, id)
	if opt.has("boss"):
		_enter(run, "boss", opt.boss)
	elif opt.has("room"):
		_enter(run, opt.room, "")
	if not opt.has("idle"):
		main.autopilot = bot.drive
	else:
		main.autopilot = func(_r, _i) -> void: pass
	match opt.mode:
		"pause":
			await create_timer(1.0).timeout
			main._pause()
		"results":
			run.won = opt.has("won")
			run.over = true


func _enter(run, type: String, boss: String) -> void:
	for r in run.rooms:
		if r.type == type:
			if boss != "":
				r.boss_kind = boss
			var side: String = r.doors.keys()[0]
			load("res://src/sim/rooms.gd").enter(run, r, side)
			main.stage.begin(run)
			main._music()
			return
	push_error("no room of type " + type)
