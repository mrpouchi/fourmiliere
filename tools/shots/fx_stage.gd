extends RefCounted
## A real run on a real floor for effect pictures: the room, the actors and the effects, driven by
## hand. Used by fx.gd (strips), fx_fight.gd (a busy fight) and fx_cost.gd (timings).
const Mats := preload("res://src/kit/mats.gd")
const Pal := preload("res://src/kit/pal.gd")
const Run := preload("res://src/sim/run.gd")
const Encounters := preload("res://src/sim/encounters.gd")
const RoomView := preload("res://src/view/room_view.gd")
const Actors := preload("res://src/view/actors.gd")
const Fx := preload("res://src/view/fx.gd")
const STEP := 1.0 / 60.0
const OPEN := [".................", ".M.............M.", ".................", ".................", ".................", ".................", ".................", ".M.............M.", "................."]

var run: Run
var fx: Fx
var actors: Actors
var room_view: RoomView
var hush := false


func _init(root: Node3D, floor_n: int, char_id := "cracheuse", grid: Array = OPEN) -> void:
	run = Run.new(char_id, 7, {}, Callable())
	run.floor_n = floor_n
	run.room.floor_n = floor_n
	run.room.type = "normal"
	run.room.lay_out(grid)
	run.room.cleared = false
	run.queen.pos = Vector2(120, 80)
	run.queen.dir = 0.0
	run.queen.hp = 6
	Mats.set_mood(floor_n, Pal.FLOORS[floor_n])
	Mats.set_fog(24.0, 38.0)
	room_view = RoomView.new()
	actors = Actors.new()
	fx = Fx.new()
	for n: Node3D in [room_view, actors, fx]:
		root.add_child(n)
	room_view.build(run.room, run)
	run.cue.connect(say)
	actors.capture(run)
	actors.snap()


func say(cue_name: StringName, at: Vector2, data: Dictionary) -> void:
	if hush:
		return
	if cue_name == &"death":
		return
	actors.cue(cue_name, at, data, run)
	room_view.cue(cue_name, at, data)
	fx.cue(cue_name, at, data)


func spawn(kind: String, at: Vector2) -> Object:
	var e := Encounters.spawn(run, kind, at, 0.0)
	e.champ = false
	return e


## One frame: the rules move when [param play], then everything is drawn.
func frame(play: bool) -> void:
	if play:
		run.step(STEP)
	else:
		run.t += STEP
	actors.capture(run)
	actors.update(run, STEP, 1.0)
	room_view.update(run, STEP)
	fx.update(run, STEP, 1.0)
	var q := run.queen.pos / 16.0
	Mats.set_lights([[Vector3(q.x, 1.1, q.y + 0.2), 4.2, Color("#ffe2b0"), 0.55]] + fx.lights() + room_view.lights())


## Frames [param at] (tiles) at the exact scale of the game, in a picture [param tall] pixels high.
static func look(st: Object, at: Vector2, tall: float, near := 1.0) -> void:
	var p := Vector3(at.x, 0.0, at.y)
	var back := Vector3(0, 15.6, 13.28) / near
	st.look(p + back, p, rad_to_deg(2.0 * atan(tan(deg_to_rad(14.5)) * tall / 648.0)))


static func options(defaults: Dictionary) -> Dictionary:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		defaults[kv[0]] = kv[1] if kv.size() > 1 else "1"
	return defaults
