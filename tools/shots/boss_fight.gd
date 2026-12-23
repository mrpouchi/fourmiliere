extends SceneTree
## Watches one boss in the real simulation with the real actors, room and effects, but no interface,
## title scene or sound, so it runs even while those are being rebuilt. Run:
##   godot --path . -s res://tools/shots/boss_fight.gd -- --kind=rhino --floor=1 --at=40,200 --prefix=/abs/name
## A bot plays the queen, who is kept alive. --kill=N strikes the boss dead at step N.

const Run := preload("res://src/sim/run.gd")
const Rooms := preload("res://src/sim/rooms.gd")
const Actors := preload("res://src/view/actors.gd")
const RoomView := preload("res://src/view/room_view.gd")
const Fx := preload("res://src/view/fx.gd")
const Mats := preload("res://src/kit/mats.gd")
const Pal := preload("res://src/kit/pal.gd")
const Bot := preload("res://tools/bot.gd")
const Cfg := preload("res://src/sim/config.gd")
const Damage := preload("res://src/sim/damage.gd")
const STEP := 1.0 / 60.0
## The camera of stage.gd, copied because loading that file loads the title scene too.
const CAM_POS := Vector3(8.5, 15.6, 18.0)
const CAM_AT := Vector3(8.5, 0.0, 4.72)
const CAM_FOV := 29.0

var opt := {"kind": "rhino", "floor": "1", "at": "60", "prefix": "/tmp/boss", "kill": "-1"}
var run: Run
var actors := Actors.new()
var room_view := RoomView.new()
var fx := Fx.new()


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var i := a.find("=")
		if i > 0:
			opt[a.substr(2, i - 2)] = a.substr(i + 1)
	Cfg.load_config()
	run = Run.new("cracheuse", 7, {}, func() -> void: pass)
	run._dig_floor(int(opt.floor))
	run.cue.connect(_on_cue)
	for n: Node3D in [room_view, actors, fx]:
		root.add_child(n)
	var cam := Camera3D.new()
	cam.fov = CAM_FOV
	root.add_child(cam)
	cam.look_at_from_position(CAM_POS, CAM_AT)
	await process_frame
	_enter()
	await _fight()
	quit()


func _enter() -> void:
	for r in run.rooms:
		if r.type == "boss":
			r.boss_kind = opt.kind
			Rooms.enter(run, r, r.doors.keys()[0])
			break
	Mats.set_mood(run.floor_n, Pal.FLOORS[run.floor_n])
	Mats.set_fog(24.0, 38.0)
	room_view.build(run.room, run)
	actors.capture(run)
	actors.snap()


func _on_cue(what: StringName, at: Vector2, data: Dictionary) -> void:
	actors.cue(what, at, data, run)
	room_view.cue(what, at, data)
	fx.cue(what, at, data)


func _draw_step() -> void:
	actors.capture(run)
	actors.update(run, STEP, 1.0)
	room_view.update(run, STEP)
	fx.update(run, STEP, 1.0)
	var lights: Array = [[actors.queen_position(run) + Vector3(0, 1.1, 0.2), 4.2, Color("#ffe2b0"), 0.55]]
	Mats.set_lights(lights + fx.lights() + room_view.lights())


func _fight() -> void:
	var bot := Bot.new()
	var stops := Array(opt.at.split(",")).map(func(x: String) -> int: return int(x))
	for f in range(1, stops.max() + 1):
		bot.drive(run, run.input)
		run.queen.hp = maxi(run.queen.hp, 6)
		if f == int(opt.kill) and run.boss != null:
			Damage.hurt_enemy(run, run.boss, run.boss.hp + 1.0, &"acid")
		run.step(STEP)
		_draw_step()
		await process_frame
		if f in stops:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s-%d.png" % [opt.prefix, f])
