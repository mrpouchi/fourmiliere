extends "res://src/view/models/foe.gd"
## Gnat: two round red eyes carrying a tiny body. Comes in threes; darts about in small jerks on
## blurred wings, its thin legs trailing.

const Wings := preload("res://src/view/models/foe_wings.gd")
const HOVER := 0.5

var head: Node3D
var tail: Node3D
var wings: Wings
var legs_l: Node3D
var legs_r: Node3D
var _dart := Vector3.ZERO         # where the present jerk has taken it, around its true position
var _goal := Vector3.ZERO
var _next := 0.0
var _lean := Vector2.ZERO


func build() -> void:
	size = 1.3
	shadow = Vector2(0.34, 0.4)
	death_time = 0.5
	body.position.y = HOVER
	part(body, shared("gnat_body", _hump))
	head = joint(body, Vector3(0, 0.005, -0.085))
	part(head, shared("gnat_head", _eyes))
	tail = joint(body, Vector3(0, -0.005, 0.07))
	part(tail, shared("gnat_tail", _tail))
	legs_l = joint(body, Vector3(-0.03, -0.05, 0.0))
	part(legs_l, shared("gnat_legs-1", _threads.bind(-1.0)))
	legs_r = joint(body, Vector3(0.03, -0.05, 0.0))
	part(legs_r, shared("gnat_legs1", _threads.bind(1.0)))
	wings = Wings.new()
	body.add_child(wings)
	wings.position = Vector3(0, 0.06, 0.01)
	wings.setup(self, "gnat", 0.29, Color("#e8f0ff"), Pal.INK_LIGHT)


## A humped back with three pale lines and a few bristles.
static func _hump(k: MeshKit) -> void:
	k.blob(Vector3(0, 0.015, 0), Vector3(0.078, 0.083, 0.098), {"gloss": 0.5, "seg": 11, "ring": 7,
		"col": func(_u: float, _v: float, p: Vector3) -> Color:
			var line := smoothstep(0.35, 0.8, cos(p.x * 95.0)) * smoothstep(0.03, 0.06, p.y)
			return Pal.SLATE_DARK.lerp(Pal.SLATE, line)})
	under(k, 0.5)
	for i in 4:
		var a := (i - 1.5) * 0.6
		var at := Vector3(sin(a) * 0.066, 0.015 + cos(a) * 0.074, 0.02 * (i % 2))
		k.tube([at, at + Vector3(sin(a) * 0.045, cos(a) * 0.05, 0.03)], [0.006, 0.001], {"col": Pal.INK, "seg": 3})


static func _eyes(k: MeshKit) -> void:
	k.blob(Vector3(0, -0.01, -0.02), Vector3(0.05, 0.05, 0.045), {"col": Pal.SLATE_DARK, "gloss": 0.3, "seg": 6, "ring": 4})
	for s: float in [-1.0, 1.0]:
		var at := Vector3(s * 0.064, 0.016, -0.03)
		k.blob(at, Vector3(0.068, 0.074, 0.07), {"gloss": 0.95, "glow": 0.22, "seg": 11, "ring": 8,
			"col": func(_u: float, _v: float, p: Vector3) -> Color:
				var d := (p - at).normalized()
				return Pal.HEART_DARK.lerp(Pal.BLOOD, smoothstep(-0.7, 0.45, d.y)).lerp(Pal.RUST_LIGHT, 0.5 * smoothstep(0.5, 1.0, -d.z * 0.7 + d.y * 0.5))})
		k.blob(at + Vector3(s * 0.022, 0.05, -0.044), Vector3(0.017, 0.015, 0.017), {"col": Color.WHITE, "glow": 1.0, "seg": 6, "ring": 3})
		k.tube([Vector3(s * 0.006, 0.03, -0.05), Vector3(s * 0.012, 0.085, -0.1), Vector3(s * 0.04, 0.1, -0.15)], [0.006, 0.005, 0.002], {"col": Pal.INK_LIGHT, "seg": 3, "ring": 3})
	# the needle it feeds with
	k.tube([Vector3(0, -0.035, -0.045), Vector3(0, -0.06, -0.09), Vector3(0, -0.1, -0.125)], [0.013, 0.008, 0.002], {"col": [Pal.SLATE_DARK, Pal.INK], "gloss": 0.5, "seg": 4, "ring": 4})


static func _tail(k: MeshKit) -> void:
	k.blob(Vector3(0, -0.012, 0.085), Vector3(0.047, 0.045, 0.11), {"gloss": 0.5, "seg": 8, "ring": 12,
		"col": func(_u: float, v: float, _p: Vector3) -> Color:
			return Pal.SLATE_DARK.lerp(Pal.SLATE, smoothstep(0.35, 0.55, ring_of(1.0 - v, 4.5)) * 0.9)})
	under(k, 0.5)


## Three hair-thin legs of one side, trailing behind.
static func _threads(k: MeshKit, s: float) -> void:
	for i in 3:
		var z := (i - 1) * 0.045
		k.tube([Vector3(0, 0, z), Vector3(s * 0.06, 0.0, z * 1.6 + 0.01), Vector3(s * 0.075, -0.075, z * 2.0 + 0.04), Vector3(s * 0.062, -0.13, z * 2.3 + 0.09)],
			[0.007, 0.007, 0.006, 0.002], {"col": [Pal.SLATE_DARK, Pal.INK], "seg": 3, "ring": 4})


func pose(s: Dictionary, dt: float) -> void:
	feel(s, dt)
	_flit(dt)
	body.position = Vector3(_dart.x, HOVER + _dart.y + sin(time * 9.0) * 0.022, _dart.z + 0.12 * flinch)
	body.rotation = Vector3(_lean.y - 0.12 + 0.5 * flinch, sin(time * 3.7) * 0.2, _lean.x + sin(time * 31.0) * 0.35 * flinch)
	body.scale = give()
	head.rotation = Vector3(0.1 * sin(time * 4.3), 0.25 * sin(time * 2.9), 0)
	tail.rotation = Vector3(0.35 + 0.12 * sin(time * 9.0 + 1.0) - _lean.y * 0.5, 0, 0)
	for l: Node3D in [legs_l, legs_r]:
		l.rotation = Vector3(0.25 + 0.2 * sin(time * 8.0 + (0.0 if l == legs_l else 1.3)) - _lean.y, 0, 0)
	wings.power = 1.0
	wings.spread = 0.1
	wings.lift = 0.32
	_arrive(s.spawn)
	_die(s.dead)
	shadow = Vector2(0.34, 0.4) * (1.1 - 0.35 * clampf(body.position.y - 0.4, 0.0, 1.0))
	wings.beat(dt)


## Small sudden moves around its place, several a second, banking into each.
func _flit(dt: float) -> void:
	_next -= dt
	if _next <= 0.0:
		var a := time * 12.9898
		_next = 0.13 + 0.16 * absf(sin(a * 1.7))
		_goal = Vector3(sin(a) * 0.16, cos(a * 1.3) * 0.13, sin(a * 2.1 + 1.0) * 0.14)
	var before := _dart
	_dart = _dart.lerp(_goal, 1.0 - exp(-dt * 13.0))
	var v := (_dart - before) / maxf(dt, 0.001)
	_lean = _lean.lerp(Vector2(clampf(-v.x * 0.4, -0.7, 0.7), clampf(v.z * 0.35, -0.6, 0.6)), 1.0 - exp(-dt * 16.0))


## Entrance: spirals in from above.
func _arrive(k: float) -> void:
	if k <= 0.0:
		return
	body.position += Vector3(sin(k * 9.0) * 0.8 * k, 2.2 * k * k, cos(k * 9.0) * 0.5 * k)
	body.scale *= _ease((1.0 - k) * 4.0)


## Tumbles out of the air and lands on its back, wings flat.
func _die(k: float) -> void:
	if k <= 0.0:
		return
	var fall := clampf(k / 0.38, 0.0, 1.0)
	var hop := sin(clampf((k - 0.38) / 0.18, 0.0, 1.0) * PI) * 0.08
	body.position = Vector3(_dart.x, lerpf(HOVER, 0.09, fall * fall) + hop, _dart.z)
	body.rotation = Vector3(0.2, fall * 5.0, PI * _ease(fall))
	body.scale = give()
	wings.power = 1.0 - _ease(k * 6.0)
	wings.lift = lerpf(0.32, -0.1, fall)
	legs_l.rotation = Vector3(0.3, 0, -0.5 * fall)
	legs_r.rotation = Vector3(0.3, 0, 0.5 * fall)
	wings.scale = Vector3.ONE * maxf(0.01, 1.0 - smoothstep(0.66, 1.0, k))
