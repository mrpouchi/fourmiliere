extends RefCounted
## The pieces effects are made of, and the meshes of shots, eggs and patches. Every mesh is built
## once. Pieces are painted in greys: the colour of each copy multiplies them. -Z is forward.

const MeshKit := preload("res://src/kit/mesh_kit.gd")
const Mats := preload("res://src/kit/mats.gd")
const Tex := preload("res://src/kit/tex.gd")
const Pal := preload("res://src/kit/pal.gd")

const CRUMB := 0               # a lump of earth or stone
const SHARD := 1               # a curved plate of shell
const DROP := 2                # a tear of liquid, tail behind
const PETAL := 3
const PUFF := 4                # a rolling ball of dust
const LOBE := 5                # a tongue of fire
const NUGGET := 6              # a cut crumb of gold
const SPORE := 7
const STAR := 8                # light: four-pointed
const HALO := 9                # light: round and soft
const BALL := 10               # a rolling ball of fire
const COUNT := 11
## The most copies of each shape on screen.
const LIMIT := [170, 130, 260, 90, 110, 130, 90, 60, 90, 60, 110]

const LIGHT := Color(1.0, 1.0, 1.0)
const HALF := Color(0.74, 0.7, 0.76)
const DARK := Color(0.42, 0.36, 0.46)

static var _meshes := {}
static var _materials := {}


## The mesh of the piece [param shape].
static func mesh(shape: int) -> Mesh:
	match shape:
		CRUMB:
			return built("crumb", _crumb)
		SHARD:
			return built("shard", _shard)
		DROP:
			return built("drop", _drop)
		PETAL:
			return built("petal", _petal)
		PUFF:
			return built("puff", _puff)
		LOBE:
			return built("lobe", _lobe)
		NUGGET:
			return built("nugget", _nugget)
		SPORE:
			return built("spore", _spore)
		BALL:
			return built("ball", _ball)
	return quad()


## The material of the piece [param shape].
static func material(shape: int) -> Material:
	match shape:
		LOBE, BALL:
			return shader("fire", 2)
		PUFF:
			return shader("puff", 1)
		STAR:
			return Mats.glow("star")
		HALO:
			return Mats.glow("halo")
	return Mats.solid()


## A mesh made once by [param f](kit).
static func built(key: String, f: Callable) -> Mesh:
	if not _meshes.has(key):
		var k := MeshKit.new()
		f.call(k)
		_meshes[key] = k.commit()
	return _meshes[key]


## A square of one tile standing in the XY plane.
static func quad() -> Mesh:
	if not _meshes.has("quad"):
		_meshes["quad"] = QuadMesh.new()
	return _meshes["quad"]


## A square of one tile lying on the ground, the top of its picture toward -Z.
static func flat() -> Mesh:
	if not _meshes.has("flat"):
		var q := QuadMesh.new()
		q.orientation = PlaneMesh.FACE_Y
		_meshes["flat"] = q
	return _meshes["flat"]


## The material of the shader src/view/fx/[param name].gdshader. [param order] sorts what lies on the
## ground: contact shadows are at 0, lower numbers go under them.
static func shader(name: String, order := 0) -> ShaderMaterial:
	if not _materials.has(name):
		var m := ShaderMaterial.new()
		m.shader = load("res://src/view/fx/%s.gdshader" % name)
		m.render_priority = order
		m.set_shader_parameter("detail", Tex.grain())
		_materials[name] = m
	return _materials[name]


# ---- Pieces, about one unit wide -----------------------------------------------------------
static func _crumb(k: MeshKit) -> void:
	k.blob(Vector3.ZERO, Vector3(0.5, 0.42, 0.46), {"seg": 8, "ring": 5, "glow": 0.25, "deform": func(p: Vector3, _u: float, _v: float) -> Vector3:
		return p * (1.0 + 0.16 * sin(p.x * 9.0 + p.y * 5.0) + 0.13 * sin(p.z * 11.0 - p.x * 4.0)),
		"col": func(_u: float, _v: float, p: Vector3) -> Color: return HALF.lerp(LIGHT, smoothstep(-0.4, 0.2, p.y))})


static func _shard(k: MeshKit) -> void:
	k.blob(Vector3.ZERO, Vector3(0.5, 0.075, 0.36), {"seg": 8, "ring": 6, "gloss": 0.85, "deform": func(p: Vector3, _u: float, _v: float) -> Vector3:
		var narrow := 1.0 - 0.55 * smoothstep(-0.1, 0.36, p.z)
		return Vector3(p.x * narrow, p.y - p.x * p.x * 0.9 - p.z * p.z * 0.35, p.z * (1.0 + 0.25 * sin(p.x * 6.0))),
		"col": func(_u: float, _v: float, p: Vector3) -> Color: return HALF.lerp(LIGHT, smoothstep(-0.3, 0.2, p.y - p.z * 0.3))})


static func _drop(k: MeshKit) -> void:
	k.blob(Vector3.ZERO, Vector3(0.42, 0.42, 0.62), {"seg": 9, "ring": 7, "gloss": 0.9, "glow": 0.62, "deform": _tear,
		"col": func(_u: float, _v: float, p: Vector3) -> Color: return HALF.lerp(LIGHT, smoothstep(-0.3, 0.15, p.y - p.z * 0.35))})


## Pulls the back (+Z) of a ball into a tail.
static func _tear(p: Vector3, _u: float, v: float) -> Vector3:
	var thin := smoothstep(0.62, 0.0, v)
	return Vector3(p.x * (1.0 - 0.68 * thin), p.y * (1.0 - 0.68 * thin), p.z * (1.0 + 0.4 * thin))


static func _petal(k: MeshKit) -> void:
	k.blob(Vector3.ZERO, Vector3(0.27, 0.05, 0.5), {"seg": 8, "ring": 7, "gloss": 0.25, "glow": 0.85, "deform": func(p: Vector3, _u: float, _v: float) -> Vector3:
		var wide := 1.0 - 0.75 * smoothstep(0.05, -0.5, p.z)
		return Vector3(p.x * wide, p.y + absf(p.x) * 0.45 - p.z * p.z * 0.55, p.z),
		"col": func(_u: float, _v: float, p: Vector3) -> Color: return LIGHT.lerp(HALF, smoothstep(0.02, 0.2, absf(p.x)) * 0.5 + smoothstep(0.0, 0.5, p.z) * 0.6)})


static func _puff(k: MeshKit) -> void:
	k.blob(Vector3.ZERO, Vector3(0.5, 0.46, 0.5), {"seg": 14, "ring": 10, "deform": _lumps})


## Rolls three broad bumps around a ball.
static func _lumps(p: Vector3, _u: float, _v: float) -> Vector3:
	return p * (1.0 + 0.11 * sin(p.x * 7.0 + 0.6) * cos(p.y * 6.0) + 0.08 * sin(p.z * 7.0 + p.x * 3.0))


static func _ball(k: MeshKit) -> void:
	k.blob(Vector3.ZERO, Vector3(0.5, 0.5, 0.5), {"seg": 14, "ring": 10, "deform": _lumps})


static func _lobe(k: MeshKit) -> void:
	k.blob(Vector3.ZERO, Vector3(0.42, 0.42, 0.58), {"seg": 10, "ring": 8, "glow": 1.0, "deform": func(p: Vector3, u: float, v: float) -> Vector3:
		var q := _tear(p, u, v)
		return q * (1.0 + 0.13 * sin(q.x * 9.0 + q.z * 5.0) + 0.1 * sin(q.y * 11.0 - q.z * 7.0))})


static func _nugget(k: MeshKit) -> void:
	k.lathe([Vector2(0.0, -0.3), Vector2(0.34, -0.2), Vector2(0.5, 0.0), Vector2(0.34, 0.2), Vector2(0.0, 0.3)], {"seg": 6, "gloss": 1.0, "glow": 0.4,
		"facet": true, "col": func(_u: float, _v: float, p: Vector3) -> Color: return HALF.lerp(LIGHT * 1.25, smoothstep(-0.2, 0.2, p.y))})


static func _spore(k: MeshKit) -> void:
	k.blob(Vector3.ZERO, Vector3(0.36, 0.36, 0.36), {"seg": 8, "ring": 6, "glow": 0.55, "gloss": 0.2,
		"col": func(_u: float, _v: float, p: Vector3) -> Color: return DARK.lerp(LIGHT, smoothstep(-0.36, 0.2, p.y))})
	for i in 7:
		var a := i * 2.4
		var y := -0.7 + 1.5 * i / 6.0
		var d := Vector3(cos(a) * sqrt(1.0 - y * y * 0.8), y, sin(a) * sqrt(1.0 - y * y * 0.8)).normalized()
		k.blob(d * 0.4, Vector3.ONE * 0.12, {"seg": 5, "ring": 4, "glow": 0.8})


# ---- Shots ---------------------------------------------------------------------------------
## A jet of our acid: fat bright head, darker waist, a bead that trails behind.
static func _glob(k: MeshKit) -> void:
	var paint := func(_u: float, _v: float, p: Vector3) -> Color:
		return Color(0.42, 0.56, 0.36).lerp(LIGHT, smoothstep(-0.36, 0.12, p.y - p.z * 0.35))
	k.blob(Vector3(0, 0, -0.08), Vector3(0.4, 0.4, 0.55), {"seg": 12, "ring": 9, "gloss": 1.0, "glow": 0.72, "deform": _tear, "col": paint})
	k.blob(Vector3(0.03, -0.02, 0.86), Vector3(0.13, 0.13, 0.17), {"seg": 7, "ring": 5, "gloss": 1.0, "glow": 0.72, "col": paint})
	k.blob(Vector3(-0.13, 0.21, -0.3), Vector3(0.1, 0.07, 0.1), {"seg": 6, "ring": 4, "glow": 1.0, "col": Color(1.6, 1.4, 1.8)})


## Termite glue: a heavy lumpy wad with two strings pulling off.
static func _glue(k: MeshKit) -> void:
	var paint := func(_u: float, _v: float, p: Vector3) -> Color:
		return Pal.AMBER_DARK.lerp(Pal.AMBER_LIGHT, smoothstep(-0.4, 0.42, p.y - p.z * 0.25))
	k.blob(Vector3.ZERO, Vector3(0.46, 0.42, 0.48), {"seg": 12, "ring": 9, "gloss": 0.9, "glow": 0.45, "col": paint, "deform": func(p: Vector3, _u: float, _v: float) -> Vector3:
		return p * (1.0 + 0.14 * sin(p.x * 8.0 + 1.0) * cos(p.z * 7.0) + 0.1 * sin(p.y * 10.0))})
	k.tube([Vector3(0.14, 0.0, 0.34), Vector3(0.2, 0.05, 0.66), Vector3(0.12, 0.0, 0.92)], [0.15, 0.06, 0.09], {"gloss": 0.9, "glow": 0.45, "col": paint})
	k.tube([Vector3(-0.18, 0.05, 0.3), Vector3(-0.2, 0.0, 0.56), Vector3(-0.24, 0.0, 0.7)], [0.13, 0.05, 0.08], {"gloss": 0.9, "glow": 0.45, "col": paint})


## Venom: a pointed violet drop with swept-back barbs.
static func _barb(k: MeshKit) -> void:
	var paint := func(_u: float, _v: float, p: Vector3) -> Color:
		return Pal.VENOM_DARK.lerp(Color("#e7b0ff"), smoothstep(-0.36, 0.4, p.y - p.z * 0.3))
	k.blob(Vector3.ZERO, Vector3(0.36, 0.36, 0.62), {"seg": 11, "ring": 9, "gloss": 1.0, "glow": 0.5, "col": paint, "deform": func(p: Vector3, _u: float, v: float) -> Vector3:
		var tip := smoothstep(0.55, 1.0, v)
		return Vector3(p.x * (1.0 - 0.5 * tip), p.y * (1.0 - 0.5 * tip), p.z - 0.16 * tip)})
	for i in 5:
		var a := i * TAU / 5.0 + 0.3
		var d := Vector3(cos(a), sin(a), 0.0)
		k.tube([d * 0.24 + Vector3(0, 0, -0.05), d * 0.5 + Vector3(0, 0, 0.2), d * 0.62 + Vector3(0, 0, 0.55)], [0.13, 0.08, 0.004], {"seg": 5, "gloss": 0.6, "glow": 0.45, "col": [Pal.VENOM, Pal.VENOM_DARK, Pal.BONE]})


# ---- Ground things --------------------------------------------------------------------------
## A worker's egg, lying down: half a tile long at size 1, resting on the ground.
static func _egg(k: MeshKit) -> void:
	k.push_at(Vector3(0.0, 0.15, 0.2), Vector3(-1.15, 0.0, 0.0))
	k.lathe([Vector2(0.0, 0.0), Vector2(0.11, 0.015), Vector2(0.18, 0.09), Vector2(0.2, 0.2), Vector2(0.175, 0.35), Vector2(0.1, 0.48), Vector2(0.0, 0.53)], {"seg": 14, "ring": 15, "gloss": 0.55, "glow": 0.12,
		"col": func(u: float, v: float, _p: Vector3) -> Color:
			var c := Pal.CREAM_DARK.lerp(Pal.SILK, smoothstep(0.0, 0.55, v))
			var fleck := sin(u * 31.0 + v * 17.0) * sin(u * 13.0 - v * 29.0)
			return c.lerp(Pal.WHEAT, smoothstep(0.55, 0.8, fleck) * 0.7)})
	k.pop()


## The funnel of a silk trap, one tile in radius: a sheet hung from its rim, sinking to a hole.
static func _funnel(k: MeshKit) -> void:
	k.surface(func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var scallop := 1.0 - 0.13 * absf(sin(a * 4.5)) * v
		var r := (0.12 + 0.88 * v) * scallop
		return Vector3(-sin(a) * r, 0.05 + 0.27 * pow(v, 1.7) * (0.75 + 0.25 * absf(cos(a * 4.5))), cos(a) * r), 36, 8)


## One slab of the crust a shock wave lifts, about one tile along X: a long slope behind (+Z), a broken
## edge in front (-Z).
static func _ridge(k: MeshKit) -> void:
	k.surface(func(u: float, v: float) -> Vector3:
		var x := 0.5 - u
		var jag := 0.8 + 0.2 * sin(x * 13.0 + 1.0) + 0.13 * sin(x * 29.0)
		var side := 1.0 - pow(absf(x) * 2.0, 3.0) * 0.45
		var rise := smoothstep(0.0, 0.7, v) if v < 0.7 else 1.0 - smoothstep(0.7, 1.0, v)
		return Vector3(x * (1.12 - 0.2 * rise), rise * 0.42 * jag * side - 0.03, lerpf(0.5, -0.12, v) - 0.07 * sin(x * 9.0) * rise), 8, 10,
		{"glow": 0.12, "col": func(u: float, v: float, _p: Vector3) -> Color:
			var edge := smoothstep(0.35, 0.62, v) * (1.0 - smoothstep(0.7, 0.8, v))
			return HALF.lerp(LIGHT * 1.25, edge).lerp(DARK * 0.7, smoothstep(0.72, 0.9, v)) * (1.0 - 0.25 * pow(absf(u - 0.5) * 2.0, 4.0))}, false)


## The bubble of the glass shell, radius 1.
static func _bubble(k: MeshKit) -> void:
	k.blob(Vector3.ZERO, Vector3.ONE, {"seg": 28, "ring": 18})


## The meshes that are not pieces, by name: glob glue barb egg funnel ridge bubble.
static func thing(name: String) -> Mesh:
	return built(name, {"glob": _glob, "glue": _glue, "barb": _barb, "egg": _egg, "funnel": _funnel, "ridge": _ridge, "bubble": _bubble}[name])
