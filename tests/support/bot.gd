extends RefCounted
## A patient, average player. It sees what a player sees and acts through the inputs only: keeps
## its distance, sidesteps what comes at it, clears the floor, shops, takes items, beats the boss
## and goes down. No randomness: the same run is always played the same way.
## Use: bot.play(run, run.input) before every step.

const Room := preload("res://src/sim/room.gd")

const THINK_EVERY := 6        # steps between two decisions: about a tenth of a second
const AHEAD := [0.1, 0.25, 0.45]
const TILE := 16.0
const SPEED := 80.0
const BODY := 5.0
const WALL := 1.5             # cost of being stopped by something solid
const DANGER := 25.0          # cost above which a dash is worth it
## Distance each ant likes to keep from her target.
const REACH := {"feu": 38.0, "legionnaire": 48.0, "tisserande": 75.0, "reine": 90.0}
const RING_NEAR := 12.0       # distance at which it dashes through a shock wave
const DULL := 360             # steps without a wound before it goes closer
const HIDDEN := 120.0         # how much farther a prey behind a rock feels
const KEPT_LIFE := 4          # half hearts below which it avoids the curse and buys hearts first
const LAST := ["challenge", "boss"]  # rooms it keeps for the end of a floor, in this order
const PATIENCE := 1500        # steps in a calm room before it tries a side step

var _tick := 0
var _move := Vector2.ZERO
var _dash := false
var _last := {}               # enemy id -> [position, tick]
var _calm := 0
var _dull := 0
var _life := 0.0
var _room: Variant = null


## Fills [param input] for the next step of [param run].
func play(run, input) -> void:
	_tick += 1
	if run.room != _room:
		_room = run.room
		_calm = 0
		_move = Vector2.ZERO
	input.lay = run.gifted("swarm") and run.food >= run.lay_cost() and run.workers.size() + run.hatching.size() < run.worker_cap()
	input.active = run.active != null and run.active.charge >= run.active.max and not run.enemies.is_empty()
	var prey = _prey(run)
	input.aim = prey != null
	if prey != null:
		input.cursor = prey.pos
	if _tick % THINK_EVERY == 0:
		_dash = false
		if run.enemies.is_empty():
			_move = _stroll(run)
		else:
			_calm = 0
			_move = _fight(run, prey)
		_remember(run)
	input.move = _move
	input.dash = _dash
	_dash = false


func _prey(run):
	var best = null
	var near := INF
	for e in run.enemies:
		if e.dead or e.under:
			continue
		var far: float = e.pos.distance_to(run.queen.pos) + (HIDDEN if run.gifted("acid") and _hidden(run.room, run.queen.pos, e.pos) else 0.0)
		if far < near:
			near = far
			best = e
	if best == null and run.room.secret_dir != "" and not run.room.secret_open and run.wall != null and run.queen.pos.distance_to(run.wall.pos) < 90.0:
		return run.wall
	return best


func _remember(run) -> void:
	for e in run.enemies:
		_last[e.id] = [e.pos, _tick]


func _velocity(e) -> Vector2:
	if not _last.has(e.id):
		return Vector2.ZERO
	var before: Array = _last[e.id]
	var steps: int = _tick - before[1]
	return (e.pos - before[0]) * 60.0 / steps if steps > 0 and steps < 30 else Vector2.ZERO


# ---- Fighting -----------------------------------------------------------------------------
func _fight(run, prey) -> Vector2:
	var best := Vector2.ZERO
	var least := INF
	var detour := Vector2.ZERO
	if prey == null and not run.enemies.is_empty():
		prey = run.enemies[0]  # everyone is underground: stay close to where one will come up
	if prey != null and (_bored(run) or _hidden(run.room, run.queen.pos, prey.pos)):
		detour = _toward(run, prey.pos)
		prey = null  # closing in matters more than the right distance
	for i in 17:  # 16 directions, and standing still
		var way := Vector2.ZERO if i == 16 else Vector2.from_angle(i * TAU / 16.0)
		var c := _cost(run, prey, way, SPEED) + (0.0 if way.is_equal_approx(_move) else 0.5) - way.dot(detour) * 6.0
		if c < least:
			least = c
			best = way
	if run.queen.dash_cd <= 0.0:
		for ring in run.waves:
			var far: float = run.queen.pos.distance_to(ring.pos) - ring.r
			if far > 0.0 and far < RING_NEAR:
				_dash = true  # a wave is crossed, not outrun
				return run.queen.pos.direction_to(ring.pos)
	if least > DANGER and run.queen.dash_cd <= 0.0:
		for i in 16:
			var way := Vector2.from_angle(i * TAU / 16.0)
			var c := _cost(run, prey, way, SPEED * 2.0) + 8.0
			if c < least:
				least = c
				best = way
				_dash = true
	return best


func _cost(run, prey, way: Vector2, speed: float) -> float:
	var total := 0.0
	var at: Vector2 = run.queen.pos
	for ahead: float in AHEAD:
		var to: Vector2 = run.queen.pos + way * speed * ahead
		if _solid(run.room, to):
			total += WALL
		else:
			at = to
		for e in run.enemies:
			if not e.dead:
				total += _press(at.distance_to(e.pos + _velocity(e) * ahead), e.r + BODY + 12.0, 0.25)
				if e.kind == "centi":
					for s in e.segs:
						total += _press(at.distance_to(s.pos), 22.0, 0.25)
		for s in run.eshots:
			total += _press(at.distance_to(s.pos + s.vel * ahead), 14.0, 0.5)
		for ring in run.waves:
			total += _press(absf(at.distance_to(ring.pos) - ring.r - 95.0 * ahead), 9.0, 0.5)
		for trap in run.room.traps:
			if trap.kind == "spike":
				total += _press(at.distance_to(trap.pos), 13.0, 1.0)
	if prey != null:
		total += absf(at.distance_to(prey.pos) - REACH.get(run.char_id, 85.0)) * 0.06
	return total + at.distance_to(Room.CENTRE) * 0.02


## True when nothing has lost any life for a while: the shots do not land from here.
func _bored(run) -> bool:
	var life := 0.0
	for e in run.enemies:
		life += e.hp
	if not is_equal_approx(life, _life):
		_life = life
		_dull = 0
	_dull += THINK_EVERY
	return _dull % (DULL * 2) > DULL


## True when a rock stands between two points.
func _hidden(room, from: Vector2, to: Vector2) -> bool:
	var n := ceili(from.distance_to(to) / 6.0)
	for i in n:
		var p := from.lerp(to, float(i) / n).clamp(Vector2.ONE, Vector2(271, 143))
		if room.solid_tile(floori(p.x / TILE) + 1, floori(p.y / TILE) + 1):
			return true
	return false


static func _press(far: float, room_for: float, weight: float) -> float:
	return (room_for - far) * (room_for - far) * weight if far < room_for else 0.0


func _solid(room, at: Vector2) -> bool:
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var p := at + corner * BODY
		if p.x < 0.0 or p.y < 0.0 or p.x > 272.0 or p.y > 144.0:
			return true
		if room.solid_tile(floori(p.x / TILE) + 1, floori(p.y / TILE) + 1):
			return true
	return false


# ---- Between fights -----------------------------------------------------------------------
## Where to walk when nobody is left: loot, then the next room.
func _stroll(run) -> Vector2:
	_calm += THINK_EVERY
	if not run.room.cleared:
		return Vector2.ZERO
	if _calm % PATIENCE > PATIENCE - 60:
		return Vector2.from_angle(_calm * 0.7)
	for p in run.room.pickups:  # loot comes to the queen by itself
		if p.kind != "heart" or run.queen.hp < run.queen.max_hp:
			return Vector2.ZERO if _calm < 600 else _leave(run)
	for p in run.room.pedestals:
		if not p.sold and _wants(run, p):
			return _toward(run, p.pos)
	for c in run.room.chests:
		if not c.open and run.keys > 0:
			return _toward(run, c.pos)
	if run.wall != null and not run.wall.done and _calm < 900:
		return _toward(run, _in_front_of(run.wall.pos))
	return _leave(run)


static func _in_front_of(wall: Vector2) -> Vector2:
	return wall.clamp(Vector2(24, 24), Vector2(248, 120))


func _wants(run, p: Dictionary) -> bool:
	if p.kind == "item":
		return true
	if run.food < p.price:
		return false
	if p.what == "heart":
		return run.queen.hp < run.queen.max_hp
	return p.what != "key" or run.food > p.price + 6


func _leave(run) -> Vector2:
	if run.room.trapdoor and _next_door(run, LAST.slice(1)) == "":
		if run.queen.pos.distance_to(Room.TRAPDOOR_AT) < 9.0:
			return Vector2(1, 0)  # it opened under her feet: step off, then back on
		return _toward(run, Room.TRAPDOOR_AT)
	var dir := ""
	for i in 3:
		dir = _next_door(run, LAST.slice(i))
		if dir != "":
			break
	if dir == "":
		return _toward(run, Room.TRAPDOOR_AT)
	var door: Vector2 = Room.DOOR_AT[dir]
	var way := Vector2(Room.STEP[dir])
	var before := door - way * 20.0
	if run.queen.pos.distance_to(before) < 12.0 or (run.queen.pos - before).dot(way) > 0.0 and absf((run.queen.pos - before).dot(way.orthogonal())) < 10.0:
		return (door + way * 8.0 - run.queen.pos).normalized()
	return _toward(run, before)


## The door to take toward the nearest room worth visiting, rooms of the types [param later] left out.
func _next_door(run, later: Array) -> String:
	var first := {}
	var queue: Array = []
	var seen := {run.room.id: true}
	for dir: String in run.room.doors:
		first[run.room.doors[dir].id] = dir
		queue.append(run.room.doors[dir])
		seen[run.room.doors[dir].id] = true
	while not queue.is_empty():
		var r = queue.pop_front()
		if _worth_it(run, r) and not r.type in later:
			return first[r.id]
		if not r.cleared or not r.visited:
			continue
		for next in r.doors.values():
			if not seen.has(next.id):
				seen[next.id] = true
				first[next.id] = first[r.id]
				queue.append(next)
	return ""


func _worth_it(run, r) -> bool:
	if r.type == "boss":
		return not r.cleared or r.trapdoor
	return not r.visited and (r.type != "curse" or run.queen.hp > KEPT_LIFE)


## The first step of the shortest way to [param goal] around rocks and spikes.
func _toward(run, goal: Vector2) -> Vector2:
	var from := Vector2i((run.queen.pos / TILE).floor()).clamp(Vector2i.ZERO, Vector2i(16, 8))
	var to := Vector2i((goal / TILE).floor()).clamp(Vector2i.ZERO, Vector2i(16, 8))
	if from == to:
		return (goal - run.queen.pos).normalized()
	var spikes := {}
	for trap in run.room.traps:
		if trap.kind == "spike":
			spikes[Vector2i((trap.pos / TILE).floor())] = true
	var steps := {to: 0}
	var queue: Array[Vector2i] = [to]
	while not queue.is_empty() and not steps.has(from):
		var cell: Vector2i = queue.pop_front()
		for step: Vector2i in Room.STEP.values():
			var next := cell + step
			if steps.has(next) or next.x < 0 or next.y < 0 or next.x > 16 or next.y > 8:
				continue
			if run.room.solid_tile(next.x + 1, next.y + 1) or spikes.has(next) and next != from:
				continue
			steps[next] = steps[cell] + 1
			queue.append(next)
	var best := to
	var least := 999
	for step: Vector2i in Room.STEP.values():
		var n: int = steps.get(from + step, 999)
		if n < least:
			least = n
			best = from + step
	return (Vector2(best) * TILE + Vector2(8, 8) - run.queen.pos).normalized()
