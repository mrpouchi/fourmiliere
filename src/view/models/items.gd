extends RefCounted
## The 50 items, the pickups and the interface hearts as small objects of the ant world. Each fits a
## 0.8 tile box centred on its origin and faces +Z. Meshes are built once per id and shared.
##
## [method make] tilts the face up toward the game's high camera: just place it in a room.
## [method upright] leaves it standing, for a level camera or for a turntable tipped by [constant TIP].

const Bench := preload("res://src/view/models/items/bench.gd")
const MeshKit := preload("res://src/kit/mesh_kit.gd")
const Mats := preload("res://src/kit/mats.gd")
const Jobs := preload("res://src/kit/jobs.gd")

const BOOKS := [
	preload("res://src/view/models/items/acids.gd"),
	preload("res://src/view/models/items/body.gd"),
	preload("res://src/view/models/items/colony.gd"),
	preload("res://src/view/models/items/finds.gd"),
	preload("res://src/view/models/items/pickups.gd"),
]
const BOX := 0.8
## Turning a level model by this angle around X shows the game's camera the same view as its icon.
const TIP := -0.87

static var _built := {}
static var _lock := Mutex.new()


## Every id [method make] knows: the 50 items first, then pickups and interface pieces.
static func ids() -> Array[String]:
	var all: Array[String] = []
	for book in BOOKS:
		all.append_array(book.IDS)
	return all


## A new node showing [param id], its face turned up toward the camera of the rooms.
static func make(id: String) -> Node3D:
	var root := Node3D.new()
	var item := upright(id)
	item.rotation.x = TIP
	root.add_child(item)
	return root


## A new node showing [param id] as seen by a level camera. Spin or float it by moving the node.
static func upright(id: String) -> Node3D:
	if not _built.has(id):
		_build(id)
	var b: Dictionary = _built[id]
	var root := Node3D.new()
	var tilt := Node3D.new()
	tilt.transform = b.fit
	root.add_child(tilt)
	for layer: Array in b.layers:
		var m := MeshInstance3D.new()
		m.mesh = layer[0]
		m.material_override = _material(layer[1])
		tilt.add_child(m)
	return root


## The yaw that shows [param id] best in a still picture.
static func best_turn(id: String) -> float:
	return _built[id].turn if _built.has(id) else 0.0


## Builds the meshes of [param list] ahead of time, on all processor cores.
static func prepare(list: Array) -> void:
	var todo := list.filter(func(id: String) -> bool: return not _built.has(id))
	if todo.is_empty():
		return
	var tasks := todo.map(func(id: String) -> int: return Jobs.run(_build.bind(id)))
	for task: int in tasks:
		Jobs.wait(task)


static func _material(layer: StringName) -> ShaderMaterial:
	match layer:
		&"glass":
			return Mats.glass()
		&"light":
			return Mats.glow("")
	return Mats.solid()


static func _build(id: String) -> void:
	var bench := Bench.new()
	for book in BOOKS:
		if id in book.IDS:
			book.call("make_" + id, bench)
	var layers := []
	var box := AABB()
	var tip := Basis(Vector3.RIGHT, bench.lean)
	for pair: Array in [[bench.solid, &"solid"], [bench.glass, &"glass"], [bench.light, &"light"]]:
		var kit: MeshKit = pair[0]
		if kit.mark() == 0:
			continue
		if pair[1] != &"light":  # sparks may stick out of the box
			box = _bounds(kit, tip) if box.size == Vector3.ZERO else box.merge(_bounds(kit, tip))
		layers.append([kit.commit(), pair[1]])
	var s := BOX / maxf(maxf(box.size.x, box.size.y), box.size.z * 0.85)
	var fit := Transform3D(tip.scaled(Vector3(s, s, s)), -box.get_center() * s)
	_lock.lock()
	_built[id] = {"layers": layers, "fit": fit, "turn": bench.turn}
	_lock.unlock()


## The exact box of what [param kit] holds once turned by [param tip]. Read from the kit, not from the
## finished mesh: asking a mesh for its points waits for the main thread, which waits for us.
static func _bounds(kit: MeshKit, tip: Basis) -> AABB:
	var ends := [Vector3.INF, -Vector3.INF]
	kit.paint(func(p: Vector3, _n: Vector3, c: Color) -> Color:  # the kit's own way through its points
		var q := tip * p
		ends[0] = q.min(ends[0])
		ends[1] = q.max(ends[1])
		return c)
	return AABB(ends[0], ends[1] - ends[0])
