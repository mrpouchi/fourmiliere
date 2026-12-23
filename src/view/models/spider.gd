extends "res://src/view/models/foe.gd"
## Hunting spider: ink body, violet markings, eight high-kneed legs and eight lit eyes.
## Crouches and twitches, then leaps: legs gathered under it, spread wide to land.

const REST := 0.27
const LEAP := 1.05                # height of a jump, in tiles
const EYES := Color("#e7b0ff")

var head: Node3D
var abdomen: Node3D
var fangs: Array[Array] = []
var palps: Array[Array] = []
var _swing := [0.0, 0.0]
var _air := 0.0                   # height above the ground now
var _fall := 0.0
var _crouch := 0.0
var _jerk := Vector2.ZERO
var _threat := 0.0                # 1 = front legs raised, eyes flaring: about to leap
var flare: MeshInstance3D         # light of the eyes while it threatens
var _thread: MeshInstance3D       # what it hangs from while it arrives
var _reel := 0.0


func build() -> void:
	size = 1.12
	shadow = Vector2(0.95, 1.05)
	death_time = 0.7
	body.position.y = REST
	head = joint(body)
	part(head, shared("spider_head", _cephalon))
	for s: float in [-1.0, 1.0]:
		var f := joint(head, Vector3(s * 0.042, -0.005, -0.235))
		part(f, shared("spider_fang%d" % s, func(k: MeshKit) -> void:
			k.blob(Vector3(0, -0.02, -0.02), Vector3(0.04, 0.05, 0.045), {"col": [Pal.INK, Pal.INK_LIGHT], "gloss": 0.6, "seg": 7, "ring": 5})
			k.tube([Vector3(0, -0.05, -0.03), Vector3(s * 0.008, -0.09, -0.045), Vector3(-s * 0.008, -0.125, -0.02)], [0.02, 0.014, 0.002], {"col": [Pal.VENOM_DARK, Pal.BONE], "gloss": 0.9, "seg": 5, "ring": 4})))
		fangs.append([f, s])
		var p := joint(head, Vector3(s * 0.085, -0.02, -0.2))
		part(p, shared("spider_palp%d" % s, func(k: MeshKit) -> void:
			k.tube([Vector3.ZERO, Vector3(s * 0.05, 0.05, -0.09), Vector3(s * 0.03, -0.02, -0.17)], [0.022, 0.02, 0.026], {"col": [Pal.INK, Pal.INK_LIGHT, Pal.VENOM], "gloss": 0.4, "seg": 5, "ring": 5})))
		palps.append([p, s])
	flare = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.7, 0.7)
	flare.mesh = q
	flare.material_override = Mats.glow()
	flare.position = Vector3(0, 0.1, -0.24)
	head.add_child(flare)
	abdomen = joint(body, Vector3(0, 0.03, 0.12))
	part(abdomen, shared("spider_abdomen", _bulb))
	_build_legs()


static func _cephalon(k: MeshKit) -> void:
	k.blob(Vector3(0, 0.02, -0.06), Vector3(0.155, 0.12, 0.2), {"gloss": 0.6, "seg": 12, "ring": 8,
		"deform": func(p: Vector3, _u: float, _v: float) -> Vector3:
			var brow := smoothstep(-0.06, -0.2, p.z)
			return Vector3(p.x * (1.0 - 0.22 * brow), p.y + 0.035 * brow * smoothstep(0.0, 0.08, p.y), p.z),
		"col": func(_u: float, v: float, p: Vector3) -> Color:
			var c := Pal.INK.lerp(Pal.INK_LIGHT, 0.75 * smoothstep(0.05, 0.13, p.y))
			# a paler blaze down the middle, narrowing toward the eyes
			return c.lerp(Pal.VENOM, 0.55 * smoothstep(0.05, 0.015, absf(p.x)) * smoothstep(0.1, 0.13, p.y) * smoothstep(0.75, 0.5, v))})
	under(k, 0.55)
	# two large lit eyes in front, six small dark ones around them: a face, not a cluster
	for s: float in [-1.0, 1.0]:
		_lamp(k, Vector3(s * 0.055, 0.066, -0.24), 0.052, s)
		for e in [Vector3(0.115, 0.1, -0.178), Vector3(0.05, 0.138, -0.196), Vector3(0.108, 0.045, -0.2)]:
			k.blob(e * Vector3(s, 1, 1), Vector3.ONE * 0.02, {"col": [Pal.VENOM_DARK, Pal.VENOM_DARK, Pal.VENOM], "gloss": 1.0, "seg": 6, "ring": 4})


## A lit eye: violet glow, a tall dark pupil and a white glint.
static func _lamp(k: MeshKit, at: Vector3, r: float, s: float) -> void:
	k.blob(at + Vector3(-s * r * 0.15, -r * 0.1, r * 0.3), Vector3(r * 1.16, r * 1.16, r), {"col": Pal.INK, "gloss": 0.5, "seg": 7, "ring": 3})
	k.blob(at, Vector3(r, r, r), {"col": [Pal.VENOM_DARK, Pal.VENOM, EYES], "gloss": 1.0, "glow": 0.75, "seg": 10, "ring": 6})
	k.blob(at + Vector3(s * r * 0.08, 0.0, -r * 0.5), Vector3(r * 0.36, r * 0.72, r * 0.6), {"col": Pal.EYE, "gloss": 1.0, "seg": 8, "ring": 4})
	k.blob(at + Vector3(s * r * 0.34, r * 0.6, -r * 0.72), Vector3(r * 0.26, r * 0.24, r * 0.26), {"col": Color.WHITE, "glow": 1.0, "seg": 5, "ring": 3})


## The abdomen: a heavy drop with violet chevrons down the back, short stiff hairs and spinnerets.
static func _bulb(k: MeshKit) -> void:
	var mid := Vector3(0, 0.08, 0.27)
	var r := Vector3(0.245, 0.215, 0.29)
	k.blob(mid, r, {"seg": 14, "ring": 10, "gloss": 0.55,
		"deform": func(p: Vector3, _u: float, _v: float) -> Vector3: return _skin((p - mid) / r, mid, r),
		"col": func(_u: float, _v: float, p: Vector3) -> Color:
			var q := (p - mid) / r
			return Pal.INK.lerp(Pal.INK_LIGHT, 0.5 * smoothstep(0.2, 0.9, q.y))})
	under(k, 0.5)
	# underneath, seen when it leaps or lies dead: a pale violet hourglass
	k.surface(func(u: float, v: float) -> Vector3:
		var z := lerpf(-0.5, 0.42, v)
		var x := (0.5 - u) * lerpf(0.16, 0.62, absf(v * 2.0 - 1.0))
		return _skin(Vector3(x, -sqrt(1.0 - z * z - x * x), z) * 1.012, mid, r), 2, 4, {"col": Pal.VENOM, "gloss": 0.4, "glow": 0.25}, false)
	for i in 3:   # chevrons, laid on the skin as thin leaves so their edges stay sharp
		for s: float in [-1.0, 1.0]:
			_leaf(k, mid, r, [-0.62, -0.2, 0.2][i], [0.95, 0.9, 0.66][i], [0.125, 0.11, 0.085][i], s)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		k.tube([mid + Vector3(s * 0.03, -0.07, 0.24), mid + Vector3(s * 0.035, -0.065, 0.32)], [0.028, 0.012], {"col": [Pal.INK_LIGHT, Pal.VENOM], "gloss": 0.4, "seg": 6})
	for i in 6:
		var a := i * 2.4 + 0.9
		var f := -0.3 + 0.2 * i
		var w := sqrt(maxf(0.0, 1.0 - f * f))
		var n := Vector3(sin(a) * 0.85 * w, (0.45 + 0.5 * absf(cos(a))) * w, f).normalized()
		var at := mid + Vector3(n.x * r.x, n.y * r.y, n.z * r.z) * 0.9
		k.tube([at, at + n * 0.075 + Vector3(0, 0.0, 0.045)], [0.009, 0.001], {"col": Pal.INK_LIGHT, "gloss": 0.2, "seg": 3})


## The shape of the abdomen: [param q] is a point of the unit ball.
static func _skin(q: Vector3, mid: Vector3, r: Vector3) -> Vector3:
	var w := 1.0 - 0.2 * smoothstep(0.0, -1.0, q.z) - 0.16 * smoothstep(0.35, 1.0, q.z)
	return Vector3(q.x * r.x * w, q.y * r.y * w - 0.05 * smoothstep(0.2, 1.0, q.z), q.z * r.z) + mid


## One arm of a chevron: starts on the spine at [param f], sweeps [param long] radians down the side
## and backward, [param wide] at its broadest.
static func _leaf(k: MeshKit, mid: Vector3, r: Vector3, f: float, long: float, wide: float, s: float) -> void:
	var one := func(u: float, v: float) -> Vector3:
		var a := lerpf(-0.02, long, v)
		var z := f + 0.42 * v + wide * (0.5 - u) * 2.0 * pow(1.0 - v, 0.4)
		z = clampf(z, -0.97, 0.97)
		var ring := sqrt(1.0 - z * z)
		return _skin(Vector3(sin(a) * ring, cos(a) * ring, z) * 1.012, mid, r)
	k.push(Transform3D(Basis.from_scale(Vector3(s, 1, 1)), Vector3.ZERO))
	k.surface(one, 2, 5, {"col": [EYES.lerp(Pal.VENOM, 0.35), Pal.VENOM, Pal.VENOM_DARK], "gloss": 0.5}, false)
	k.pop()


func _build_legs() -> void:
	var lg := FoeLegs.new()
	legs = lg
	add_child(lg)
	lg.step_time = 0.08
	lg.reach = 0.15
	if not _meshes.has("spider_thigh"):
		_meshes["spider_thigh"] = _banded_thigh()
		_meshes["spider_shin"] = _banded_shin()
	for i in 4:
		for s: float in [-1.0, 1.0]:
			var rest := Vector3(s * [0.42, 0.62, 0.62, 0.44][i], 0, [-0.62, -0.26, 0.2, 0.6][i])
			lg.add_leg(Vector3(s * 0.115, REST + 0.01, [-0.13, -0.075, -0.015, 0.045][i]), rest, (i + (0 if s < 0 else 1)) % 2, _meshes.spider_thigh, _meshes.spider_shin, [0.36, 0.36, 0.36, 0.38][i])


static func _banded_thigh() -> ArrayMesh:
	var k := MeshKit.new()
	k.tube([Vector3(0, 0, 0.02), Vector3(0, 0.012, -0.35), Vector3(0, 0, -1.0)], [0.026, 0.036, 0.034, 0.024], {"gloss": 0.5, "seg": 5, "ring": 5,
		"col": func(_u: float, v: float, _p: Vector3) -> Color: return Pal.INK.lerp(Pal.INK_LIGHT, 0.6 * smoothstep(0.1, 0.5, v)).lerp(Pal.VENOM, 0.8 * smoothstep(0.8, 0.9, v))})
	k.blob(Vector3(0, 0, -1.0), Vector3(0.03, 0.03, 0.045), {"col": Pal.VENOM, "gloss": 0.6, "seg": 5, "ring": 3})
	return k.commit()


static func _banded_shin() -> ArrayMesh:
	var k := MeshKit.new()
	k.tube([Vector3.ZERO, Vector3(0, 0.05, -0.32), Vector3(0, 0.035, -0.7), Vector3(0, 0, -1.0)], [0.026, 0.029, 0.02, 0.013, 0.004], {"gloss": 0.5, "seg": 5, "ring": 5,
		"col": func(_u: float, v: float, _p: Vector3) -> Color: return Pal.INK_LIGHT.lerp(Pal.INK, smoothstep(0.1, 0.4, v)).lerp(Pal.VENOM, 0.65 * smoothstep(0.5, 0.56, v) * smoothstep(0.72, 0.64, v))})
	return k.commit()


func pose(s: Dictionary, dt: float) -> void:
	feel(s, dt)
	var hopping: bool = s.state == &"hop" and s.dead <= 0.0
	_fly(hopping, s.k, dt)
	var lift := clampf(_air / (LEAP * 0.45), 0.0, 1.0)
	var pausing: bool = s.state == &"pause" and s.dead <= 0.0
	_crouch = move_toward(_crouch, _ease((s.k - 0.35) * 1.8) if pausing else 0.0, dt * 9.0)
	_threat = move_toward(_threat, _ease(s.tell * 1.7) if pausing else 0.0, dt * 10.0)
	_twitch(dt, pausing)
	var tuck := lift * smoothstep(0.62, 0.3, s.k) if hopping else 0.0
	body.position = Vector3(_jerk.x * 0.4 + sin(time * 64.0) * 0.012 * _crouch, REST + _air - 0.17 * _crouch + minf(0.0, _squash.x) * 0.22 + sin(time * 2.7) * 0.008, 0.1 * flinch + 0.1 * _crouch)
	body.rotation = Vector3((0.34 - 0.75 * s.k) * lift if hopping else 0.06 * _crouch + 0.3 * _threat + 0.2 * flinch, _jerk.x * 1.2, sin(time * 23.0) * 0.12 * flinch)
	body.scale = give()
	head.rotation = Vector3(0.04 * sin(time * 1.7) + 0.12 * _crouch, _jerk.y + s.look * 0.15, 0)
	_swing = spring(_swing[0], _swing[1], -0.1 * _crouch - 0.35 * _threat - 0.45 * lift, 90.0, 8.0, dt)
	abdomen.rotation = Vector3(0.12 + _swing[0] + sin(time * 2.7) * 0.03, _jerk.x * -0.8, 0)
	for f in fangs:
		f[0].rotation = Vector3(0.12 * sin(time * 5.0) + 0.5 * lift, 0, f[1] * (0.1 + 0.3 * lift + 0.06 * sin(time * 5.0)))
	for p in palps:
		p[0].rotation = Vector3(0.3 * sin(time * 7.0 + p[1]) - 0.2 * _crouch, p[1] * -0.15 * sin(time * 4.0), 0)
	shadow = Vector2(0.95, 1.05) * (1.0 - 0.4 * lift)
	legs.curl = 0.0
	_jump_legs(lift, tuck)
	if _threat > 0.0 and lift <= 0.0:
		_raise_front()
	flare.visible = _threat > 0.02
	if flare.visible:
		face_camera(flare, 1.0)
	flare.set_instance_shader_parameter("tint", Color(0.76, 0.4, 1.0, 0.42 * _threat * (0.85 + 0.15 * sin(time * 30.0))))
	_drop_in(s.spawn, dt)
	_die(s.dead)
	(legs as FoeLegs).hold = body.transform.translated_local(Vector3(0, -REST, 0)) if s.dead <= 0.0 else Transform3D.IDENTITY
	legs.update(dt)


## Height of the jump: an arc drawn from the state's progress; if the jump is cut short, it falls.
func _fly(hopping: bool, k: float, dt: float) -> void:
	if hopping:
		if _air <= 0.0:
			kick(3.0)
		_air = LEAP * 4.0 * k * (1.0 - k)
		_fall = 0.0
		if k >= 1.0:
			_touch()
	elif _air > 0.0:
		_fall += 75.0 * dt
		_air = maxf(0.0, _air - _fall * dt)
		if _air == 0.0:
			_touch()


func _touch() -> void:
	_air = 0.0
	kick(-5.5)


## Little nervous starts while it waits: the head and the abdomen jerk, never on a regular beat.
func _twitch(dt: float, on: bool) -> void:
	var beat := time * 3.1
	var gate := sin(beat) * sin(beat * 1.7 + 1.0)
	var to := Vector2(signf(sin(beat * 2.3)) * 0.05, signf(cos(beat * 1.9)) * 0.22) if on and gate > 0.25 else Vector2.ZERO
	_jerk = _jerk.lerp(to, 1.0 - exp(-dt * 38.0))


## In the air the legs gather under the body, then reach out for the ground.
func _jump_legs(lift: float, tuck: float) -> void:
	var lg := legs as FoeLegs
	for i in lg.leg_count():
		var r := lg.rest_of(i)
		var wide := Vector3(r.x * 1.18, -REST - 0.06, r.z * 1.12)
		var gathered := Vector3(r.x * 0.45, -REST - 0.12, r.z * 0.42 + 0.12)
		lg.lift_leg(i, lift, body.transform * wide.lerp(gathered, tuck))


## The threat before a leap: both front legs thrown up and wide, trembling.
func _raise_front() -> void:
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var foot := Vector3(side * 0.5, 0.52 + 0.03 * sin(time * 38.0 + i * 2.0), -0.62)
		(legs as FoeLegs).lift_leg(i, _threat, body.transform * foot)


## Entrance: it comes down from the ceiling on a thread, legs folded, and lands.
func _drop_in(k: float, dt: float) -> void:
	if k <= 0.0:
		_reel_in(dt)
		return
	if _thread == null:
		_thread = part(self, shared("spider_thread", func(m: MeshKit) -> void:
			m.tube([Vector3.ZERO, Vector3(0, 1, 0)], 0.007, {"col": Pal.SILK, "glow": 0.5, "seg": 4})))
	var high := 3.2 * k * k
	body.position.y = REST + high
	body.rotation = Vector3(-0.5 * _ease(k * 2.0), sin(k * 5.0) * 0.6 * k, 0)
	body.scale = Vector3.ONE * _ease((1.0 - k) * 6.0)
	var lg := legs as FoeLegs
	for i in lg.leg_count():
		var r := lg.rest_of(i)
		lg.lift_leg(i, minf(1.0, k * 4.0), body.transform * Vector3(r.x * 0.75, -REST * 0.4, r.z * 0.7))
	var anchor := body.transform * Vector3(0, 0.02, 0.62)
	_thread.position = anchor
	_thread.scale = Vector3(1, 7.0, 1)


## Once it has landed the thread springs back up out of sight.
func _reel_in(dt: float) -> void:
	if _thread == null:
		return
	if _reel == 0.0:
		kick(-5.0)
	_reel += dt
	_thread.position.y += dt * 30.0
	_thread.scale.y = maxf(0.05, _thread.scale.y - dt * 24.0)
	if _reel > 0.3:
		parts.erase(_thread)
		_thread.queue_free()
		_thread = null


## Dies as spiders do: over on its back, all eight legs closing like a hand.
func _die(k: float) -> void:
	if k <= 0.0:
		return
	var lg := legs as FoeLegs
	var over := _ease(k * 2.6)
	flare.visible = false
	for i in lg.leg_count():
		lg.lift_leg(i, 0.0)
	_air = 0.0
	body.rotation = body.rotation.lerp(Vector3(0.15, 0.4, PI * 0.96), over)
	body.position = body.position.lerp(Vector3(0, 0.27, 0), over) + Vector3(0, sin(over * PI) * 0.4, 0)
	abdomen.scale = Vector3.ONE * (1.0 - 0.16 * _ease((k - 0.3) * 3.0))
	lg.curl = _ease(k * 2.2) * 0.7 + 0.42 * _ease((k - 0.35) * 3.0)
	lg.twitch = 1.0 - _ease((k - 0.35) * 3.5)
	lg.transform = body.transform * Transform3D(Basis.IDENTITY, Vector3(0, -REST, 0))
