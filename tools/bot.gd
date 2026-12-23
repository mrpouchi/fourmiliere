extends RefCounted
## A plain player for tests and pictures: shoots what is near, keeps its distance, sidesteps shots,
## walks to rewards, then to the next unexplored door.

const DOOR := {"n": Vector2(136, -14), "s": Vector2(136, 158), "w": Vector2(-14, 72), "e": Vector2(286, 72)}
const SAFE := 62.0

var _came := ""
var _stuck := 0.0
var _last := Vector2.ZERO
var _turn := 1.0


## Fills [param input] for one step of [param run].
func drive(run, input) -> void:
	var q: Vector2 = run.queen.pos
	input.move = Vector2.ZERO
	input.aim = false
	input.dash = false
	input.lay = run.t > 1.0 and fmod(run.t, 1.5) < 0.02
	input.active = false
	var foe = null
	var near := 1e9
	for e in run.enemies:
		if not e.dead and not e.under and e.pos.distance_to(q) < near:
			near = e.pos.distance_to(q)
			foe = e
	if foe != null:
		input.aim = true
		input.cursor = foe.pos
		input.active = run.enemies.size() > 2
		var away: Vector2 = (q - foe.pos).normalized()
		var side := away.orthogonal() * _turn
		input.move = side + away * clampf((SAFE - near) / 30.0, -0.7, 1.4)
		input.dash = near < 20.0
		if not _sees(run.room, q, foe.pos):
			input.move = _around(run.room, q, foe.pos)
	elif not run.enemies.is_empty():
		input.move = Vector2(sin(run.t), cos(run.t * 0.8))
	else:
		input.move = _travel(run, q)
	for s in run.eshots:
		var d: Vector2 = q - s.pos
		if d.length() < 34.0 and s.vel.dot(d) > 0.0:
			var side: Vector2 = s.vel.orthogonal().normalized()
			input.move += side * (1.6 if side.dot(d) > 0.0 else -1.6)
	input.move += Vector2(136 - q.x, 72 - q.y) * 0.004
	input.move = input.move.limit_length(1.0)
	if q.distance_to(_last) < 0.2 and input.move.length() > 0.1:
		_stuck += 1.0
		if _stuck > 20.0:
			_turn = -_turn
			_stuck = 0.0
			input.dash = true
	else:
		_stuck = 0.0
	_last = q


func _travel(run, q: Vector2) -> Vector2:
	var goal := _goal(run, q)
	return _around(run.room, q, goal) if goal != Vector2.INF else Vector2.ZERO


## Direction of the next tile on the shortest walk to [param goal], rocks avoided.
func _around(room, q: Vector2, goal: Vector2) -> Vector2:
	var here := Vector2i((q / 16.0).floor())
	var there := Vector2i((goal / 16.0).floor())
	if here == there:
		return goal - q
	var from := {there: there}   # searched from the goal: the tile that finds us is our next step
	var queue: Array[Vector2i] = [there]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n := c + d
			if from.has(n) or n.x < -1 or n.y < -1 or n.x > 17 or n.y > 9:
				continue
			if n != here and room.solid_tile(n.x + 1, n.y + 1):
				continue
			from[n] = c
			if n == here:
				var off := (Vector2(here) + Vector2.ONE * 0.5) * 16.0 - q
				var along := Vector2(c - here)
				var side := off - along * off.dot(along)
				return (along + side * 0.5).normalized() if side.length() < 4.0 else side.normalized()
			queue.append(n)
	return goal - q


func _goal(run, q: Vector2) -> Vector2:
	for p in run.room.pedestals:
		if p.kind == "item":
			return p.pos
	if run.room.trapdoor:
		return Vector2(136, 96)
	var best := _next_door(run.room)
	return DOOR[best] if best != "" else Vector2.INF


## First door on the shortest way to an unvisited room; the boss comes last. Falls back to any open door.
func _next_door(room) -> String:
	var boss := ""
	var seen := {room: true}
	var queue: Array = []
	for d: String in room.doors:
		if room.door_open(d):
			queue.append([room.doors[d], d])
			seen[room.doors[d]] = true
	while not queue.is_empty():
		var step: Array = queue.pop_front()
		if step[0].type == "boss":
			boss = step[1]
			continue
		if not step[0].visited:
			return step[1]
		for d: String in step[0].doors:
			if not seen.has(step[0].doors[d]):
				seen[step[0].doors[d]] = true
				queue.append([step[0].doors[d], step[1]])
	return boss


func _sees(room, a: Vector2, b: Vector2) -> bool:
	var n := int(a.distance_to(b) / 4.0)
	for i in n:
		var t := Vector2i((a.lerp(b, float(i) / n) / 16.0).floor())
		if room.solid_tile(t.x + 1, t.y + 1):
			return false
	return true
