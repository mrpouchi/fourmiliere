extends "res://src/view/models/foe.gd"
## Wasp: amber and black, a waist like a thread, a long sting. Hovers with its legs hanging; draws
## back and swings the sting under its body, then darts sting first.

const Wings := preload("res://src/view/models/foe_wings.gd")
const HOVER := 0.62

var chest: Node3D
var head: Node3D
var waist: Node3D
var tail: Node3D
var wings: Wings
var glint: MeshInstance3D
var hanging: Array[Dictionary] = []
var feelers: Array[Array] = []
var _bank := [0.0, 0.0]
var _pitch := [0.0, 0.0]
var _drag := [0.0, 0.0]
var _wind := 0.0
var _dart := 0.0


func build() -> void:
	size = 1.22
	shadow = Vector2(0.6, 0.85)
	death_time = 0.75
	body.position.y = HOVER
	chest = joint(body)
	part(chest, shared("wasp_chest", _thorax))
	head = joint(chest, Vector3(0, 0.02, -0.17))
	part(head, shared("wasp_head", _face))
	for s: float in [-1.0, 1.0]:
		var a := joint(head, Vector3(s * 0.045, 0.075, -0.1))
		part(a, shared("wasp_feeler%d" % s, func(k: MeshKit) -> void:
			k.tube([Vector3.ZERO, Vector3(s * 0.035, 0.075, -0.06), Vector3(s * 0.09, 0.07, -0.16), Vector3(s * 0.12, 0.02, -0.22)], [0.015, 0.013, 0.015, 0.012], {"col": [Pal.AMBER_DARK, Pal.WASP_DARK, Pal.WASP_DARK], "gloss": 0.4, "seg": 5, "ring": 6})))
		feelers.append([a, s])
	waist = joint(chest, Vector3(0, 0.0, 0.14))
	part(waist, shared("wasp_waist", _front_half))
	tail = joint(waist, Vector3(0, -0.012, 0.32))
	part(tail, shared("wasp_tail", _back_half))
	glint = MeshInstance3D.new()   # a spark on the sting: the warning before the dart
	var q := QuadMesh.new()
	q.size = Vector2(0.5, 0.5)
	glint.mesh = q
	glint.material_override = Mats.glow("star")
	tail.add_child(glint)
	glint.position = Vector3(0, -0.02, 0.45)
	for i in 3:
		for s: float in [-1.0, 1.0]:
			var j := joint(chest, Vector3(s * 0.055, -0.085, [-0.07, 0.0, 0.07][i]))
			part(j, shared("wasp_leg%d%d" % [i, s], _leg.bind(i, s)))
			hanging.append({"j": j, "i": i, "s": s})
	wings = Wings.new()
	chest.add_child(wings)
	wings.position = Vector3(0, 0.09, 0.0)
	wings.setup(self, "wasp", 0.52, Color("#fff0d4"), Pal.AMBER_DARK)


static func _thorax(k: MeshKit) -> void:
	k.blob(Vector3(0, 0, 0), Vector3(0.118, 0.115, 0.165), {"gloss": 0.55, "seg": 14, "ring": 12,
		"col": func(_u: float, v: float, p: Vector3) -> Color:
			var c := Pal.WASP_DARK
			var collar := smoothstep(0.72, 0.76, v) * smoothstep(0.9, 0.86, v)
			var spots := smoothstep(0.055, 0.04, Vector2(absf(p.x) - 0.045, p.z - 0.07).length()) * smoothstep(0.03, 0.06, p.y)
			return c.lerp(Pal.WASP, maxf(collar * smoothstep(-0.03, 0.03, p.y), spots))})
	under(k, 0.5)


static func _face(k: MeshKit) -> void:
	k.blob(Vector3(0, 0, -0.045), Vector3(0.12, 0.1, 0.085), {"gloss": 0.6, "seg": 13, "ring": 8,
		"col": func(_u: float, v: float, p: Vector3) -> Color:
			return Pal.WASP_DARK.lerp(Pal.WASP, smoothstep(0.45, 0.6, v)).lerp(Pal.WASP_DARK, smoothstep(0.03, 0.055, p.y) * smoothstep(0.075, 0.06, absf(p.x)))})
	under(k, 0.55)
	for s: float in [-1.0, 1.0]:
		k.push_at(Vector3(s * 0.098, 0.025, -0.062), Vector3(0.25, s * -0.25, s * -0.3))
		k.blob(Vector3.ZERO, Vector3(0.042, 0.076, 0.058), {"col": Pal.EYE, "gloss": 1.0, "seg": 9, "ring": 7})
		k.pop()
		k.blob(Vector3(s * 0.122, 0.07, -0.098), Vector3(0.014, 0.013, 0.014), {"col": Color.WHITE, "glow": 1.0, "seg": 6, "ring": 3})
		k.tube([Vector3(s * 0.045, -0.06, -0.1), Vector3(s * 0.05, -0.085, -0.15), Vector3(s * 0.008, -0.095, -0.175)], [0.024, 0.02, 0.004], {"col": [Pal.WASP, Pal.AMBER_DARK], "gloss": 0.6, "seg": 5, "ring": 4})


## Colour of the striped abdomen at distance [param z] behind the waist: black rings, wavy front edge.
static func _stripe(z: float, p: Vector3, belly: float) -> Color:
	var f := fposmod(z / 0.108 + 0.12 * cos(atan2(p.x, p.y - belly) * 2.0), 1.0)
	var band := smoothstep(0.0, 0.07, f) * smoothstep(0.56, 0.49, f)
	return Pal.WASP.lerp(Pal.AMBER, 0.5 * smoothstep(0.02, -0.08, p.y - belly)).lerp(Pal.WASP_DARK, band)


## Half-width of the abdomen at distance [param z] behind the waist.
static func _girth(z: float) -> float:
	return 0.142 * sin(PI * pow(clampf((z - 0.07) / 0.6, 0.0, 1.0), 0.72))


static func _front_half(k: MeshKit) -> void:
	k.tube([Vector3(0, 0, -0.03), Vector3(0, 0.012, 0.04), Vector3(0, 0, 0.11)], [0.034, 0.018, 0.02, 0.034], {"col": [Pal.WASP_DARK, Pal.AMBER_DARK, Pal.WASP], "gloss": 0.5, "seg": 7})
	k.surface(func(u: float, v: float) -> Vector3:
		var z := lerpf(0.072, 0.37, v)
		var r := _girth(z) * (1.0 if v < 0.99 else 0.0)
		return Vector3(sin(u * TAU) * r, cos(u * TAU) * r * 0.94 - 0.012, z), 13, 14, {"gloss": 0.7,
		"col": func(_u: float, v: float, p: Vector3) -> Color: return _stripe(lerpf(0.072, 0.37, v), p, -0.012)})
	under(k, 0.5)


static func _back_half(k: MeshKit) -> void:
	k.surface(func(u: float, v: float) -> Vector3:
		var z := lerpf(-0.06, 0.315, v)
		var r := maxf(_girth(z + 0.32) * (0.97 if v < 0.2 else 1.0), 0.026) if v > 0.01 and v < 0.99 else 0.0
		return Vector3(sin(u * TAU) * r, cos(u * TAU) * r * 0.94, z), 13, 14, {"gloss": 0.7,
		"col": func(_u: float, v: float, p: Vector3) -> Color: return _stripe(lerpf(-0.06, 0.315, v) + 0.32, p, 0.0).lerp(Pal.WASP_DARK, smoothstep(0.8, 0.95, v))})
	under(k, 0.5)
	k.tube([Vector3(0, 0, 0.29), Vector3(0, -0.004, 0.37), Vector3(0, -0.024, 0.47)], [0.026, 0.015, 0.002], {"col": [Pal.WASP_DARK, Pal.BONE, Color.WHITE], "gloss": 0.95, "glow": 0.25, "seg": 6, "ring": 5})


## A dangling leg, bent at the knee; the back pair is the longest.
static func _leg(k: MeshKit, i: int, s: float) -> void:
	var long: float = [0.75, 0.9, 1.25][i]
	var back: float = [-0.05, 0.03, 0.12][i]
	k.tube([Vector3.ZERO, Vector3(s * 0.06, -0.03, back * 0.4) * long, Vector3(s * 0.075, -0.12, back) * long], [0.021, 0.026, 0.017], {"col": [Pal.WASP_DARK, Pal.WASP_DARK, Pal.WASP], "gloss": 0.5, "seg": 4, "ring": 3})
	k.tube([Vector3(s * 0.075, -0.12, back) * long, Vector3(s * 0.07, -0.2, back * 1.1 + 0.02) * long, Vector3(s * 0.05, -0.28, back * 1.5 + 0.055) * long], [0.017, 0.013, 0.004], {"col": [Pal.WASP, Pal.AMBER_DARK, Pal.WASP_DARK], "gloss": 0.5, "seg": 4, "ring": 3})


func pose(s: Dictionary, dt: float) -> void:
	feel(s, dt)
	var alive := 1.0 - _ease(s.dead * 5.0)
	var target: float = _ease(s.k * 1.8) * alive if s.state == &"wind" else 0.0
	_wind = target if target > _wind else move_toward(_wind, target, dt * 8.0)
	_dart = move_toward(_dart, alive if s.state == &"charge" else 0.0, dt * (14.0 if s.state == &"charge" else 5.0))
	var free := (1.0 - _wind) * (1.0 - _dart)
	var strike := maxf(_wind, _dart)
	_bank = spring(_bank[0], _bank[1], clampf(-s.turn * 0.12, -0.6, 0.6), 90.0, 9.0, dt)
	_pitch = spring(_pitch[0], _pitch[1], -0.05 * minf(s.speed, 5.0) * free, 80.0, 9.0, dt)
	var bob := sin(time * 5.3) * 0.055 + sin(time * 3.1 + 1.0) * 0.03
	var shiver := sin(time * 70.0) * 0.014 * _wind
	body.position = Vector3(shiver + sin(time * 2.3) * 0.05 * free, HOVER + bob * free + 0.16 * _wind - 0.14 * _dart, 0.3 * _wind - 0.05 * _dart + 0.14 * flinch)
	body.rotation = Vector3(_pitch[0] + 0.75 * _wind + 0.5 * _dart + 0.35 * flinch, 0, _bank[0] + sin(time * 2.3) * 0.08 * free + sin(time * 25.0) * 0.2 * flinch)
	body.scale = give() * Vector3(1.0 - 0.06 * _dart, 1.0 - 0.06 * _dart, 1.0 + 0.1 * _dart)
	head.rotation = Vector3(-_pitch[0] * 0.7 - 0.6 * _wind - 0.45 * _dart, sin(time * 1.7) * 0.18 * free, 0)
	# the abdomen hangs in flight and swings right under the body to bring the sting forward
	_drag = spring(_drag[0], _drag[1], 0.05 * s.speed * free, 70.0, 7.0, dt)
	waist.rotation = Vector3(0.42 + 0.06 * sin(time * 5.3 + 0.8) - _drag[0] * 0.8 + 1.35 * strike, -s.turn * 0.04, 0)
	tail.rotation = Vector3(0.22 + 0.05 * sin(time * 5.3) + 0.62 * strike, 0, 0)
	for f in feelers:
		f[0].rotation = Vector3(sin(time * 6.0 + f[1]) * 0.12 - 0.3 * _dart, f[1] * 0.1 * sin(time * 4.1), 0)
	_dangle(free)
	_spark(s)
	wings.power = 1.0
	wings.spread = 0.15 + 0.5 * _dart - 0.3 * _wind
	wings.lift = 0.3 + 0.28 * _wind + 0.05 * sin(time * 5.3)
	_swoop_in(s.spawn)
	_die(s.dead)
	wings.beat(dt)


func _dangle(free: float) -> void:
	for l in hanging:
		var i: int = l.i
		var sway: float = sin(time * 4.7 - i * 0.7 + l.s * 0.4) * 0.13 * free
		l.j.rotation = Vector3(0.1 - _drag[0] * 1.2 + sway - 0.9 * _dart - 0.25 * _wind, 0, l.s * (0.12 + 0.3 * _wind - 0.15 * _dart))


## The spark on the sting, turned toward the camera: it lights as the sting swings forward, holds
## until the dart and dies out at its start.
func _spark(s: Dictionary) -> void:
	var on := 0.0
	if s.dead <= 0.0 and s.state == &"wind":
		on = _ease((s.k - 0.3) * 3.0) * (0.85 + 0.15 * sin(time * 40.0))
	elif s.dead <= 0.0 and s.state == &"charge":
		on = 1.0 - _ease(s.k * 4.0)
	glint.visible = on > 0.02
	if not glint.visible:
		return
	face_camera(glint, 0.4 + on, s.k * 1.4)
	glint.set_instance_shader_parameter("tint", Color(1.0, 0.92, 0.7, on))


## Entrance: a slanting descent from above, wings already beating.
func _swoop_in(k: float) -> void:
	if k <= 0.0:
		return
	body.position += Vector3(sin(k * 5.0) * 0.7 * k, 3.0 * k * k, 0.5 * k)
	body.rotation += Vector3(-0.5 * k, 0, sin(k * 5.0) * 0.5 * k)
	body.scale *= _ease((1.0 - k) * 5.0)


## The wings stop: it spins down, bounces once and lies on its back with its legs folded.
func _die(k: float) -> void:
	if k <= 0.0:
		return
	var fall := clampf(k / 0.36, 0.0, 1.0)
	var down := _ease((k - 0.05) * 3.0)
	var hop := sin(clampf((k - 0.36) / 0.2, 0.0, 1.0) * PI) * 0.16
	body.position = Vector3(0, lerpf(HOVER, 0.13, fall * fall) + hop, 0.0)
	body.rotation = Vector3(0.12 * down, 1.5 * down, PI * 0.96 * down)
	body.scale = give()
	waist.rotation = Vector3(lerpf(0.5, 0.75, sin(k * 30.0) * 0.5 * (1.0 - down) + down), 0, 0)
	tail.rotation = Vector3(0.7 * down, 0, 0)
	wings.power = 1.0 - _ease(k * 7.0)
	wings.spread = 0.35 * down
	wings.lift = lerpf(0.3, -0.12, down)
	for l in hanging:
		l.j.rotation = Vector3(0.2 - 0.25 * l.i, 0, -l.s * 0.75 * down + sin(k * 60.0 + l.i * 2.0) * 0.25 * (1.0 - _ease((k - 0.4) * 4.0)))
	glint.visible = false
	var gone := smoothstep(0.66, 1.0, k)   # the wings are glass: they shrink instead of dissolving
	wings.scale = Vector3.ONE * maxf(0.01, 1.0 - gone)
