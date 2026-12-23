extends RefCounted
## Decides what lies where in a room. Everything follows from the room's id, so a room never changes,
## and nothing here gets in the way: props cling to walls, sit on the earth above them, fill corners
## or lie flat. The middle stays bare, because that is where the fights are.
##
## [method plan] only fills lists; the view turns them into nodes.

const Pal := preload("res://src/kit/pal.gd")
const Room := preload("res://src/view/room_mesh.gd")
const Props := preload("res://src/view/props.gd")
const YAW := {"n": 0.0, "s": PI, "w": PI / 2, "e": -PI / 2}
const LIQUID := [&"puddle", &"honey"]

var put: Array = []            # [prop name, variant, Transform3D]
var shade: Array = []          # Vector3(x, z, radius): ground darkened under props
var hung: Array = []           # Transform3D of lanterns that swing
var grubs: Array = []          # Transform3D of sleeping grubs
var embers: Array[Vector2] = []  # fire bowls along the walls
var glints: Array[Vector2] = []  # hoards of amber, which glow a little
var pools: Array[Vector2] = [] # where drops fall

var _rng := RandomNumberGenerator.new()
var _taken: Array = []         # Vector3(x, z, radius) already used on the ground
var _open_sides: Array = []
var _floor_n := 1
var _walls := {}               # side -> positions already used along it


## Fills the lists for [param room]; [param doors] are the sides with an opening, hidden one included.
func plan(room, doors: Array) -> void:
	_rng.seed = room.id * 7919 + 13
	_open_sides = doors
	_floor_n = room.floor_n
	for d in ["n", "s", "w", "e"]:
		_walls[d] = [Room.DOOR[d][0].x if d in ["n", "s"] else Room.DOOR[d][0].y] if d in doors else []
	for d in doors:
		_taken.append(Vector3(Room.DOOR[d][0].x, Room.DOOR[d][0].y, 1.5))
	for z in 9:
		for x in 17:
			if room.grid[z][x] != ".":
				_taken.append(Vector3(x + 0.5, z + 0.5, 0.72 if room.grid[z][x] == "R" else 0.8))
	for list in [room.pedestals, room.traps, room.chests]:
		for q in list:
			_taken.append(Vector3(q.pos.x / 16.0, q.pos.y / 16.0, 0.85))
	if room.merchant != null:
		_taken.append(Vector3(room.merchant.x / 16.0, room.merchant.y / 16.0, 1.2))
	match room.type:
		"treasure": _treasure()
		"shop": _shop(room)
		"boss": _boss(room)
		"challenge": _challenge()
		"curse": _curse()
		"secret": _secret()
	var calm: bool = room.type in ["boss", "secret", "shop"]
	match int(room.floor_n):
		1: _roots(calm)
		2: _galleries(calm)
		3: _nest(calm)


# ---- Placing --------------------------------------------------------------------------------------
func _add(name: StringName, n: int, xf: Transform3D) -> void:
	put.append([name, n, xf])


func _i(n: int) -> int:
	return _rng.randi_range(0, n - 1)


## A wall prop at [param u] along [param side].
func _on_wall(name: StringName, n: int, side: String, u: float, size := 1.0) -> Transform3D:
	var along := side == "n" or side == "s"
	var p := Vector2(u, 0.0 if side == "n" else Room.D) if along else Vector2(0.0 if side == "w" else Room.W, u)
	var tall := Room.wall_height(p.y) / Props.WALL
	var xf := Transform3D(Basis(Vector3.UP, YAW[side]) * Basis.from_scale(Vector3(size, tall, minf(1.0, tall * 1.5))), Vector3(p.x, 0, p.y))
	if name != &"":
		_add(name, n, xf)
	return xf


## A free place along a wall at least [param room_for] from doors and other props, or -1.
func _wall_spot(side: String, room_for: float) -> float:
	var length := Room.W if side in ["n", "s"] else Room.D
	for attempt in 14:
		var u := _rng.randf_range(1.3, length - 1.3)
		var ok := true
		for q: float in _walls[side]:
			ok = ok and absf(q - u) > room_for
		if ok:
			_walls[side].append(u)
			return u
	return -1.0


## Puts [param count] wall props on [param side], as many as fit.
func _line(name: StringName, variants: int, side: String, count: int, room_for: float) -> void:
	for i in count:
		var u := _wall_spot(side, room_for)
		if u > 0.0:
			_on_wall(name, _i(variants), side, u)


## A free place on the ground within [param band] of the walls, or null.
func _ground_spot(r: float, band: float, from := 0.0) -> Variant:
	for attempt in 24:
		var p := Vector2(_rng.randf_range(r, Room.W - r), _rng.randf_range(r, Room.D - r))
		var edge := minf(minf(p.x, Room.W - p.x), minf(p.y, Room.D - p.y))
		if edge > band + r or edge < from:
			continue
		if _is_free(p, r):
			_taken.append(Vector3(p.x, p.y, r))
			return p
	return null


func _is_free(p: Vector2, r: float) -> bool:
	for q: Vector3 in _taken:
		if Vector2(q.x - p.x, q.y - p.y).length() < q.z + r:
			return false
	return true


func _lay(name: StringName, n: int, p: Vector2, yaw: float, size := 1.0, dark := 0.0) -> void:
	_add(name, n, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), Vector3(p.x, 0, p.y)))
	if dark > 0.0:
		shade.append(Vector3(p.x, p.y, dark))


## Scatters [param count] ground props along the edges of the room.
func _scatter(name: StringName, first: int, variants: int, count: int, r: float, band: float, dark := 0.0) -> void:
	for i in count:
		var p: Variant = _ground_spot(r, band)
		if p != null:
			_lay(name, first + _i(variants), p, _rng.randf() * TAU, _rng.randf_range(0.85, 1.15), dark)


## A prop on the earth above a wall.
func _above(name: StringName, n: int, side: String, u: float, back: float, size: float) -> void:
	var xf := _on_wall(&"", 0, side, u)
	var at := xf.origin + xf.basis.orthonormalized() * Vector3(0, 0, -back)
	_add(name, n, Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.5, 0.5)).scaled(Vector3.ONE * size), Vector3(at.x, Room.wall_height(at.z) * 0.98, at.z)))


func _crown(name: StringName, first: int, variants: int, side: String, count: int, size: float) -> void:
	var length := Room.W if side in ["n", "s"] else Room.D
	for i in count:
		var u := _rng.randf_range(0.6, length - 0.6)
		if side in _open_sides and absf(u - length * 0.5) < 1.3:
			u += 2.6 if u > length * 0.5 else -2.6
		_above(name, first + _i(variants), side, u, _rng.randf_range(0.45, 0.75), size * _rng.randf_range(0.8, 1.15))


# ---- The three floors --------------------------------------------------------------------------------
func _roots(calm: bool) -> void:
	_line(&"root_over", 4, "n", 2 if calm else 3, 2.3)
	_line(&"root_along", 4, "n", 1, 1.8)
	for side in ["w", "e"]:
		_line(&"root_over", 4, side, 1, 1.7)
	_crown(&"moss", 0, 3, "n", 3, 1.0)
	_scatter(&"moss", 0, 3, 5, 0.55, 0.05)
	_scatter(&"pebbles", 10, 4, 3 if calm else 5, 0.3, 0.9)
	if calm:
		return
	_scatter(&"leaf", 0, 3, 5, 0.36, 1.3, 0.24)
	if _rng.randf() < 0.45:
		_scatter(&"bones", 0, 2, 1, 0.55, 0.7, 0.4)


func _galleries(calm: bool) -> void:
	_crown(&"spires", 0, 4, "n", 4, 1.5)
	for side in ["w", "e"]:
		_crown(&"spires", 0, 4, side, 2, 1.0)
	_line(&"shelves", 4, "n", 2, 1.7)
	for side in ["w", "e"]:
		_line(&"shelves", 4, side, 1, 1.6)
	_scatter(&"spires", 0, 4, 2, 0.4, 0.1, 0.4)
	_scatter(&"fern", 0, 4, 3 if calm else 4, 0.5, 0.15, 0.4)
	for i in 1 if calm else 3:
		var p: Variant = _ground_spot(0.75, 1.6)
		if p != null:
			_lay(&"puddle", _i(4), p, _rng.randf() * TAU, _rng.randf_range(0.95, 1.3))
			pools.append(p)
	_scatter(&"pebbles", 20, 4, 3, 0.3, 0.9)
	if not calm:
		_scatter(&"snail", 0, 3, 2, 0.35, 0.7, 0.3)


func _nest(calm: bool) -> void:
	_line(&"comb", 4, "n", 2, 1.7)
	_line(&"drips", 4, "n", 2, 1.4)
	for side in ["w", "e"]:
		_line(&"comb", 4, side, 1, 1.5)
	for i in 1 if calm else 2:
		var u := _wall_spot("n", 0.9)
		if u > 0.0:
			_hang(u)
	for i in 1 if calm else 2:
		var p: Variant = _ground_spot(0.5, 0.15)
		if p != null:
			var yaw := _rng.randf() * TAU
			_lay(&"cradle", 0, p, yaw, 1.0, 0.5)
			grubs.append(put[-1][2])
	_scatter(&"pebbles", 30, 4, 3, 0.3, 0.7)


## A stalk over the north wall with a paper lantern.
func _hang(u: float) -> void:
	var xf := _on_wall(&"stalk", _i(3), "n", u)
	hung.append(Transform3D(Basis.IDENTITY, xf * Props.HOOK))


# ---- Special rooms ----------------------------------------------------------------------------------
func _treasure() -> void:
	_lay(&"flakes", 0, Vector2(8.5, 4.5), 0.0)
	for q in [Vector2(1.15, 0.95), Vector2(15.85, 0.95), Vector2(1.15, 7.95), Vector2(15.85, 7.95), Vector2(5.2, 0.65), Vector2(11.8, 0.65)]:
		var corner: bool = q.x < 2.0 or q.x > 15.0
		if _is_free(q, 0.4):
			_lay(&"hoard", _i(4), q, _rng.randf() * TAU, _rng.randf_range(1.15, 1.35) if corner else 0.8, 0.65 if corner else 0.4)
			glints.append(q)
			_taken.append(Vector3(q.x, q.y, 0.8))
			_walls.n.append(q.x)


func _shop(room) -> void:
	for q in room.pedestals:
		_lay(&"rug", 0, q.pos / 16.0, 0.35 * _rng.randf_range(-1.0, 1.0), 0.95)
	if room.merchant != null:
		var m: Vector2 = room.merchant / 16.0
		_lay(&"rug", 1, m, 0.2, 1.2)
		_lay(&"crate", 0, m + Vector2(-1.35, -0.55), 0.2, 1.0, 0.5)
		_lay(&"crate", 1, m + Vector2(1.3, -0.75), -0.25, 0.85, 0.45)
		_lay(&"crate", 2, m + Vector2(-1.75, 0.45), -0.5, 0.75, 0.4)
	for u in [3.6, 13.4]:
		_on_wall(&"bunting", int(u), "n", u)
		_walls.n.append_array([u - 1.2, u, u + 1.2])
	_hang(6.1)
	_hang(10.9)
	_walls.n.append_array([6.1, 10.9])
	_lay(&"crate", 1, Vector2(15.9, 1.0), 0.3, 1.0, 0.5)
	_taken.append(Vector3(15.9, 1.0, 0.7))


func _boss(room) -> void:
	_lay(&"arena", _floor_n * 10, Vector2(8.5, 4.5), 0.0)
	for i in 10:   # the ring of lights, against the walls
		var a := TAU * (i + 0.5) / 10.0
		var p := Vector2(8.5 + cos(a) * 11.0, 4.5 + sin(a) * 6.2).clamp(Vector2(0.45, 0.35), Vector2(16.55, 8.6))
		if _is_free(p, 0.1):
			_lay(&"brazier", i % 4, p, _rng.randf() * TAU, 1.15, 0.4)
			embers.append(p)
			_taken.append(Vector3(p.x, p.y, 0.4))
	match _floor_n:   # each arena is a grander piece of its floor
		1: _grand(&"root_over", 1.55)
		2: _grand(&"spires", 2.3)
		3: _grand(&"drips", 1.5)
	_scars(room.boss_kind)
	_scatter(&"shard", 0, 3, 5, 0.4, 0.8, 0.3)
	_scatter(&"bones", 0, 2, 2, 0.6, 0.5, 0.4)


## Four oversized props over the north wall, two on each side of the door.
func _grand(name: StringName, size: float) -> void:
	for i in 4:
		var u := [2.6, 6.2, 10.8, 14.4][i] as float
		_walls.n.append(u)
		if name == &"spires":
			_above(name, i, "n", u, 0.4, size)
		else:
			_on_wall(name, i, "n", u, size)


## Marks its owner left in the ground, away from the middle and from each other: broad drags under the
## rhino, thin cuts under the mantis.
func _scars(boss: String) -> void:
	var shape: Vector3 = {"rhino": Vector3(0.95, 1.0, 1.15), "mantis": Vector3(0.6, 1.0, 1.05), "tqueen": Vector3(1.0, 1.0, 0.6)}.get(boss, Vector3(0.8, 1.0, 0.8))
	var made: Array[Vector2] = []
	for attempt in 30:
		if made.size() == 2 + _floor_n % 2:
			return
		var p := Vector2(_rng.randf_range(2.4, Room.W - 2.4), _rng.randf_range(1.7, Room.D - 1.7))
		if p.distance_to(Vector2(8.5, 4.5)) < 2.6 or p.distance_to(Room.HOLE) < 2.2 or not _is_free(p, 0.7) or made.any(func(q: Vector2) -> bool: return q.distance_to(p) < 4.0):
			continue
		made.append(p)
		_add(&"claws", _floor_n * 10 + _i(3), Transform3D(Basis(Vector3.UP, _rng.randf() * TAU) * Basis.from_scale(shape), Vector3(p.x, 0, p.y)))


func _challenge() -> void:
	for side in ["n", "w", "e"]:
		_line(&"bramble_violet", 3, side, 2 if side == "n" else 1, 2.2)
	for side in ["n", "s"]:
		_crown(&"thorns", 3, 3, side, 5, 0.8)
	_lay(&"claws", _floor_n * 10 + 1, Vector2(6.0, 5.6), 0.8, 0.6)
	_lay(&"claws", _floor_n * 10 + 2, Vector2(11.2, 3.2), -0.6, 0.6)


func _curse() -> void:
	for side in ["n", "w", "e"]:
		_line(&"bramble", 4, side, 3 if side == "n" else 1, 1.9)
	for q in [Vector3(6.9, 4.5, 1.25), Vector3(10.1, 4.5, -1.25)]:
		_lay(&"skull", int(q.x), Vector2(q.x, q.y), PI + q.z * 0.6, 1.25, 0.35)
	for q in [Vector2(1.2, 1.0), Vector2(15.8, 1.0), Vector2(1.3, 7.9), Vector2(15.7, 7.9)]:
		_lay(&"skull", int(q.x), q, PI + _rng.randf_range(-0.6, 0.6), 1.1, 0.35)
		_taken.append(Vector3(q.x, q.y, 0.5))


func _secret() -> void:
	for q in [Vector2(1.1, 0.9), Vector2(15.9, 0.9), Vector2(1.0, 8.0), Vector2(16.0, 8.0)]:
		_lay(&"crystals", _i(5), q, _rng.randf() * TAU, 1.25, 0.45)
		_taken.append(Vector3(q.x, q.y, 0.7))
	_scatter(&"crystals", 0, 5, 7, 0.4, 0.2, 0.35)
	for side in ["n", "w", "e"]:
		_crown(&"crystals", 0, 5, side, 3, 0.8)
