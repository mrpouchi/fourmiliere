extends Node3D
## Base of every animated model: a tree of rigid parts built from code and moved by code.
## A model extends this, builds its parts in [method build], and moves them in [method pose].
## The model's root sits on the ground at the actor's position and turns to face it (-Z forward).

const MeshKit := preload("res://src/kit/mesh_kit.gd")
const Mats := preload("res://src/kit/mats.gd")
const Pal := preload("res://src/kit/pal.gd")
const Legs := preload("res://src/view/legs.gd")

## Meshes built once per model kind and shared by every copy.
static var _meshes := {}

var body: Node3D          # everything that bobs and leans; legs stay outside it
var legs: Legs
var parts: Array[GeometryInstance3D] = []
var time := 0.0
var size := 1.0                    # scale applied by the caller
var shadow := Vector2(0.8, 1.1)    # contact shadow, width and length in tiles
var death_time := 0.55             # seconds the death animation lasts
var _flash := Color(1, 1, 1, 0)
var _tint := Color.WHITE


func _init() -> void:
	body = Node3D.new()
	add_child(body)
	build()


## Override: create the parts.
func build() -> void:
	pass


## Override: move the parts. [param s] describes the actor; see design/rebuild64.md, "Pose contract".
@warning_ignore("unused_parameter")
func pose(s: Dictionary, dt: float) -> void:
	pass


## A shared mesh: [param f](kit) fills it the first time [param key] is asked for.
static func shared(key: String, f: Callable) -> ArrayMesh:
	if not _meshes.has(key):
		var k := MeshKit.new()
		f.call(k)
		_meshes[key] = k.commit()
	return _meshes[key]


## Adds a mesh part under [param parent] with its pivot at [param at]. [param mat] defaults to solid.
func part(parent: Node3D, mesh: Mesh, at := Vector3.ZERO, mat: Material = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat if mat != null else Mats.solid()
	m.position = at
	parent.add_child(m)
	parts.append(m)
	return m


## An empty pivot.
func joint(parent: Node3D, at := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.position = at
	parent.add_child(n)
	return n


func make_legs() -> Legs:
	legs = Legs.new()
	add_child(legs)
	return legs


## White (or [param col]) hit flash, 0..1.
func flash(k: float, col := Color.WHITE) -> void:
	var c := Color(col, clampf(k, 0.0, 1.0))
	if c == _flash:
		return
	_flash = c
	_each(func(g: GeometryInstance3D) -> void: g.set_instance_shader_parameter("flash", c))


## Multiplies the model's paint (freeze blue, venom violet, champion gold).
func tint(col: Color) -> void:
	if col == _tint:
		return
	_tint = col
	_each(func(g: GeometryInstance3D) -> void: g.set_instance_shader_parameter("tint", col))


## Eats the model away, 0 = whole, 1 = gone.
func dissolve(k: float) -> void:
	_each(func(g: GeometryInstance3D) -> void: g.set_instance_shader_parameter("dissolve", k))


func _each(f: Callable) -> void:
	for g in parts:
		f.call(g)
	if legs != null:
		for g in legs.get_children():
			f.call(g)


## Default entrance: the creature digs itself out of the ground, [param k] from 1 to 0.
func appear(k: float) -> void:
	position.y = -0.55 * k * k
	var sq := 1.0 + 0.25 * sin(k * PI)
	body.scale = Vector3(2.0 - sq, sq, 2.0 - sq)


## Default death: a hop, a roll onto the back and legs that fold, [param k] from 0 to 1.
## [param rest] is the body's standing height. Call it after the living pose is set.
func collapse(k: float, rest: float) -> void:
	if legs != null:
		legs.curl = _ease(minf(1.0, k * 1.6))
	if k <= 0.0:
		return
	var f := _ease(minf(1.0, k * 1.9))
	body.rotation = body.rotation.lerp(Vector3(0.1, 0.2, PI * 0.94), f)
	body.position.y = lerpf(rest, rest * 0.62, f) + sin(minf(1.0, k * 1.9) * PI) * 0.38
	if legs != null:
		legs.transform = body.transform * Transform3D(Basis.IDENTITY, Vector3(0, -rest, 0))


static func _ease(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


## A damped spring for secondary motion: returns [value, velocity].
static func spring(x: float, v: float, target: float, stiffness: float, damping: float, dt: float) -> Array:
	v += (stiffness * (target - x) - damping * v) * dt
	return [x + v * dt, v]
