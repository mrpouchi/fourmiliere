extends RefCounted
## Draws the map of a floor: a tree of rooms on a 9 x 9 grid, where dead ends hold the boss and
## the special rooms, plus one secret room hidden behind a normal one. It cannot fail: when chance
## gives nothing usable after many tries, a plan drawn by hand takes over.

const Config := preload("res://src/sim/config.gd")
const Content := preload("res://src/sim/content.gd")
const Room := preload("res://src/sim/room.gd")

const SPAN := 9
const START := Vector2i(4, 4)
const TRIES := 300
const GROWTH := 400           # rooms offered to one plan before it is given up
const SPECIAL := ["shop", "challenge", "curse"]
## The plan drawn by hand: its first nine rooms are enough, the rest lengthen one arm.
const BY_HAND: Array[Vector2i] = [
	Vector2i(4, 4), Vector2i(3, 4), Vector2i(5, 4), Vector2i(4, 5), Vector2i(4, 3), Vector2i(4, 2), Vector2i(3, 2), Vector2i(5, 2), Vector2i(2, 2),
	Vector2i(6, 2), Vector2i(7, 2), Vector2i(8, 2), Vector2i(8, 1), Vector2i(8, 0), Vector2i(7, 0), Vector2i(6, 0), Vector2i(5, 0), Vector2i(4, 0),
]


## The rooms of floor [param floor_n], the start first and the secret room last, linked by their
## doors, each with its type and its depth. They are still empty: see furnish.gd.
static func generate(rng: RandomNumberGenerator, floor_n: int) -> Array[Room]:
	var count := clampi(Config.n(StringName("rooms_floor%d" % floor_n)), 9, BY_HAND.size())
	for i in TRIES:
		var cells := _grow(rng, count)
		if cells.size() == count:
			var rooms := _arrange(rng, cells, floor_n)
			if not rooms.is_empty():
				return rooms
	return _arrange(rng, BY_HAND.slice(0, count), floor_n)


## Grows a tree of [param count] cells from the middle: a new cell may touch only its parent.
static func _grow(rng: RandomNumberGenerator, count: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = [START]
	var queue: Array[Vector2i] = [START]
	for i in GROWTH:
		if cells.size() >= count:
			break
		var from: Vector2i = queue.pop_front() if not queue.is_empty() else cells[int(rng.randf() * cells.size())]
		var sides := ["n", "s", "w", "e"]
		_shuffle(rng, sides)
		for dir: String in sides:
			if cells.size() >= count:
				break
			var cell: Vector2i = from + Room.STEP[dir]
			if not Rect2i(0, 0, SPAN, SPAN).has_point(cell) or cell in cells or rng.randf() < Config.v(&"plan_skip_chance"):
				continue
			if _touching(cell, cells) == 1:
				cells.append(cell)
				queue.append(cell)
	return cells


static func _touching(cell: Vector2i, cells: Array[Vector2i]) -> int:
	var n := 0
	for dir: String in Room.STEP:
		if cell + Room.STEP[dir] in cells:
			n += 1
	return n


static func _shuffle(rng: RandomNumberGenerator, list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := int(rng.randf() * (i + 1))
		var kept: Variant = list[i]
		list[i] = list[j]
		list[j] = kept


## Turns cells into rooms and gives each its part. Returns nothing when the plan has too few dead
## ends or puts them in the wrong places.
static func _arrange(rng: RandomNumberGenerator, cells: Array[Vector2i], floor_n: int) -> Array[Room]:
	var depths := _depths(cells)
	var ends: Array = cells.filter(func(c: Vector2i) -> bool: return c != START and _touching(c, cells) == 1)
	if ends.size() < SPECIAL.size() + 2:
		return []
	ends.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return depths[a] > depths[b])
	var lair: Vector2i = ends.pop_front()
	var ideal := Config.n(&"plan_treasure_depth")
	ends.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return absi(depths[a] - ideal) < absi(depths[b] - ideal))
	if depths[lair] < Config.n(&"plan_boss_depth") or (floor_n == 1 and depths[ends[0]] > Config.n(&"plan_treasure_depth_max")):
		return []
	var rooms := _build(cells, depths, floor_n)
	var by_cell := {}
	for r in rooms:
		by_cell[Vector2i(r.gx, r.gy)] = r
	by_cell[START].type = "start"
	by_cell[lair].type = "boss"
	by_cell[lair].boss_kind = _draw_boss(rng, floor_n)
	by_cell[ends.pop_front()].type = "treasure"
	_shuffle(rng, ends)
	for i in SPECIAL.size():
		by_cell[ends[i]].type = SPECIAL[i]
	if not _hide_secret(rng, rooms, by_cell, floor_n):
		for r in rooms:
			r.release()
		return []
	for r in rooms:
		r.intro = floor_n == 1 and r.type == "normal" and r.depth == 1
	return rooms


static func _depths(cells: Array[Vector2i]) -> Dictionary:
	var depths := {START: 0}
	var queue: Array[Vector2i] = [START]
	while not queue.is_empty():
		var from: Vector2i = queue.pop_front()
		for dir: String in Room.STEP:
			var cell: Vector2i = from + Room.STEP[dir]
			if cell in cells and not depths.has(cell):
				depths[cell] = depths[from] + 1
				queue.append(cell)
	return depths


static func _build(cells: Array[Vector2i], depths: Dictionary, floor_n: int) -> Array[Room]:
	var rooms: Array[Room] = []
	var by_cell := {}
	for cell in cells:
		var r := _room_at(cell, floor_n)
		r.depth = depths[cell]
		by_cell[cell] = r
		rooms.append(r)
	for cell in cells:
		for dir: String in Room.STEP:
			var next: Variant = by_cell.get(cell + Room.STEP[dir])
			if next != null:
				by_cell[cell].doors[dir] = next
	return rooms


static func _room_at(cell: Vector2i, floor_n: int) -> Room:
	var r := Room.new()
	r.gx = cell.x
	r.gy = cell.y
	r.floor_n = floor_n
	r.id = floor_n * 100 + cell.y * SPAN + cell.x
	return r


static func _draw_boss(rng: RandomNumberGenerator, floor_n: int) -> String:
	var kinds: Array = Content.FLOOR_BOSSES[floor_n]
	return kinds[0] if kinds.size() == 1 else kinds[int(rng.randf() * kinds.size())]


## Hides a secret room in the empty cell that touches the most normal rooms, behind one of them.
## The cell is empty, so the side of the cracked wall never has a door.
static func _hide_secret(rng: RandomNumberGenerator, rooms: Array[Room], by_cell: Dictionary, floor_n: int) -> bool:
	var spots: Array = []         # [cell, [[side of the secret room, host], ...]]
	var most := 1
	for y in SPAN:
		for x in SPAN:
			var hosts := _hosts(Vector2i(x, y), by_cell)
			if hosts.size() > most:
				most = hosts.size()
				spots.clear()
			if hosts.size() == most:
				spots.append([Vector2i(x, y), hosts])
	if spots.is_empty():
		return false
	var spot: Array = spots[int(rng.randf() * spots.size())]
	var link: Array = spot[1][int(rng.randf() * spot[1].size())]
	var host: Room = link[1]
	var secret := _room_at(spot[0], floor_n)
	secret.type = "secret"
	secret.hidden = true
	secret.depth = host.depth + 1
	secret.doors[link[0]] = host
	host.secret_dir = Room.OPPOSITE[link[0]]
	host.secret_room = secret
	rooms.append(secret)
	return true


static func _hosts(cell: Vector2i, by_cell: Dictionary) -> Array:
	var hosts: Array = []
	if by_cell.has(cell):
		return hosts
	for dir: String in Room.STEP:
		var next: Variant = by_cell.get(cell + Room.STEP[dir])
		if next != null and next.type == "normal":
			hosts.append([dir, next])
	return hosts
