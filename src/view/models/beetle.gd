extends "res://src/view/models/foe.gd"
## Armoured beetle: a cobalt dome split by a crease into two wing cases, a broad neck shield and a
## short horn. Walks like a rocking barrel; rears on its back legs, paws the air and slams down.

const REST := 0.24
const HEEL := Vector3(0, 0.02, 0.36)      # where the back feet hold when it rears
const REAR_ANGLE := 1.08

var head: Node3D
var cases: Array[Node3D] = []             # left and right wing case, hinged at the shoulders
var clubs: Array[Array] = []
var _rear := 0.0
var _slammed := true


func build() -> void:
	size = 1.32
	shadow = Vector2(0.85, 1.15)
	death_time = 0.8
	body.position.y = REST
	part(body, shared("beetle_body", _belly))
	for s: float in [-1.0, 1.0]:
		var j := joint(body, Vector3(s * 0.05, 0.12, -0.12))
		part(j, shared("beetle_case%d" % s, _case.bind(s, Vector3(s * 0.05, 0.12, -0.12))))
		cases.append(j)
	head = joint(body, Vector3(0, 0.03, -0.31))
	part(head, shared("beetle_head", _skull))
	for s: float in [-1.0, 1.0]:
		var a := joint(head, Vector3(s * 0.1, 0.02, -0.11))
		part(a, shared("beetle_club%d" % s, func(k: MeshKit) -> void:
			k.tube([Vector3.ZERO, Vector3(s * 0.05, 0.03, -0.06), Vector3(s * 0.11, 0.02, -0.1)], [0.014, 0.011, 0.012], {"col": Pal.INK_LIGHT, "gloss": 0.4, "seg": 4, "ring": 3})
			k.blob(Vector3(s * 0.135, 0.018, -0.115), Vector3(0.034, 0.02, 0.028), {"col": Pal.AMBER, "gloss": 0.6, "seg": 7, "ring": 4})))
		clubs.append([a, s])
	_build_legs()


## Everything the shell covers, and the neck shield in front of it.
static func _belly(k: MeshKit) -> void:
	# a copper belly in plates: it shows when the beetle rears, and when it lies on its back
	k.blob(Vector3(0, -0.02, 0.1), Vector3(0.27, 0.12, 0.36), {"gloss": 0.22, "glow": 0.12, "seg": 11, "ring": 12,
		"col": func(_u: float, v: float, p: Vector3) -> Color:
			var e := ring_of(v, 6.0)
			var c := Pal.AMBER_DARK.lerp(Pal.AMBER, smoothstep(0.26, 0.08, absf(p.x)))
			return Pal.shade(c, 1.0 - 0.6 * smoothstep(0.3, 0.0, e))})
	# neck shield: wide, arched, with a raised front lip and swept-back corners
	k.blob(Vector3(0, 0.035, -0.2), Vector3(0.262, 0.16, 0.14), {"gloss": 0.8, "seg": 14, "ring": 8,
		"deform": func(p: Vector3, _u: float, _v: float) -> Vector3:
			var side := smoothstep(0.1, 0.27, absf(p.x))
			return Vector3(p.x, p.y - 0.03 * side, p.z + 0.07 * side),
		"col": func(_u: float, v: float, p: Vector3) -> Color:
			var c := Pal.COBALT_DARK.lerp(Pal.COBALT, smoothstep(0.1, 0.35, v))
			c = c.lerp(Pal.COBALT_LIGHT, 0.75 * smoothstep(0.7, 0.76, v) * smoothstep(0.86, 0.8, v))
			c = c.lerp(Pal.COBALT_DARK, 0.6 * smoothstep(0.02, 0.0, absf(p.x)) * smoothstep(0.1, 0.16, p.y))
			return c.lerp(Pal.AMBER_DARK.lerp(Pal.AMBER, 0.6), smoothstep(-0.02, -0.07, p.y))})
	k.paint(func(p: Vector3, n: Vector3, c: Color) -> Color:   # the copper keeps more light than the shell
		return Pal.shade(c, lerpf(0.72, 1.0, smoothstep(-0.75, 0.4, n.y))) if p.y < 0.03 else c)


## A point of the right half of the dome: [param a] is the angle from the crease down the side,
## [param f] runs from the shoulders (0) to the tail (1).
static func _dome(a: float, f: float) -> Vector3:
	var z := lerpf(-0.14, 0.47, f)
	var w := pow(maxf(0.0, 1.0 - pow(absf(f * 1.62 - 0.62), 2.3)), 0.5) if f > 0.38 else lerpf(0.86, 1.0, smoothstep(0.0, 0.38, f))
	return Vector3(sin(a) * 0.305 * w, 0.015 + cos(a) * 0.265 * (0.25 + 0.75 * w) * smoothstep(-0.02, 0.05, w) * (1.0 - 0.75 * pow(f - 0.42, 2.0)), z)


static func _case(k: MeshKit, s: float, hinge: Vector3) -> void:
	k.push(Transform3D(Basis.from_scale(Vector3(s, 1, 1)), -hinge))
	k.surface(func(u: float, v: float) -> Vector3:
		var a := -0.03 + u * 1.8
		var p := _dome(a, v)
		var groove := smoothstep(0.75, 1.0, cos(u * TAU * 4.0)) * smoothstep(0.02, 0.15, v) * smoothstep(0.98, 0.8, v)
		var c := Vector3(0, 0.0, p.z)
		p = c + (p - c) * (1.0 - 0.028 * groove + 0.05 * smoothstep(0.93, 1.0, u))
		p.y -= 0.03 * smoothstep(0.09, 0.0, u)   # the crease between the two cases
		return p, 13, 8, {"gloss": 0.55,
		"col": func(u: float, v: float, _p: Vector3) -> Color:
			var groove := smoothstep(0.7, 1.0, cos(u * TAU * 4.0))
			var c := Pal.COBALT.lerp(Pal.COBALT_LIGHT, 0.3 * smoothstep(0.5, 0.1, u) * smoothstep(0.75, 0.2, v))
			c = Pal.shade(c, 1.0 - 0.42 * groove * smoothstep(0.02, 0.15, v))
			c = c.lerp(Pal.COBALT_DARK, 0.85 * smoothstep(0.05, 0.0, u) + 0.5 * smoothstep(0.7, 1.0, v))
			return c.lerp(Pal.COBALT_LIGHT, 0.7 * smoothstep(0.91, 0.95, u))}, false)
	under(k, 0.5)
	# dark lining, seen when the cases lift
	k.surface(func(u: float, v: float) -> Vector3: return _dome(-0.03 + u * 1.8, 1.0 - v) * Vector3(0.96, 0.94, 0.98), 5, 4, {"col": Pal.INK, "gloss": 0.2}, false)
	for i in 4:   # one row of flat rivets along the shoulder rib, larger in front
		var p := _dome(0.02 + 0.375 * 1.75, 0.16 + i * 0.17)
		var n := Vector3(p.x, p.y, 0.0).normalized()
		var r := 0.034 - 0.005 * i
		k.push(Transform3D(Basis(Quaternion(Vector3.UP, n)), p))
		k.blob(Vector3.ZERO, Vector3(r, r * 0.45, r), {"col": Pal.COBALT.lerp(Pal.COBALT_LIGHT, 0.8), "gloss": 0.7, "seg": 6, "ring": 3})
		k.pop()
	k.pop()


static func _skull(k: MeshKit) -> void:
	k.blob(Vector3(0, -0.01, -0.06), Vector3(0.135, 0.095, 0.12), {"col": [Pal.COBALT_DARK, Pal.COBALT_DARK, Pal.COBALT], "gloss": 0.75, "seg": 12, "ring": 7})
	k.blob(Vector3(0, -0.045, -0.15), Vector3(0.08, 0.035, 0.05), {"col": [Pal.INK, Pal.INK_LIGHT], "gloss": 0.5, "seg": 8, "ring": 4})
	under(k, 0.5)
	for s: float in [-1.0, 1.0]:
		eye(k, Vector3(s * 0.112, 0.03, -0.085), 0.04, s, Pal.INK)
	k.tube([Vector3(0, 0.03, -0.1), Vector3(0, 0.1, -0.2), Vector3(0, 0.22, -0.25)], [0.062, 0.048, 0.034, 0.006], {"col": [Pal.COBALT_DARK, Pal.SHELL_LIGHT, Pal.BONE, Color.WHITE], "gloss": 0.85, "seg": 8, "ring": 7})


func _build_legs() -> void:
	var lg := FoeLegs.new()
	legs = lg
	add_child(lg)
	lg.step_time = 0.15
	lg.step_height = 0.12
	lg.reach = 0.15
	if not _meshes.has("beetle_thigh"):
		_meshes["beetle_thigh"] = FoeLegs.thigh(0.046, [Pal.INK, Pal.COBALT_DARK, Pal.COBALT], 0.6)
		_meshes["beetle_shin"] = FoeLegs.shin(0.038, 0.02, [Pal.COBALT, Pal.COBALT_DARK, Pal.INK], 2, 0.6)
	for i in 3:
		for s: float in [-1.0, 1.0]:
			var rest := Vector3(s * [0.42, 0.5, 0.42][i], 0, [-0.34, 0.04, 0.42][i])
			lg.add_leg(Vector3(s * 0.2, 0.2, [-0.18, 0.04, 0.2][i]), rest, (i + (0 if s < 0 else 1)) % 2, _meshes.beetle_thigh, _meshes.beetle_shin, 0.17)


func pose(s: Dictionary, dt: float) -> void:
	feel(s, dt)
	var alive := 1.0 - _ease(s.dead * 5.0)
	var k := clampf(s.speed / 1.4, 0.0, 1.0)
	if s.state == &"rear" and alive > 0.5:
		_rear = maxf(_rear, _ease(s.k * 1.7))
		_slammed = false
	else:
		_rear = move_toward(_rear, 0.0, dt * 17.0)
		if _rear <= 0.0 and not _slammed:
			_slammed = true
			kick(-10.0)
	var stride: float = s.walk * 1.7
	var strain := _rear * smoothstep(0.5, 1.0, s.k) if s.state == &"rear" else 0.0
	body.position = Vector3(sin(time * 58.0) * 0.012 * strain, REST + absf(sin(stride)) * 0.02 * k + minf(0.0, _squash.x) * 0.16, 0.06 * flinch)
	body.rotation = Vector3(0.05 * flinch, sin(stride) * 0.05 * k, sin(stride) * 0.09 * k)
	body.scale = give()
	tilt(_rear * REAR_ANGLE + 0.05 * strain, HEEL)
	body.position.z -= 0.44 * _rear   # its weight stays over the shadow, the back legs brace behind
	shadow = Vector2(0.85, 1.15 - 0.1 * _rear)
	head.rotation = Vector3(0.05 + sin(time * 1.6) * 0.06 - 0.45 * _rear + 0.3 * flinch, sin(time * 1.1) * 0.14 * (1.0 - _rear), 0)
	for c in clubs:
		c[0].rotation = Vector3(sin(time * 3.3 + c[1]) * 0.18 + 0.4 * _rear, c[1] * -0.3 * _rear, 0)
	# the cases lift a little when it strains and clap shut on impact
	var gap := 0.3 * _rear + 0.03 * strain * sin(time * 40.0)
	for i in 2:
		cases[i].rotation = Vector3(0.35 * gap, [-1.0, 1.0][i] * gap, 0)
	legs.curl = 0.0
	_paw()
	climb_out(s.spawn)
	_die(s.dead)
	(legs as FoeLegs).hold = body.transform.translated_local(Vector3(0, -REST, 0)) if s.dead <= 0.0 else Transform3D.IDENTITY
	legs.update(dt)


## While it rears, the four front legs leave the ground and paw the air.
func _paw() -> void:
	var lg := legs as FoeLegs
	for i in 4:
		var side := -1.0 if i % 2 == 0 else 1.0
		@warning_ignore("integer_division")
		var pair := i / 2
		var beat := sin(time * 15.0 + i * 2.2) * 0.07
		var foot := Vector3(side * (0.33 + 0.12 * pair), -0.05 + 0.03 * pair + beat, [-0.5, -0.14][pair])
		lg.lift_leg(i, _rear, body.transform * foot)


## Knocked over: the wing cases burst open, it lands on its dome and rocks, legs slowly folding.
func _die(k: float) -> void:
	if k <= 0.0:
		return
	var lg := legs as FoeLegs
	var burst := _ease(k * 5.0)
	var over := _ease(k * 2.4)
	var rock := sin(k * 26.0) * 0.32 * (1.0 - _ease((k - 0.3) * 2.2)) * smoothstep(0.35, 0.5, k)
	for i in 2:
		var side: float = [-1.0, 1.0][i]
		cases[i].rotation = Vector3(-0.1 * burst, side * 0.42 * burst, side * (0.3 * burst - 0.5 * over))
	body.rotation = body.rotation.lerp(Vector3(0.12, 0.3, PI), over) + Vector3(0, 0, rock)
	body.position = body.position.lerp(Vector3(0, 0.25, 0), over) + Vector3(-rock * 0.2, sin(over * PI) * 0.42, 0)
	head.rotation = Vector3(-0.5 * over, 0.2 * over, 0)
	for i in 4:
		lg.lift_leg(i, 0.0)
	lg.curl = _ease(k * 3.0) * 0.55 + 0.45 * _ease((k - 0.4) * 3.5)
	lg.twitch = 1.0 - _ease((k - 0.45) * 4.0)
	lg.transform = body.transform * Transform3D(Basis.IDENTITY, Vector3(0, -REST, 0))
