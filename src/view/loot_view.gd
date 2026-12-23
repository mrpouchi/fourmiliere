extends Node3D
## The loot of the current room: offers floating over their stands, seed-pod chests, and pickups that
## pop out, bounce and rush to the queen. Reads the room every frame, so whatever the rules add
## (a boss trophy, a chest, a crumb) makes its own entrance, and whatever they remove flies to her.

const MeshKit := preload("res://src/kit/mesh_kit.gd")
const Mats := preload("res://src/kit/mats.gd")
const Pal := preload("res://src/kit/pal.gd")
const Items := preload("res://src/view/models/items.gd")
const Bench := preload("res://src/view/models/items/bench.gd")
const Furniture := preload("res://src/view/models/items/furniture.gd")
const Content := preload("res://src/sim/content.gd")
const Sparks := preload("res://src/view/loot_sparks.gd")

const UNIT := 1.0 / 16.0
const STANDS := {"treasure": "root", "boss": "root", "curse": "thorn"}   # anything else: river stones
const ITEM_SIZE := 1.2
const FLOAT := 0.7                 # item centre above its stand
const BOARD_SIZE := 1.4
const TWIRL_EVERY := 5.2           # seconds between two full turns
const TAKE_TIME := 0.42
const LID_OPEN := -2.05
## Size, colour and hop of each pickup.
const DROPS := {
	"food": [0.5, Pal.GOLD, 0.6], "bigfood": [0.74, Pal.GOLD, 0.7], "heart": [0.62, Pal.HEART, 0.75],
	"egg": [0.6, Pal.SILK, 0.7], "key": [0.7, Pal.AMBER_LIGHT, 0.8],
}


## An offer: the stand, what floats over it and, in a shop, the price board.
class Stand:
	var node: Node3D
	var base: MeshInstance3D
	var item: Node3D               # tipped toward the camera; its child turns
	var ring: MeshInstance3D
	var halo: MeshInstance3D
	var board: Node3D
	var figures: MeshInstance3D
	var stars: Array[MeshInstance3D] = []
	var top := 0.4
	var col := Color.WHITE
	var price := -1
	var age := 99.0                # seconds since it appeared, or since a long time
	var gone := 0.0                # seconds since the offer was taken, 0 = still there
	var shake := 0.0
	var near := 0.0


class Chest:
	var node: Node3D
	var lid: Node3D
	var glow: MeshInstance3D
	var age := 99.0
	var angle := 0.0
	var speed := 0.0
	var opened := -1.0             # seconds since it opened, -1 = shut


class Drop:
	var node: Node3D
	var item: Node3D
	var shadow: MeshInstance3D
	var halo: MeshInstance3D
	var kind := ""
	var at := Vector2.ZERO         # where the rules last had it
	var pace := 0.0                # smoothed speed, tiles per second
	var trail := 0.0


static var _meshes := {}
static var _quad: QuadMesh
static var _flat: QuadMesh

var _room = null
var _stands := {}                  # pedestal id -> Stand
var _chests := {}
var _drops := {}
var _flying: Array[Dictionary] = []  # {node, from, t, time, arc, col, sparks}
var _spent := {}                   # room id -> [[position, style]]: stands left empty
var _run_id := 0
var _sparks: Sparks
var _t := 0.0


func _init() -> void:
	if _quad == null:
		_quad = QuadMesh.new()
		_flat = QuadMesh.new()
		_flat.orientation = PlaneMesh.FACE_Y
	_sparks = Sparks.new()
	add_child(_sparks)


# ---- Building -------------------------------------------------------------------------------
## Shows the loot of [param room], all of it already in place.
func build(room, run) -> void:
	for n in get_children():
		if n != _sparks:
			n.queue_free()
	_stands.clear()
	_chests.clear()
	_drops.clear()
	_flying.clear()
	_sparks.clear()
	if _run_id != run.get_instance_id():
		_run_id = run.get_instance_id()
		_spent.clear()
	_room = room
	var list := []
	for p: Dictionary in room.pedestals:
		list.append(p.item if p.what == "item" else p.what)
	Items.prepare(list)
	for q: Array in _spent.get(room.id, []):
		_add_base(self, q[1]).position = q[0]
	for p: Dictionary in room.pedestals:
		_add_stand(p, 99.0)
	for c: Dictionary in room.chests:
		_add_chest(c, 99.0)
	for p: Dictionary in room.pickups:
		_add_drop(p)


## A furniture mesh, built the first time it is needed. [param f] fills a [Bench].
static func _mesh_of(key: String, f: Callable) -> ArrayMesh:
	if not _meshes.has(key):
		var b := Bench.new()
		f.call(b)
		_meshes[key] = b.solid.commit()
	return _meshes[key]


## A flat ring of light, bright in its middle line, broken by three thin gaps. Painted over the room and
## not added to it: the colour of a rarity must stay the same on a red floor and on a blue one.
static func _ring_mesh() -> ArrayMesh:
	if not _meshes.has("ring"):
		var k := MeshKit.new()
		k.surface(func(u: float, v: float) -> Vector3:
			var r := lerpf(0.4, 0.56, u)
			return Vector3(cos(v * TAU) * r, 0, sin(v * TAU) * r), 6, 60,
			{"glow": 1.0, "col": func(u: float, v: float, _p: Vector3) -> Color:
				var line := pow(sin(PI * clampf(u, 0.0, 1.0)), 2.5)
				return Color(1, 1, 1, line * smoothstep(0.0, 0.1, absf(fposmod(v * 3.0, 1.0) - 0.5)))}, false)
		_meshes["ring"] = k.commit()
	return _meshes["ring"]


func _add(parent: Node3D, mesh: Mesh, mat: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = at
	parent.add_child(m)
	return m


## A soft disc on the ground: shadow (dark, painted) or light (added).
func _patch(parent: Node3D, size: Vector2, col: Color, light: bool, y := 0.06) -> MeshInstance3D:
	var m := _add(parent, _flat, Mats.glow() if light else Mats.stain(), Vector3(0, y, 0))
	m.scale = Vector3(size.x, 1, size.y)
	m.set_instance_shader_parameter("tint", col)
	return m


## A light disc that faces the camera.
func _aura(parent: Node3D, size: float, col: Color, at: Vector3) -> MeshInstance3D:
	var m := _add(parent, _quad, Mats.glow(), at)
	m.transform = Transform3D(Sparks.FACING.scaled(Vector3.ONE * size), at)
	m.set_instance_shader_parameter("tint", col)
	return m


func _add_base(parent: Node3D, style: String) -> MeshInstance3D:
	var m := _add(parent, _mesh_of(style, Callable(Furniture, style)), Mats.solid())
	_patch(m, Vector2(1.35, 1.2), Color(0.02, 0.0, 0.03, 0.6), false, 0.055)
	return m


func _style(p: Dictionary) -> String:
	return "stump" if p.kind == "shop" else STANDS.get(_room.type, "stone")


func _add_stand(p: Dictionary, age: float) -> void:
	var s := Stand.new()
	var style := _style(p)
	s.age = age
	s.top = Furniture.TOP[style]
	s.node = Node3D.new()
	s.node.position = Vector3(p.pos.x * UNIT, 0, p.pos.y * UNIT)
	add_child(s.node)
	s.base = _add_base(s.node, style)
	var id: String = p.item if p.what == "item" else p.what
	var rarity: int = Content.ITEMS[id].rarity if p.what == "item" else -1
	s.col = Pal.RARITY[rarity] if rarity >= 0 else DROPS[id][1]
	s.halo = _patch(s.node, Vector2(2.5, 2.3), Color(s.col, 0.0), true, 0.058)
	s.ring = _add(s.node, _ring_mesh(), Mats.glass(), Vector3(0, s.top + 0.03, 0))
	_patch(s.base, Vector2(0.5, 0.42), Color(0.02, 0.0, 0.03, 0.55), false, s.top + 0.02)
	s.item = Node3D.new()
	s.item.rotation.x = Items.TIP + 0.1
	s.item.add_child(Items.upright(id))
	s.node.add_child(s.item)
	for i in [0, 0, 0, 3, 5][maxi(0, rarity)]:
		s.stars.append(_add(s.node, _quad, Mats.glow("star")))
	if p.kind == "shop":
		s.board = Node3D.new()
		s.board.position = Vector3(0, 0.34, 0.66)
		s.board.rotation.x = Items.TIP + 0.12
		s.board.scale = Vector3.ONE * BOARD_SIZE
		s.node.add_child(s.board)
		_add(s.board, _mesh_of("board", Furniture.board), Mats.solid())
		s.figures = _add(s.board, null, Mats.solid())
	if p.sold:
		s.gone = 99.0
		s.item.visible = false
	_stands[p.id] = s


func _add_chest(c: Dictionary, age: float) -> void:
	var s := Chest.new()
	s.age = age
	s.node = Node3D.new()
	s.node.position = Vector3(c.pos.x * UNIT, 0, c.pos.y * UNIT)
	add_child(s.node)
	_patch(s.node, Vector2(1.5, 1.1), Color(0.02, 0.0, 0.03, 0.6), false)
	_add(s.node, _mesh_of("chest_body", Furniture.chest_body), Mats.solid())
	s.lid = Node3D.new()
	s.lid.position = Furniture.HINGE
	s.node.add_child(s.lid)
	_add(s.lid, _mesh_of("chest_lid", Furniture.chest_lid), Mats.solid())
	s.glow = _aura(s.node, 1.5, Color(Pal.GOLD, 0.0), Vector3(0, 0.45, 0.05))
	if c.open:
		s.angle = LID_OPEN
		s.opened = 99.0
	_chests[c.id] = s


func _add_drop(p: Dictionary) -> void:
	var s := Drop.new()
	s.kind = p.kind
	s.at = p.pos
	s.node = Node3D.new()
	s.node.position = Vector3(p.pos.x * UNIT, 0, p.pos.y * UNIT)
	add_child(s.node)
	var size: float = DROPS[p.kind][0]
	s.shadow = _patch(s.node, Vector2(size, size * 0.8), Color(0.02, 0.0, 0.03, 0.55), false)
	s.halo = _patch(s.node, Vector2.ONE * size * 2.6, Color(DROPS[p.kind][1], 0.22), true, 0.07)
	s.item = Node3D.new()
	s.item.rotation.x = Items.TIP + 0.1
	s.item.scale = Vector3.ONE * size
	s.item.add_child(Items.upright(p.kind))
	s.node.add_child(s.item)
	_drops[p.id] = s


# ---- Every frame ----------------------------------------------------------------------------
## Follows the loot of the room. [param dt] is 0 while the game is frozen.
func update(run, dt: float) -> void:
	if _room == null:
		return
	_t += dt
	var queen := Vector3(run.queen.pos.x * UNIT, 0.45, run.queen.pos.y * UNIT)
	_update_stands(run, dt)
	_update_chests(dt)
	_update_drops(dt)
	_update_flying(queen, dt)
	_sparks.update(dt)


func _update_stands(run, dt: float) -> void:
	var here := {}
	var offer = run.near_offer() if run.room == _room else null
	for p: Dictionary in _room.pedestals:
		here[p.id] = true
		if not _stands.has(p.id):
			_add_stand(p, 0.0)
		var s: Stand = _stands[p.id]
		if p.sold and s.gone == 0.0:
			_take(s)
		if s.board != null:
			_update_board(s, p, run.food >= p.price)
		s.near = move_toward(s.near, 1.0 if offer != null and offer.id == p.id else 0.0, dt * 5.0)
	for id: int in _stands:
		var s: Stand = _stands[id]
		if not here.has(id) and s.gone == 0.0:
			_take(s)
			if not _spent.has(_room.id):
				_spent[_room.id] = []
			_spent[_room.id].append([s.node.position, STANDS.get(_room.type, "stone")])
		_pose_stand(s, id, dt)


## The offer leaves its stand for the queen.
func _take(s: Stand) -> void:
	s.gone = 0.001
	var from := s.node.position + s.item.position
	s.node.remove_child(s.item)
	add_child(s.item)
	s.item.position = from
	_flying.append({"node": s.item, "from": from, "t": 0.0, "time": TAKE_TIME, "arc": 0.9, "size": ITEM_SIZE, "col": s.col, "sparks": 10})


func _pose_stand(s: Stand, id: int, dt: float) -> void:
	s.age += dt
	var rise := _back(clampf(s.age / 0.4, 0.0, 1.0))
	s.base.position.y = (rise - 1.0) * (s.top + 0.35)
	if s.board != null:
		s.board.visible = s.age > 0.2
	s.shake = maxf(0.0, s.shake - dt * 2.6)
	if s.gone > 0.0:
		s.gone += dt
		var left := maxf(0.0, 1.0 - s.gone * 3.0)
		_shine(s, left, 1.0 + (1.0 - left) * 0.9)
		for star in s.stars:
			star.visible = false
		return
	# the item falls onto the stand, bounces once, then floats
	var k := clampf((s.age - 0.25) / 0.55, 0.0, 1.0)
	var phase := _t * 1.9 + id * 1.3
	s.item.visible = k > 0.0
	s.item.position = Vector3(sin(s.shake * 34.0) * 0.09 * s.shake, s.top + FLOAT + sin(phase) * 0.04 * k + 0.08 * s.near + (1.0 - _bounce(k)) * 1.7, 0.0)
	s.item.scale = Vector3.ONE * ITEM_SIZE * (0.35 + 0.65 * _ease(k * 1.8)) * (1.0 + 0.1 * _ease(s.near))
	# mostly face to the camera, swaying, with a full turn now and then
	var beat := fposmod(_t + id * 1.7, TWIRL_EVERY)
	(s.item.get_child(0) as Node3D).rotation.y = sin(phase * 0.55) * 0.34 + TAU * _ease(beat / 0.9)
	_shine(s, _ease((k - 0.5) * 2.0), 1.0)
	for i in s.stars.size():
		var a := i * 2.4 + floorf(_t * 0.7 + i * 0.37) * 1.9
		var life := fposmod(_t * 0.7 + i * 0.37, 1.0)
		var size := sin(life * PI) * 0.34 * k
		s.stars[i].transform = Transform3D(Sparks.FACING.scaled(Vector3.ONE * maxf(size, 0.001)),
			s.item.position + Sparks.FACING * Vector3(cos(a) * 0.52, sin(a) * 0.46, 0.35))
		s.stars[i].set_instance_shader_parameter("tint", Color(s.col.lerp(Color.WHITE, 0.6), 1.0))


## Ring and ground light at strength [param k]; [param wide] spreads the ring as it fades.
func _shine(s: Stand, k: float, wide: float) -> void:
	var pulse := 0.85 + 0.15 * sin(_t * 2.3)
	s.ring.rotation.y = _t * 0.5
	s.ring.scale = Vector3(wide, 1, wide)
	s.ring.set_instance_shader_parameter("tint", Color(s.col, k * pulse * (0.9 + 0.5 * s.near)))
	s.halo.set_instance_shader_parameter("tint", Color(s.col, k * 0.26 * pulse))


func _update_board(s: Stand, p: Dictionary, can_pay: bool) -> void:
	var shown: int = p.price if s.gone < 0.18 else -2
	if shown != s.price:
		s.price = shown
		s.figures.mesh = _mesh_of("price%d" % shown, Furniture.price.bind(shown) if shown >= 0 else Furniture.sold)
	# the board turns over once when the goods are gone
	var turn := clampf(s.gone / 0.36, 0.0, 1.0) if s.gone < 90.0 else 1.0
	s.board.scale.x = maxf(0.05, absf(cos(turn * PI))) * BOARD_SIZE
	s.board.position.x = sin(s.shake * 34.0) * 0.05 * s.shake
	s.figures.set_instance_shader_parameter("tint", Color.WHITE if can_pay or shown < 0 else Color(0.8, 0.6, 0.58))


func _update_chests(dt: float) -> void:
	for c: Dictionary in _room.chests:
		if not _chests.has(c.id):
			_add_chest(c, 0.0)
		var s: Chest = _chests[c.id]
		s.age += dt
		if c.open and s.opened < 0.0:
			s.opened = 0.0
			_sparks.burst(s.node.position + Vector3(0, 0.5, 0), Pal.AMBER_LIGHT, 9, 1.0)
		if s.opened >= 0.0:
			s.opened += dt
		_pose_chest(s, c.id, dt)


func _pose_chest(s: Chest, id: int, dt: float) -> void:
	var fall := clampf(s.age / 0.5, 0.0, 1.0)
	var squash := 0.0
	if s.age < 0.9:  # it lands with its weight
		squash = 0.22 * sin(clampf((s.age - 0.2) / 0.45, 0.0, 1.0) * PI) * float(s.age > 0.2)
	if s.opened >= 0.0 and s.opened < 0.5:
		squash = 0.2 * sin(s.opened / 0.5 * TAU) * (1.0 - s.opened * 2.0)
	s.node.position.y = (1.0 - _bounce(fall)) * 2.2
	s.node.scale = Vector3(1.0 + squash * 0.6, 1.0 - squash, 1.0 + squash * 0.6)
	var rattle := 0.0
	if s.opened < 0.0:  # shut: something stirs inside from time to time
		var beat := fposmod(_t + id * 0.9, 3.4)
		rattle = sin(beat * 38.0) * maxf(0.0, 0.35 - beat) if s.age > 1.0 else 0.0
	s.node.rotation.z = rattle * 0.14
	var target := LID_OPEN if s.opened > 0.06 else -maxf(0.0, rattle) * 0.4
	var left := dt
	while left > 0.0:  # small steps keep the stiff spring stable
		var h := minf(left, 0.008)
		s.speed += (170.0 * (target - s.angle) - 11.0 * s.speed) * h
		s.angle += s.speed * h
		left -= h
	s.lid.rotation.x = minf(0.0, s.angle)
	var shine := _chest_glow(s)
	s.glow.set_instance_shader_parameter("tint", Color(Pal.GOLD, 0.5 * shine))


## How much light still comes out of an open chest, 0..1.
func _chest_glow(s: Chest) -> float:
	return 0.0 if s.opened < 0.0 else _ease(s.opened / 0.15) * (1.0 - _ease((s.opened - 0.5) / 1.6))


func _update_drops(dt: float) -> void:
	var here := {}
	for p: Dictionary in _room.pickups:
		here[p.id] = true
		if not _drops.has(p.id):
			_add_drop(p)
		_pose_drop(_drops[p.id], p, dt)
	for id: int in _drops.keys():
		if here.has(id):
			continue
		var s: Drop = _drops[id]
		s.shadow.visible = false
		s.halo.visible = false
		var size: float = DROPS[s.kind][0]
		_flying.append({"node": s.node, "from": s.node.position, "t": 0.0, "time": 0.1, "arc": 0.0, "size": 1.0, "col": DROPS[s.kind][1], "sparks": 3 if size < 0.55 else 6})
		_drops.erase(id)


func _pose_drop(s: Drop, p: Dictionary, dt: float) -> void:
	var size: float = DROPS[s.kind][0]
	var to := Vector3(p.pos.x * UNIT, 0, p.pos.y * UNIT)
	if dt > 0.0:
		s.pace = lerpf(s.pace, minf(24.0, s.at.distance_to(p.pos) * UNIT / dt), 1.0 - exp(-dt * 14.0))
		s.at = p.pos
	s.node.position = s.node.position.lerp(to, 1.0 - exp(-dt * 34.0))
	var hop: float = DROPS[s.kind][2]
	var y := 0.0
	if p.t < 0.45:
		var k: float = p.t / 0.45
		y = hop * 4.0 * k * (1.0 - k)
	elif p.t < 0.68:
		var k: float = (p.t - 0.45) / 0.23
		y = hop * 0.22 * 4.0 * k * (1.0 - k)
	var fly := _ease((p.t - 0.45) / 0.3) * clampf(s.pace / 2.5, 0.0, 1.0)
	var rest := size * 0.42 + sin(_t * 3.0 + s.node.get_instance_id() % 7) * 0.03
	s.item.position.y = rest + y + 0.22 * fly
	var land := clampf(1.0 - absf(p.t - 0.47) / 0.07, 0.0, 1.0) * 0.28
	s.item.scale = Vector3(1.0 + land * 0.6, 1.0 - land, 1.0 + land * 0.6) * size * _ease(0.25 + p.t * 6.0)
	var turn := s.item.get_child(0) as Node3D
	turn.rotation.y = sin(_t * 1.6 + s.node.get_instance_id() % 5) * 0.6
	turn.rotation.z = (1.0 - _ease(p.t / 0.6)) * TAU - fly * 0.25
	var low := 1.0 - 0.45 * clampf(y + 0.3 * fly, 0.0, 1.0)
	s.shadow.scale = Vector3(size * low, 1, size * 0.8 * low)
	s.trail += dt * s.pace * fly
	if s.trail > 0.55:
		s.trail = 0.0
		_sparks.add(s.node.position + s.item.position, Vector3(0, 0.3, 0), DROPS[s.kind][1], 0.2, 0.3)


func _update_flying(queen: Vector3, dt: float) -> void:
	for i in range(_flying.size() - 1, -1, -1):
		var f := _flying[i]
		f.t += dt
		var k: float = clampf(f.t / f.time, 0.0, 1.0)
		var n: Node3D = f.node
		var e := k * k * (1.6 - 0.6 * k)
		n.position = (f.from as Vector3).lerp(queen, e) + Vector3(0, sin(k * PI) * f.arc, 0)
		n.scale = Vector3.ONE * f.size * lerpf(1.0, 0.12, k * k) * (1.0 + 0.25 * sin(minf(1.0, k * 3.0) * PI) * float(f.arc > 0.0))
		if f.arc > 0.0:
			(n.get_child(0) as Node3D).rotation.y += dt * 16.0
		if k >= 1.0:
			_sparks.burst(queen + Vector3(0, 0.15, 0), f.col, f.sparks, 0.6 if f.arc == 0.0 else 1.1)
			n.queue_free()
			_flying.remove_at(i)


# ---- What the stage asks ----------------------------------------------------------------------
## Lights for this frame: [position, radius, colour, energy] for each offer and freshly open chest.
func lights() -> Array:
	var list := []
	for s: Stand in _stands.values():
		if s.gone == 0.0 and s.age > 0.3:
			list.append([s.node.position + Vector3(0, 1.7, 1.15), 2.7, s.col.lerp(Color("#fff0d6"), 0.68), 1.15 * _ease((s.age - 0.3) * 3.0)])
	for s: Chest in _chests.values():
		var k := _chest_glow(s)
		if k > 0.01:
			list.append([s.node.position + Vector3(0, 0.7, 0.2), 3.2, Pal.GOLD, 1.8 * k])
	return list


## Reacts to a moment of the run: a refused purchase shakes the goods.
func cue(cue_name: StringName, at: Vector2, _data: Dictionary) -> void:
	if cue_name != &"denied":
		return
	for s: Stand in _stands.values():
		if Vector2(s.node.position.x, s.node.position.z).distance_to(at * UNIT) < 0.1:  # the queen herself says it too, for other reasons
			s.shake = 1.0


static func _ease(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


## Goes past the end, then settles.
static func _back(k: float) -> float:
	var q := k - 1.0
	return 1.0 + 2.7 * q * q * q + 1.7 * q * q


## Falls, bounces twice.
static func _bounce(k: float) -> float:
	if k < 0.55:
		return k * k / 0.3025
	if k < 0.85:
		var q := (k - 0.7) / 0.15
		return 1.0 - 0.14 * (1.0 - q * q)
	var q := (k - 0.925) / 0.075
	return 1.0 - 0.03 * (1.0 - q * q)
