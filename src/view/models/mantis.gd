extends "res://src/view/models/boss.gd"
## Mante religieuse: a tall leaf that hunts. Folded arms, a small triangular head that never lets the
## player out of its sight, and hidden under the leaf wings two pink fans with painted eyes, flashed
## open before a strike, in a leap and in anger. The leap's arc belongs to this rig.

const HIP := 0.62                  # height of the body where the walking legs join
const STANCE := 0.92               # pitch of the long chest
const LEAP_HEIGHT := 1.8

## Arm poses: shoulder pitch, shoulder yaw outward, elbow, wrist.
const FOLDED := Vector4(-0.38, 0.34, 1.6, -2.72)
const COCKED := Vector4(0.42, 0.62, 1.1, -2.5)
const STRUCK := Vector4(-0.32, 0.1, 0.3, -0.28)
const LIMP := Vector4(-1.2, 0.5, 0.5, -0.7)

var chest: Node3D
var brace: Node3D                  # undoes the chest's pitch, so arms and head think in world pitch
var head: Node3D
var belly: Node3D
var arms: Array = []               # [shoulder, elbow, wrist, side]
var leaves: Array[Node3D] = []
var fans: Array[MeshInstance3D] = []
var feelers: Array[Node3D] = []
var gaze: Array[MeshInstance3D] = []
var stilts: BossLegs
var _arm := FOLDED
var _show := 0.0
var _slash := 0.0
var _air := 0.0
var _land := [0.0, 0.0]
var _yaw := 0.0


# ---- Building ------------------------------------------------------------------------------
func build() -> void:
	size = 1.5
	shadow = Vector2(1.2, 1.9)
	death_time = 1.7
	body.position.y = HIP
	part(body, shared("mantis_waist", _waist))
	belly = joint(body, Vector3(0, -0.02, 0.2))
	part(belly, shared("mantis_belly", _belly_mesh))
	chest = joint(body, Vector3(0, 0.04, -0.1))
	part(chest, shared("mantis_chest", _chest_mesh))
	brace = joint(chest, Vector3(0, 0, -0.62))
	for s: float in [-1.0, 1.0]:
		var fan := film(body, shared("mantis_fan%d" % s, _fan_mesh.bind(s)), Vector3(s * 0.05, 0.12, 0.08))
		fans.append(fan)
		var leaf := joint(body, Vector3(s * 0.06, 0.13, 0.02))
		part(leaf, shared("mantis_leaf%d" % s, _leaf_mesh.bind(s)))
		leaves.append(leaf)
		_build_arm(s)
	_build_head()
	_build_stilts()


static func _leaf(k: float) -> Color:
	var base := Pal.ACID_DEEP.lerp(Pal.WHEAT, 0.2).lerp(Pal.ACID, 0.2)
	return Pal.shade(base, 0.5 + k) if k < 0.5 else base.lerp(Pal.ACID.lerp(Pal.CREAM, 0.45), (k - 0.5) * 1.3)


static func _pink() -> Color:
	return Pal.WORM.lerp(Pal.HEART, 0.2).lerp(Pal.VENOM, 0.12)


## The dark of her eyes, thorns and claws: plum, warm enough to stay pink-violet in blue light.
static func _plum() -> Color:
	return Pal.WORM_DARK.lerp(Pal.VENOM_DARK, 0.35)


static func _waist(k: MeshKit) -> void:
	loft(k, [[0.36, 0.1, 0.09, 0.1, 0.0, 1.0], [0.18, 0.155, 0.12, 0.14, 0.0, 1.0], [-0.05, 0.15, 0.12, 0.14, 0.01, 1.0], [-0.2, 0.1, 0.1, 0.1, 0.04, 1.0], [-0.24, 0.0, 0.0, 0.0, 0.04, 1.0]],
		{"seg": 10, "ring": 8, "gloss": 0.3, "col": [_leaf(0.4), _leaf(0.55), _leaf(0.5)]})
	under(k, 0.5)


## The long belly: seven rings, leafy frills along the sides, tip curled up.
static func _belly_mesh(k: MeshKit) -> void:
	loft(k, [[1.12, 0.0, 0.0, 0.0, 0.17, 1.0], [1.02, 0.07, 0.05, 0.05, 0.15, 1.0], [0.75, 0.17, 0.1, 0.13, 0.06, 1.0], [0.45, 0.215, 0.12, 0.17, 0.0, 0.95], [0.15, 0.18, 0.11, 0.15, 0.0, 1.0], [-0.06, 0.09, 0.08, 0.08, 0.0, 1.0]],
		{"seg": 12, "ring": 21, "gloss": 0.25, "deform": func(p: Vector3, _u: float, v: float) -> Vector3:
			var ring := fposmod(v * 7.0, 1.0)
			return Vector3(p.x * (1.0 + 0.12 * ring), p.y, p.z),
		"col": func(_u: float, v: float, p: Vector3) -> Color:
			var ring := fposmod(v * 7.0 + 0.02, 1.0)
			return _leaf(0.62 - 0.35 * float(ring < 0.3)).lerp(_pink(), 0.55 * smoothstep(0.0, -0.12, p.y))})
	for s: float in [-1.0, 1.0]:
		k.tube([Vector3(s * 0.03, 0.16, 1.02), Vector3(s * 0.1, 0.24, 1.16), Vector3(s * 0.12, 0.33, 1.24)], [0.024, 0.018, 0.003], {"col": [_leaf(0.4), _pink()], "seg": 4, "ring": 3})
	under(k, 0.5)


## The chest: a slim stem inside a leaf-shaped hood, veined, edged with violet.
static func _chest_mesh(k: MeshKit) -> void:
	k.tube([Vector3(0, 0, 0.08), Vector3(0, 0, -0.25), Vector3(0, 0, -0.6), Vector3(0, 0.0, -0.84)], [0.12, 0.095, 0.115, 0.08], {"col": [_leaf(0.35), _leaf(0.6), _leaf(0.6), _leaf(0.4)], "gloss": 0.3, "seg": 8, "ring": 7})
	k.surface(func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var s := sin(a)
		var wide := 0.31 * pow(maxf(0.0, sin(pow(v, 0.8) * PI)), 0.75) * (1.0 + 0.06 * sin(v * PI * 9.0) * absf(s))
		var top := 0.075 if cos(a) > 0.0 else 0.045
		return Vector3(-s * wide, top + 0.03 * cos(a) - 0.09 * s * s * sin(v * PI), 0.02 - v * 0.84), 14, 12,
		{"gloss": 0.3, "glow": 0.3, "col": func(u: float, v: float, _p: Vector3) -> Color:
			var s := absf(sin(u * TAU))
			var vein := float(int(round(v * 12)) % 3 == 0) * 0.5 + float(s < 0.1) * 0.7
			var c := _leaf(0.68 - 0.3 * vein)
			return c.lerp(_pink(), smoothstep(0.8, 1.0, s) * 0.95)})
	under(k, 0.55)


## Rows of a leaf wing, root first after the flip in [method _leaf_mesh]: each side vein is a row of
## its own between two close neighbours, so it stays a thin line.
const ROWS := [0.0, 0.07, 0.17, 0.2, 0.23, 0.35, 0.38, 0.41, 0.53, 0.56, 0.59, 0.71, 0.74, 0.77, 0.89, 1.0]
## Columns of its upper then its lower face, tight around the midrib.
const COLS := [0.0, 0.02, 0.09, 0.18, 0.25, 0.36, 0.5, 0.64, 0.75, 0.82, 0.91, 0.98, 1.0]


## A leaf wing: a pale midrib, thin side veins, a nibbled edge and a pink stain at the tip.
static func _leaf_mesh(k: MeshKit, s: float) -> void:
	k.surface(func(q: float, r: float) -> Vector3:
		var a: float = COLS[int(round(q * 12)) % 12] * TAU
		var x := sin(a)
		var along: float = 1.0 - ROWS[int(round(r * 15))]
		var wide := 0.235 * pow(maxf(0.0, sin(pow(along, 0.72) * PI)), 0.7) * (1.0 + 0.05 * sin(along * 27.0) * absf(x))
		var arch := -0.1 * x * x + 0.05 * sin(along * PI) + (0.012 if cos(a) > 0.0 else -0.012)
		return Vector3(s * (0.15 * sin(along * PI) + 0.03) - x * wide, arch - 0.03 * float(absf(x) < 0.1), along * 1.2 + 0.17 * absf(x) * sin(along * PI)), 12, 15,
		{"gloss": 0.12, "glow": 0.3, "col": func(q: float, r: float, _p: Vector3) -> Color:
			var a: float = COLS[int(round(q * 12)) % 12] * TAU
			var x := absf(sin(a))
			if cos(a) < -0.1:
				return _pink().lerp(_leaf(0.5), 0.35)
			var row := int(round(r * 15))
			var line := float(x < 0.05 or (row in [3, 6, 9, 12] and x < 0.95))
			var c := _leaf(0.72 - 0.3 * x).lerp(_leaf(1.0), 0.85 * line)
			return c.lerp(_pink(), smoothstep(0.24, 0.04, ROWS[row]))})
	under(k, 0.55)


## The hidden wing, a pink fan in the XY plane with a great painted eye.
static func _fan_mesh(k: MeshKit, s: float) -> void:
	k.surface(func(u: float, v: float) -> Vector3:
		var a := lerpf(-0.25, 1.62, u)
		var r := v * (1.02 + 0.05 * absf(sin(u * PI * 8.0)))
		return Vector3(s * cos(a) * r, sin(a) * r * 0.92, 0.04 * sin(u * PI * 16.0) * v), 16, 6,
		{"gloss": 0.15, "glow": 0.3, "col": func(u: float, v: float, _p: Vector3) -> Color:
			var pleat := float(int(round(u * 16)) % 2 == 0)
			var c := _leaf(0.9).lerp(_pink(), smoothstep(0.1, 0.45, v)).lerp(Pal.VENOM, 0.75 * smoothstep(0.7, 1.0, v))
			return Color(Pal.shade(c, 1.0 - 0.28 * pleat), 0.86)}, false)
	var at := Vector3(s * 0.46, 0.44, 0.0)
	for q: Array in [[0.27, Pal.CREAM, 0.05], [0.225, _plum(), 0.06], [0.15, Pal.EYE, 0.07]]:
		_disc(k, at + Vector3(0, 0, -q[2]), q[0], q[1])
		_disc(k, at + Vector3(0, 0, q[2]), q[0], q[1])
	_disc(k, at + Vector3(-0.05, 0.07, -0.08), 0.04, Color.WHITE)


static func _disc(k: MeshKit, at: Vector3, r: float, col: Color) -> void:
	k.surface(func(u: float, v: float) -> Vector3: return at + Vector3(cos(u * TAU) * r * v, sin(u * TAU) * r * v, 0), 12, 1, {"col": col, "glow": 0.35})


func _build_arm(s: float) -> void:
	var shoulder := joint(brace, Vector3(s * 0.11, -0.05, 0.06))
	part(shoulder, shared("mantis_coxa", func(k: MeshKit) -> void:
		k.tube([Vector3(0, 0, 0.04), Vector3(0, 0.02, -0.2), Vector3(0, 0, -0.44)], [0.055, 0.085, 0.08, 0.058], {"col": [_leaf(0.4), _leaf(0.62), _leaf(0.55)], "gloss": 0.35, "seg": 7, "ring": 6})
		under(k, 0.55)))
	var elbow := joint(shoulder, Vector3(0, 0, -0.42))
	part(elbow, shared("mantis_femur%d" % s, _femur_mesh.bind(s)))
	var wrist := joint(elbow, Vector3(0, 0, -0.6))
	part(wrist, shared("mantis_sickle", _sickle_mesh))
	arms.append([shoulder, elbow, wrist, s])


## The raptorial thigh: deep, flat, toothed below, with a violet eye on its inner face.
static func _femur_mesh(k: MeshKit, s: float) -> void:
	loft(k, [[0.05, 0.03, 0.05, 0.05, 0.0, 1.0], [-0.08, 0.062, 0.11, 0.1, 0.0, 1.0], [-0.26, 0.07, 0.135, 0.12, 0.01, 1.0], [-0.46, 0.055, 0.09, 0.085, 0.0, 1.0], [-0.6, 0.04, 0.055, 0.055, 0.0, 1.0], [-0.65, 0.0, 0.0, 0.0, 0.0, 1.0]],
		{"seg": 9, "ring": 10, "gloss": 0.4, "glow": 0.3, "col": func(_u: float, _v: float, p: Vector3) -> Color:
			return _leaf(0.6 + 0.25 * smoothstep(0.02, 0.12, p.y)).lerp(_pink(), smoothstep(0.01, 0.05, -p.x * s))})
	k.blob(Vector3(-s * 0.062, 0.01, -0.24), Vector3(0.016, 0.06, 0.075), {"col": _plum(), "gloss": 0.8, "seg": 8, "ring": 5})
	for i in 5:
		var z := -0.14 - i * 0.095
		k.tube([Vector3(0, -0.08, z), Vector3(0, -0.15 + 0.01 * i, z - 0.03)], [0.022, 0.002], {"col": [_leaf(0.3), _plum()], "gloss": 0.5, "seg": 4})
	under(k, 0.6)


## The sickle that snaps shut on the thigh.
static func _sickle_mesh(k: MeshKit) -> void:
	k.tube([Vector3(0, 0, 0.03), Vector3(0, 0.035, -0.2), Vector3(0, 0.02, -0.42), Vector3(0, -0.09, -0.58)], [0.045, 0.055, 0.045, 0.034, 0.003], {"col": [_leaf(0.55), _leaf(0.7), _pink(), _plum()], "gloss": 0.6, "seg": 7, "ring": 9})
	for i in 5:
		var z := -0.1 - i * 0.075
		k.tube([Vector3(0, 0.0, z), Vector3(0, -0.06, z - 0.03)], [0.016, 0.002], {"col": _plum(), "seg": 4})
	under(k, 0.6)


func _build_head() -> void:
	head = joint(brace, Vector3(0, 0.17, -0.14))
	part(head, shared("mantis_head", func(k: MeshKit) -> void:
		k.blob(Vector3(0, -0.02, -0.06), Vector3(0.23, 0.2, 0.14), {"seg": 14, "ring": 10, "gloss": 0.35, "deform": func(p: Vector3, _u: float, _v: float) -> Vector3:
			var low := smoothstep(0.1, -0.2, p.y)
			return Vector3(p.x * (1.08 - 0.72 * low), p.y - 0.1 * low, p.z - 0.09 * low),
		"col": func(_u: float, _v: float, p: Vector3) -> Color:
			return _leaf(0.7 + 0.25 * smoothstep(0.02, 0.0, absf(p.x))).lerp(_pink(), 0.85 * smoothstep(-0.12, -0.27, p.y))})
		for s: float in [-1.0, 1.0]:  # small jaws and a crest of two thorns
			k.tube([Vector3(s * 0.05, -0.27, -0.15), Vector3(s * 0.05, -0.34, -0.21), Vector3(-s * 0.01, -0.36, -0.24)], [0.03, 0.022, 0.003], {"col": _plum(), "gloss": 0.6, "seg": 5, "ring": 4})
			k.tube([Vector3(s * 0.045, 0.13, -0.05), Vector3(s * 0.07, 0.25, -0.03), Vector3(s * 0.05, 0.34, 0.02)], [0.04, 0.025, 0.003], {"col": [_leaf(0.6), _pink()], "gloss": 0.4, "seg": 5, "ring": 4})
		under(k, 0.6)
		for s: float in [-1.0, 1.0]:
			eye(k, Vector3(s * 0.225, 0.075, -0.1), Vector3(0.105, 0.135, 0.11), s, Pal.shade(_plum(), 0.75), _leaf(0.35), Vector3(0, 0, -s * 0.35), 0.72)))
	for s: float in [-1.0, 1.0]:
		var g := halo(head, Vector3(s * 0.24, 0.09, -0.12))
		gaze.append(g)
		var f := joint(head, Vector3(s * 0.05, 0.13, -0.16))
		part(f, shared("mantis_feeler%d" % s, func(k: MeshKit) -> void:
			k.tube([Vector3.ZERO, Vector3(s * 0.06, 0.18, -0.2), Vector3(s * 0.2, 0.24, -0.45), Vector3(s * 0.4, 0.14, -0.68)], [0.02, 0.016, 0.012, 0.003], {"col": [_leaf(0.4), _pink(), Pal.CREAM], "glow": 0.4, "seg": 4, "ring": 8})))
		feelers.append(f)


func _build_stilts() -> void:
	stilts = BossLegs.new()
	legs = stilts
	add_child(stilts)
	stilts.step_time = 0.15
	stilts.step_height = 0.26
	stilts.reach = 0.26
	var bones := [
		shared("mantis_thigh", func(k: MeshKit) -> void:
			k.tube([Vector3.ZERO, Vector3(0, 0.01, -0.5), Vector3(0, 0, -1.0)], [0.038, 0.05, 0.038, 0.034], {"col": [_leaf(0.4), _leaf(0.65), _leaf(0.4)], "gloss": 0.35, "seg": 6, "ring": 5})
			_lobe(k, -0.78)
			under(k, 0.55)),
		shared("mantis_shin", func(k: MeshKit) -> void:
			k.tube([Vector3.ZERO, Vector3(0, 0.02, -0.5), Vector3(0, 0, -1.0)], [0.036, 0.03, 0.022], {"col": [_leaf(0.4), _leaf(0.6), _pink()], "gloss": 0.35, "seg": 5, "ring": 5})
			_lobe(k, -0.2)
			under(k, 0.55)),
		shared("mantis_foot", func(k: MeshKit) -> void: k.tube([Vector3.ZERO, Vector3(0, 0.02, -0.5), Vector3(0, 0, -1.0)], [0.022, 0.02, 0.003], {"col": [_pink(), _plum()], "seg": 4, "ring": 2})),
	]
	for i in 2:
		for s: float in [-1.0, 1.0]:
			stilts.add_limb(Vector3(s * 0.12, HIP - 0.02, [-0.04, 0.2][i]), Vector3(s * [0.92, 0.88][i], 0, [-0.5, 0.84][i]), (i + (0 if s < 0.0 else 1)) % 2, bones, Vector3(0.72, 0.84, 0.16))


## A leafy lobe on the outer side of a leg bone.
static func _lobe(k: MeshKit, z: float) -> void:
	k.blob(Vector3(0, 0.055, z), Vector3(0.012, 0.06, 0.15), {"col": [_leaf(0.4), _leaf(0.75), _leaf(0.4)], "gloss": 0.2, "seg": 6, "ring": 5})


# ---- Moving --------------------------------------------------------------------------------
func pose(s: Dictionary, dt: float) -> void:
	feel(s, dt)
	var leaping: bool = s.state == &"leap" and s.dead <= 0.0
	var arc := sin(pow(s.k, 0.85) * PI) if leaping else 0.0
	if _air > 0.2 and not leaping:
		_land[1] = -5.5  # touchdown
	_air = arc if leaping else 0.0
	_land = spring(_land[0], _land[1], 0.0, 190.0, 14.0, dt)
	_slash = maxf(maxf(0.0, _slash - dt * 4.0), s.act)
	var cock := _ease(s.tell)
	_show = lerpf(_show, clampf(maxf(maxf(cock * 0.8, float(leaping)), 0.42 * rage), 0.0, 1.0), 1.0 - exp(-dt * 11.0))
	var run := clampf(s.speed / 2.5, 0.0, 1.0)
	var rock := sin(time * 1.9) * (1.0 - 0.6 * run)  # the mantis sway: a leaf in the wind
	body.position = Vector3(0.05 * rock, HIP + 0.02 * sin(time * 2.3) + LEAP_HEIGHT * arc + 0.22 * _land[0] - 0.08 * cock + 0.03 * absf(sin(s.walk * 1.5)) * run, 0.1 * cock - 0.12 * _slash)
	body.rotation = Vector3(0.1 * cock - 0.1 * _slash + (0.35 * cos(s.k * PI) if leaping else 0.0) + 0.14 * jolt, 0.0, -0.05 * rock)
	_pose_front(s, cock, rock)
	_pose_arms(cock, dt, leaping, s.dead)
	_open_wings(_show, 0.03 * sin(time * 24.0) * maxf(rage, _show))
	belly.rotation = Vector3(-0.06 + 0.03 * sin(time * 2.3) - 0.25 * _show - 0.2 * _land[0], clampf(-s.turn * 0.06, -0.3, 0.3), 0)
	stilts.curl = 0.85 * smoothstep(0.05, 0.35, arc)
	_spawn_pose(s.spawn)
	_death_pose(s.dead)
	stilts.hold = body.transform * Transform3D(Basis.IDENTITY, Vector3(0, -HIP, 0))
	stilts.update(dt)


func _pose_front(s: Dictionary, cock: float, rock: float) -> void:
	chest.rotation = Vector3(STANCE + 0.22 * cock - 0.42 * _slash + 0.25 * _land[0] + 0.03 * sin(time * 2.3) + 0.2 * jolt, 0.0, 0.0)
	brace.rotation.x = -chest.rotation.x
	_yaw = lerpf(_yaw, clampf(s.look, -1.3, 1.3), 0.2)
	# quick tilts, held for a while, like a thing that measures distances
	var tilt := 0.22 * sin(floorf(time * 0.8) * 2.4) * smoothstep(0.0, 0.12, fposmod(time * 0.8, 1.0))
	head.rotation = Vector3(0.14 + 0.18 * cock - 0.3 * jolt, _yaw, tilt * (1.0 - cock) + 0.06 * rock)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		feelers[i].rotation = Vector3(0.1 * sin(time * 3.1 + i * 2.0) + 0.25 * cock, side * -0.1 * sin(time * 2.3 + i), 0)
		aim_halo(gaze[i], 0.42)
		shine(gaze[i], Pal.VENOM, 0.55 * rage + 0.35 * cock)


func _pose_arms(cock: float, dt: float, leaping: bool, dead: float) -> void:
	var goal := FOLDED.lerp(COCKED, cock)
	if leaping:
		goal = goal.lerp(COCKED, 0.6)
	if _slash > 0.0:
		goal = goal.lerp(STRUCK, smoothstep(0.1, 0.75, _slash))
	if dead > 0.0:
		goal = COCKED.lerp(LIMP, span(dead, 0.2, 0.5))
	_arm = _arm.lerp(goal, 1.0 - exp(-dt * (38.0 if _slash > 0.3 else 13.0)))
	for i in 2:
		var a: Array = arms[i]
		var late := 0.05 * sin(time * 2.6 + i * 1.3)
		a[0].rotation = Vector3(_arm.x + late, -a[3] * _arm.y, 0)
		a[1].rotation.x = _arm.z - late
		a[2].rotation.x = _arm.w + 0.08 * maxf(0.0, sin(time * 5.0 + i * 2.0)) * (1.0 - cock)


## Spreads leaf wings and painted fans: [param k] 0 folded on the back, 1 full threat.
func _open_wings(k: float, flutter: float) -> void:
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		leaves[i].rotation = Vector3(-0.02 - 0.55 * k - flutter, side * (0.05 + 1.15 * k), side * (-0.14 + 0.62 * k))
		var o := smoothstep(0.08, 0.95, k)
		fans[i].rotation = Vector3(lerpf(1.5, 0.45, o) + flutter * 2.0, side * -0.15 * o, 0)
		fans[i].scale = Vector3(maxf(0.08, o), lerpf(0.6, 1.0, o), 1.0)
		veil(fans[i], smoothstep(0.02, 0.3, k))


## Entrance: it falls out of the dark on spread wings, lands crouched, shows its painted eyes, folds.
func _spawn_pose(k: float) -> void:
	if k <= 0.0:
		return
	var p := 1.0 - k
	var fall := clampf(p / 0.4, 0.0, 1.0)
	var threat := span(p, 0.44, 0.56) * (1.0 - span(p, 0.84, 1.0))
	body.position.y += 8.5 * (1.0 - fall * fall) - 0.32 * bump(p, 0.38, 0.6)
	body.rotation.x += 0.4 * (1.0 - fall) + 0.16 * threat
	chest.rotation.x += 0.3 * threat - 0.35 * bump(p, 0.38, 0.56)
	brace.rotation.x = -chest.rotation.x
	_open_wings(maxf(1.0 - span(p, 0.34, 0.42), threat), 0.05 * sin(p * 90.0))
	for a: Array in arms:
		var v := FOLDED.lerp(COCKED, maxf(threat, 1.0 - fall))
		a[0].rotation = Vector3(v.x, -a[3] * v.y, 0)
		a[1].rotation.x = v.z
		a[2].rotation.x = v.w
	stilts.curl = 0.8 * (1.0 - span(p, 0.3, 0.4))


## Death: a last threat, the knees give way one side at a time, and the leaf wings come off and
## drift down like leaves in autumn.
func _death_pose(k: float) -> void:
	if k <= 0.0:
		return
	var threat := bump(k, 0.0, 0.42)
	var kneel := span(k, 0.2, 0.42)
	var fall := span(k, 0.4, 0.56)
	body.position.y = lerpf(HIP + 0.12 * threat, 0.34, kneel) - 0.14 * fall + 0.07 * bump(k, 0.55, 0.66)
	body.rotation = Vector3(0.25 * threat - 0.2 * kneel, 0.0, 0.05 * sin(k * 80.0) * (1.0 - fall) + 1.25 * fall)
	chest.rotation.x = STANCE + 0.35 * threat - 0.75 * kneel
	brace.rotation.x = -chest.rotation.x
	head.rotation = Vector3(0.4 * threat - 0.6 * kneel, 0.4 * sin(k * 30.0) * (1.0 - fall), 0.7 * fall)
	stilts.curl = 0.25 * kneel + 0.75 * span(k, 0.45, 0.72)
	stilts.twitch = bump(k, 0.5, 0.85)
	var off := span(k, 0.3, 0.36)
	_open_wings(threat, 0.06 * sin(k * 120.0) * threat)
	if off <= 0.0:
		return
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var t := (k - 0.3) / 0.6
		var swing := sin(t * 9.0 + i * 1.6)
		var to := Vector3(side * (0.5 + 0.35 * t) + 0.2 * swing, maxf(0.06, 1.9 * bump(t, -0.35, 0.95)), 0.1 + 0.35 * t)
		var rig_space := Transform3D(Basis.from_euler(Vector3(0.45 * swing * (1.0 - t), side * (0.9 + 1.6 * t), 0.5 * cos(t * 9.0) * (1.0 - t))), to)
		var home := body.transform * leaves[i].transform
		leaves[i].transform = body.transform.affine_inverse() * home.interpolate_with(rig_space, off)
