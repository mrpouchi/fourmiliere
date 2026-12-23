extends "res://tests/support/suite.gd"
## Every floor can be played from end to end, whatever the seed.

const FloorPlan := preload("res://src/sim/floor_plan.gd")
const SEEDS := 2000
const ALWAYS := ["start", "boss", "treasure", "shop", "challenge", "curse", "secret"]


func test_first_floor_on_2000_seeds() -> void:
	_sweep(1)


func test_second_floor_on_2000_seeds() -> void:
	_sweep(2)


func test_third_floor_on_2000_seeds() -> void:
	_sweep(3)


func test_when_chance_gives_nothing_a_plan_drawn_by_hand_takes_over() -> void:
	Config.override(&"plan_skip_chance", 2.0)  # no room is ever added to the first one
	var rooms := FloorPlan.generate(_rng(1), 1)
	_inspect(rooms, 1, Config.n(&"rooms_floor1"), "fallback")
	_let_go(rooms)


func test_the_plan_drawn_by_hand_works_at_every_size() -> void:
	for floor_n in [1, 2, 3]:
		for count in range(9, 19):
			for run_seed in 5:
				var rooms := FloorPlan._arrange(_rng(run_seed), FloorPlan.BY_HAND.slice(0, count), floor_n)
				_inspect(rooms, floor_n, count, "by hand, floor %d, %d rooms" % [floor_n, count])
				_let_go(rooms)


func test_a_silly_number_of_rooms_is_brought_back_in_range() -> void:
	for asked: float in [0.0, 500.0]:
		Config.override(&"rooms_floor1", asked)
		var rooms := FloorPlan.generate(_rng(1), 1)
		_inspect(rooms, 1, clampi(int(asked), 9, 18), "asked %s" % asked)
		_let_go(rooms)


func test_both_bosses_of_a_floor_come_up() -> void:
	for floor_n in [1, 2]:
		var met := {}
		for i in 60:
			var rooms := FloorPlan.generate(_rng(i), floor_n)
			met[rooms.filter(func(r: Room) -> bool: return r.type == "boss")[0].boss_kind] = true
			_let_go(rooms)
		same(met.size(), 2, "bosses met on floor %d" % floor_n)


func _rng(run_seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = run_seed
	return rng


func _let_go(rooms: Array[Room]) -> void:
	for r in rooms:
		r.release()


func _sweep(floor_n: int) -> void:
	var count := Config.n(StringName("rooms_floor%d" % floor_n))
	for i in SEEDS:
		var rooms := FloorPlan.generate(_rng(i), floor_n)
		_inspect(rooms, floor_n, count, "floor %d seed %d" % [floor_n, i])
		_let_go(rooms)
		if not problems.is_empty():
			return


func _inspect(rooms: Array[Room], floor_n: int, count: int, where: String) -> void:
	same(rooms.size(), count + 1, where + ": rooms, the secret one included")
	var by_type := {}
	var cells := {}
	var ids := {}
	for r in rooms:
		by_type.get_or_add(r.type, []).append(r)
		cells[Vector2i(r.gx, r.gy)] = r
		ids[r.id] = true
	same(cells.size(), rooms.size(), where + ": one room per cell")
	same(ids.size(), rooms.size(), where + ": one id per room")
	for type: String in ALWAYS:
		same(by_type.get(type, []).size(), 1, "%s: rooms of type %s" % [where, type])
	if not problems.is_empty():
		return
	same(rooms[0].type, "start", where + ": the first room")
	_inspect_doors(rooms, cells, where)
	_inspect_secret(by_type.secret[0], cells, where)
	same(_reached(rooms[0]).size(), count, where + ": rooms within reach")
	var doors := 0
	for r in rooms:
		doors += r.doors.size() if r.type != "secret" else 0
	same(doors, 2 * (count - 1), where + ": one way only between two rooms")
	var lair: Room = by_type.boss[0]
	check(lair.boss_kind in Content.FLOOR_BOSSES[floor_n], where + ": boss " + lair.boss_kind)
	check(lair.depth >= Config.n(&"plan_boss_depth"), "%s: boss at %d rooms" % [where, lair.depth])
	for type: String in ["boss", "treasure", "shop", "challenge", "curse"]:
		same(by_type[type][0].doors.size(), 1, "%s: %s is a dead end" % [where, type])


func _inspect_doors(rooms: Array[Room], cells: Dictionary, where: String) -> void:
	for r in rooms:
		if r.type == "secret":
			continue
		for dir: String in Room.STEP:
			var next: Room = cells.get(Vector2i(r.gx, r.gy) + Room.STEP[dir])
			var linked := next != null and next.type != "secret"
			same(r.doors.get(dir), next if linked else null, "%s: door %s of room %d" % [where, dir, r.id])
			if linked:
				same(next.doors[Room.OPPOSITE[dir]], r, "%s: the way back" % where)


func _inspect_secret(secret: Room, cells: Dictionary, where: String) -> void:
	same(secret.doors.size(), 1, where + ": the secret room has one way out")
	var dir: String = secret.doors.keys()[0]
	var host: Room = secret.doors[dir]
	same(host.type, "normal", where + ": it hides behind a normal room")
	same(cells[Vector2i(secret.gx, secret.gy) + Room.STEP[dir]], host, where + ": right behind it")
	same(host.secret_dir, Room.OPPOSITE[dir], where + ": the cracked wall faces it")
	same(host.secret_room, secret, where + ": the host knows it")
	check(not host.doors.has(host.secret_dir), where + ": the cracked wall is not on a door")
	var most := 0
	for x in FloorPlan.SPAN:
		for y in FloorPlan.SPAN:
			var cell := Vector2i(x, y)
			if cell == Vector2i(secret.gx, secret.gy) or not cells.has(cell):
				most = maxi(most, _normal_rooms_around(cell, cells))
	same(_normal_rooms_around(Vector2i(secret.gx, secret.gy), cells), most, where + ": as surrounded as can be")
	check(secret.hidden and not secret.seen, where + ": it is not on the map")


func _normal_rooms_around(cell: Vector2i, cells: Dictionary) -> int:
	var n := 0
	for step: Vector2i in Room.STEP.values():
		if cells.has(cell + step) and cells[cell + step].type == "normal":
			n += 1
	return n


func _reached(start: Room) -> Dictionary:
	var seen := {start: true}
	var queue: Array[Room] = [start]
	while not queue.is_empty():
		for next: Room in queue.pop_back().doors.values():
			if not seen.has(next):
				seen[next] = true
				queue.append(next)
	return seen
