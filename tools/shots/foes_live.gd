extends RefCounted
## The enemies driven by the real simulation: a real run, room and actors, without
## effects or interface. The heroine circles, shoots and never dies; what is killed comes back.
## Options: --floor=1..3   --kinds=wasp,worm   --champ (champions only)   --calm (she does not shoot)
##          --kill=200 (everything is killed at that step, by the rules of the game)
const Run := preload("res://src/sim/run.gd")
const Damage := preload("res://src/sim/damage.gd")
const Encounters := preload("res://src/sim/encounters.gd")
const Mats := preload("res://src/kit/mats.gd")
const Pal := preload("res://src/kit/pal.gd")
const Actors := preload("res://src/view/actors.gd")
const RoomView := preload("res://src/view/room_view.gd")

const KINDS := ["termite", "nasute", "beetle", "spider", "wasp", "gnat", "worm", "roller"]
const STEP := 1.0 / 60.0
const SMALL_ROOM := ["", "", "...#.............", "", "............#....", "", "", "", ""]

var run: Run
var actors: Actors
var room_view: RoomView
var calm := false
var kill_at := -1
var kinds: Array = KINDS
var floor_n := 1
var _seen := {}      # "kind state" -> true, printed when the pictures are done
var _killed := {}


func build(root: Node3D, studio) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--floor="):
			floor_n = int(a.substr(8))
		elif a.begins_with("--kinds="):
			kinds = Array(a.substr(8).split(","))
		elif a == "--champ":
			Run.Config.override(&"champion_chance", 1.0)
		elif a == "--calm":
			calm = true
		elif a.begins_with("--kill="):
			kill_at = int(a.substr(7))
	run = Run.new("cracheuse", 5, {}, Callable())
	if floor_n > 1:
		run._dig_floor(floor_n)
	run.room.lay_out(SMALL_ROOM.map(func(row: String) -> String: return row if row != "" else "................."))
	Mats.set_mood(run.floor_n, Pal.FLOORS[run.floor_n])
	Mats.set_fog(24.0, 38.0)
	studio.look(Vector3(8.5, 15.6, 18.0), Vector3(8.5, 0.0, 4.72), 29.0)
	room_view = RoomView.new()
	actors = Actors.new()
	for n: Node3D in [room_view, actors]:
		root.add_child(n)
	room_view.build(run.room, run)
	run.cue.connect(_on_cue)
	for i in kinds.size():
		_bring(kinds[i], i)
	actors.capture(run)
	actors.snap()


func _bring(kind: String, i: int) -> void:
	Encounters.spawn(run, kind, Vector2(50 + 170 * ((i * 3) % 8) / 7.0, 30 + 84 * (i % 3) / 2.0))


func _on_cue(what: StringName, at: Vector2, data: Dictionary) -> void:
	actors.cue(what, at, data, run)
	room_view.cue(what, at, data)
	if what == &"kill":
		_killed[data.enemy.kind] = _killed.get(data.enemy.kind, 0) + 1


func frame(i: int, _t: float) -> void:
	run.queen.hp = run.queen.max_hp
	run.input.move = Vector2.from_angle(run.t * 0.9)
	run.input.aim = not calm
	run.input.cursor = _nearest()
	if i == kill_at:
		for e in run.enemies.duplicate():
			Damage.kill(run, e)
	run.step(STEP)   # after the kills: the step buries the dead
	actors.capture(run)
	actors.update(run, STEP, 1.0)
	room_view.update(run, STEP)
	var list: Array = [[actors.queen_position(run) + Vector3(0, 1.1, 0.2), 4.2, Color("#ffe2b0"), 0.55]]
	list.append_array(room_view.lights())
	Mats.set_lights(list)
	for e in run.enemies:
		_seen["%s %s" % [e.kind, e.state]] = true
	if i % 150 == 149:
		_refill(i)
		print("saved states ", ", ".join(_seen.keys()), " | killed ", _killed)


func _nearest() -> Vector2:
	var best := run.queen.pos
	var near := INF
	for e in run.enemies:
		if e.exposed() and e.pos.distance_to(run.queen.pos) < near:
			near = e.pos.distance_to(run.queen.pos)
			best = e.pos
	return best


func _refill(i: int) -> void:
	for k in kinds.size():
		if not run.enemies.any(func(e) -> bool: return e.kind == kinds[k] and not e.dead):
			_bring(kinds[k], k + i)
