extends "res://src/view/models/boss.gd"
## Scarabée rhinocéros: a black-chestnut hulk behind a forked horn. It paws the ground, lowers the
## horn and charges; a wall stuns it, on its knees with its wing cases sprung open. In phase 2 the
## cases never quite close again and the heat of its back shows through.

const STAND := 0.46                # height of the body's centre
const ROLL_ROOM := 1.5
const HEAT := Color("#ff7a24")
const DUST := Color(0.62, 0.44, 0.3, 0.7)

var head: Node3D
var cases: Array[Node3D] = []      # left, right
var wings: Array[MeshInstance3D] = []
var clubs: Array[Node3D] = []
var ember: MeshInstance3D
var stompers: BossLegs
var _open := 0.0
var _open_v := 0.0
var _stun := 0.0
var _charge := 0.0
var _paw := 0.0
var _toss := [0.0, 0.0]
var _next_dust := 0.0


# ---- Building ------------------------------------------------------------------------------
func build() -> void:
	size = 1.3
	shadow = Vector2(1.7, 2.3)
	death_time = 1.6
	body.position.y = STAND
	part(body, shared("rhino_trunk", _trunk))
	part(body, shared("rhino_shield", _shield))
	ember = lamp(body, shared("rhino_ember", _ember_mesh))
	for s: float in [-1.0, 1.0]:
		var wing := film(body, shared("rhino_wing%d" % s, _wing.bind(s)), Vector3(s * 0.16, 0.33, 0.12))
		wings.append(wing)
		var j := joint(body, Vector3(s * 0.2, 0.3, -0.16))
		part(j, shared("rhino_case%d" % s, _case.bind(s)))
		cases.append(j)
	_build_head()
	_build_legs()
	make_dust(12)


static func _chestnut(k: float) -> Color:
	return Pal.SHELL_DARK.lerp(Pal.RUST_DARK, 0.15 + 0.7 * k).lerp(Pal.AMBER_DARK, 0.4 * k * k)


## The near-black of the shield and the horn, a shade warmer than ink.
static func _black() -> Color:
	return Pal.SHELL_DARK.lerp(Pal.EYE, 0.45)


## Chest and soft abdomen: what the wing cases hide.
static func _trunk(k: MeshKit) -> void:
	loft(k, [[0.98, 0.0, 0.0, 0.0, -0.05, 1.0], [0.93, 0.26, 0.1, 0.12, -0.05, 1.0], [0.65, 0.47, 0.22, 0.24, -0.02, 0.9], [0.2, 0.55, 0.28, 0.29, 0.0, 0.85], [-0.2, 0.5, 0.27, 0.28, 0.0, 0.85], [-0.55, 0.4, 0.2, 0.24, 0.0, 0.9], [-0.75, 0.2, 0.1, 0.12, 0.0, 1.0]],
		{"seg": 13, "ring": 20, "gloss": 0.2, "deform": func(p: Vector3, _u: float, v: float) -> Vector3:
			return Vector3(p.x, p.y, p.z) * Vector3(1, 1.0 - 0.09 * float(int(round(v * 20)) % 3 == 0 and v < 0.62), 1),
		"col": func(_u: float, v: float, p: Vector3) -> Color:
			var band := float(int(round(v * 20)) % 3 == 0)
			var soft := Pal.AMBER_DARK.lerp(Pal.AMBER, 0.45 * (1.0 - band))
			var belly := _chestnut(0.9 - 0.9 * band).lerp(Pal.WHEAT_DARK, 0.35 * (1.0 - band))
			return soft.lerp(belly, maxf(smoothstep(0.02, -0.1, p.y), smoothstep(0.6, 0.7, v)))})
	under(k, 0.45)


## The great shield behind the head, with its own small forked horn.
static func _shield(k: MeshKit) -> void:
	loft(k, [[-0.02, 0.0, 0.0, 0.0, 0.06, 1.0], [-0.03, 0.5, 0.27, 0.12, 0.06, 0.8], [-0.12, 0.6, 0.35, 0.16, 0.06, 0.8], [-0.36, 0.59, 0.38, 0.18, 0.06, 0.84], [-0.6, 0.44, 0.25, 0.16, 0.05, 0.9], [-0.74, 0.27, 0.12, 0.12, 0.03, 1.0], [-0.77, 0.0, 0.0, 0.0, 0.03, 1.0]],
		{"seg": 20, "ring": 12, "gloss": 0.42, "deform": func(p: Vector3, _u: float, _v: float) -> Vector3:
			var rim := smoothstep(0.46, 0.55, absf(p.x)) * 0.035
			var crest := 0.05 * exp(-pow(p.x / 0.1, 2.0)) * smoothstep(-0.05, -0.4, p.z) * smoothstep(0.1, 0.3, p.y)
			return p + Vector3(0, crest - rim, 0),
		"col": func(_u: float, _v: float, p: Vector3) -> Color:
			return _black().lerp(_chestnut(1.0), 0.8 * smoothstep(0.44, 0.58, absf(p.x)) + 0.5 * smoothstep(-0.09, -0.02, p.z))})
	k.tube([Vector3(0, 0.38, -0.3), Vector3(0, 0.54, -0.42), Vector3(0, 0.62, -0.58)], [0.1, 0.065, 0.05], {"col": [Pal.SHELL_DARK, _chestnut(0.4)], "gloss": 0.8, "seg": 8, "ring": 6})
	for s: float in [-1.0, 1.0]:
		k.tube([Vector3(0, 0.6, -0.55), Vector3(s * 0.05, 0.64, -0.66), Vector3(s * 0.13, 0.62, -0.75)], [0.045, 0.034, 0.003], {"col": [_chestnut(0.4), Pal.RUST_LIGHT], "gloss": 0.8, "seg": 6, "ring": 5})
	under(k, 0.45)


## One wing case: a crescent shell, grooved lengthwise, hinged at the shoulder.
static func _case(k: MeshKit, s: float) -> void:
	var way := func(u: float) -> float: return u if s < 0.0 else 1.0 - u  # keeps both cases facing out
	k.surface(func(q: float, v: float) -> Vector3:
		var u: float = way.call(q)
		var along := 1.0 - v                     # 0 at the shoulder, 1 at the tail
		var wide := 0.64 * pow(maxf(0.0, 1.0 - pow(along, 3.4)), 0.5) * lerpf(0.9, 1.0, smoothstep(0.0, 0.25, along))
		var high := 0.41 * pow(maxf(0.0, 1.0 - pow(along, 3.0)), 0.55) * lerpf(0.82, 1.0, smoothstep(0.0, 0.3, along))
		var outer := u <= 0.5
		var a := (u * 2.0 if outer else (1.0 - u) * 2.0) * PI * 0.56
		var thin := 0.0 if outer else 0.045
		var groove := 0.011 * maxf(0.0, cos(a * 14.0)) * float(outer) * smoothstep(0.02, 0.2, along)
		var x := maxf(0.0, (wide - thin - groove)) * sin(a) - 0.004
		var y := maxf(-0.12, (high - thin - groove) * cos(a)) - 0.24
		return Vector3(s * x - s * 0.2, y - 0.02 * exp(-x * 20.0), 0.04 + along * 1.12), 26, 11,
		{"gloss": 0.36, "col": func(q: float, v: float, _p: Vector3) -> Color:
			var u: float = way.call(q)
			if u > 0.52:
				return Pal.AMBER_DARK.lerp(Pal.RUST_DARK, 0.4)
			var a := u * 2.0
			var c := _chestnut(0.95 - 0.55 * a).lerp(Pal.RUST, 0.22 * bump(a, 0.05, 0.6) * bump(v, 0.25, 0.95))
			c = Pal.shade(c, 1.0 - 0.28 * maxf(0.0, cos(a * PI * 0.56 * 14.0)))
			return c.lerp(Pal.SHELL_DARK, 0.85 * smoothstep(0.05, 0.0, a) + 0.6 * smoothstep(0.88, 1.0, a))})
	under(k, 0.45)


## The folded flight wing: smoky amber with dark veins.
static func _wing(k: MeshKit, s: float) -> void:
	k.surface(func(u: float, v: float) -> Vector3:
		var w := 0.52 * pow(sin(clampf(v * 0.93 + 0.05, 0.0, 1.0) * PI), 0.6)
		return Vector3(s * (u * w + 0.1 * v), 0.03 * sin(u * PI), v * 1.45), 8, 10,
		{"gloss": 0.5, "col": func(u: float, v: float, _p: Vector3) -> Color:
			var vein := maxf(float(int(round(u * 8)) % 3 == 0), 0.0)
			return Color(Pal.AMBER_LIGHT.lerp(Pal.SHELL_DARK, 0.85 * vein), lerpf(0.34, 0.8, vein) * (1.0 - 0.4 * v))}, false)


## Heat between the plates of the back, seen when the cases lift.
static func _ember_mesh(k: MeshKit) -> void:
	for i in 4:
		var z := 0.12 + i * 0.2
		var w: float = [0.53, 0.52, 0.47, 0.36][i]
		var h: float = [0.29, 0.28, 0.24, 0.17][i]
		k.surface(func(u: float, v: float) -> Vector3:
			var a := (u - 0.5) * PI * 0.95
			return Vector3(-sin(a) * w, cos(a) * h + 0.005, z + (0.5 - v) * 0.16), 12, 2,
			{"col": func(u: float, v: float, _p: Vector3) -> Color: return Color(1, 1, 1, (1.0 if v == 0.5 else 0.0) * sin(u * PI))}, false)
	k.surface(func(u: float, v: float) -> Vector3: return Vector3((0.5 - u) * 0.34, 0.42 - 0.17 * v * v, 0.02 + v * 0.86), 2, 6,
		{"col": func(u: float, v: float, _p: Vector3) -> Color: return Color(1, 1, 1, (0.8 if u == 0.5 else 0.0) * sin(v * PI))}, false)


func _build_head() -> void:
	head = joint(body, Vector3(0, 0.02, -0.68))
	part(head, shared("rhino_head", func(k: MeshKit) -> void:
		loft(k, [[0.12, 0.18, 0.12, 0.12, 0.0, 1.0], [-0.02, 0.27, 0.17, 0.16, 0.0, 0.9], [-0.18, 0.25, 0.14, 0.13, -0.01, 0.9], [-0.33, 0.19, 0.07, 0.07, -0.04, 0.75], [-0.4, 0.12, 0.03, 0.03, -0.05, 0.8], [-0.41, 0.0, 0.0, 0.0, -0.05, 1.0]],
			{"seg": 14, "ring": 11, "gloss": 0.7, "col": [Pal.SHELL_DARK, Pal.SHELL_DARK, _chestnut(0.4), _chestnut(0.9)]})
		_horn(k)
		for s: float in [-1.0, 1.0]:  # a brush of amber bristles at the mouth
			for i in 3:
				k.tube([Vector3(s * (0.05 + i * 0.045), -0.08, -0.34), Vector3(s * (0.07 + i * 0.07), -0.13, -0.46 + i * 0.02)], [0.03, 0.004], {"col": [Pal.AMBER_DARK, Pal.AMBER], "seg": 5})
		under(k, 0.45)
		for s: float in [-1.0, 1.0]:
			eye(k, Vector3(s * 0.245, 0.06, -0.14), Vector3(0.082, 0.082, 0.09), s, Pal.EYE, _chestnut(0.9))))
	for s: float in [-1.0, 1.0]:
		var j := joint(head, Vector3(s * 0.2, 0.01, -0.28))
		part(j, shared("rhino_club%d" % s, func(k: MeshKit) -> void:
			k.tube([Vector3.ZERO, Vector3(s * 0.12, 0.05, -0.07), Vector3(s * 0.22, 0.04, -0.17)], [0.022, 0.018, 0.018], {"col": _chestnut(0.8), "gloss": 0.5, "seg": 6})
			for i in 3:
				k.push_at(Vector3(s * 0.23, 0.045, -0.19), Vector3(0, -s * (0.1 + i * 0.42), 0))
				k.blob(Vector3(0, 0, -0.075), Vector3(0.02, 0.03, 0.085), {"col": [Pal.AMBER_DARK, Pal.AMBER], "gloss": 0.4, "seg": 6, "ring": 5})
				k.pop()))
		clubs.append(j)


## The horn: one great stem that splits in two, and each branch in two again.
static func _horn(k: MeshKit) -> void:
	var cols := [_black(), _black(), _chestnut(0.3), _chestnut(0.9)]
	k.tube([Vector3(0, 0.04, -0.08), Vector3(0, 0.17, -0.34), Vector3(0, 0.27, -0.62), Vector3(0, 0.38, -0.84)], [0.18, 0.13, 0.1, 0.1, 0.112], {"col": cols, "gloss": 0.55, "seg": 10, "ring": 12})
	for s: float in [-1.0, 1.0]:
		k.tube([Vector3(0, 0.35, -0.78), Vector3(s * 0.16, 0.44, -0.93), Vector3(s * 0.34, 0.53, -1.0)], [0.105, 0.092, 0.078], {"col": [_chestnut(0.9), _chestnut(1.0)], "gloss": 0.55, "seg": 8, "ring": 6})
		k.tube([Vector3(s * 0.3, 0.515, -0.985), Vector3(s * 0.45, 0.55, -1.04), Vector3(s * 0.52, 0.6, -1.2)], [0.078, 0.06, 0.003], {"col": [_chestnut(1.0), Pal.RUST_LIGHT, Pal.CREAM], "gloss": 0.55, "seg": 7, "ring": 6})
		k.tube([Vector3(s * 0.3, 0.515, -0.985), Vector3(s * 0.34, 0.6, -1.08), Vector3(s * 0.27, 0.68, -1.24)], [0.074, 0.055, 0.003], {"col": [_chestnut(1.0), Pal.RUST_LIGHT, Pal.CREAM], "gloss": 0.55, "seg": 7, "ring": 6})


func _build_legs() -> void:
	stompers = BossLegs.new()
	legs = stompers
	add_child(stompers)
	stompers.step_time = 0.13
	stompers.step_height = 0.2
	stompers.reach = 0.3
	var bones := [
		shared("rhino_femur", func(k: MeshKit) -> void:
			k.tube([Vector3.ZERO, Vector3(0, 0.02, -0.3), Vector3(0, 0.02, -0.7), Vector3(0, 0, -1.0)], [0.075, 0.125, 0.13, 0.11, 0.08], {"col": [Pal.SHELL_DARK, _chestnut(0.6), _chestnut(0.8), Pal.SHELL_DARK], "gloss": 0.6, "seg": 7, "ring": 6})
			under(k, 0.5)),
		shared("rhino_tibia", func(k: MeshKit) -> void:
			k.tube([Vector3(0, 0, 0.04), Vector3(0, 0.02, -0.3), Vector3(0, 0.02, -0.75), Vector3(0, 0, -1.0)], [0.07, 0.078, 0.085, 0.1, 0.075], {"col": [Pal.SHELL_DARK, _chestnut(0.7), _chestnut(0.4)], "gloss": 0.6, "seg": 6, "ring": 5})
			for i in 3:  # the digging spurs
				var z := -0.38 - i * 0.24
				k.tube([Vector3(0, 0.05, z + 0.05), Vector3(0, 0.15, z - 0.04), Vector3(0, 0.215, z - 0.2)], [0.055, 0.038, 0.003], {"col": [_chestnut(0.5), _chestnut(0.9), Pal.WHEAT_DARK], "gloss": 0.7, "seg": 5, "ring": 3})
			under(k, 0.5)),
		shared("rhino_foot", func(k: MeshKit) -> void:
			k.tube([Vector3.ZERO, Vector3(0, 0.02, -0.5), Vector3(0, 0, -0.85)], [0.045, 0.05, 0.036, 0.045, 0.03, 0.036, 0.02], {"col": [_chestnut(0.5), Pal.SHELL_DARK], "gloss": 0.5, "seg": 5, "ring": 6})
			for s: float in [-1.0, 1.0]:
				k.tube([Vector3(0, 0, -0.8), Vector3(s * 0.05, 0.02, -0.98), Vector3(s * 0.065, -0.03, -1.15)], [0.026, 0.02, 0.002], {"col": [Pal.SHELL_DARK, Pal.WHEAT_DARK], "gloss": 0.6, "seg": 4, "ring": 2})),
	]
	for i in 3:
		for s: float in [-1.0, 1.0]:
			var hip := Vector3(s * [0.33, 0.42, 0.4][i], 0.34, [-0.45, 0.02, 0.38][i])
			var foot := Vector3(s * [0.88, 1.08, 0.98][i], 0, [-0.92, 0.06, 0.92][i])
			stompers.add_limb(hip, foot, (i + (0 if s < 0.0 else 1)) % 2, bones, Vector3(0.44, 0.48, 0.26))


# ---- Moving --------------------------------------------------------------------------------
func pose(s: Dictionary, dt: float) -> void:
	feel(s, dt)
	var aim: float = clampf(maxf(s.tell, s.k if s.state == &"aim" else 0.0), 0.0, 1.0)
	var ready := smoothstep(0.35, 1.0, aim)
	_charge = move_toward(_charge, 1.0 if s.state == &"charge" else 0.0, dt * 9.0)
	_stun = move_toward(_stun, 1.0 if s.state == &"stun" else 0.0, dt * (12.0 if s.state == &"stun" else 3.5))
	var stride: float = s.walk * 1.5
	var breath := sin(time * 2.0)
	body.position = Vector3(0, STAND + 0.012 * breath + 0.035 * absf(sin(stride)) * _charge - 0.05 * ready - 0.23 * _stun, 0.16 * ready - 0.05 * _charge)
	body.rotation = Vector3(-0.09 * ready - 0.11 * _charge + 0.05 * _stun + 0.14 * jolt, 0.0, 0.05 * sin(stride) * _charge + 0.03 * sin(time * 46.0) * ready + 0.09 * sin(time * 5.0) * _stun)
	_pose_head(s, dt, ready)
	_pose_cases(dt, ready)
	_paw_ground(ready, s)
	_kick_dust(s, dt)
	_spawn_pose(s.spawn)
	_death_pose(s.dead)
	stompers.hold = body.transform * Transform3D(Basis.IDENTITY, Vector3(0, -STAND, 0))
	stompers.step_time = lerpf(0.13, 0.075, _charge)
	stompers.lead = lerpf(0.09, 0.035, _charge)
	stompers.update(dt)


func _pose_head(s: Dictionary, dt: float, ready: float) -> void:
	_toss = spring(_toss[0], _toss[1], 0.24 * ready - 0.5 * _charge - 0.18 * _stun + 0.3 * s.act, 130.0, 9.0, dt)
	head.rotation = Vector3(_toss[0] + 0.03 * sin(time * 1.7) + 0.2 * jolt, 0.1 * sin(time * 0.9) * (1.0 - _charge) * (1.0 - _stun) + 0.32 * sin(time * 6.5) * _stun + clampf(s.look, -0.3, 0.3) * 0.5 * (1.0 - _charge), 0.24 * sin(time * 6.5 + 1.2) * _stun)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		clubs[i].rotation = Vector3(0.12 * sin(time * 5.0 + i * 2.0), side * (0.12 * sin(time * 3.7 + i) - 0.5 * _charge), 0)


## The wing cases ride on a spring: they snap open when it is stunned and rattle when it is angry.
func _pose_cases(dt: float, ready: float) -> void:
	var want := maxf(0.17 * rage + 0.1 * ready, _stun)
	var q := spring(_open, _open_v, want, 170.0, 13.0, dt)
	_open = maxf(0.0, q[0])
	_open_v = q[1] + 9.0 * maxf(0.0, jolt) * dt
	_spread(_open, 0.02 * sin(time * 38.0) * maxf(rage * 0.6, ready))
	shine(ember, HEAT, (0.55 + 0.25 * sin(time * 5.0)) * rage + 0.3 * _stun)


## Opens cases and wings by [param k] (0 closed, 1 wide).
func _spread(k: float, rattle: float) -> void:
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		cases[i].rotation = Vector3(-0.42 * k - rattle, side * 0.95 * k, side * (0.5 * k + rattle))
		wings[i].rotation = Vector3(-0.2 * k, side * 0.5 * k, side * 0.25 * k)
		wings[i].scale = Vector3(lerpf(0.5, 1.15, clampf(k, 0.0, 1.0)), 1.0, lerpf(0.62, 1.0, clampf(k, 0.0, 1.0)))
		veil(wings[i], smoothstep(0.12, 0.5, k))


## Before a charge the right foreleg scrapes the earth, three strokes, each harder.
func _paw_ground(ready: float, s: Dictionary) -> void:
	_paw = ready if s.state == &"aim" else 0.0
	var beat := fposmod(time * 3.2, 1.0)
	var back := smoothstep(0.0, 0.45, beat)
	var lift := sin(clampf((beat - 0.45) / 0.55, 0.0, 1.0) * PI)
	var z := lerpf(-1.12, -0.62, back) if beat < 0.45 else lerpf(-0.62, -1.12, smoothstep(0.45, 1.0, beat))
	stompers.gesture(1, _paw * 1.4, Vector3(0.8, 0.02 + 0.3 * lift, z))


func _kick_dust(s: Dictionary, dt: float) -> void:
	_next_dust -= dt
	if _next_dust > 0.0 or not is_inside_tree() or s.dead > 0.0 or s.spawn > 0.0:
		return
	if _charge > 0.5 and s.speed > 0.5:
		var side := 1.0 if fposmod(time * 9.0, 2.0) < 1.0 else -1.0
		puff(global_transform * Vector3(side * 0.55, 0.16, 0.75), global_basis * Vector3(side * 0.9, 0.7, 1.4), 1.7, 0.6, DUST)
		_next_dust = 0.045
	elif _paw > 0.4:
		puff(global_transform * Vector3(0.75, 0.1, -0.6), global_basis * Vector3(0.3, 0.5, 2.0), 1.0, 0.5, DUST)
		_next_dust = 0.15


## Entrance: the horn splits the ground, the hulk heaves itself out, shakes and flares its cases.
func _spawn_pose(k: float) -> void:
	var p := 1.0 - k
	rupture(p if k > 0.0 else 1.0, 0.95, 1, global_position if is_inside_tree() else Vector3.ZERO)
	if k <= 0.0:
		return
	var up := span(p, 0.14, 0.52)
	body.position.y += lerpf(-2.5, 0.0, up) + 0.3 * bump(p, 0.36, 0.64)
	body.position.z += 0.8 * (1.0 - up)
	body.rotation.x += 1.0 * (1.0 - span(p, 0.4, 0.62))
	body.rotation.z += 0.1 * sin(p * 60.0) * bump(p, 0.6, 0.92)
	head.rotation.x += 0.45 * bump(p, 0.62, 1.0)
	_spread(maxf(_open, 0.75 * bump(p, 0.62, 1.0)), 0.0)
	stompers.curl = 1.0 - span(p, 0.42, 0.6)


## The way back into the room, in the rig's space, for a hulk that dies against a wall: it needs
## [constant ROLL_ROOM] tiles on every side to lie on its back without sinking into the earth.
func _off_wall() -> Vector3:
	if not is_inside_tree():
		return Vector3.ZERO
	var at := global_position
	var free := Vector3(clampf(at.x, ROLL_ROOM, 17.0 - ROLL_ROOM), at.y, clampf(at.z, ROLL_ROOM, 9.0 - ROLL_ROOM))
	return global_basis.inverse() * (free - at)


## Death: it rears in agony, topples onto its back, kicks, and folds.
func _death_pose(k: float) -> void:
	stompers.twitch = 0.0
	if k <= 0.0:
		return
	var rear := span(k, 0.0, 0.2)
	var roll := span(k, 0.24, 0.46)
	body.position.y = STAND + 0.35 * rear + 0.75 * bump(k, 0.2, 0.46) * 0.8 - 0.32 * roll + 0.1 * bump(k, 0.46, 0.56)
	body.position.z = 0.25 * rear
	body.position += _off_wall() * roll
	body.rotation = Vector3(0.6 * rear * (1.0 - roll) + 0.05 * sin(k * 90.0) * (1.0 - roll), 0.35 * roll, PI * 0.96 * roll)
	head.rotation.x = 0.5 * rear + 0.25 * sin(k * 40.0) * (1.0 - span(k, 0.5, 0.75))
	_spread(0.9 * rear * (1.0 - 0.75 * roll), 0.0)
	stompers.curl = maxf(0.45 * rear, span(k, 0.24, 0.52))
	stompers.twitch = bump(k, 0.4, 0.8)
	for i in 2:
		stompers.gesture(i, (1.0 - span(k, 0.2, 0.36)) * rear, Vector3((-1.0 if i == 0 else 1.0) * 0.75, 1.0 + 0.2 * sin(k * 50.0 + i * 2.0), -0.95))
	shine(ember, HEAT, 0.8 * (1.0 - span(k, 0.45, 0.8)))
