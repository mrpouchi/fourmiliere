extends Node3D
## Everything that stays put in a room: ground, walls, tunnels and their doors, rocks, mushrooms,
## props, traps, the secret wall and the way down, with their light and their small movements.
## The stage calls [method build] on entering a room, then [method update] every frame.

const Jobs := preload("res://src/kit/jobs.gd")
const MeshKit := preload("res://src/kit/mesh_kit.gd")
const Mats := preload("res://src/kit/mats.gd")
const Pal := preload("res://src/kit/pal.gd")
const Room := preload("res://src/view/room_mesh.gd")
const Props := preload("res://src/view/props.gd")
const Decor := preload("res://src/view/room_decor.gd")
const Door := preload("res://src/view/room_doors.gd")
const Things := preload("res://src/view/room_things.gd")

const UNIT := 1.0 / 16.0
const MOTES := 34
const DROPS := 5
const DROP_CYCLE := 2.6        # seconds between two drops at one place
## Wide light over the middle of the room: [colour, energy].
const MOOD := {
	"start": [Color("#ffe2b8"), 0.75], "normal": [Color("#ffe2b8"), 0.45], "treasure": [Pal.GOLD, 1.0], "shop": [Pal.AMBER_LIGHT, 0.8],
	"boss": [Color("#ff8a5a"), 0.65], "challenge": [Pal.VENOM, 0.6], "curse": [Color("#ff6a78"), 0.4], "secret": [Pal.TEAL, 0.7],
}

## How far the paint of ground, walls and rocks leans toward a colour in the rooms that are special:
## light alone cannot make blue stone look cursed.
const STAINED := {
	"treasure": [Color("#a8702c"), 0.22], "boss": [Color("#5e2028"), 0.34], "challenge": [Color("#50307c"), 0.36],
	"curse": [Color("#5c3040"), 0.62], "secret": [Color("#1c6a70"), 0.5],
}
## Colour of the mushrooms where a room has a mood of its own; elsewhere they follow the floor.
const LAMPS := {"treasure": Pal.GOLD, "boss": Pal.FLAME, "challenge": Pal.VENOM, "curse": Pal.CURSE, "secret": Pal.TEAL}

var _room = null
var _lamp := Pal.TEAL
var _look := {}
var _stage: Node3D             # holds the current room; replaced by the next one
var _doors := {}               # side -> door
var _things: Things
var _mush: Array = []          # [node, position, bend: Vector2, speed: Vector2, halo]
var _swings: Array[Node3D] = []
var _grubs: Array[Node3D] = []
var _flames: Array = []        # [node, position]
var _motes: MultiMesh
var _mote_seed := PackedVector3Array()
var _drops: Array = []         # [drop, ring, place, phase]
var _t := 0.0


## Prepares the meshes of floor [param floor_n] on worker threads, so that its first room opens
## without a hitch. Optional: whatever is missing is built on demand.
static func warm(floor_n: int) -> void:
	Jobs.run(Door.warm.bind(floor_n))
	Jobs.run(func() -> void:
		for hue: Color in LAMPS.values():
			for i in 4:
				if Jobs.stopping:
					return
				_mushroom_mesh(hue, i))
	for job: Array in _warm_list(floor_n):
		Jobs.run(func() -> void:
			for i in job[1]:
				if Jobs.stopping:
					return
				if job[0] == &"rock":
					_rock_mesh(floor_n, i)
				elif job[0] == &"mushroom":
					_mushroom_mesh(Pal.FLOORS[floor_n].lamp, i)
				else:
					Props.mesh(job[0], job[2] + i))


static func _warm_list(floor_n: int) -> Array:
	var common := [[&"rock", 6, 0], [&"mushroom", 4, 0], [&"pebbles", 4, floor_n * 10], [&"thorns", 3, 0], [&"burst", 3, floor_n * 10], [&"honey", 4, 0],
		[&"bramble", 4, 0], [&"bramble_violet", 3, 0], [&"skull", 4, 0], [&"claws", 3, floor_n * 10], [&"arena", 1, floor_n * 10], [&"brazier", 4, 0], [&"flame", 3, 0], [&"hoard", 4, 0], [&"flakes", 1, 0], [&"shard", 3, 0], [&"crystals", 5, 0], [&"crate", 3, 0], [&"rug", 2, 0]]
	var own := {
		1: [[&"root_over", 4, 0], [&"root_along", 4, 0], [&"moss", 3, 0], [&"leaf", 3, 0], [&"bones", 2, 0]],
		2: [[&"spires", 4, 0], [&"shelves", 4, 0], [&"fern", 4, 0], [&"puddle", 4, 0], [&"snail", 3, 0]],
		3: [[&"column", 35, 0], [&"comb", 4, 0], [&"drips", 4, 0], [&"stalk", 3, 0], [&"cradle", 1, 0]],
	}
	return common + (own[floor_n] as Array)


# ---- Building -------------------------------------------------------------------------------------
## Shows [param room], replacing the previous one. [param run] gives the seed and the way we came.
func build(room, run) -> void:
	_clear()
	_room = room
	_look = _stained(Pal.FLOORS[room.floor_n], room.type)
	_lamp = LAMPS.get(room.type, _look.lamp)
	_stage = Node3D.new()
	add_child(_stage)
	var sides: Array = room.doors.keys()
	var hidden: bool = room.secret_dir != "" and not room.secret_open
	if hidden and not room.secret_dir in sides:
		sides.append(room.secret_dir)
	var decor := Decor.new()
	decor.plan(room, sides)
	var seed_n: int = room.id * 31 + 5
	var pit: bool = room.type == "boss" and room.floor_n < 3 or room.trapdoor
	var shell := _start_shell(seed_n, _blockers(decor), sides, pit)
	_things = Things.new()
	_stage.add_child(_things)
	_add_rocks(seed_n)
	_add_mushrooms()
	_add_decor(decor)
	_things.add_traps(room.traps, room.floor_n)
	if hidden:
		_things.add_wall(_look, seed_n, room.secret_dir)
	for d: String in room.doors:
		_add_door(d, room.door_open(d) or run.trans != null)
	if room.type == "start" and room.floor_n == 1:
		_flat(Props.mesh(&"carving", 1 if DisplayServer.is_touchscreen_available() else 0), Vector3(8.5, 0.052, 6.3))
	_add_motes()
	_finish_shell(shell, room.trapdoor)


## The colours of a floor as they look in a room of kind [param type].
static func _stained(look: Dictionary, type: String) -> Dictionary:
	if not STAINED.has(type):
		return look
	var hue: Color = STAINED[type][0]
	var out := look.duplicate()
	for part in ["floor", "wall"]:
		out[part] = (look[part] as Array).map(func(c: Color) -> Color:
			var same := hue * ((c.get_luminance() + 0.03) / (hue.get_luminance() + 0.03))   # keep the light and dark of the floor
			return c.lerp(Color(same.r, same.g, same.b).clamp(), STAINED[type][1]))
	return out


func _clear() -> void:
	if _stage != null:
		_stage.queue_free()
	_doors.clear()
	_mush.clear()
	_swings.clear()
	_grubs.clear()
	_flames.clear()
	_drops.clear()


func _mesh(mesh: Mesh, mat: Material = null, xf := Transform3D.IDENTITY) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat if mat != null else Mats.solid()
	m.transform = xf
	_stage.add_child(m)
	return m


func _flat(mesh: Mesh, at: Vector3) -> void:
	_mesh(mesh, Mats.stain(""), Transform3D(Basis.IDENTITY, at))


func _blockers(decor: Decor) -> Array:
	var list := decor.shade
	for z in 9:
		for x in 17:
			var c: String = _room.grid[z][x]
			if c == "R":
				list.append(Vector3(x + 0.5, z + 0.5, 0.62))
			elif c == "M":
				list.append(Vector3(x + 0.5, z + 0.5, 0.34))
	return list


## Ground and walls are computed side by side on worker threads while the props are being placed.
## They skip [Jobs] to go ahead of its queue; [method build] always waits for them itself.
func _start_shell(seed_n: int, blockers: Array, sides: Array, pit: bool) -> Dictionary:
	var look := _look
	var known: Array = _room.doors.keys()   # no trodden path betrays the hidden one
	var out := {"tasks": []}
	var jobs := {
		"floor": func() -> ArrayMesh: return Room.floor_mesh(look, seed_n, blockers, known, pit),
		"ring": func() -> ArrayMesh: return Room.ring_mesh(look, seed_n, sides),
		"top": func() -> ArrayMesh: return Room.top_mesh(look, seed_n, sides),
	}
	if pit:
		jobs["lid"] = func() -> ArrayMesh: return Room.lid_mesh(look, seed_n, blockers, known)
	for name: String in jobs:
		var job: Callable = jobs[name]
		var box := []
		out[name] = box
		out.tasks.append(WorkerThreadPool.add_task(func() -> void: box.append(job.call()), true))
	return out


func _finish_shell(shell: Dictionary, trapdoor: bool) -> void:
	for id: int in shell.tasks:
		WorkerThreadPool.wait_for_task_completion(id)
	_mesh(shell.floor[0], Mats.ground())
	_mesh(shell.ring[0], Mats.wall())
	_mesh(shell.top[0], Mats.ground())
	if shell.has("lid"):
		_things.add_pit(shell.lid[0], _look, _room.floor_n, trapdoor)


static func _rock_mesh(floor_n: int, n: int) -> ArrayMesh:
	return Props.cached("rock%d_%d" % [floor_n, n], func(k: MeshKit) -> void:
		Room.rock(k, Pal.FLOORS[floor_n], Vector3.ZERO, 1.0, n * 7 + 3, 0.0 if floor_n == 1 else 0.6))


static func _mushroom_mesh(lamp: Color, n: int) -> ArrayMesh:
	return Props.cached("mush%s_%d" % [lamp.to_html(), n], func(k: MeshKit) -> void:
		Room.mushrooms(k, {"lamp": lamp}, Vector3.ZERO, n * 3 + 2))


func _is_rock(x: int, z: int) -> bool:
	return x >= 0 and z >= 0 and x < 17 and z < 9 and _room.grid[z][x] == "R"


## Neighbouring rocks become one mass: big stones on the tiles, smaller ones wedged between them.
func _add_rocks(seed_n: int) -> void:
	if _room.floor_n == 3:
		_add_columns(seed_n)
		return
	for z in 9:
		for x in 17:
			if not _is_rock(x, z):
				continue
			var id := x + z * 17 + seed_n
			var around := int(_is_rock(x - 1, z)) + int(_is_rock(x + 1, z)) + int(_is_rock(x, z - 1)) + int(_is_rock(x, z + 1))
			var tall := lerpf(0.82, 1.08, Room.hash2(id, 1)) + 0.07 * around
			_stone(id, Vector3(x + 0.5, 0, z + 0.5), Vector3(1.07, tall, 1.07))
			for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
				if _is_rock(x + d.x, z + d.y):
					var off := (Room.hash2(id, 3 + d.x) - 0.5) * 0.5
					_stone(id + 90 + d.x, Vector3(x + 0.5 + d.x * 0.5 + d.y * off, 0, z + 0.5 + d.y * 0.5 + d.x * off), Vector3(0.66, 0.62 + 0.2 * Room.hash2(id, 6), 0.66))


func _stone(id: int, at: Vector3, size: Vector3) -> void:
	_mesh(_rock_mesh(_room.floor_n, int(Room.hash2(id, 2) * 5.99)), Mats.solid(), Transform3D(Basis(Vector3.UP, Room.hash2(id, 4) * TAU) * Basis.from_scale(size), at))


## On the last floor the obstacles are blocks of old comb: six-sided columns on one shared lattice.
func _add_columns(seed_n: int) -> void:
	const STEP := Vector2(0.4167, 0.3525)
	for row in range(1, 26):
		for col in 41:
			var p := Vector2((col + 0.5 * (row % 2)) * STEP.x + 0.02, row * STEP.y)
			if not _is_rock(floori(p.x), floori(p.y)):
				continue
			var tile := Vector2(fposmod(p.x, 1.0) - 0.5, fposmod(p.y, 1.0) - 0.5)
			var high := 0.5 + 0.5 * Room.noise(p.x * 1.1, p.y * 1.1, seed_n) - 0.25 * tile.length() + 0.25 * Room.hash2(row, col, seed_n)
			var level := clampi(int((high - 0.35) * 7.0), 0, 4)
			if not _is_rock(floori(p.x), floori(p.y) - 1) and p.y > 1.0:   # open ground behind it: stay out of the way
				level = mini(level, 1)
			var kind := int(Room.hash2(col, row, seed_n + 1) * 6.99)
			_mesh(Props.mesh(&"column", _column_variant(level, kind)), Mats.solid(), Transform3D(Basis.IDENTITY, Vector3(p.x, 0, p.y)))


## The variant whose height index is [param level] (of 5) and filling index [param kind] (of 7).
static func _column_variant(level: int, kind: int) -> int:
	return (level * 21 + kind * 15) % 35


func _add_mushrooms() -> void:
	for z in 9:
		for x in 17:
			if _room.grid[z][x] != "M":
				continue
			var at := Vector3(x + 0.5, 0, z + 0.5)
			var n := int(Room.hash2(x, z, _room.id) * 3.99)
			var node := _mesh(_mushroom_mesh(_lamp, n), Mats.solid(), Transform3D(Basis.IDENTITY, at))
			_mush.append([node, at, Vector2.ZERO, Vector2.ZERO, _halo(at + Vector3(0, 0.06, 0), 4.6)])


## A soft glow lying on the ground, or with [param upright] facing the camera.
func _halo(at: Vector3, size: float, upright := false) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.orientation = PlaneMesh.FACE_Y
	return _mesh(q, Mats.glow(), Transform3D(Basis(Vector3.RIGHT, 0.75) if upright else Basis.IDENTITY, at))


func _add_decor(decor: Decor) -> void:
	for p: Array in decor.put:
		_mesh(Props.mesh(p[0], p[1]), Mats.liquid() if p[0] in Decor.LIQUID else Mats.solid(), p[2])
	for xf in decor.hung:
		var lamp := _mesh(Props.mesh(&"lantern", _swings.size() % 3), Mats.solid(), xf)
		lamp.scale = Vector3.ONE * 1.15
		_swings.append(lamp)
		_halo(xf.origin + Vector3(0, -0.6, -0.12), 1.9, true).set_instance_shader_parameter("tint", Color(Pal.AMBER, 0.42))
	for xf in decor.grubs:
		_grubs.append(_mesh(Props.mesh(&"grub"), Mats.solid(), xf))
	for p in decor.embers:
		_halo(Vector3(p.x, 0.06, p.y + 0.15), 2.8).set_instance_shader_parameter("tint", Color(Pal.FLAME, 0.17))
		var at := Vector3(p.x, 0.42, p.y)
		_flames.append([_mesh(Props.mesh(&"flame", _flames.size() % 3), Mats.glow(""), Transform3D(Basis.IDENTITY, at)), at])
	for p in decor.glints:
		_halo(Vector3(p.x, 0.06, p.y + 0.2), 3.4).set_instance_shader_parameter("tint", Color(Pal.AMBER, 0.24))
	for i in mini(DROPS, decor.pools.size() * 2):
		var place := decor.pools[i % decor.pools.size()] + Vector2(Room.hash2(i, 1) - 0.5, Room.hash2(i, 2) - 0.5) * 0.5
		_add_drop(place, float(i) / DROPS)


func _add_door(side: String, is_open: bool) -> void:
	var door := Door.new()
	_stage.add_child(door)
	door.setup(_room.floor_n, side, Door.style_of(_room.type, _room.doors[side].type), is_open)
	_doors[side] = door


# ---- Life -------------------------------------------------------------------------------------------
## Moves what moves. Actors of [param run] only matter once the run is really in this room.
func update(run, dt: float) -> void:
	if _room == null:
		return
	_t += dt
	var here: bool = run.room == _room and run.trans == null
	if here:
		_follow(run)
	for d: Door in _doors.values():
		d.update(dt)
	_things.update(dt)
	_bend_mushrooms(run if here else null, dt)
	for i in _swings.size():
		_swings[i].rotation = Vector3(sin(_t * 1.1 + i) * 0.06, 0, sin(_t * 1.5 + i * 2.0) * 0.09)
	for i in _grubs.size():
		var b := sin(_t * 1.6 + i * 1.3)
		_grubs[i].scale = Vector3(1.0 + 0.035 * b, 1.0 + 0.07 * b, 1.0 + 0.035 * b)
	for i in _flames.size():
		var lick := 0.5 + 0.5 * sin(_t * 9.0 + i * 2.1) * sin(_t * 5.3 + i)
		(_flames[i][0] as Node3D).transform = Transform3D(Basis(Vector3.UP, _t * 0.8 + i) * Basis.from_scale(Vector3(1.15 - 0.2 * lick, 0.95 + 0.5 * lick, 1.15 - 0.2 * lick)), _flames[i][1])
	_drift_motes()
	_fall_drops()


## Doors, secret wall and way down follow the state of the simulation.
func _follow(run) -> void:
	for d: String in _doors:
		_doors[d].set_open(_room.door_open(d))
	if _room.secret_open and _room.secret_dir != "" and not _doors.has(_room.secret_dir):
		_things.burst_wall()
		_add_door(_room.secret_dir, true)
	elif run.wall != null and not run.wall.done:
		_things.hurt_wall(1.0 - run.wall.hp / maxf(1.0, run.wall.max_hp), run.wall.hit_t > 0.0)
	if _room.trapdoor and _things.pit_is_shut():
		_things.open_pit()


## Mushrooms lean away from whoever brushes past, then spring back.
func _bend_mushrooms(run, dt: float) -> void:
	var near: Array[Vector2] = []
	if run != null:
		near.append(run.queen.pos * UNIT)
		for e in run.enemies:
			near.append(e.pos * UNIT)
	var step := minf(dt, 0.033)
	for i in _mush.size():
		var m: Array = _mush[i]
		var at := Vector2(m[1].x, m[1].z)
		var push := Vector2.ZERO
		for p in near:
			var away := at - p
			var d := away.length()
			if d < 0.85 and d > 0.01:
				push += away / d * (0.85 - d) * 0.75
		m[3] += ((push - m[2]) * 130.0 - m[3] * 9.0) * step
		m[2] += m[3] * step
		var sway: Vector2 = m[2] + Vector2(sin(_t * 0.9 + i), cos(_t * 0.7 + i * 2.0)) * 0.018
		(m[0] as Node3D).rotation = Vector3(sway.y, 0, -sway.x)
		m[4].set_instance_shader_parameter("tint", Color(_lamp, 0.19 * _breath(i)))


func _breath(i: int) -> float:
	return 1.0 + 0.1 * sin(_t * 1.4 + i * 1.7)


func _add_motes() -> void:
	_motes = MultiMesh.new()
	_motes.transform_format = MultiMesh.TRANSFORM_3D
	_motes.use_colors = true
	var q := QuadMesh.new()
	_motes.mesh = q
	_motes.instance_count = MOTES
	_mote_seed.resize(MOTES)
	var hue: Color = [Pal.CREAM, Color("#a8dcff"), Pal.AMBER_LIGHT][_room.floor_n - 1]
	if _room.type in ["treasure", "curse", "challenge", "secret"]:
		hue = (MOOD[_room.type][0] as Color).lerp(Color.WHITE, 0.25)
	for i in MOTES:
		_mote_seed[i] = Vector3(Room.hash2(i, 1), Room.hash2(i, 2), Room.hash2(i, 3))
		_motes.set_instance_color(i, Color(hue, 0.25 + 0.4 * Room.hash2(i, 4)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = _motes
	node.material_override = Mats.glow()
	node.custom_aabb = AABB(Vector3(-2, -1, -2), Vector3(21, 7, 13))
	_stage.add_child(node)


## Dust on floor 1, mist on floor 2, tumbling pollen on floor 3: slow, small, never in the way.
func _drift_motes() -> void:
	var tilt := Basis(Vector3.RIGHT, -0.86)
	var gold: bool = _room.type == "treasure"
	for i in MOTES:
		var h := _mote_seed[i]
		var rise := _t * (0.012 + 0.02 * h.x) * (2.0 if gold else 1.0)
		var y := fposmod(h.y + rise, 1.0)
		var p := Vector3(fposmod(h.x + _t * 0.004 * (h.z - 0.3), 1.0) * 17.0, 0.2 + y * 2.6, h.z * 9.0)
		p.x += sin(_t * (0.4 + h.y * 0.4) + i) * 0.3
		var size := (0.045 + 0.05 * h.z) * sin(y * PI)
		if _room.floor_n == 3:
			size *= 0.65 + 0.45 * absf(sin(_t * 1.8 + i))
		if gold:
			size *= 0.9 + 0.7 * pow(absf(sin(_t * 1.3 + i * 2.1)), 8.0)
		_motes.set_instance_transform(i, Transform3D(tilt.scaled(Vector3.ONE * maxf(size, 0.001)), p))


func _add_drop(place: Vector2, phase: float) -> void:
	var drop := _mesh(Props.cached("drop", func(k: MeshKit) -> void:
		k.lathe([Vector2(0.0, -0.05), Vector2(0.035, 0.0), Vector2(0.018, 0.08), Vector2(0.0, 0.2)], {"seg": 7, "gloss": 1.0, "glow": 0.7, "col": Color("#bfe6ff")})))
	var ring := _mesh(Props.cached("ripple", func(k: MeshKit) -> void:
		k.surface(func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU), 0, sin(u * TAU)) * lerpf(0.72, 1.0, v), 24, 2, {"col": [Color(0.6, 0.85, 1.0, 0.0), Color(0.6, 0.85, 1.0, 1.0), Color(0.6, 0.85, 1.0, 0.0)]})), Mats.glow(""))
	ring.position = Vector3(place.x, 0.06, place.y)
	_drops.append([drop, ring, place, phase])


## Water falls from the roof into the puddles and spreads in one thin ring.
func _fall_drops() -> void:
	for d: Array in _drops:
		var k := fposmod(_t / DROP_CYCLE + d[3], 1.0)
		var fall := k / 0.22
		var node: MeshInstance3D = d[0]
		node.visible = fall < 1.0
		node.position = Vector3(d[2].x, 5.0 * (1.0 - fall * fall), d[2].y)
		var wave := clampf((k - 0.22) / 0.4, 0.0, 1.0)
		var ring: MeshInstance3D = d[1]
		ring.visible = wave > 0.0 and wave < 1.0
		ring.scale = Vector3.ONE * (0.06 + 0.42 * wave)
		ring.set_instance_shader_parameter("tint", Color(1, 1, 1, 0.55 * (1.0 - wave)))


# ---- Light and cues -----------------------------------------------------------------------------------
## The room's point lights, most important first: [position, radius, colour, energy].
func lights() -> Array:
	var list := []
	if _room == null:
		return list
	var mood: Array = MOOD[_room.type]
	list.append([Vector3(8.5, 4.6, 4.7), 9.5, mood[0], mood[1]])
	var pit := _things.light()
	if not pit.is_empty():
		list.append(pit)
	for i in _mush.size():
		list.append([_mush[i][1] + Vector3(0, 0.85, 0), 4.6, _lamp, 1.25 * _breath(i)])
	for i in _swings.size():
		list.append([_swings[i].position + Vector3(0, -0.5, 0.3), 3.6, Pal.AMBER, 1.0 * _breath(i + 20)])
	for d: Door in _doors.values():
		var l := d.light()
		if not l.is_empty():
			list.append(l)
	for i in range(0, _flames.size(), 2):
		list.append([_flames[i][1] + Vector3(0, 0.6, 0.2), 3.4, Pal.FLAME, 1.1 * _breath(i * 3)])
	return list


## Reacts to a cue of the run.
@warning_ignore("unused_parameter")
func cue(name: StringName, at: Vector2, data: Dictionary) -> void:
	if _room != null and (name == &"hurt" or name == &"worker_hurt" or name == &"worker_died"):
		_things.jab(at)
