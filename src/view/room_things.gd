extends Node3D
## The parts of a room that react: spike traps and honey, the cracked wall that hides a secret, and
## the way down that opens when a boss falls. The room view owns one and forwards time and cues.

const MeshKit := preload("res://src/kit/mesh_kit.gd")
const Mats := preload("res://src/kit/mats.gd")
const Pal := preload("res://src/kit/pal.gd")
const Room := preload("res://src/view/room_mesh.gd")
const Props := preload("res://src/view/props.gd")

const UNIT := 1.0 / 16.0
const OPEN_TIME := 0.9         # seconds the way down takes to open
const SPLIT := 0.95            # half width of the cracked wall
const GRAVITY := 13.0

var _spikes: Array = []        # [node, push 0..1, position]
var _pieces: Array = []        # [node, home transform, middle, drift direction]
var _flying: Array = []        # [node, velocity, spin, age, life, size]
var _out := Vector3.ZERO       # way out through the cracked wall
var _back: MeshInstance3D      # the light behind the cracks
var _harm := 0.0               # how broken the wall is, 0..1
var _shiver := 0.0
var _chip_n := 0
var _stone_n := 0
var _look := {}                # colours of the room
var _lid: MeshInstance3D
var _pit: Node3D
var _rim: Node3D
var _shaft: MeshInstance3D
var _dawn := Pal.TEAL
var _open := -1.0              # -1 closed, then 0..1
var _t := 0.0


func _mesh(parent: Node3D, mesh: Mesh, mat: Material = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat if mat != null else Mats.solid()
	parent.add_child(m)
	return m


func update(dt: float) -> void:
	_t += dt
	for s in _spikes:
		s[1] = maxf(0.0, s[1] - dt * 3.2)
		var k: float = s[1]
		(s[0] as Node3D).scale = Vector3(1.0 - 0.12 * k, 1.0 + 0.55 * sin(k * PI) + 0.025 * sin(_t * 2.0 + s[2].x), 1.0 - 0.12 * k)
	_update_wall(dt)
	_update_flying(dt)
	_update_pit(dt)


## A point light for whatever glows here, or an empty array.
func light() -> Array:
	if _open > 0.0:
		return [Vector3(Room.HOLE.x, 0.5, Room.HOLE.y), 3.6, _dawn, 1.6 * _open * (1.0 + 0.06 * sin(_t * 2.3))]
	return []


# ---- Traps ----------------------------------------------------------------------------------------
## Places the traps of the room.
func add_traps(traps: Array, floor_n: int) -> void:
	for i in traps.size():
		var at := Vector3(traps[i].pos.x * UNIT, 0, traps[i].pos.y * UNIT)
		if traps[i].kind == "honey":
			var pool := _mesh(self, Props.mesh(&"honey", i % 4), Mats.liquid())
			pool.position = at
			pool.rotation.y = i * 2.1
			continue
		var clods := _mesh(self, Props.mesh(&"burst", floor_n * 10 + i % 3))
		clods.position = at
		var dark := _mesh(self, Props.cached("trap_dark", _fill_dark), Mats.stain(""))
		dark.position = at + Vector3(0, 0.035, 0)
		dark.rotation.y = i * 1.7
		var thorns := _mesh(self, Props.mesh(&"thorns", i % 3))
		thorns.position = at
		_spikes.append([thorns, 0.0, at])


## The torn hole a thorn cluster grew from: a dark star with cracks running out of it.
static func _fill_dark(k: MeshKit) -> void:
	k.surface(func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var ray := pow(absf(cos(a * 3.5 + 0.5)), 7.0)
		var r := v * (0.33 + 0.3 * ray * (0.7 + 0.3 * sin(a * 2.0)))
		return Vector3(cos(a) * r, 0, sin(a) * r), 56, 2, {"col": [Color(0.05, 0.02, 0.05, 0.95), Color(0.07, 0.03, 0.05, 0.9), Color(0.08, 0.04, 0.05, 0.7)]})


## Makes the thorns near [param at] (simulation units) thrust: something just stepped on them.
func jab(at: Vector2) -> void:
	for s in _spikes:
		if Vector2(s[2].x, s[2].z).distance_to(at * UNIT) < 1.0:
			s[1] = 1.0


# ---- The cracked wall -----------------------------------------------------------------------------
## Closes the hidden opening on [param side] with a wall that has started to break.
func add_wall(look: Dictionary, seed_n: int, side: String) -> void:
	var c: Vector2 = Room.DOOR[side][0]
	var out: Vector2 = Room.DOOR[side][1]
	_out = Vector3(out.x, 0, out.y)
	_look = look
	var f := Room.field(seed_n + 31)
	var seeds: Array[Vector2] = []
	for i in 12:
		@warning_ignore("integer_division")
		var row := i / 4
		seeds.append(Vector2(lerpf(-SPLIT, SPLIT, (i % 4 + 0.5 + (Room.hash2(seed_n, i) - 0.5) * 0.8) / 4.0), (row + 0.5 + (Room.hash2(seed_n, i + 20) - 0.5) * 0.7) * 3.2))
	for i in seeds.size():
		_add_piece(look, f, c, out, _region(seeds, i))
	var k := MeshKit.new()
	var tall := Room.wall_height(c.y)
	k.push(Transform3D(Basis.looking_at(_out), Vector3(c.x, 0, c.y) + _out * 0.2))
	k.strip([[Vector3(0.8, 0, 0), Vector3(-0.8, 0, 0)], [Vector3(0.8, tall * 0.9, 0), Vector3(-0.8, tall * 0.9, 0)]], {"glow": 1.0, "col": Pal.TEAL_DARK})
	k.pop()
	_back = _mesh(self, k.commit())
	_place_pieces()


## The part of the wall closest to seed [param i], as a polygon of (sideways, section) points.
static func _region(seeds: Array[Vector2], i: int) -> PackedVector2Array:
	var poly := PackedVector2Array([Vector2(-SPLIT, 0), Vector2(SPLIT, 0), Vector2(SPLIT, 10), Vector2(-SPLIT, 10)])
	for j in seeds.size():
		if j == i:
			continue
		# sections are squeezed so that pieces come out about as tall as they are wide
		var squeeze := Vector2(1.0, 0.16)
		var a := seeds[i] * squeeze
		var b := seeds[j] * squeeze
		var n := (b - a).normalized()
		var limit := n.dot((a + b) * 0.5)
		var kept := PackedVector2Array()
		for q in poly.size():
			var p0 := poly[q]
			var p1 := poly[(q + 1) % poly.size()]
			var d0 := n.dot(p0 * squeeze) - limit
			var d1 := n.dot(p1 * squeeze) - limit
			if d0 <= 0.0:
				kept.append(p0)
			if (d0 < 0.0) != (d1 < 0.0):
				kept.append(p0.lerp(p1, d0 / (d0 - d1)))
		poly = kept
	return poly


func _add_piece(look: Dictionary, f: FastNoiseLite, c: Vector2, out: Vector2, poly: PackedVector2Array) -> void:
	if poly.size() < 3:
		return
	var border := PackedVector2Array()
	for q in poly.size():
		var a := poly[q]
		var b := poly[(q + 1) % poly.size()]
		var n := maxi(1, ceili(((b - a) * Vector2(1.0, 0.16)).length() / 0.14))
		for s in n:
			border.append(a.lerp(b, float(s) / n))
	border.append(border[0])
	border.reverse()   # seen from the room
	var mid := Vector2.ZERO
	for q in poly:
		mid += q / poly.size()
	var pts := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var along := out.orthogonal()
	var center: Vector3 = Room.wall_spot(look, f, c + along * mid.x, out, mid.y)[0]
	for ring in [0.0, 0.5, 0.86, 0.95, 0.9]:
		for q in border:
			var at := mid.lerp(q, ring)
			var spot := Room.wall_spot(look, f, c + along * at.x, out, at.y)
			var p: Vector3 = spot[0]
			var col: Color = spot[1]
			if ring == 0.95:     # the broken edge turns inward
				p += _out * 0.03 - Vector3(0, 0.03, 0) * smoothstep(5.0, 7.0, at.y)
				col = Pal.shade(col, 0.55)
			elif ring == 0.9:
				p += _out * 0.22 * (1.0 - smoothstep(5.0, 7.0, at.y)) - Vector3(0, 0.26, 0) * smoothstep(5.0, 7.0, at.y)
				col = Pal.shade(col, 0.2)
			pts.append(p - center)
			cols.append(col)
			uvs.append(Vector2(at.x, -at.y * 0.17) / Room.TEX_TILES)
	var m := _mesh(self, Room.weave(pts, cols, uvs, border.size(), true), Mats.wall())
	var home := Transform3D(Basis.IDENTITY, center)
	_pieces.append([m, home, center - Vector3(c.x, 0, c.y), Vector3(along.x, 0, along.y) * mid.x])


## Damage of the wall, 0..1; a new hit makes it shiver and lose chips.
func hurt_wall(harm: float, struck: bool) -> void:
	if _pieces.is_empty():
		return
	_harm = clampf(harm, 0.0, 1.0)
	if struck and _shiver < 0.5:
		_shiver = 1.0
		for i in 5:
			_drop_chip((_pieces[(_chip_n * 5 + 2) % _pieces.size()][1] as Transform3D).origin)


func _drop_chip(at: Vector3) -> void:
	_chip_n += 1
	var a := Room.hash2(_chip_n, 1) - 0.5
	var push := -_out * (0.9 + Room.hash2(_chip_n, 2) * 1.4) + _out.cross(Vector3.UP) * a * 2.4 + Vector3(0, 1.2 + Room.hash2(_chip_n, 3) * 1.4, 0)
	_throw(at - _out * 0.1, lerpf(0.09, 0.18, Room.hash2(_chip_n, 4)), push, 0.9)


## Sends a stone of the wall flying: [param size] in tiles, gone after [param life] seconds.
func _throw(at: Vector3, size: float, push: Vector3, life: float) -> void:
	_stone_n += 1
	var n := _stone_n % 4
	var look := _look
	var key := "rubble%s%d" % [(look.wall[0] as Color).to_html(), n]
	var m := _mesh(self, Props.cached(key, func(k: MeshKit) -> void:
		k.push_at(Vector3(0, -0.4, 0))   # turns around its own middle
		Room.rock(k, {"rock": [(look.wall[0] as Color).lerp(look.accent, 0.2), look.wall[1], (look.wall[0] as Color).lerp(look.accent, 0.55)]}, Vector3.ZERO, 1.0, n * 5 + 2, 0.1)
		k.pop()))
	m.position = at
	m.scale = Vector3.ONE * size
	_flying.append([m, push, Vector3(Room.hash2(_stone_n, 6) - 0.5, 0.3, Room.hash2(_stone_n, 7) - 0.5).normalized() * 8.0, 0.0, life, size])


## Blows the wall into the room: its thin slabs give way to solid rubble.
func burst_wall() -> void:
	for i in _pieces.size():
		var p: Array = _pieces[i]
		var push := -_out * (2.0 + Room.hash2(i, 5) * 2.6) + (p[3] as Vector3) * 2.2 + Vector3(0, 1.6 + p[2].y * 1.5, 0)
		_throw((p[1] as Transform3D).origin, lerpf(0.3, 0.5, Room.hash2(i, 9)), push, 1.1 + Room.hash2(i, 8) * 0.5)
		_drop_chip((p[1] as Transform3D).origin)
		(p[0] as Node3D).queue_free()
	_pieces.clear()
	if _back != null:
		_back.queue_free()
		_back = null


func _update_wall(dt: float) -> void:
	if _pieces.is_empty():
		return
	if _shiver > 0.0:
		_shiver = maxf(0.0, _shiver - dt * 5.0)
		_place_pieces()
	_back.set_instance_shader_parameter("tint", Color.WHITE * (0.25 + 1.2 * _harm + 0.1 * sin(_t * 2.0)))


func _place_pieces() -> void:
	for i in _pieces.size():
		var p: Array = _pieces[i]
		var home: Transform3D = p[1]
		var loose := _harm * (0.4 + Room.hash2(i, 11))
		var shake := _shiver * 0.035 * sin(_t * 90.0 + i * 2.0)
		(p[0] as Node3D).transform = Transform3D(Basis.from_euler(Vector3(Room.hash2(i, 12) - 0.5, Room.hash2(i, 13) - 0.5, Room.hash2(i, 14) - 0.5) * loose * 0.35), home.origin - _out * (0.09 * loose + shake) + (p[3] as Vector3) * 0.05 * loose)


## Loose stones: they fall, bounce once or twice and shrink away.
func _update_flying(dt: float) -> void:
	for i in range(_flying.size() - 1, -1, -1):
		var q: Array = _flying[i]
		var node: Node3D = q[0]
		q[3] += dt
		q[1] += Vector3(0, -GRAVITY * dt, 0)
		node.position += q[1] * dt
		if node.position.y < q[5] * 0.4:
			node.position.y = q[5] * 0.4
			q[1] = Vector3(q[1].x * 0.55, absf(q[1].y) * 0.35, q[1].z * 0.55)
			q[2] *= 0.5
		node.rotation += q[2] * dt
		var left: float = q[4] - q[3]
		if left < 0.35:
			node.scale = Vector3.ONE * maxf(0.01, left / 0.35) * q[5]
		if left <= 0.0:
			node.queue_free()
			_flying.remove_at(i)


# ---- The way down ---------------------------------------------------------------------------------
## Digs the pit under [param lid], the piece of floor that covers it, in the colours of the room. With [param is_open] it is
## already there.
func add_pit(lid: ArrayMesh, look: Dictionary, floor_n: int, is_open: bool) -> void:
	_lid = _mesh(self, lid, Mats.ground())
	_dawn = Pal.FLOORS[mini(3, floor_n + 1)].lamp
	_pit = Node3D.new()
	_pit.position = Vector3(Room.HOLE.x, 0, Room.HOLE.y)
	add_child(_pit)
	_mesh(_pit, Props.cached("pit%d" % floor_n, _fill_pit.bind(look, _dawn)))
	_rim = _mesh(_pit, Props.cached("pit_rim%d" % floor_n, _fill_rim.bind(look, floor_n)))
	_shaft = _mesh(_pit, Props.cached("pit_light", _fill_shaft), Mats.glow(""))
	_open = 1.0 if is_open else -1.0
	_place_pit()


## Starts the opening of the way down.
func open_pit() -> void:
	if _pit != null and _open < 0.0:
		_open = 0.0


func pit_is_shut() -> bool:
	return _pit != null and _open < 0.0


func _update_pit(dt: float) -> void:
	if _pit == null or _open < 0.0:
		return
	if _open < 1.0:
		_open = minf(1.0, _open + dt / OPEN_TIME)
		_place_pit()
	_shaft.set_instance_shader_parameter("tint", Color(_dawn, (0.85 + 0.15 * sin(_t * 1.9)) * _open))


func _place_pit() -> void:
	_pit.visible = _open >= 0.0
	_lid.visible = _open < 0.5
	if _open < 0.0:
		return
	_lid.position.y = -2.6 * pow(clampf(_open * 2.0, 0.0, 1.0), 2.0) + 0.03 * sin(_open * 90.0) * (1.0 - _open)
	var k := clampf(_open * 1.35, 0.0, 1.0)
	var grown := 1.0 + 2.4 * pow(k - 1.0, 3.0) + 1.4 * pow(k - 1.0, 2.0)   # overshoots, then settles
	_rim.scale = Vector3(lerpf(0.7, 1.0, grown), maxf(0.01, grown), lerpf(0.7, 1.0, grown))
	_shaft.scale = Vector3(1.0, smoothstep(0.4, 1.0, _open) + 0.01, 1.0)


static func _fill_pit(k: MeshKit, look: Dictionary, dawn: Color) -> void:
	k.lathe([Vector2(0.62, 0.09), Vector2(0.56, -0.35), Vector2(0.5, -0.9), Vector2(0.46, -1.5), Vector2(0.0, -1.55)], {"seg": 20, "ring": 16, "glow": 0.75,
		"deform": func(p: Vector3, u: float, v: float) -> Vector3: return Vector3(p.x, p.y, p.z) * (1.0 + 0.07 * sin(u * TAU * 5.0 + v * 6.0)),
		"col": [Pal.shade(look.floor[1], 0.55), Pal.shade(look.wall[1], 0.42), Pal.shade(look.wall[1], 0.3).lerp(dawn, 0.12), dawn.lerp(look.wall[1], 0.45), dawn.lerp(Color.WHITE, 0.5)]})


static func _fill_rim(k: MeshKit, look: Dictionary, floor_n: int) -> void:
	var tones: Array = look.floor
	k.surface(func(u: float, v: float) -> Vector3:
		var a := -u * TAU
		var lump := Room.noise(cos(a) * 3.0 + 9.0, sin(a) * 3.0 + 9.0, 4)
		var r := lerpf(0.47, 1.02, v) + (lump - 0.5) * 0.12 * (1.0 - v)
		return Vector3(cos(a) * r, (0.09 + 0.12 * lump) * sin((v * 0.88 + 0.12) * PI) - 0.14 * smoothstep(0.55, 1.0, v), sin(a) * r), 34, 9,   # dives under the uneven ground
		{"col": func(_u: float, v: float, p: Vector3) -> Color:
			return Pal.shade((tones[0] as Color).lerp(tones[2], clampf(p.y * 5.0, 0.0, 1.0)), lerpf(0.5, 0.95, smoothstep(0.0, 0.35, v)))})
	var roots: Array = Props.BARK if floor_n < 3 else [Pal.WAX_DARK, Pal.WAX, Pal.WAX_LIGHT]
	for i in 8:   # a wreath: each root rises from the ground, follows the rim and slips over its edge
		var from := TAU * (i + Room.hash2(i, 3) * 0.5) / 8.0
		var turn := (1.0 if i % 3 != 0 else -1.0) * lerpf(1.3, 1.9, Room.hash2(i, 5))
		var line := []
		for q in [[0.0, 1.5, -0.2], [0.14, 1.12, 0.03], [0.36, 0.86, 0.16], [0.6, 0.7, 0.21], [0.82, 0.62, 0.18], [1.0, 0.57, 0.1], [1.12, 0.54, -0.08]]:
			var a: float = from + turn * q[0]
			line.append(Vector3(cos(a) * q[1], q[2] + 0.05 * Room.hash2(i, 9) * float(q[2] > 0.0), sin(a) * q[1]))
		Props.strand(k, line, lerpf(0.1, 0.07, Room.hash2(i, 7)), 0.03, i, roots, 7)


## The light rising out of the pit.
static func _fill_shaft(k: MeshKit) -> void:
	# one veil facing the camera, faded on every side, so that no edge of a cylinder ever shows
	k.surface(func(u: float, v: float) -> Vector3:
		return Vector3((u * 2.0 - 1.0) * lerpf(0.44, 0.95, v), v * 2.0 - 0.15, 0.3 - v * 0.9), 14, 10,
		{"col": func(u: float, v: float, _p: Vector3) -> Color: return Color(1, 1, 1, 0.4 * pow(sin(u * PI), 1.6) * smoothstep(0.05, 0.4, v) * pow(1.0 - v, 1.4))}, false)
