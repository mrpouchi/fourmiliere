extends RefCounted
## The game's few materials, shared by everything so one call lights the whole world.

const Tex := preload("res://src/kit/tex.gd")
const MAX_LIGHTS := 24

static var _solid: ShaderMaterial
static var _glass: ShaderMaterial
static var _liquid: ShaderMaterial
static var _ground: ShaderMaterial
static var _wall: ShaderMaterial
static var _glow := {}
static var _stain := {}


static func _load(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	return m


## Opaque surfaces: creatures, rooms, items.
static func solid() -> ShaderMaterial:
	if _solid == null:
		_solid = _load("res://src/shaders/solid.gdshader")
		_solid.set_shader_parameter("detail", Tex.grain())
		_solid.set_shader_parameter("sheen", Tex.sheen())
	return _solid


## The floor of the current room; its texture follows [method set_mood].
static func ground() -> ShaderMaterial:
	if _ground == null:
		_ground = _load("res://src/shaders/solid.gdshader")
		_ground.set_shader_parameter("detail", Tex.ground(1))
		_ground.set_shader_parameter("detail_strength", 0.85)
		_ground.set_shader_parameter("sheen", Tex.sheen())
	return _ground


## Walls and boulders of the current room.
static func wall() -> ShaderMaterial:
	if _wall == null:
		_wall = _load("res://src/shaders/solid.gdshader")
		_wall.set_shader_parameter("detail", Tex.wall(1))
		_wall.set_shader_parameter("detail_strength", 0.8)
		_wall.set_shader_parameter("sheen", Tex.sheen())
	return _wall


## Translucent surfaces (alpha from the vertex colour): wings, bubbles, jelly.
static func glass() -> ShaderMaterial:
	if _glass == null:
		_glass = _load("res://src/shaders/glass.gdshader")
		_glass.set_shader_parameter("detail", Tex.grain())
		_glass.set_shader_parameter("sheen", Tex.sheen())
	return _glass


## Moving translucent surfaces: honey, water, acid puddles.
static func liquid() -> ShaderMaterial:
	if _liquid == null:
		_liquid = _load("res://src/shaders/glass.gdshader")
		_liquid.set_shader_parameter("detail", Tex.grain())
		_liquid.set_shader_parameter("sheen", Tex.sheen())
		_liquid.set_shader_parameter("scroll", Vector2(0.03, 0.05))
		_liquid.set_shader_parameter("ripple", 1.0)
	return _liquid


## Additive light. [param shape]: "halo", "star" or "" for the bare mesh.
static func glow(shape := "halo") -> ShaderMaterial:
	if not _glow.has(shape):
		_glow[shape] = _shaped("res://src/shaders/glow.gdshader", shape)
	return _glow[shape]


## Paint on the ground. [param shape]: "disc", "halo" or "" for the bare mesh.
static func stain(shape := "disc") -> ShaderMaterial:
	if not _stain.has(shape):
		_stain[shape] = _shaped("res://src/shaders/stain.gdshader", shape)
	return _stain[shape]


static func _shaped(path: String, shape: String) -> ShaderMaterial:
	var m := _load(path)
	m.set_shader_parameter("use_shape", shape != "")
	if shape != "":
		m.set_shader_parameter("shape", {"halo": Tex.halo, "disc": Tex.disc, "star": Tex.star}[shape].call())
	return m


static func _lit() -> Array:
	return [solid(), ground(), wall(), glass(), liquid()]


## Sets the ambience of floor [param floor_n] from its [constant Pal.FLOORS] entry.
static func set_mood(floor_n: int, look: Dictionary) -> void:
	ground().set_shader_parameter("detail", Tex.ground(floor_n))
	wall().set_shader_parameter("detail", Tex.wall(floor_n))
	for m: ShaderMaterial in _lit():
		m.set_shader_parameter("key_col", _vec(look.key) * look.key_energy)
		m.set_shader_parameter("sky_col", _vec(look.sky))
		m.set_shader_parameter("ground_col", _vec(look.ground))
		m.set_shader_parameter("fog_col", _vec(look.fog))


## Point lights for this frame: [param lights] holds [position: Vector3, radius, colour, energy].
static func set_lights(lights: Array) -> void:
	var pos := PackedVector4Array()
	var col := PackedVector4Array()
	pos.resize(MAX_LIGHTS)
	col.resize(MAX_LIGHTS)
	var n := mini(lights.size(), MAX_LIGHTS)
	for i in n:
		var l: Array = lights[i]
		pos[i] = Vector4(l[0].x, l[0].y, l[0].z, l[1])
		var c := (l[2] as Color).srgb_to_linear()
		col[i] = Vector4(c.r, c.g, c.b, 0.0) * l[3]
	for m: ShaderMaterial in _lit():
		m.set_shader_parameter("l_pos", pos)
		m.set_shader_parameter("l_col", col)
		m.set_shader_parameter("l_count", n)


## Distance at which the fog starts and where it is total, for the current camera.
static func set_fog(from: float, to: float) -> void:
	for m: ShaderMaterial in _lit():
		m.set_shader_parameter("fog_range", Vector2(from, to))


static func _vec(c: Color) -> Vector3:
	var l := c.srgb_to_linear()
	return Vector3(l.r, l.g, l.b)
