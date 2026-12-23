extends RefCounted
## The one line of advice under the room: what is worth telling a player right now.

const World := preload("res://src/sim/world.gd")
const Config := World.Config
const Content := World.Content


## Shows the hint [param key] for a while.
static func show(w: World, key: StringName) -> void:
	w.hint_left[key] = Config.v(StringName("hint_time_" + key))


## Shows the hint [param key] the first time only.
static func show_once(w: World, key: StringName) -> void:
	if not w.hint_done.has(key):
		w.hint_done[key] = true
		show(w, key)


## Lets the hints on screen fade out.
static func tick(w: World, dt: float) -> void:
	for key in w.hint_left:
		w.hint_left[key] = maxf(0.0, w.hint_left[key] - dt)


## The line to show, or "" when there is nothing to say.
static func text(w: World) -> String:
	if w.boss != null:
		return ""
	var swarm := w.gifted("swarm")
	if not w.hint_done.has(&"aimed") and not w.enemies.is_empty():
		return Content.HINTS.aim_swarm if swarm else Content.HINTS.aim
	for key: StringName in [&"dash", &"key", &"full", &"poor", &"heart"]:
		if w.hint_left.get(key, 0.0) > 0.0:
			return Content.HINTS[key]
	if swarm and not w.hint_done.has(&"laid") and w.food >= w.lay_cost() and w.workers.size() < w.worker_cap():
		return Content.HINTS.lay % w.lay_cost()
	if w.wall_up() and w.queen.pos.distance_to(w.wall.pos) < Config.v(&"hint_wall_near"):
		return Content.HINTS.wall
	return ""
