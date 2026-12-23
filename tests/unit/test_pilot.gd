extends "res://tests/support/suite.gd"
## Walking, dashing, aiming and leaving a room.

const Items := preload("res://src/sim/items.gd")


func test_walking_speed() -> void:
	var speeds := {"cracheuse": 80.0, "legionnaire": 70.4}
	for ant: String in speeds:
		var run := arena(ant)
		run.input.move = Vector2.RIGHT
		seconds(run, 1.0)
		near(run.queen.pos.x, 136.0 + speeds[ant], ant, 0.1)
		near(run.queen.speed, speeds[ant], ant + " speed", 0.01)


func test_a_long_stick_is_not_faster_and_a_half_one_is_slower() -> void:
	var run := arena()
	run.input.move = Vector2(3, 0)
	steps(run, 1)
	near(run.queen.speed, 80.0, "long", 0.01)
	run.input.move = Vector2(0.5, 0)
	steps(run, 1)
	near(run.queen.speed, 40.0, "half", 0.01)
	run.input.move = Vector2(1, 1)
	steps(run, 1)
	near(run.queen.speed, 80.0, "diagonal", 0.01)


func test_a_dash_goes_far_and_must_recover() -> void:
	var run := arena()
	run.input.move = Vector2.RIGHT
	run.input.dash = true
	steps(run, 1)
	check(run.queen.dash_t > 0.0, "it starts")
	same(run.input.dash, false, "the press is used up")
	run.input.move = Vector2.ZERO
	seconds(run, 0.3)
	near(run.queen.pos.x, 136.0 + 270.0 * 0.16, "distance", 4.6)
	run.input.dash = true
	var at := run.queen.pos
	seconds(run, 0.2)
	same(run.queen.pos, at, "not ready yet")
	seconds(run, 0.5)
	run.input.dash = true
	steps(run, 2)
	check(run.queen.pos != at, "ready again")
	heard_times(&"dash", 2)


func test_standing_still_a_dash_goes_where_she_looks() -> void:
	var run := arena()
	run.queen.dir = PI
	run.input.dash = true
	seconds(run, 0.2)
	check(run.queen.pos.x < 100.0, "to the left")
	near(heard_once_at_least(&"dash").dir, PI, "direction")


func test_aiming_takes_the_enemy_nearest_the_cursor() -> void:
	var run := arena()
	var a := dummy(run, Vector2(40, 40))
	var b := dummy(run, Vector2(200, 40))
	aim_at(run, Vector2(60, 40))
	steps(run, 1)
	same(run.target, a, "first")
	aim_at(run, Vector2(180, 40))
	steps(run, 1)
	same(run.target, b, "second")
	steps(run, 5)
	heard_times(&"target", 2, "once per new target")
	run.input.aim = false
	steps(run, 1)
	same(run.target, null, "button up")


func test_a_click_says_whether_it_found_someone() -> void:
	var run := arena()
	run.input.clicked = true
	aim_at(run, Vector2(40, 40))
	steps(run, 1)
	same(heard_once_at_least(&"click").ok, false, "empty room")
	dummy(run, Vector2(40, 40))
	run.input.clicked = true
	steps(run, 1)
	same(heard_once_at_least(&"click").ok, true, "an enemy")
	heard_times(&"click", 2)


func test_the_cracked_wall_can_be_aimed_at() -> void:
	var run := new_run()
	go_in(run, run.rooms[-1].doors.values()[0])
	run.enemies.clear()
	var dir := run.room.secret_dir
	run.queen.pos = Room.DOOR_AT[dir] - Vector2(Room.STEP[dir]) * 20.0
	aim_at(run, run.wall.pos)
	steps(run, 1)
	same(run.target, run.wall, "target")
	same(run.target.kind, "wall", "kind")
	check(wait_until(run, func() -> bool: return run.wall.done, 5.0), "eight jets break it")
	steps(run, 1)
	same(run.target, null, "nothing left to aim at")


func test_she_leaves_by_an_open_door_and_comes_in_by_the_opposite_one() -> void:
	var run := new_run()
	var from := run.room
	var dir: String = from.doors.keys()[0]
	var to: Room = from.doors[dir]
	run.queen.pos = Room.DOOR_AT[dir] - Vector2(Room.STEP[dir]) * 20.0
	run.input.move = Vector2(Room.STEP[dir])
	check(wait_until(run, func() -> bool: return run.trans != null, 2.0), "she goes through")
	same([run.trans.from, run.trans.to, run.trans.dir], [from, to, dir], "where")
	var began := run.t
	check(wait_until(run, func() -> bool: return run.trans == null, 2.0), "and comes in")
	near(run.t - began, 0.35, "time it takes", 0.02)
	same(run.room, to, "room")
	same(run.queen.pos, Room.ENTRY[Room.OPPOSITE[dir]], "place")
	check(to.visited and to.seen, "on the map")


func test_the_door_draws_her_to_its_middle() -> void:
	var run := new_run()
	var dir: String = run.room.doors.keys()[0]
	var way := Vector2(Room.STEP[dir])
	run.queen.pos = Room.DOOR_AT[dir] - way * 20.0 + way.orthogonal() * 10.0
	run.input.move = way
	check(wait_until(run, func() -> bool: return run.trans != null, 2.0), "she does not catch on the frame")


func test_doors_stay_shut_during_a_fight() -> void:
	var run := new_run()
	go_in(run, room_of(run, "normal"))
	protect(run)
	var dir: String = run.room.doors.keys()[0]
	run.queen.pos = Room.DOOR_AT[dir] - Vector2(Room.STEP[dir]) * 14.0
	run.input.move = Vector2(Room.STEP[dir])
	seconds(run, 1.0)
	same(run.trans, null, "no way out")


func test_wings_and_sugar_make_her_faster() -> void:
	var run := arena()
	Items.grant(run, "wings")
	Items.grant(run, "sucre")
	run.input.move = Vector2.RIGHT
	steps(run, 1)
	near(run.queen.speed, 80.0 * 1.15 * 1.2, "speed", 0.01)
