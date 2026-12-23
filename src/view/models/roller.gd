extends "res://src/view/models/foe.gd"
## Pill bug: nine overlapping slate plates. Closed, it is an armoured ball that rolls for real,
## turning by the distance it covers; spent, it falls open on its back, soft belly up, and wriggles.

const R := 0.32                   # radius of the closed ball
const PLATES := 9
const MID := (PLATES - 1) * 0.5
const STEP := TAU / PLATES        # angle one plate covers in the ball
const PACE := 0.1                 # distance between plates when it lies open

var ball: Node3D                  # turns freely; everything hangs from it
var plates: Array[Node3D] = []
var belly: Node3D
var hub: Node3D                   # caps both ends of the axle while it is closed
var limbs: Array[Node3D] = []
var head: Node3D
var feelers: Array[Array] = []
var _shut := 1.0                  # 1 = ball, 0 = open
var _spin := Quaternion.IDENTITY  # orientation of the ball in the room
var _last := Vector3.INF
var _way := Vector3.ZERO          # direction of the last move
var _burst: Array[Vector3] = []   # where each plate flies when it dies


func build() -> void:
	size = 1.2
	shadow = Vector2(0.72, 0.72)
	death_time = 0.8
	ball = joint(body, Vector3(0, R, 0))
	for i in PLATES:
		var p := joint(ball)
		part(p, shared("roller_plate%d" % (i % 2), _plate.bind(i % 2 == 1)))
		plates.append(p)
	hub = joint(ball)
	part(hub, shared("roller_hub", func(k: MeshKit) -> void:
		for s: float in [-1.0, 1.0]:
			k.blob(Vector3(s * R * 0.95, 0, 0), Vector3(0.034, 0.085, 0.085), {"gloss": 0.6, "seg": 9, "ring": 6,
				"col": func(_u: float, _v: float, p: Vector3) -> Color: return Pal.BONE.lerp(Pal.SLATE_DARK, smoothstep(0.055, 0.075, Vector2(p.y, p.z).length()))})))
	belly = joint(ball)
	part(belly, shared("roller_belly", _soft))
	for i in 6:
		var l := joint(belly, Vector3(0, -0.05, (i - 2.5) * 0.115))
		part(l, shared("roller_limbs", _pair))
		limbs.append(l)
	head = joint(ball)
	part(head, shared("roller_head", _face))
	for s: float in [-1.0, 1.0]:
		var a := joint(head, Vector3(s * 0.05, 0.02, -0.1))
		part(a, shared("roller_feeler%d" % s, func(k: MeshKit) -> void:
			k.tube([Vector3.ZERO, Vector3(s * 0.07, 0.02, -0.07), Vector3(s * 0.12, -0.02, -0.17)], [0.016, 0.013, 0.007], {"col": [Pal.SLATE_DARK, Pal.CREAM_DARK, Pal.CREAM], "gloss": 0.4, "seg": 4, "ring": 5})))
		feelers.append([a, s])


## One plate: a slice of the ball from pole to pole. Its front edge tucks under the plate before it,
## its back edge stands proud and comes to a point where a blunt stud rises in its middle, so the closed
## ball has a tread and its turning shows. [param bright] plates carry an amber stud.
static func _plate(k: MeshKit, bright: bool) -> void:
	var wide := STEP * 1.34
	k.surface(func(u: float, v: float) -> Vector3:
		var t := (u - 0.5) * PI
		var x := R * signf(sin(t)) * pow(absf(sin(t)), 0.94)
		var rad := R * pow(maxf(0.0, cos(t)), 0.72)
		var f := minf(v * 1.22, 1.0)   # the last row turns under: the thickness of the rim
		var lip := 0.9 + 0.17 * f - 0.13 * smoothstep(0.86, 1.0, v)
		var a := -STEP * 0.5 + wide * f * (0.86 + 0.16 * pow(maxf(0.0, cos(t)), 6.0))
		return Vector3(x * (0.94 + 0.08 * f), cos(a) * rad * lip, sin(a) * rad * lip), 12, 6, {"gloss": 0.42,
		"col": func(u: float, v: float, _p: Vector3) -> Color:
			var f := v * 1.22
			var side := absf(u - 0.5) * 2.0
			var c := Pal.SLATE_DARK.lerp(Pal.COBALT_DARK, 0.35).lerp(Pal.SLATE.lerp(Pal.COBALT, 0.3), smoothstep(0.15, 0.85, f))
			c = Pal.shade(c, (0.3 + 0.7 * smoothstep(0.1, 0.55, f)) * (1.0 - 0.3 * smoothstep(0.5, 0.95, side)))
			c = c.lerp(Pal.BONE, 0.7 * smoothstep(0.82, 0.92, f) * smoothstep(0.95, 0.7, side))
			return c if v < 0.93 else Pal.shade(Pal.SLATE_DARK, 0.5)}, false)
	k.surface(func(u: float, v: float) -> Vector3:   # the inside, seen when it lies open or bursts
		var t := (0.5 - u) * PI
		var rad := R * 0.9 * pow(maxf(0.0, cos(t)), 0.72)
		var a := -STEP * 0.5 + wide * v * 0.9
		return Vector3(R * 0.95 * sin(t), cos(a) * rad, sin(a) * rad), 8, 1, {"col": Pal.SLATE_DARK, "gloss": 0.25}, false)
	k.push(Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, R, 0.045)))
	k.blob(Vector3.ZERO, Vector3(0.056, 0.05, 0.08) * (1.0 if bright else 0.8), {"gloss": 0.6, "seg": 8, "ring": 4,
		"col": [Pal.AMBER_LIGHT, Pal.AMBER, Pal.AMBER_DARK] if bright else [Pal.BONE, Pal.SLATE, Pal.SLATE_DARK]})
	k.pop()


## The soft side: a pale belly in seven swollen rings, longer than wide.
static func _soft(k: MeshKit) -> void:
	k.surface(func(u: float, v: float) -> Vector3:
		var z := v * 2.0 - 1.0
		var w := pow(maxf(0.0, 1.0 - z * z), 0.42) * (1.0 if ring_of(v, 7.0, 0.01) > 0.1 else 0.86)
		var a := u * TAU
		return Vector3(-sin(a) * w * 0.225, cos(a) * w * 0.1 - 0.005, -z * 0.47), 10, 21, {"gloss": 0.3, "uv": Vector2(0.4, 0.4),
		"col": func(_u: float, v: float, p: Vector3) -> Color:   # three rows to a ring, the first is the crease
			var c := Pal.CREAM.lerp(Pal.WORM, 0.25 + 0.35 * smoothstep(0.05, 0.2, absf(p.x)))
			return Pal.shade(c, 1.0 if ring_of(v, 7.0, 0.01) > 0.1 else 0.42)})


## Two short legs, left and right, hanging from the belly.
static func _pair(k: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		k.tube([Vector3(s * 0.11, 0.02, 0), Vector3(s * 0.18, -0.045, -0.005), Vector3(s * 0.2, -0.125, 0.01), Vector3(s * 0.155, -0.185, 0.02)], [0.02, 0.021, 0.015, 0.004],
			{"col": [Pal.CREAM_DARK, Pal.CREAM, Pal.SLATE_DARK], "gloss": 0.4, "seg": 3, "ring": 4})


static func _face(k: MeshKit) -> void:
	k.blob(Vector3(0, 0.02, -0.05), Vector3(0.155, 0.12, 0.1), {"col": [Pal.SLATE_DARK, Pal.SLATE, Pal.SLATE_DARK], "gloss": 0.55, "seg": 11, "ring": 6})
	for s: float in [-1.0, 1.0]:   # small jaws folded under the chin
		k.blob(Vector3(s * 0.028, -0.07, -0.105), Vector3(0.028, 0.03, 0.042), {"col": [Pal.WORM_DARK, Pal.WORM], "gloss": 0.5, "seg": 6, "ring": 3, "uv": Vector2(0.3, 0.3)})
	# the face is only ever seen upside down, so the eyes are lit from that side
	k.push(Transform3D(Basis.from_scale(Vector3(1, -1, 1)), Vector3.ZERO))
	for s: float in [-1.0, 1.0]:
		eye(k, Vector3(s * 0.112, 0.012, -0.095), 0.044, s, Pal.SLATE_DARK)
	k.pop()


func pose(s: Dictionary, dt: float) -> void:
	feel(s, dt)
	var resting: bool = s.state == &"rest" and s.dead <= 0.0
	# it starts to close before the rest is over: the sign that it is about to roll again
	var open: float = _ease((s.k - 0.04) * 6.0) * (1.0 - 0.75 * _ease((s.k - 0.8) * 5.0)) if resting else 0.0
	_shut = move_toward(_shut, 1.0 - open, dt * 7.5)
	_roll(dt, resting)
	var o := _ease(1.0 - _shut)
	var wriggle := sin(time * 11.0) * 0.5 + sin(time * 7.3) * 0.5
	body.position = Vector3(0, minf(0.0, _squash.x) * 0.2, 0)
	body.scale = give()
	body.rotation = Vector3.ZERO
	ball.position = Vector3(0, R * (1.0 - 0.1 * o), 0)
	var turned := _spin * Quaternion(Vector3.FORWARD, 0.16 * wriggle * o) * Quaternion(Vector3.RIGHT, 0.1 * sin(time * 5.0) * o)
	ball.quaternion = global_basis.get_rotation_quaternion().inverse() * turned
	_unfold(o, wriggle)
	shadow = Vector2(0.72, 0.72 + 0.4 * o)
	climb_out(s.spawn, 0.9)
	_die(s.dead)


## Turns the ball by the ground it has covered, about the axis of that motion. Lying open, it
## settles on its back instead.
func _roll(dt: float, resting: bool) -> void:
	var here := global_position * Vector3(1, 0, 1)
	var step := here - _last if _last != Vector3.INF else Vector3.ZERO
	_last = here
	if resting and _shut < 0.75:
		var back := global_basis.get_rotation_quaternion() * Quaternion(Vector3.FORWARD, PI)
		_spin = _spin.slerp(back, 1.0 - exp(-dt * 13.0)).normalized()
		return
	var far := step.length()
	if far < 0.0005 or far > 1.2:
		return
	var way := step / far
	if _way != Vector3.ZERO and way.dot(_way) < 0.6:
		kick(-3.2)   # it has just bounced off something
	_way = way
	var axle := Vector3.UP.cross(way)
	_spin = Quaternion(axle, far / (R * scale.x)) * _spin
	var side := _spin * Vector3.RIGHT
	var want := axle if side.dot(axle) >= 0.0 else -axle
	if side.distance_squared_to(want) > 0.0001:
		_spin = Quaternion.IDENTITY.slerp(Quaternion(side, want), 1.0 - exp(-dt * 12.0)) * _spin
	_spin = _spin.normalized()


## Slides every part between its place in the ball and its place in the open body.
func _unfold(o: float, wriggle: float) -> void:
	for i in PLATES:
		var f := i - MID
		var bow := 0.1 * f + 0.05 * wriggle * f / MID          # the ends lift: it lies in its own back
		var flat := Vector3(0, -0.007 * f * f, f * PACE)
		var tail := maxf(0.0, f)
		var small := 1.0 - 0.013 * f * f - 0.011 * tail * tail   # the tail end is the narrow one
		plates[i].position = Vector3.ZERO.lerp(flat, o)
		plates[i].rotation = Vector3(lerpf(f * STEP, bow - 0.3, o), 0, 0)
		plates[i].scale = Vector3.ONE.lerp(Vector3(small, 0.82 * small, small), o)
	hub.scale = Vector3.ONE * maxf(0.01, 1.0 - o * 2.5)
	belly.visible = o > 0.02
	head.visible = o > 0.02
	belly.scale = Vector3(0.75, 0.6, 0.42).lerp(Vector3.ONE, o)
	belly.position = Vector3(0, 0.02 * o, 0)
	var show_limbs := maxf(0.01, _ease(o * 1.6 - 0.4))
	for i in limbs.size():
		var w := time * 15.0 - i * 0.95
		limbs[i].scale = Vector3.ONE * show_limbs
		limbs[i].rotation = Vector3(sin(w) * 0.42 - 0.12 * (i - 2.5), 0, cos(w) * 0.1)
	head.position = Vector3(0, 0.0, 0.0).lerp(Vector3(0, -0.02, -0.485), o)
	head.scale = Vector3.ONE * lerpf(0.6, 1.0, o)
	head.rotation = Vector3(-0.35 * o + 0.18 * sin(time * 6.0) * o, 0.22 * sin(time * 4.1) * o, 0)
	for a in feelers:
		a[0].rotation = Vector3(0.3 * sin(time * 9.0 + a[1]), a[1] * 0.25 * sin(time * 6.0), 0)


## The armour bursts: every plate flies off its own way and the soft body is left, legs folding.
func _die(k: float) -> void:
	if k <= 0.0:
		_burst.clear()
		return
	if _burst.is_empty():
		for i in PLATES:
			var out := ball.quaternion * (Vector3(0.35 * sin(i * 2.6), cos(plates[i].rotation.x), sin(plates[i].rotation.x)))
			_burst.append(Vector3(out.x * 1.6 + 0.6 * sin(i * 4.0), 1.6 + maxf(0.0, out.y) * 1.3, out.z * 1.6 + 0.5 * cos(i * 3.0)))
	hub.scale = Vector3.ONE * 0.01
	belly.visible = true
	head.visible = true
	var t := k * death_time
	var back := ball.quaternion.inverse()
	for i in PLATES:
		var v := _burst[i]
		var fly := minf(t, (v.y + sqrt(v.y * v.y + 4.0 * 5.5 * R * 0.6)) / 11.0)   # stops when it lands
		var at := Vector3(v.x * fly, maxf(-R * 0.75, v.y * fly - 5.5 * fly * fly), v.z * fly)
		plates[i].position += back * at
		plates[i].rotation += Vector3(2.4 + i, 0.8 * (i - MID), 1.7) * fly * 1.6
	belly.scale = belly.scale.lerp(Vector3(0.95, 0.5, 0.85), _ease(k * 3.0))
	belly.position += back * Vector3(0, -R * 0.62 * _ease(k * 3.5), 0)
	var lie := Quaternion(Vector3.FORWARD, PI)
	belly.quaternion = Quaternion.IDENTITY.slerp(back * lie, _ease(k * 3.5))
	for i in limbs.size():
		limbs[i].scale = Vector3.ONE * lerpf(1.0, 0.75, _ease((k - 0.3) * 3.0)) * _ease(k * 8.0)
		limbs[i].rotation = Vector3(sin(k * 50.0 + i) * 0.4 * (1.0 - _ease((k - 0.35) * 4.0)), 0, 0)
	var out_k := _ease(k * 4.5)   # the head comes out as the armour goes
	head.position = head.position.lerp(belly.position + belly.quaternion * Vector3(0, 0.0, -0.42), out_k)
	head.quaternion = head.quaternion.slerp(belly.quaternion * Quaternion(Vector3.RIGHT, -0.4), out_k)
	head.scale = head.scale.lerp(Vector3.ONE, out_k)
