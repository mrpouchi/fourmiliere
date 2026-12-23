extends RefCounted
## Collisions with the walls and rocks of a room. Bodies are squares of half-width [code]rad[/code].

const Actor := preload("res://src/sim/actors/actor.gd")
const Room := preload("res://src/sim/room.gd")

const TILE := 16.0
const SIZE := Vector2(272, 144)
const FINEST := 0.25          # a blocked body creeps closer until steps get this short


## True when the point [param at] is inside something solid.
static func solid_at(room: Room, at: Vector2) -> bool:
	return room.solid_tile(floori(at.x / TILE) + 1, floori(at.y / TILE) + 1)


## True when a body at [param at] would overlap something solid.
static func blocked(room: Room, at: Vector2, rad: float) -> bool:
	return solid_at(room, Vector2(at.x - rad, at.y - rad)) or solid_at(room, Vector2(at.x + rad, at.y - rad)) \
			or solid_at(room, Vector2(at.x - rad, at.y + rad)) or solid_at(room, Vector2(at.x + rad, at.y + rad))


## Moves [param body] by [param delta], one axis after the other so that it slides along walls.
## Returns true when something stopped it.
static func slide(room: Room, body: Actor, delta: Vector2, rad: float) -> bool:
	var hit := false
	for axis in 2:
		if delta[axis] == 0.0:
			continue
		var to := body.pos
		to[axis] += delta[axis]
		if blocked(room, to, rad):
			hit = true
			_creep(room, body, axis, delta[axis], rad)
		else:
			body.pos = to
	return hit


static func _creep(room: Room, body: Actor, axis: int, delta: float, rad: float) -> void:
	var left := absf(delta)
	while left > FINEST:
		left *= 0.5
		var to := body.pos
		to[axis] += signf(delta) * left
		if not blocked(room, to, rad):
			body.pos = to


## [param at] kept at least [param inset] away from the room's edges.
static func inside(at: Vector2, inset: float) -> Vector2:
	return at.clamp(Vector2(inset, inset), SIZE - Vector2(inset, inset))


## Centre of the room tile ([param x], [param y]), both counted from 0.
static func tile_centre(x: int, y: int) -> Vector2:
	return Vector2(x * TILE + TILE * 0.5, y * TILE + TILE * 0.5)


## [param at] itself when a body of half-width [param rad] fits there, else the nearest tile centre
## where one does.
static func nearest_free(room: Room, at: Vector2, rad: float) -> Vector2:
	if not blocked(room, at, rad):
		return at
	var best := Room.CENTRE
	var near := INF
	for y in Room.ROWS:
		for x in Room.COLS:
			var p := tile_centre(x, y)
			if p.distance_squared_to(at) < near and not blocked(room, p, rad):
				near = p.distance_squared_to(at)
				best = p
	return best
