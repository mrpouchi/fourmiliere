extends "res://src/view/models/foe.gd"
## Termite soldier: a huge rust head with open sickle jaws in front of a soft pale body.
## Rears its head and spreads the jaws, then runs straight ahead with the jaws closed like a ram.

const REST := 0.27

var head: Node3D
var gaster: Node3D
var jaws: Array[Node3D] = []
var horns: Array[Array] = []      # antennae: [base joint, tip joint, side]
var _sway := [0.0, 0.0]
var _ram := 0.0                   # eases in and out of the charge


func build() -> void:
	size = 1.2
	shadow = Vector2(0.75, 1.15)
	body.position.y = REST
	part(body, shared("termite_body", _thorax))
	head = joint(body, Vector3(0, 0.03, -0.14))
	part(head, shared("termite_head", _skull))
	for s: float in [-1.0, 1.0]:
		var j := joint(head, Vector3(s * 0.115, -0.02, -0.4))
		part(j, shared("termite_jaw%d" % s, _jaw.bind(s)))
		jaws.append(j)
		var a0 := joint(head, Vector3(s * 0.125, 0.12, -0.345))
		part(a0, shared("termite_ant0", func(k: MeshKit) -> void:
			k.tube([Vector3(0, 0, 0.02), Vector3(0, 0, -0.13)], [0.021, 0.017], {"col": [Pal.RUST_DARK, Pal.TERMITE_HEAD], "gloss": 0.4, "seg": 6})))
		var a1 := joint(a0, Vector3(0, 0, -0.13))
		part(a1, shared("termite_ant1", _beads))
		horns.append([a0, a1, s])
	gaster = joint(body, Vector3(0, 0.0, 0.15))
	part(gaster, shared("termite_gaster", _abdomen))
	_build_legs()


## Three overlapping back shields over a pale body.
static func _thorax(k: MeshKit) -> void:
	k.blob(Vector3(0, -0.01, 0.0), Vector3(0.14, 0.115, 0.2), {"col": [Pal.TERMITE_DARK, Pal.TERMITE, Pal.TERMITE_DARK], "gloss": 0.35, "seg": 8, "ring": 5})
	for i in 3:
		var w: float = [0.172, 0.15, 0.135][i]
		k.push_at(Vector3(0, [0.052, 0.045, 0.035][i], [-0.075, 0.03, 0.115][i]), Vector3(0.16, 0, 0))
		k.blob(Vector3.ZERO, Vector3(w, 0.078, 0.082), {"col": [Pal.RUST_DARK, Pal.TERMITE_HEAD, Pal.RUST_LIGHT], "gloss": 0.6, "seg": 10, "ring": 5})
		k.pop()
	under(k, 0.55)


static func _skull(k: MeshKit) -> void:
	k.blob(Vector3(0, 0.03, -0.2), Vector3(0.215, 0.165, 0.255), {"gloss": 0.8, "seg": 16, "ring": 11,
		"col": func(_u: float, v: float, p: Vector3) -> Color:
			var c := Pal.RUST_DARK.lerp(Pal.TERMITE_HEAD, smoothstep(0.05, 0.3, v)).lerp(Pal.RUST_LIGHT, smoothstep(0.4, 0.75, v) * 0.8)
			c = c.lerp(Pal.RUST_DARK, smoothstep(0.88, 0.97, v))
			return c.lerp(Pal.RUST_DARK, 0.55 * smoothstep(0.02, 0.0, absf(p.x)) * smoothstep(0.1, 0.16, p.y)),
		"deform": func(p: Vector3, _u: float, _v: float) -> Vector3:
			var f := smoothstep(-0.15, -0.46, p.z)
			var lobe := absf(p.x) * smoothstep(-0.2, 0.0, p.z) * 0.12
			return Vector3(p.x * (1.0 - 0.1 * f), p.y * (1.0 - 0.1 * f), p.z + lobe)})
	under(k, 0.5)
	# upper lip between the jaws
	k.blob(Vector3(0, -0.005, -0.445), Vector3(0.06, 0.035, 0.05), {"col": [Pal.RUST_DARK, Pal.TERMITE], "gloss": 0.5, "seg": 8, "ring": 5})
	for s: float in [-1.0, 1.0]:
		eye(k, Vector3(s * 0.168, 0.092, -0.315), 0.046, s, Pal.RUST_DARK)
		k.blob(Vector3(s * 0.115, -0.015, -0.4), Vector3(0.07, 0.06, 0.055), {"col": Pal.RUST_DARK, "gloss": 0.5, "seg": 7, "ring": 4})


## A sickle: thick root, one tooth inside the curve, pale worn edge near the point.
static func _jaw(k: MeshKit, s: float) -> void:
	k.tube([Vector3(0, 0, 0.05), Vector3(s * 0.09, 0, -0.09), Vector3(s * 0.075, 0.0, -0.24), Vector3(-s * 0.045, 0.01, -0.35)], [0.066, 0.06, 0.042, 0.005],
		{"col": [Pal.RUST_DARK, Pal.SHELL_DARK, Pal.SHELL_DARK, Pal.SHELL_LIGHT, Pal.BONE], "gloss": 0.95, "seg": 6, "flat": 0.75, "ring": 8})
	k.tube([Vector3(s * 0.05, 0, -0.13), Vector3(-s * 0.03, 0, -0.17)], [0.026, 0.003], {"col": [Pal.SHELL_DARK, Pal.SHELL_LIGHT], "gloss": 0.8, "seg": 4})


## The beaded half of an antenna.
static func _beads(k: MeshKit) -> void:
	k.tube([Vector3.ZERO, Vector3(0, 0.0, -0.09), Vector3(0, -0.012, -0.19)], 1.0, {"col": [Pal.TERMITE_HEAD, Pal.TERMITE], "gloss": 0.3, "seg": 5, "ring": 10,
		"deform": func(p: Vector3, _u: float, v: float) -> Vector3:
			var c := Vector3(0, -0.012 * v * v, -0.19 * v)
			var r := (0.0135 + 0.006 * absf(sin(v * PI * 5.0))) * (1.0 if v > 0.0 and v < 1.0 else 0.0)
			return c + (p - Vector3(p.x * 0.0, c.y, c.z)).normalized() * r})


## Soft banded abdomen: brown plates on top, cream skin showing between them.
static func _abdomen(k: MeshKit) -> void:
	var mid := Vector3(0, 0.03, 0.22)
	k.blob(mid, Vector3(0.19, 0.168, 0.275), {"seg": 12, "ring": 23, "gloss": 0.5,
		"deform": func(p: Vector3, _u: float, v: float) -> Vector3:
			var e := ring_of(1.0 - v, 5.6, 0.4)
			var back := smoothstep(0.35, 1.0, (p.z - mid.z) / 0.275)
			var q := (p - mid) * (0.94 + 0.08 * e - 0.07 * smoothstep(0.84, 1.0, e))
			return Vector3(q.x * (1.0 - 0.22 * back), q.y * (1.0 - 0.18 * back) - 0.03 * back, q.z) + mid,
		"col": func(_u: float, v: float, p: Vector3) -> Color:
			var e := ring_of(1.0 - v, 5.6, 0.4)
			var top := smoothstep(0.0, 0.1, p.y - mid.y) * smoothstep(0.16, 0.1, absf(p.x))
			var c := Pal.CREAM.lerp(Pal.TERMITE, 0.5).lerp(Pal.TERMITE_DARK, top * smoothstep(0.62, 0.9, e) * 0.8)
			return Pal.shade(c, 1.0 - 0.5 * smoothstep(0.16, 0.0, e))})
	under(k, 0.58)


func _build_legs() -> void:
	var lg := FoeLegs.new()
	legs = lg
	add_child(lg)
	lg.step_time = 0.09
	if not _meshes.has("termite_thigh"):
		_meshes["termite_thigh"] = FoeLegs.thigh(0.036, [Pal.TERMITE_DARK, Pal.CREAM, Pal.TERMITE])
		_meshes["termite_shin"] = FoeLegs.shin(0.027, 0.03, [Pal.TERMITE, Pal.TERMITE_HEAD, Pal.RUST_DARK])
	for i in 3:
		for s: float in [-1.0, 1.0]:
			var rest := Vector3(s * [0.36, 0.45, 0.38][i], 0, [-0.32, 0.02, 0.36][i])
			lg.add_leg(Vector3(s * 0.1, 0.24, [-0.1, 0.0, 0.1][i]), rest, (i + (0 if s < 0 else 1)) % 2, _meshes.termite_thigh, _meshes.termite_shin, 0.25)


func pose(s: Dictionary, dt: float) -> void:
	feel(s, dt)
	var alive := 1.0 - _ease(s.dead * 5.0)
	var k := clampf(s.speed / 3.0, 0.0, 1.0)
	var wind: float = _ease(s.k * 1.6) * alive if s.state == &"wind" else 0.0
	_ram = move_toward(_ram, alive if s.state == &"charge" else 0.0, dt * 9.0)
	if s.state == &"charge" and _ram < 0.2:
		kick(1.6)
	var stride: float = s.walk * 2.0
	var shake := sin(time * 62.0) * 0.022 * wind * smoothstep(0.3, 1.0, s.k)
	body.position = Vector3(shake, REST + absf(sin(stride)) * 0.022 * k - 0.055 * wind - 0.03 * _ram, 0.17 * wind - 0.07 * _ram + 0.1 * flinch)
	body.rotation = Vector3(0.2 * wind - 0.1 * _ram + 0.12 * flinch, 0, sin(stride) * 0.06 * k * (1.0 - _ram))
	body.scale = give() * Vector3(1.0, 1.0, 1.0 - 0.1 * wind + 0.12 * _ram)
	head.rotation = Vector3(0.34 * wind - 0.16 * _ram + 0.25 * flinch, sin(time * 1.3) * 0.14 * (1.0 - k) * (1.0 - wind) + s.look * 0.12 * (1.0 - _ram), sin(time * 19.0) * 0.16 * flinch)
	var chew := maxf(0.0, sin(time * 4.0)) * 0.1
	var open := 0.08 + chew * (1.0 - wind) + 0.85 * wind - 0.3 * _ram + 0.3 * flinch
	jaws[0].rotation.y = open
	jaws[1].rotation.y = -open
	for i in 2:
		var side: float = horns[i][2]
		var w := time * 3.6 + i * 1.9
		horns[i][0].rotation = Vector3(0.62 + sin(w) * 0.12 - 0.3 * wind - 0.35 * _ram, -side * (0.75 + 0.12 * sin(w * 0.7) + 0.5 * _ram), 0)
		horns[i][1].rotation = Vector3(-0.7 + sin(w + 0.9) * 0.18 + 0.5 * _ram, -side * 0.2, 0)
	_sway = spring(_sway[0], _sway[1], -s.turn * 0.1 - sin(stride) * 0.1 * k, 110.0, 10.0, dt)
	gaster.rotation = Vector3(0.05 + sin(time * 2.6) * 0.03 - 0.22 * wind + 0.1 * _ram, _sway[0], 0)
	legs.curl = 0.0
	climb_out(s.spawn)
	_die(s.dead)
	(legs as FoeLegs).hold = body.transform.translated_local(Vector3(0, -REST, 0)) if s.dead <= 0.0 else Transform3D.IDENTITY
	legs.update(dt)


## Thrown on its back, legs kicking, the jaws fall open and the head drops.
func _die(k: float) -> void:
	if k <= 0.0:
		return
	collapse(k, REST)
	var limp := _ease((k - 0.25) * 3.0)
	(legs as FoeLegs).twitch = 1.0 - _ease((k - 0.35) * 4.0)
	head.rotation = head.rotation.lerp(Vector3(-0.35, 0.25, 0.1), limp)
	jaws[0].rotation.y = lerpf(0.9, 0.35, limp)
	jaws[1].rotation.y = -lerpf(0.9, 0.2, limp)
	gaster.scale = Vector3(1.0 + 0.06 * limp, 1.0 - 0.2 * limp, 1.0)
