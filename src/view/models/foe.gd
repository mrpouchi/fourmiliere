extends "res://src/view/rig.gd"
## What every small enemy shares: it notices its own wounds and flinches, squashes on a spring,
## climbs out of a heap of broken earth when it appears, and draws its eyes the same way.

const FoeLegs := preload("res://src/view/models/foe_legs.gd")
const SOIL_UV := Vector2(0.35, 0.35)   # loose earth is plain crumbly soil, not the floor's pattern

static var _born := 0

var flinch := 0.0                 # 1 just after a wound, back to 0 in a quarter of a second
var _hp := 1.0
var _squash := Vector2.ZERO       # value, velocity: above 0 tall, below 0 flat
var _heap: MeshInstance3D


func _init() -> void:
	_born += 1
	super()
	time = fmod(_born * 1.37, 7.0)   # neighbours never breathe in step


## Call first in pose(): keeps time, notices wounds, runs the squash spring.
func feel(s: Dictionary, dt: float) -> void:
	time += dt * (0.6 if s.slow else 1.0)
	if s.hp < _hp - 0.02:   # poison eats less than this per frame and must not make it twitch
		flinch = 1.0
		kick(-2.4)
	_hp = s.hp
	flinch = maxf(0.0, flinch - dt * 4.0)
	var q := spring(_squash.x, _squash.y, 0.0, 420.0, 16.0, dt)
	_squash = Vector2(clampf(q[0], -0.45, 0.45), q[1])


## Sends an impulse into the squash spring: negative flattens (landing), positive stretches (leap).
func kick(v: float) -> void:
	_squash.y += v


## The spring as a scale that keeps the volume.
func give() -> Vector3:
	return Vector3(1.0 - _squash.x * 0.55, 1.0 + _squash.x, 1.0 - _squash.x * 0.55)


## Tilts the body nose-up by [param a] around the point [param pivot] (rig space), so a creature
## that rears stands on its back feet instead of spinning around its middle.
func tilt(a: float, pivot: Vector3) -> void:
	body.position = pivot + (body.position - pivot).rotated(Vector3.RIGHT, a)
	body.rotation.x += a


## Entrance of the walkers: the ground breaks open, the creature climbs out, the earth settles.
## [param k] goes from 1 to 0; [param depth] is how deep it starts.
func climb_out(k: float, depth := 0.75) -> void:
	if k <= 0.0:
		if _heap != null:
			_heap.queue_free()
			_heap = null
		return
	if _heap == null:
		_heap = earth(self, heap_mesh(floor_number()))
	var up := _ease((1.0 - k) * 1.5 - 0.2)
	var buried := 0.5 * (1.0 - _ease((1.0 - k) * 4.5))   # nothing shows before the earth has broken
	position.y = -depth * (1.0 - up) - buried + 0.16 * sin(clampf((1.0 - k) * 1.5 - 0.35, 0.0, 1.0) * PI)
	if legs != null:
		legs.curl = maxf(legs.curl, 1.0 - _ease((0.62 - k) * 2.6 + 0.4))
	body.rotation.x += 0.7 * (1.0 - up)
	body.position.z += 0.4 * (1.0 - up)
	var swell := _ease((1.0 - k) * 4.0) * _ease(k * 3.2)
	_heap.position.y = -position.y / maxf(0.01, scale.y) - 0.12 * (1.0 - swell)
	_heap.scale = Vector3(0.75 + 0.25 * swell, 0.02 + swell, 0.75 + 0.25 * swell) * 1.05


## Adds a mesh made of the room's own earth. It stays out of [member parts]: a hit flash or a tint on
## the creature must not colour the ground it stands in.
func earth(parent: Node3D, mesh: Mesh, at := Vector3.ZERO) -> MeshInstance3D:
	var m := part(parent, mesh, at)
	parts.erase(m)
	return m


## Which floor's colours the ground material carries now (1 to 3): loose earth copies them.
static func floor_number() -> int:
	var fog = Mats.ground().get_shader_parameter("fog_col")
	if fog is Vector3:
		for n in [2, 3]:
			var c: Color = (Pal.FLOORS[n].fog as Color).srgb_to_linear()
			if (fog as Vector3).distance_to(Vector3(c.r, c.g, c.b)) < 0.0005:
				return n
	return 1


## A ring of broken earth around a dark hole, about one tile wide.
static func heap_mesh(floor_n: int) -> ArrayMesh:
	return shared("foe_heap%d" % floor_n, func(k: MeshKit) -> void:
		var tones: Array = Pal.FLOORS[floor_n].floor
		k.lathe([Vector2(0.7, -0.03), Vector2(0.58, 0.012), Vector2(0.47, 0.06), Vector2(0.38, 0.115), Vector2(0.31, 0.105), Vector2(0.26, 0.05), Vector2(0.0, 0.04)],
			{"seg": 20, "uv": SOIL_UV * 3.0, "deform": func(p: Vector3, u: float, _v: float) -> Vector3:
				var n := 1.0 + 0.07 * sin(u * TAU * 3.0 + 1.0) + 0.05 * sin(u * TAU * 7.0)
				return Vector3(p.x * n, p.y * (0.8 + 0.3 * sin(u * TAU * 5.0 + 2.0)), p.z * n),
			"col": func(_u: float, v: float, p: Vector3) -> Color:
				# the foot takes the floor's own colour, so the heap grows out of it without an edge
				var c := (tones[0] as Color).lerp(Pal.shade(tones[0], 0.72), smoothstep(0.0, 0.05, p.y)).lerp(tones[0], smoothstep(0.08, 0.15, p.y))
				return Pal.shade(c, lerpf(1.0, 0.1, smoothstep(0.62, 0.8, v)))})
		for i in 9:
			var a := TAU * (i + 0.3 * sin(i * 2.7)) / 9.0
			var r := 0.4 + 0.08 * sin(i * 4.1)
			k.push_at(Vector3(cos(a) * r, 0.105, sin(a) * r), Vector3(0.5 * sin(a) + 0.4 * sin(i * 1.3), a * 1.7, -0.5 * cos(a)))
			clod(k, 0.085 + 0.035 * sin(i * 3.3), tones, i)
			k.pop())


## One lump of dug earth: a blunt broken block with worn corners, light crust on top.
static func clod(k: MeshKit, r: float, tones: Array, salt: int) -> void:
	k.blob(Vector3.ZERO, Vector3.ONE, {"seg": 8, "ring": 5, "uv": SOIL_UV,
		"deform": func(p: Vector3, _u: float, _v: float) -> Vector3:
			var q := Vector3(signf(p.x) * pow(absf(p.x), 0.62), signf(p.y) * pow(absf(p.y), 0.62), signf(p.z) * pow(absf(p.z), 0.75))
			q.x += 0.3 * q.y * sin(salt * 2.3)
			q.z *= 1.0 + 0.2 * q.x * cos(salt * 1.7)
			return q * r * Vector3(1.05, 0.62, 0.85),
		"col": func(_u: float, _v: float, p: Vector3) -> Color:
			return Pal.shade((tones[0] as Color).lerp(tones[2], smoothstep(r * 0.1, r * 0.55, p.y)), 0.42 + 0.62 * smoothstep(-r * 0.5, r * 0.45, p.y))})


## Turns the flat light [param g] to the camera, [param wide] times its size, [param roll] radians round.
func face_camera(g: Node3D, wide: float, roll := 0.0) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		g.global_basis = cam.global_basis.rotated(cam.global_basis.z.normalized(), roll) * Basis.from_scale(Vector3.ONE * scale.x * wide)


## Darkens everything that faces down, the first tone of every body. [param low] is the darkest value.
static func under(k: MeshKit, low := 0.55, from := 0) -> void:
	k.paint(func(_p: Vector3, n: Vector3, c: Color) -> Color:
		return Pal.shade(c, low + (1.0 - low) * smoothstep(-0.75, 0.4, n.y)), from)


## A round glossy eye set in a dark socket, with its white glint toward the light.
static func eye(k: MeshKit, at: Vector3, r: float, side: float, socket: Color, col := Pal.EYE) -> void:
	k.blob(at - Vector3(side * r * 0.3, r * 0.08, -r * 0.2), Vector3(r, r * 1.12, r * 1.15), {"col": socket, "gloss": 0.3, "seg": 6, "ring": 3})
	k.blob(at, Vector3(r, r, r * 1.06), {"col": col, "gloss": 1.0, "seg": 8, "ring": 6})
	k.blob(at + Vector3(side * r * 0.42, r * 0.62, -r * 0.6), Vector3(r * 0.3, r * 0.27, r * 0.3), {"col": Color.WHITE, "glow": 1.0, "seg": 6, "ring": 3})


## Height inside one of [param n] overlapping rings along v: 0 where a ring comes out from under
## its neighbour, 1 at its free edge.
static func ring_of(v: float, n: float, shift := 0.0) -> float:
	return fposmod(v * n + shift, 1.0)
