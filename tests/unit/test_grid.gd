extends "res://tests/support/suite.gd"
## Bodies against walls, rocks and doors.

const Grid := preload("res://src/sim/grid.gd")
const Actor := preload("res://src/sim/actors/actor.gd")


func _body(at: Vector2) -> Actor:
	var body := Actor.new()
	body.pos = at
	return body


## A room with one rock, tile (8, 4): 128..144 by 64..80.
func _with_a_rock() -> Room:
	var room := Room.new()
	room.lay_out([EMPTY, EMPTY, EMPTY, EMPTY, "........R........", EMPTY, EMPTY, EMPTY, EMPTY])
	return room


func test_a_body_stops_against_a_rock_and_touches_it() -> void:
	var room := _with_a_rock()
	var body := _body(Vector2(110, 72))
	var hit := false
	for i in 30:
		hit = Grid.slide(room, body, Vector2(1.5, 0), 5.0)
	check(hit, "it says so")
	between(body.pos.x, 122.6, 123.0, "edge of the body")
	same(body.pos.y, 72.0, "the other axis")


func test_a_body_slides_along_a_wall() -> void:
	var room := _with_a_rock()
	var body := _body(Vector2(20, 10))
	for i in 20:
		Grid.slide(room, body, Vector2(2, -2), 5.0)
	near(body.pos.x, 60.0, "along the wall")
	between(body.pos.y, 5.0, 5.3, "against it")


func test_a_corner_blocks_a_square_body() -> void:
	var room := _with_a_rock()
	check(Grid.blocked(room, Vector2(124, 60), 5.0), "corner to corner")
	check(not Grid.blocked(room, Vector2(122, 58), 5.0), "just outside")


func test_even_the_fastest_body_never_crosses_a_rock_or_a_wall() -> void:
	var fastest := Config.v(&"dash_speed") * STEP
	check(fastest < Grid.TILE, "a step is shorter than a tile")
	var room := _with_a_rock()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 300:
		var body := _body(Vector2(100, 72))
		var way := Vector2.from_angle(rng.randf() * TAU)
		for k in 60:
			if Grid.slide(room, body, way * fastest, 5.0):
				way = Vector2.from_angle(rng.randf() * TAU)
			check(not Grid.blocked(room, body.pos, 5.0), "free at %s" % body.pos)
			if not problems.is_empty():
				return


func test_doors_block_until_the_room_is_clear() -> void:
	var room := _with_a_rock()
	room.doors = {"n": Room.new()}
	check(Grid.solid_at(room, Room.DOOR_AT.n), "closed")
	check(not room.door_open("n"), "closed for the queen")
	room.cleared = true
	check(not Grid.solid_at(room, Room.DOOR_AT.n), "open")
	check(room.door_open("n"), "open for the queen")
	check(Grid.solid_at(room, Room.DOOR_AT.s), "no door on the other side")
	check(not room.door_open("s"), "nothing to open there")


func test_mushrooms_do_not_block() -> void:
	var room := Room.new()
	room.lay_out(Content.TEMPLATES[0])
	same(room.grid[1][1], "M", "a mushroom")
	check(not Grid.solid_at(room, Grid.tile_centre(1, 1)), "walk through")


func test_nearest_free_spot() -> void:
	var room := _with_a_rock()
	same(Grid.nearest_free(room, Vector2(50, 50), 5.0), Vector2(50, 50), "already free")
	var spot := Grid.nearest_free(room, Vector2(136, 66), 5.0)
	same(spot, Vector2(136, 56), "just above the rock")


func test_inside() -> void:
	same(Grid.inside(Vector2(-50, 500), 6.0), Vector2(6, 138), "kept in the room")
