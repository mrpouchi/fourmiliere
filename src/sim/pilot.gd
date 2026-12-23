extends RefCounted
## What the player makes the queen do: aim, walk, dash and leave by a door.

const World := preload("res://src/sim/world.gd")
const Damage := preload("res://src/sim/damage.gd")
const Grid := preload("res://src/sim/grid.gd")
const Ground := preload("res://src/sim/ground.gd")
const Room := World.Room
const Enemy := World.Enemy
const Config := World.Config

const DEAD_ZONE := 0.01       # shorter moves are no move at all
const STILL := 1.0            # slower than this, the queen counts as standing


## While the aim button is held, targets the enemy nearest the cursor, or the cracked wall.
static func aim(w: World) -> void:
	if not w.input.aim:
		w.target = null
		return
	var at := w.input.cursor
	var best: Enemy = null
	var near := INF
	for e in w.enemies:
		if e.exposed() and e.gap(at) < near:
			near = e.gap(at)
			best = e
	if w.wall_up() and w.wall.gap(at) < minf(near, Config.v(&"secret_wall_aim_reach")):
		best = w.wall
	if best != null:
		w.hint_done[&"aimed"] = true
		if best != w.target:
			w.say(&"target", best.pos)
	w.target = best
	if w.input.clicked:
		w.say(&"click", at, {"ok": best != null})


## Moves the queen. Returns her intended velocity.
static func walk(w: World, dt: float) -> Vector2:
	var q := w.queen
	var vel := Vector2.ZERO
	if w.input.move.length() > DEAD_ZONE:
		vel = w.input.move.limit_length(1.0) * Config.v(&"queen_speed") * w.mods.speed_mul * Ground.grip(w)
		if w.traits.has("speed"):
			vel *= Config.v(w.traits.speed)
	if w.input.dash and q.dash_cd <= 0.0:
		_start_dash(w, vel.angle() if vel != Vector2.ZERO else q.dir)
	if q.dash_t > 0.0:
		q.dash_t = maxf(0.0, q.dash_t - dt)
		vel = Vector2.from_angle(q.dash_dir) * Config.v(&"dash_speed")
		if w.mods.dash_hurt:
			_tear(w)
	q.dash_cd = maxf(0.0, q.dash_cd - dt)
	q.inv = maxf(0.0, q.inv - dt)
	_line_up_with_door(w, vel, dt)
	var from := q.pos
	Grid.slide(w.room, q, vel * dt, q.r)
	q.speed = q.pos.distance_to(from) / dt
	if vel.length() > STILL:
		q.dir = vel.angle()
		q.walk += vel.length() * dt / Config.v(&"queen_stride")
	return vel


static func _start_dash(w: World, angle: float) -> void:
	var q := w.queen
	q.dash_t = Config.v(&"dash_time")
	q.dash_cd = q.dash_max
	q.dash_dir = angle
	q.dash_hit.clear()
	w.say(&"dash", q.pos, {"dir": angle})


## With the queen's mandibles, a dash tears each enemy it goes through, once.
static func _tear(w: World) -> void:
	for e in w.enemies:
		if e.exposed() and not e in w.queen.dash_hit and e.parts_in(w.queen.pos, Config.v(&"item_mandibles_reach")) > 0:
			w.queen.dash_hit.append(e)
			Damage.hurt_enemy(w, e, Config.v(&"item_mandibles_damage") * Config.v(&"acid_damage") * w.mods.dmg_mul, &"dash")


## Near an open door, slides the queen toward its middle so that she does not catch on the frame.
static func _line_up_with_door(w: World, vel: Vector2, dt: float) -> void:
	var q := w.queen
	for dir: String in w.room.doors:
		if not w.room.door_open(dir):
			continue
		var out := Vector2(Room.STEP[dir])
		var to: Vector2 = Room.DOOR_AT[dir] - q.pos
		var side := out.orthogonal()
		var off := to.dot(side)
		if vel.dot(out) > 0.0 and to.dot(out) < Config.v(&"queen_door_depth") and absf(off) < Config.v(&"queen_door_reach"):
			var pull := Config.v(&"queen_door_pull") * dt
			q.pos += side * clampf(off, -pull, pull)


## The side by which the queen has just left the room, or "".
static func exit_side(w: World) -> String:
	for dir: String in w.room.doors:
		var past: float = (w.queen.pos - Room.DOOR_AT[dir]).dot(Vector2(Room.STEP[dir]))
		if w.room.door_open(dir) and past > -Config.v(&"queen_exit_depth"):
			return dir
	return ""
