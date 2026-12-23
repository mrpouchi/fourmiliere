extends "res://src/view/models/boss.gd"
## Reine des termites: a small proud rust head in front of an enormous pale belly. Waves run through
## the belly from the tail to the head and end in a fan of glue. Her attendants wove her a silk veil:
## it is whole in phase 1, torn in phase 2 while amber light wakes between the stripes, and gone in
## phase 3 when she drags herself after the player.

const RINGS := 7
## Each ring of the belly, from the waist to the tail: z, half width, height, half length.
const SHAPE := [[-0.5, 0.52, 0.5, 0.25], [-0.2, 0.77, 0.7, 0.3], [0.15, 0.95, 0.85, 0.32], [0.53, 1.01, 0.9, 0.33], [0.91, 0.94, 0.83, 0.32], [1.24, 0.74, 0.65, 0.28], [1.49, 0.46, 0.42, 0.22]]
const VEIL_FROM := 2               # first ring under the veil
const GLUE := Color("#ffc65a")
const FRONT := Vector3(0, 0.7, -0.8)

var front: Node3D                  # thorax and head, what rises
var head: Node3D
var jaws: Array[Node3D] = []
var feelers: Array = []
var stubs: Array[Node3D] = []      # the scars of her wings
var rings: Array[Node3D] = []
var veils: Array[MeshInstance3D] = []
var glows: Array[MeshInstance3D] = []
var drip: MeshInstance3D
var feet: BossLegs
var _cast := 0.0
var _spit := 0.0
var _drag := 0.0
var _nod := [0.0, 0.0]


# ---- Building ------------------------------------------------------------------------------
func build() -> void:
	size = 1.1
	shadow = Vector2(2.5, 3.5)
	death_time = 1.7
	for i in RINGS:
		_build_ring(i)
	_build_front()
	_build_feet()
	make_dust(8)


static func _skin() -> Color:
	return Pal.CREAM.lerp(Pal.TERMITE, 0.85).lerp(Pal.AMBER_LIGHT, 0.12)


func _build_ring(i: int) -> void:
	var e: Array = SHAPE[i]
	var j := joint(body, Vector3(0, 0, e[0]))
	part(j, shared("tqueen_ring%d" % i, _ring_mesh.bind(e, i)))
	glows.append(lamp(j, shared("tqueen_glow%d" % i, _glow_mesh.bind(e, SHAPE[maxi(i - 1, 0)]))))
	rings.append(j)
	if i >= VEIL_FROM:
		veils.append(film(j, shared("tqueen_veil%d" % i, _veil_mesh.bind(e, i))))


## How far the skin of a ring stands out (0..1) at [param t], -1..1 along it.
static func _bulge(t: float) -> float:
	return pow(maxf(0.0, 1.0 - pow(absf(t), 2.6)), 0.42)


## One swollen ring: soft skin sagging on the ground, with a dark glossy bar along its back.
static func _ring_mesh(k: MeshKit, e: Array, i: int) -> void:
	var w: float = e[1]
	var h: float = e[2]
	var l: float = e[3]
	var skin := _skin()
	k.surface(func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r := _bulge(v * 2.0 - 1.0)
		var y := cos(a) * h * r
		var sag := 0.5 + 0.5 * absf(cos(a))
		var fat := 1.0 + 0.022 * sin(a * 5.0 + i * 1.7) * sin(v * PI)
		return Vector3(-sin(a) * w * r * fat * (1.0 if y > 0.0 else 1.0 + 0.04 * sag), h * 0.86 + y * fat if y > 0.0 else h * 0.86 + y * 0.84, (0.5 - v) * 2.0 * l * 1.32), 18, 7,
		{"gloss": 0.2, "glow": 0.3, "col": func(u: float, v: float, _p: Vector3) -> Color:
			var crease := smoothstep(0.62, 0.97, absf(v * 2.0 - 1.0))
			var side := absf(sin(u * TAU))
			var c := skin.lerp(Pal.SILK, 0.35 * bump(v, 0.2, 0.8) * (1.0 - side))
			c = c.lerp(Pal.TERMITE_DARK.lerp(Pal.WORM_DARK, 0.25), 0.8 * crease)
			var lobe := 0.5 + 0.5 * sin(u * TAU * 9.0 + v * 5.0 + i)
			return c.lerp(Pal.WORM, 0.13 * lobe * side)})
	_bar(k, e, 0.0, 0.7 - 0.02 * i, 0.62)
	for s: float in [-1.0, 1.0]:
		_bar(k, e, s * 1.08, 0.13, 0.55)
	under(k, 0.5)


## A dark plate lying on a ring at angle [param at] from the top, [param half] radians wide each side.
static func _bar(k: MeshKit, e: Array, at: float, half: float, long: float) -> void:
	k.surface(func(u: float, v: float) -> Vector3:
		var s := 1.0 - 2.0 * u
		var t := v * 2.0 - 1.0
		var round_off := sqrt(maxf(0.0, 1.0 - pow(absf(s), 3.0) * 0.85))
		var a := at + s * half
		var lift := 0.032 * (1.0 - pow(absf(s), 4.0)) * (1.0 - t * t) + 0.014
		var tz := t * 0.4 * long * round_off
		var r := _bulge(tz) + lift
		return Vector3(sin(a) * e[1] * r, e[2] * 0.86 + cos(a) * e[2] * r, -tz * e[3] * 1.32), 10 if at == 0.0 else 6, 4 if at == 0.0 else 3,
		{"gloss": 0.18, "glow": 0.25, "col": func(u: float, v: float, _p: Vector3) -> Color:
			return Pal.RUST_DARK.lerp(Pal.SHELL_DARK, 0.45).lerp(Pal.TERMITE_HEAD, 0.8 * bump(u, 0.0, 1.0) * bump(v, 0.0, 1.0))}, false)


## Where a ring meets the one in front of it, along z from the ring's own centre.
static func _crease(e: Array, before: Array) -> float:
	var gap: float = e[0] - before[0]
	for n in 60:
		var z := -gap * n / 60.0
		if float(before[1]) * _bulge((z + gap) / (before[3] * 1.32)) >= float(e[1]) * _bulge(z / (e[3] * 1.32)):
			return z
	return -gap


## Amber light in the crease in front of a ring and in the veins of its flanks.
static func _glow_mesh(k: MeshKit, e: Array, before: Array) -> void:
	var w: float = e[1]
	var h: float = e[2]
	var fold: float = _crease(e, before) if e != before else -e[3] * 1.06
	k.surface(func(u: float, v: float) -> Vector3:
		var a := (0.5 - u) * PI * 1.25
		var z: float = fold + e[3] * [0.15, 0.0, -0.15][int(round(v * 2))]
		var mine := _bulge(z / (e[3] * 1.32))
		var hers := _bulge((z + e[0] - before[0]) / (before[3] * 1.32))  # the light lies on whichever ring stands out here
		var x := sin(a) * maxf(w * mine, float(before[1]) * hers) * 1.012
		var y := maxf(h * (0.86 + cos(a) * mine), float(before[2]) * (0.86 + cos(a) * hers)) + 0.008
		return Vector3(x, y, z), 14, 2,
		{"col": func(u: float, v: float, _p: Vector3) -> Color: return Color(1, 1, 1, (1.0 if v == 0.5 else 0.0) * smoothstep(0.0, 0.2, 0.5 - absf(u - 0.5)))}, false)
	for q: Array in [[0.55, 0.12], [0.86, -0.1], [-0.55, 0.05], [-0.86, -0.14]]:
		k.surface(func(u: float, v: float) -> Vector3:
			var a: float = q[0] + 0.12 * sin(v * 6.0 + q[1] * 30.0) + (0.5 - u) * 0.09 * (1.0 - v)
			var tz := v * 1.3 - 0.75
			var r := _bulge(tz) * 1.012
			return Vector3(sin(a) * w * r, h * 0.86 + cos(a) * h * r, (tz + float(q[1]) * 0.2) * e[3] * 1.32), 2, 3,
			{"col": func(u: float, v: float, _p: Vector3) -> Color: return Color(1, 1, 1, (0.7 if u == 0.5 else 0.0) * (1.0 - v))}, false)


## A length of veil over one ring: gauze that clings to the skin, almost nothing at its upper edge,
## gathered into a bright scalloped hem with a pearl at every point. It fades out before the ground.
static func _veil_mesh(k: MeshKit, e: Array, i: int) -> void:
	var before: Array = SHAPE[i - 1]
	var reach := 1.62
	k.surface(func(u: float, v: float) -> Vector3:
		var s := (0.5 - u) * 2.0
		var a := s * reach
		var row := int(round(v * 2))
		var r: float = [1.05, 1.075, 1.07][row] + 0.012 * cos(u * TAU * 9.0) * v
		var over: float = [0.0, 0.9, 1.0][row]  # the hem lies on the ring in front, which may be fatter
		var w := lerpf(e[1], maxf(e[1], before[1]), over)
		var h := lerpf(e[2], maxf(e[2], before[2]), over)
		var z: float = [0.12, -0.42, -0.5][row]
		return Vector3(sin(a) * w * r, maxf(0.04, h * 0.86 + cos(a) * h * r), z * e[3] * 2.3 - 0.085 * v * absf(sin(u * PI * 9.0))), 36, 2,
		{"glow": 0.4, "col": func(u: float, v: float, _p: Vector3) -> Color:
			var thread := pow(0.5 + 0.5 * cos(u * TAU * 9.0), 3.0)
			var fade := smoothstep(0.5, 0.36, absf(u - 0.5))
			return Color(Pal.SILK, ([0.0, 0.24, 0.95][int(round(v * 2))] + 0.1 * thread * v) * fade)}, false)
	for n in range(1, 8):  # one pearl at each point of the hem but the two that touch the ground
		var u := (n + 0.5) / 9.0
		var a := (0.5 - u) * 2.0 * reach
		var w := maxf(e[1], before[1])
		var h := maxf(e[2], before[2])
		k.blob(Vector3(sin(a) * w * 1.08, h * 0.86 + cos(a) * h * 1.08, -0.5 * e[3] * 2.3 - 0.095 + 0.002 * i), Vector3.ONE * 0.032, {"col": Pal.SILK, "gloss": 0.6, "glow": 0.6, "seg": 5, "ring": 3})


func _build_front() -> void:
	front = joint(body, FRONT)
	part(front, shared("tqueen_thorax", func(k: MeshKit) -> void:
		loft(k, [[0.34, 0.0, 0.0, 0.0, 0.0, 1.0], [0.3, 0.3, 0.22, 0.26, -0.02, 1.0], [0.12, 0.36, 0.25, 0.28, 0.0, 0.9], [-0.14, 0.3, 0.2, 0.24, 0.03, 0.9], [-0.3, 0.2, 0.14, 0.16, 0.05, 1.0], [-0.36, 0.0, 0.0, 0.0, 0.05, 1.0]],
			{"seg": 14, "ring": 9, "gloss": 0.5, "col": [Pal.RUST_DARK, Pal.TERMITE_HEAD, Pal.RUST_DARK, Pal.TERMITE_HEAD, Pal.RUST_DARK]})
		# the saddle: a flared royal collar right behind the head
		k.surface(func(u: float, v: float) -> Vector3:
			var s := 1.0 - 2.0 * u
			var front_edge := v
			var wide := 0.4 * lerpf(0.82, 1.0, sin(v * PI))
			return Vector3(s * wide, 0.27 - 0.2 * pow(absf(s), 2.4) + 0.07 * front_edge * front_edge, 0.05 - 0.3 * v * (1.0 - 0.3 * s * s)), 14, 6,
			{"gloss": 0.25, "col": func(u: float, v: float, _p: Vector3) -> Color:
				var rim := maxf(smoothstep(0.35, 0.48, absf(u - 0.5)), smoothstep(0.8, 1.0, v))
				return Pal.RUST_DARK.lerp(Pal.SHELL_DARK, 0.4).lerp(Pal.AMBER, 0.75 * rim)}, false)
		under(k, 0.5)))
	for i in 4:
		var s := -1.0 if i % 2 == 0 else 1.0
		var j := joint(front, Vector3(s * 0.2, 0.2, 0.1 if i < 2 else 0.24))
		part(j, shared("tqueen_stub%d" % s, func(k: MeshKit) -> void:
			k.tube([Vector3.ZERO, Vector3(s * 0.12, 0.04, 0.02), Vector3(s * 0.27, 0.02, 0.07)], [0.045, 0.075, 0.07, 0.02],
				{"flat": 0.25, "seg": 6, "ring": 5, "gloss": 0.3, "col": [Pal.RUST_DARK, Pal.TERMITE_HEAD, Pal.TERMITE]})))
		stubs.append(j)
	_build_head()


func _build_head() -> void:
	head = joint(front, Vector3(0, 0.13, -0.3))
	part(head, shared("tqueen_head", func(k: MeshKit) -> void:
		loft(k, [[0.1, 0.0, 0.0, 0.0, 0.0, 1.0], [0.07, 0.2, 0.15, 0.14, 0.0, 1.0], [-0.12, 0.29, 0.23, 0.18, 0.0, 0.92], [-0.32, 0.26, 0.19, 0.15, -0.01, 0.92], [-0.46, 0.17, 0.09, 0.09, -0.03, 0.9], [-0.52, 0.0, 0.0, 0.0, -0.04, 1.0]],
			{"seg": 16, "ring": 11, "gloss": 0.6, "deform": func(p: Vector3, _u: float, _v: float) -> Vector3:
				return p - Vector3(0, 0.02 * exp(-pow(p.x / 0.025, 2.0)) * smoothstep(0.05, 0.12, p.y), 0),
			"col": [Pal.RUST_DARK, Pal.TERMITE_HEAD, Pal.TERMITE_HEAD.lerp(Pal.RUST_LIGHT, 0.3), Pal.TERMITE_HEAD, Pal.RUST_DARK]})
		under(k, 0.5)
		for s: float in [-1.0, 1.0]:
			eye(k, Vector3(s * 0.245, 0.07, -0.25), Vector3(0.072, 0.078, 0.082), s, Pal.EYE, Pal.RUST_DARK)))
	for s: float in [-1.0, 1.0]:
		var j := joint(head, Vector3(s * 0.11, -0.06, -0.42))
		part(j, shared("tqueen_jaw%d" % s, func(k: MeshKit) -> void:
			k.tube([Vector3(0, 0, 0.05), Vector3(s * 0.06, 0, -0.07), Vector3(s * 0.03, 0, -0.17), Vector3(-s * 0.06, 0, -0.22)], [0.055, 0.05, 0.036, 0.004], {"col": [Pal.RUST_DARK, Pal.SHELL_DARK, Pal.SHELL_LIGHT], "gloss": 0.8, "seg": 7})))
		jaws.append(j)
		var a := joint(head, Vector3(s * 0.13, 0.13, -0.36))
		part(a, shared("tqueen_feeler0", func(k: MeshKit) -> void: _beads(k, 0.36, 0.034, 0.028, [Pal.RUST_DARK, Pal.TERMITE_HEAD])))
		var b := joint(a, Vector3(0, 0, -0.35))
		part(b, shared("tqueen_feeler1", func(k: MeshKit) -> void: _beads(k, 0.46, 0.03, 0.018, [Pal.TERMITE_HEAD, Pal.TERMITE, Pal.CREAM])))
		feelers.append([a, b, s])
	drip = halo(head, Vector3(0, -0.04, -0.58))


## A string of beads toward -Z, curving up a little.
static func _beads(k: MeshKit, long: float, r0: float, r1: float, cols: Array) -> void:
	k.surface(func(u: float, v: float) -> Vector3:
		var r := lerpf(r0, r1, v) * (0.72 + 0.4 * absf(sin(v * PI * 5.0))) * float(v < 1.0)
		return Vector3(-sin(u * TAU) * r, cos(u * TAU) * r + 0.12 * long * sin(v * PI), -long * v), 5, 11, {"col": cols, "gloss": 0.4})


func _build_feet() -> void:
	feet = BossLegs.new()
	legs = feet
	add_child(feet)
	feet.step_time = 0.2
	feet.step_height = 0.14
	feet.reach = 0.14
	var bones := [
		shared("tqueen_femur", func(k: MeshKit) -> void: k.tube([Vector3.ZERO, Vector3(0, 0.02, -0.5), Vector3(0, 0, -1.0)], [0.06, 0.08, 0.07, 0.055], {"col": [Pal.RUST_DARK, Pal.TERMITE_HEAD, Pal.TERMITE], "gloss": 0.45, "seg": 6, "ring": 4})),
		shared("tqueen_tibia", func(k: MeshKit) -> void: k.tube([Vector3.ZERO, Vector3(0, 0.01, -0.5), Vector3(0, 0, -1.0)], [0.055, 0.058, 0.045, 0.036], {"col": [Pal.TERMITE, Pal.TERMITE_HEAD], "gloss": 0.45, "seg": 6, "ring": 3})),
		shared("tqueen_foot", func(k: MeshKit) -> void: k.tube([Vector3.ZERO, Vector3(0, 0.02, -0.5), Vector3(0, 0, -1.0)], [0.034, 0.03, 0.004], {"col": [Pal.TERMITE_HEAD, Pal.SHELL_DARK], "gloss": 0.4, "seg": 5, "ring": 2})),
	]
	for i in 3:
		for s: float in [-1.0, 1.0]:
			feet.add_limb(Vector3(s * 0.22, 0.5, [-0.98, -0.82, -0.66][i]), Vector3(s * [0.62, 0.82, 0.92][i], 0, [-1.5, -1.12, -0.72][i]), (i + (0 if s < 0.0 else 1)) % 2, bones, Vector3(0.36, 0.4, 0.16))


# ---- Moving --------------------------------------------------------------------------------
func pose(s: Dictionary, dt: float) -> void:
	feel(s, dt)
	_cast = move_toward(_cast, 1.0 if s.state == &"cast" else 0.0, dt * 3.0)
	_spit = maxf(maxf(0.0, _spit - dt * 3.2), s.act)
	_drag = 0.5 + 0.5 * sin(time * 4.4)
	var heave := fury * _drag
	var up := _ease(_cast)
	var shake := up * sin(time * 47.0)
	body.position = Vector3(0.025 * shake, 0, -0.12 * heave)
	_pose_front(s, dt, up, shake, heave)
	_pose_belly(s, up, heave)
	_spawn_pose(s.spawn)
	_death_pose(s.dead)
	var moved := front.transform * Transform3D(Basis.IDENTITY, -FRONT)
	feet.hold = moved
	for i in 2:  # the forelegs beat the air while she casts
		feet.gesture(i, up * float(s.dead <= 0.0), front.position + front.basis * Vector3((-1.0 if i == 0 else 1.0) * (0.55 + 0.1 * sin(time * 13.0 + i)), 0.1 + 0.22 * sin(time * 13.0 + i * PI), -0.62))
	feet.update(dt)
	if fury > 0.5 and s.speed > 0.1 and is_inside_tree() and fposmod(time, 0.24) < dt:
		puff(global_transform * Vector3(0.8 * sin(time * 9.0), 0.1, 1.0), Vector3(0, 0.3, 0), 1.1, 0.7, Color(0.45, 0.55, 0.55, 0.4))


func _pose_front(s: Dictionary, dt: float, up: float, shake: float, heave: float) -> void:
	_nod = spring(_nod[0], _nod[1], 0.25 * s.tell - 0.4 * _spit, 150.0, 11.0, dt)
	front.position = FRONT + Vector3(0, 0.03 * sin(time * 1.8) + 0.42 * up - 0.16 * fury + 0.06 * jolt, 0.1 * up + 0.1 * s.tell - 0.2 * _spit - 0.14 * heave)
	front.rotation = Vector3(0.12 + 0.5 * up + 0.35 * _nod[0] - 0.2 * fury + 0.12 * heave + 0.12 * jolt, 0.05 * shake + clampf(s.look, -0.7, 0.7) * 0.25, 0.04 * shake)
	head.rotation = Vector3(0.12 - 0.25 * up + _nod[0] - 0.15 * jolt + 0.03 * sin(time * 1.3), clampf(s.look, -0.8, 0.8) * 0.55 + 0.08 * sin(time * 0.7), 0.06 * sin(time * 0.9) + 0.05 * shake)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		jaws[i].rotation.y = -side * (0.1 + 0.05 * sin(time * 2.6) + 0.5 * maxf(up, maxf(_spit, s.tell)))
		var w := time * 2.7 + i * 1.4
		feelers[i][0].rotation = Vector3(0.75 + 0.12 * sin(w) - 0.3 * fury + 0.5 * jolt, -side * (0.55 + 0.12 * sin(w * 0.7) + 0.25 * up), 0)
		feelers[i][1].rotation = Vector3(-0.55 + 0.16 * sin(w - 0.8), -side * 0.35, 0)
		stubs[i].rotation = Vector3(0, side * 0.55, side * (0.12 + 0.35 * maxf(up, _spit) + 0.08 * sin(time * 30.0) * up))
		stubs[i + 2].rotation = Vector3(0, side * 0.95, side * (0.05 + 0.25 * maxf(up, _spit)))
	aim_halo(drip, 0.3 + 0.3 * maxf(_spit, up))
	shine(drip, GLUE, maxf(maxf(0.7 * s.tell, _spit), 0.75 * up))


## Peristalsis: swellings are born at the tail and run to the waist; anger makes them hurry.
func _pose_belly(s: Dictionary, up: float, heave: float) -> void:
	var pace := 2.6 + 1.3 * rage + 1.6 * fury + 6.0 * up
	for i in RINGS:
		var wave := pow(0.5 + 0.5 * sin(time * pace + i * 1.05), 2.0)
		var squeeze := _spit * sin(clampf((1.0 - _spit) * 5.0 - (RINGS - 1 - i) * 0.4, 0.0, 1.0) * PI)
		var swell := (0.055 + 0.03 * up) * (wave - 0.4) + 0.12 * squeeze + 0.05 * jolt * exp(-i * 0.3)
		var slack := 0.1 * fury
		rings[i].scale = Vector3(1.0 + swell + slack * 0.6, 1.0 + swell * 1.3 - slack, 1.0 + 0.5 * swell)
		rings[i].position = Vector3(0.04 * sin(time * 4.4 - i * 0.7) * fury + 0.02 * sin(time * 1.1 - i * 0.6), 0.0, SHAPE[i][0] + 0.05 * heave * i / RINGS - 0.05 * swell)
		rings[i].rotation = Vector3(0, 0.03 * sin(time * 1.1 - i * 0.6), 0)
		shine(glows[i], GLUE, (0.3 + 0.7 * wave) * maxf(0.6 * rage + 0.4 * fury, 0.8 * up))
	for i in veils.size():
		# phase 2 tears every other length; phase 3 leaves none
		var torn := rage if i % 2 == 0 else fury
		veil(veils[i], (1.0 - torn) * (1.0 - s.spawn))
		veils[i].position = Vector3(0, 0.012 * sin(time * 1.7 + i) + 0.7 * torn, 0.9 * torn)
		# the hem lies on the ring in front: when that one swells more, the silk swells with it
		var push: Vector3 = (rings[i + VEIL_FROM - 1].scale / rings[i + VEIL_FROM].scale).max(Vector3.ONE)
		veils[i].scale = Vector3(push.x + 0.3 * torn, push.y, 1.0)


## Entrance: the ground swells and splits, the belly blows up ring by ring, then the head rises.
func _spawn_pose(k: float) -> void:
	var p := 1.0 - k
	rupture(p if k > 0.0 else 1.0, 1.05, 2, global_transform * Vector3(0, 0, 0.3) if is_inside_tree() else Vector3.ZERO)
	if k <= 0.0:
		feet.curl = 0.0
		return
	for i in RINGS:
		var q := clampf((p - 0.1 - absf(i - 3.0) * 0.06) / 0.34, 0.0, 1.0)
		var grow := _ease(q) + 0.22 * sin(q * PI)
		rings[i].scale *= Vector3(lerpf(0.55, 1.0, grow), maxf(0.01, grow), lerpf(0.8, 1.0, grow))
		rings[i].position.y -= 0.9 * (1.0 - _ease(q))
	var rise := span(p, 0.42, 0.78)
	front.position += Vector3(0, -2.3 * (1.0 - rise) + 0.3 * bump(p, 0.62, 1.0), 0)
	front.rotation.x += 0.6 * (1.0 - rise) + 0.3 * bump(p, 0.62, 1.0)
	head.rotation.x += 0.35 * bump(p, 0.66, 1.0)
	for i in veils.size():
		veil(veils[i], span(p, 0.6 + i * 0.05, 0.85 + i * 0.03))
	feet.curl = 1.0 - span(p, 0.6, 0.8)


## Death: she rears and screams, each ring flares and goes flat from the tail on, then she lies down.
func _death_pose(k: float) -> void:
	if k <= 0.0:
		return
	var cry := bump(k, 0.0, 0.62)
	var down := span(k, 0.5, 0.68)
	front.position += Vector3(0, 0.5 * cry - 0.42 * down, 0.0)
	front.rotation += Vector3(0.55 * cry - 0.25 * down, 0.12 * sin(k * 70.0) * cry, 0.55 * down)
	head.rotation += Vector3(0.3 * cry - 0.45 * down, 0.25 * sin(k * 55.0) * cry, 0.3 * down)
	for i in RINGS:
		var q := (k - 0.08 - (RINGS - 1 - i) * 0.065) / 0.16
		var blow := bump(q, 0.0, 0.7)
		var flat := span(q, 0.5, 1.3)
		rings[i].scale *= Vector3(1.0 + 0.2 * blow + 0.16 * flat, (1.0 + 0.28 * blow) * lerpf(1.0, 0.3, flat), 1.0 + 0.1 * flat)
		shine(glows[i], GLUE, 0.35 + 1.5 * blow - 0.35 * flat)
	for i in veils.size():
		veils[i].position.y -= 0.55 * span(k, 0.3, 0.6)
	feet.curl = span(k, 0.5, 0.72)
	for i in 2:
		jaws[i].rotation.y = (1.0 if i == 0 else -1.0) * (0.2 + 0.5 * cry)
