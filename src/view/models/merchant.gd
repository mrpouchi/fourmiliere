extends "res://src/view/rig.gd"
## The shopkeeper: a very old beetle, broad and slow, night-blue shell worn pale at the edges, white
## brows and whiskers, small gold spectacles in front of big wet eyes. He sits behind a slab of bark with his
## whole trade on his back: a leaf pack mended with a patch, a rolled blanket, and a mushroom lantern on
## a bent twig. Faces -Z like every model: turn him by PI to look at the camera.

const Ant := preload("res://src/view/models/ant.gd")
const SHELL := Color("#3b4d86")
const SHELL_DEEP := Color("#1a1c4a")
const SHELL_WORN := Color("#93b4e8")
const BARK := Color("#6e4a34")
const BARK_DARK := Color("#3c2620")
const BARK_CUT := Color("#c79a6a")
const LEAF := Color("#5fa04a")
const LEAF_DARK := Color("#2f6238")
const LEAF_LIGHT := Color("#b4d878")
const REST := 0.02           # height of the body's origin
const LANTERN := Color("#d9682a")
const NOD_TIME := 1.25       # seconds a nod lasts
const EYE_AT := Vector3(0.112, 0.06, -0.215)

var stand: Node3D            # the bark counter; hide it when the room draws its own
var head: Node3D
var pack: Node3D
var lamp: Node3D
var halo: MeshInstance3D
var glow := 1.0
var _lids: Node3D
var _feelers: Array[Node3D] = []
var _nod := 0.0              # 1..0 while nodding
var _swing := [0.0, 0.0]
var _roll := [0.0, 0.0]
var _gaze := 0.0


func build() -> void:
	size = 1.05
	shadow = Vector2(1.7, 1.35)
	body.position.y = REST
	part(body, shared("merchant_body", _draw_body))
	_build_head()
	pack = joint(body, Vector3(0, 0.5, 0.3))
	part(pack, shared("merchant_pack", _draw_pack))
	lamp = joint(pack, Vector3(0.6, 0.98, -0.26))
	part(lamp, shared("merchant_lamp", _draw_lamp))
	halo = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.25, 1.25)
	halo.mesh = quad
	halo.material_override = Mats.glow()
	add_child(halo)
	stand = joint(self)
	part(stand, shared("merchant_stand", _draw_stand))
	_build_limbs()


## The hanging light, for the room's lighting: [offset from the rig, radius, colour, energy].
func light() -> Array:
	return [transform.basis * (body.transform * (pack.transform * lamp.position)), 3.6, Pal.AMBER_LIGHT, 1.1 * glow]


## A kind nod and a small wave: something was bought.
func nod() -> void:
	_nod = 1.0


func _build_head() -> void:
	head = joint(body, Vector3(0, 0.86, -0.27))
	part(head, shared("merchant_head", _draw_head))
	part(head, shared("merchant_glasses", _draw_glasses))
	part(head, shared("merchant_lens", _draw_lenses), Vector3.ZERO, Mats.glass())
	_lids = joint(head, Vector3(0, EYE_AT.y, EYE_AT.z))
	part(_lids, shared("merchant_lids", func(k: MeshKit) -> void:
		for s: float in [-1.0, 1.0]:
			k.push_at(Vector3(s * EYE_AT.x, 0, 0), Vector3(0, 0, -s * 0.32))
			k.lathe([Vector2(0.088, -0.012), Vector2(0.093, 0.006), Vector2(0.08, 0.052), Vector2(0.046, 0.081), Vector2(0.0, 0.092)], {"col": [Pal.EYE, Pal.EYE, SHELL_WORN, SHELL, SHELL], "gloss": 0.2, "seg": 12})
			k.pop()))
	for s: float in [-1.0, 1.0]:
		var f := joint(head, Vector3(s * 0.17, 0.1, -0.12))
		part(f, shared("merchant_feeler", _draw_feeler))
		_feelers.append(f)


## Two arms resting on the counter and two feet beside it, on the ants' leg system.
func _build_limbs() -> void:
	var lg := Ant.AntLegs.new()
	legs = lg
	add_child(lg)
	var arm := Ant.AntLegs.measure(Vector3(0.42, 0.74, 0), Vector3(0.36, 0.36, -0.5), 0.16)
	var leg := Ant.AntLegs.measure(Vector3(0.4, 0.3, 0), Vector3(0.74, 0, -0.1), 0.26)
	var meshes := [shared("merchant_arm0", _draw_bone.bind(0.075, 0.055, arm.x, false)), shared("merchant_arm1", _draw_bone.bind(0.058, 0.03, arm.y, true)),
		shared("merchant_leg0", _draw_bone.bind(0.085, 0.06, leg.x, false)), shared("merchant_leg1", _draw_bone.bind(0.06, 0.034, leg.y, true))]
	for s: float in [-1.0, 1.0]:
		lg.add_bones(Vector3(s * 0.42, 0.74, -0.1), Vector3(s * 0.36, 0.36, -0.55), 0.0, 0, meshes[0], meshes[1], 0.16)
	for s: float in [-1.0, 1.0]:
		lg.add_bones(Vector3(s * 0.4, 0.3, 0.05), Vector3(s * 0.74, 0, -0.06), 0.0, 1, meshes[2], meshes[3], 0.26)


# ---- Shapes -----------------------------------------------------------------------------------
func _draw_body(k: MeshKit) -> void:
	# the wing cases seen from the front: a wide dark coat around a pale belly
	k.blob(Vector3(0, 0.52, 0.12), Vector3(0.56, 0.52, 0.42), {"seg": 18, "ring": 9, "gloss": 0.6, "col": func(_u: float, v: float, _p: Vector3) -> Color:
		return SHELL.lerp(SHELL_DEEP, 0.5 * smoothstep(0.35, 0.0, v)).lerp(SHELL_WORN, 0.3 * smoothstep(0.45, 0.8, v))})
	Ant._tone(k, SHELL_WORN, 0, 0.25)
	var from := k.mark()
	k.blob(Vector3(0, 0.42, -0.06), Vector3(0.43, 0.42, 0.36), {"seg": 14, "ring": 13, "gloss": 0.3, "deform": func(p: Vector3, _u: float, _v: float) -> Vector3:
		var e := fposmod(p.y * 9.0, 1.0)   # belly plates stacked like a barrel
		return Vector3(p.x, p.y, p.z - 0.02 * smoothstep(0.0, 0.7, e) * smoothstep(-0.2, -0.4, p.z)),
		"col": func(_u: float, _v: float, p: Vector3) -> Color: return Pal.CREAM_DARK.lerp(Pal.WHEAT_DARK, 0.75 * smoothstep(0.3, 0.05, fposmod(p.y * 9.0, 1.0)))})
	Ant._tone(k, Pal.CREAM, from, 0.3)
	from = k.mark()
	# shoulders: one broad collar plate, its rim worn pale
	k.blob(Vector3(0, 0.86, 0.03), Vector3(0.5, 0.2, 0.33), {"seg": 20, "ring": 10, "gloss": 0.65, "deform": func(p: Vector3, _u: float, _v: float) -> Vector3:
		return Vector3(p.x, p.y - 0.16 * pow(absf(p.x) / 0.5, 2.0), p.z), "col": func(_u: float, v: float, p: Vector3) -> Color:
		return SHELL.lerp(SHELL_WORN, 0.8 * maxf(smoothstep(0.66, 0.8, v), smoothstep(0.36, 0.48, absf(p.x))))})
	Ant._tone(k, SHELL_WORN, from, 0.3)
	for q: Array in [[Vector3(-0.3, 0.98, 0.02), 0.06], [Vector3(-0.22, 1.0, 0.11), 0.038], [Vector3(0.36, 0.93, 0.08), 0.045]]:   # lichen: he sits still a lot
		k.blob(q[0], Vector3(q[1], 0.018, q[1] * 0.8), {"col": [Pal.JADE, Pal.JADE_LIGHT], "seg": 6, "ring": 3, "gloss": 0.1})
	for s: float in [-1.0, 1.0]:   # pack straps over the shoulders
		k.tube([Vector3(s * 0.24, 0.98, 0.26), Vector3(s * 0.27, 1.06, 0.02), Vector3(s * 0.25, 0.92, -0.28), Vector3(s * 0.28, 0.66, -0.4), Vector3(s * 0.34, 0.45, -0.36)], 0.034, {"col": [Pal.WHEAT_DARK, BARK_CUT, Pal.WHEAT_DARK], "seg": 5, "flat": 0.5, "ring": 9, "gloss": 0.2})


func _draw_head(k: MeshKit) -> void:
	k.blob(Vector3(0, 0.0, -0.08), Vector3(0.245, 0.19, 0.22), {"seg": 16, "ring": 10, "gloss": 0.6, "deform": func(p: Vector3, _u: float, _v: float) -> Vector3:
		var f := smoothstep(-0.05, -0.3, p.z)
		return Vector3(p.x * (1.0 - 0.3 * f), p.y * (1.0 - 0.25 * f) - 0.02 * f, p.z), "col": func(_u: float, v: float, _p: Vector3) -> Color: return SHELL.lerp(SHELL_WORN, 0.5 * smoothstep(0.7, 0.95, v))})
	Ant._tone(k, SHELL_WORN, 0, 0.35)
	k.blob(Vector3(0, -0.07, -0.265), Vector3(0.125, 0.07, 0.075), {"col": [SHELL, SHELL_WORN], "gloss": 0.6, "seg": 14, "ring": 8})   # snout
	for s: float in [-1.0, 1.0]:
		var at := EYE_AT * Vector3(s, 1, 1)
		k.blob(at, Vector3.ONE * 0.079, {"col": Pal.EYE, "gloss": 0.7, "seg": 12, "ring": 8})
		k.push(Transform3D(Basis.looking_at(Vector3(s * 0.12, 0.42, -0.9), Vector3.UP), at + Vector3(s * 0.12, 0.42, -0.9).normalized() * 0.079))
		Ant.dome(k, Vector3(0.024, 0.024, 0.006), 0.5, {"col": Color.WHITE, "glow": 1.0, "seg": 9, "ring": 2})
		k.pop()
		for i in 5:   # brows, then whiskers
			var f := i / 4.0
			var root := at + Vector3(s * lerpf(-0.06, 0.07, f), 0.115 - 0.05 * absf(f - 0.45), -0.012)
			k.tube([root, root + Vector3(s * 0.022, 0.028, -0.03), root + Vector3(s * (0.04 + 0.05 * f), 0.026 - 0.03 * f, -0.05)], [0.017, 0.014, 0.003], {"col": [Pal.CREAM, Pal.SILK], "glow": 0.3, "seg": 3, "ring": 3})
		for i in 6:
			var f := i / 5.0
			var root := Vector3(s * lerpf(0.018, 0.1, f), -0.115 + 0.012 * f, -0.315 + 0.05 * f)
			k.tube([root, root + Vector3(s * (0.02 + 0.05 * f), -0.04, -0.028), root + Vector3(s * (0.03 + 0.12 * f), -0.16 + 0.06 * f, -0.015)], [0.024, 0.022, 0.004], {"col": [Pal.CREAM, Pal.SILK], "glow": 0.3, "seg": 4, "ring": 3})


func _draw_glasses(k: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		k.push(_lens(s))
		var ring: Array = []
		for i in 15:
			ring.append(Vector3(cos(i / 14.0 * TAU), sin(i / 14.0 * TAU), 0) * 0.084)
		k.tube(ring, 0.0115, {"col": Pal.GOLD, "gloss": 0.9, "glow": 0.35, "seg": 4, "smooth": false})
		k.pop()
		k.tube([Vector3(s * 0.2, 0.1, -0.3), Vector3(s * 0.235, 0.1, -0.2), Vector3(s * 0.24, 0.06, -0.08)], 0.009, {"col": Pal.GOLD, "gloss": 0.9, "glow": 0.2, "seg": 5, "ring": 4})
	k.tube([Vector3(-0.039, 0.095, -0.34), Vector3(0, 0.112, -0.35), Vector3(0.039, 0.095, -0.34)], 0.0105, {"col": Pal.GOLD, "gloss": 0.9, "glow": 0.35, "seg": 5, "ring": 4})


## Where the round glass of side [param s] sits: in front of the eye as the game's high camera sees it, a little low.
static func _lens(s: float) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(0.5, s * -0.2, 0)), Vector3(s * 0.12, 0.09, -0.325))


func _draw_lenses(k: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		k.push(_lens(s))
		k.blob(Vector3.ZERO, Vector3(0.08, 0.08, 0.012), {"col": Color(Pal.COBALT_LIGHT, 0.05), "gloss": 0.12, "glow": 0.5, "seg": 10, "ring": 4})
		k.pop()


## Short elbowed antenna ending in a fan of three leaves.
func _draw_feeler(k: MeshKit) -> void:
	k.tube([Vector3.ZERO, Vector3(0, 0.07, -0.05), Vector3(0, 0.1, -0.13)], [0.02, 0.015, 0.015], {"col": [SHELL_DEEP, SHELL], "seg": 6, "ring": 5, "gloss": 0.4})
	for i in 3:
		k.push_at(Vector3(0, 0.1, -0.13), Vector3(-0.25 + 0.42 * i, 0, 0))
		k.blob(Vector3(0, 0, -0.065), Vector3(0.013, 0.022, 0.07), {"col": [Pal.WHEAT_DARK, Pal.AMBER, Pal.AMBER_LIGHT], "seg": 6, "ring": 4, "gloss": 0.4})
		k.pop()


## Limb segment one unit long; the last one ends in two small claws.
func _draw_bone(k: MeshKit, r0: float, r1: float, real: float, foot: bool) -> void:
	k.tube([Vector3(0, 0, 0.02), Vector3(0, 0, -0.25), Vector3(0, 0, -0.7), Vector3(0, 0, -1.0)], [r0 * 0.8, r0 * 1.1, r0 * 0.85, r1], {"col": [SHELL_DEEP, SHELL, SHELL], "gloss": 0.6, "seg": 7, "ring": 3})
	k.blob(Vector3(0, 0, -0.98), Vector3(r1 * 1.25, r1 * 1.25, r1 * 1.3 / real), {"col": SHELL_WORN if not foot else SHELL, "gloss": 0.6, "seg": 7, "ring": 3})
	Ant._tone(k, SHELL_WORN, 0, 0.35)
	if foot:
		for s: float in [-1.0, 1.0]:
			k.tube([Vector3(s * 0.01, 0, -1.0), Vector3(s * 0.04, 0.012, -1.0 - 0.05 / real), Vector3(s * 0.025, 0.0, -1.0 - 0.1 / real)], [0.02, 0.016, 0.003], {"col": [SHELL_WORN, Pal.BONE], "gloss": 0.6, "seg": 4, "ring": 3})


func _draw_pack(k: MeshKit) -> void:
	# the sack itself, a dark bundle; three leaves are folded over it, the middle one last
	k.blob(Vector3(0, 0.14, 0.14), Vector3(0.52, 0.52, 0.28), {"seg": 16, "ring": 10, "gloss": 0.2, "col": [LEAF_DARK, LEAF_DARK, LEAF]})
	Ant._tone(k, LEAF, 0, 0.35)
	for leaf: Array in [[-0.27, 0.34, 0.5], [0.27, -0.34, 0.5], [0.0, 0.0, 0.56]]:
		k.push_at(Vector3(leaf[0], 0.12, 0.16), Vector3(0, 0, leaf[1]))
		_draw_leaf(k, leaf[2])
		k.pop()
	_draw_patch(k, Vector3(-0.3, 0.54, -0.13))
	# the rolled blanket on top, tied twice
	k.push_at(Vector3(0, 0.72, 0.34), Vector3(0, 0, PI / 2.0 + 0.05))
	k.lathe([Vector2(0.0, -0.45), Vector2(0.12, -0.46), Vector2(0.135, -0.42), Vector2(0.13, 0.0), Vector2(0.135, 0.42), Vector2(0.12, 0.46), Vector2(0.0, 0.45)], {"seg": 10, "ring": 18, "gloss": 0.1,
		"col": func(u: float, v: float, _p: Vector3) -> Color:
			if v < 0.12 or v > 0.88:   # the spiral of the roll on both ends
				return Pal.CREAM.lerp(Pal.RUST_DARK, 0.6 + 0.4 * sin(v * 220.0 + u * TAU))
			return Pal.RUST.lerp(Pal.CREAM, smoothstep(0.2, 0.6, sin(v * 44.0)))})
	for y: float in [-0.24, 0.24]:
		var tie: Array = []
		for i in 11:
			tie.append(Vector3(cos(i / 10.0 * TAU) * 0.14, y, sin(i / 10.0 * TAU) * 0.14))
		k.tube(tie, 0.018, {"col": Pal.WHEAT_DARK, "seg": 4, "smooth": false})
	k.pop()
	# the twig that carries the lantern
	k.tube([Vector3(0.36, -0.1, 0.16), Vector3(0.44, 0.5, 0.14), Vector3(0.47, 0.95, 0.06), Vector3(0.52, 1.14, -0.1), Vector3(0.6, 1.1, -0.26)], [0.036, 0.034, 0.028, 0.022, 0.014], {"col": [BARK_DARK, BARK, BARK_CUT], "seg": 6, "ring": 11, "gloss": 0.1})
	k.tube([Vector3(0.465, 0.9, 0.075), Vector3(0.38, 1.02, 0.09)], [0.018, 0.005], {"col": [BARK, BARK_CUT], "seg": 5})
	k.tube([Vector3(0.6, 1.1, -0.26), Vector3(0.6, 0.98, -0.26)], 0.007, {"col": Pal.SILK, "glow": 0.3, "seg": 3})


## A broad leaf folded over the sack: it rises behind, bends over the top and hangs down in front to a
## point. [param tall] is the height of the fold; the midrib and side veins stand out.
func _draw_leaf(k: MeshKit, tall: float) -> void:
	var at := func(x: float, v: float) -> Vector3:   # x -1..1 across, v 0 behind .. 1 the point in front
		var a := lerpf(-0.35, 1.25, v) * PI * 0.62
		var wide := 0.27 * pow(sin(PI * clampf(0.16 + 0.84 * v, 0.0, 1.0)), 0.7)
		var sag := 0.05 * x * x + 0.018 * sin(v * 26.0) * absf(x)
		return Vector3(x * wide, cos(a) * tall - sag, -sin(a) * 0.33 + 0.1 * x * x * sin(a))
	k.surface(func(u: float, v: float) -> Vector3: return at.call(1.0 - u * 2.0, v), 6, 11, {"gloss": 0.3,
		"col": func(u: float, v: float, _p: Vector3) -> Color:
			return LEAF.lerp(LEAF_DARK, 0.55 * smoothstep(0.55, 1.0, absf(u * 2.0 - 1.0))).lerp(LEAF_LIGHT, 0.35 * smoothstep(0.3, 0.6, v))}, false)
	var lift := Vector3(0, 0.008, -0.008)
	var rib: Array = []
	for i in 8:
		rib.append(at.call(0.0, 0.1 + 0.88 * i / 7.0) + lift)
	k.tube(rib, [0.02, 0.018, 0.006], {"col": LEAF_LIGHT, "seg": 3, "ring": 8, "gloss": 0.2})
	for i in 3:
		var v := 0.36 + 0.17 * i
		for s: float in [-1.0, 1.0]:
			k.tube([at.call(0.0, v) + lift, at.call(s * 0.45, v + 0.05) + lift, at.call(s * 0.85, v + 0.13) + lift], [0.012, 0.009, 0.003], {"col": LEAF_LIGHT, "seg": 3, "ring": 3, "gloss": 0.2})


## The mend: a square of dry leaf sewn on with big uneven stitches.
func _draw_patch(k: MeshKit, at: Vector3) -> void:
	k.push_at(at, Vector3(0.78, 0.42, 0.14))
	k.slab(PackedVector2Array([Vector2(-0.13, -0.12), Vector2(0.12, -0.13), Vector2(0.14, 0.11), Vector2(-0.11, 0.13)]), 0.05, {"col": Pal.WHEAT, "bevel": 0.014})
	for i in 12:
		var side := i % 4
		var f: float = [-0.075, 0.005, 0.07][floori(i / 4.0)]
		var p := [Vector2(f, 0.12), Vector2(0.13, f), Vector2(f, -0.125), Vector2(-0.12, f)][side] as Vector2
		var out := p.normalized() * 0.024
		k.tube([Vector3(p.x - out.x, p.y - out.y, -0.03), Vector3(p.x + out.x, p.y + out.y, -0.02)], 0.008, {"col": Pal.CREAM_DARK, "seg": 3, "ring": 1})
	k.pop()


## The lantern: an ink-cap mushroom hung by its top. A tall fluted bell, dark at the crown and lit from
## inside toward its ragged hem, with the stem hanging out like a clapper.
func _draw_lamp(k: MeshKit) -> void:
	k.lathe([Vector2(0.0, -0.44), Vector2(0.035, -0.43), Vector2(0.03, -0.34), Vector2(0.045, -0.2)], {"col": [Pal.CREAM_DARK, Pal.CREAM, Pal.SILK], "seg": 8, "glow": 0.6, "gloss": 0.2})
	k.lathe([Vector2(0.04, -0.27), Vector2(0.15, -0.33)], {"col": [Pal.ACID_HOT, Pal.AMBER_LIGHT], "seg": 14, "glow": 1.0})
	k.lathe([Vector2(0.158, -0.355), Vector2(0.15, -0.26), Vector2(0.135, -0.15), Vector2(0.095, -0.05), Vector2(0.03, 0.0), Vector2(0.0, 0.004)], {"seg": 28, "ring": 6, "glow": 0.75, "gloss": 0.4,
		"deform": func(p: Vector3, u: float, v: float) -> Vector3:
			var flute := cos(u * TAU * 7.0)
			var low := 1.0 - v
			return Vector3(p.x * (1.0 + 0.07 * flute * low), p.y - 0.022 * flute * smoothstep(0.25, 0.0, v), p.z * (1.0 + 0.07 * flute * low)),
		"col": func(u: float, v: float, _p: Vector3) -> Color:
			var c := Pal.AMBER_LIGHT.lerp(Pal.FLAME, smoothstep(0.0, 0.45, v)).lerp(LANTERN.darkened(0.35), smoothstep(0.5, 0.95, v))
			return c.lerp(Pal.RUST_DARK, 0.35 * smoothstep(0.2, 1.0, -cos(u * TAU * 7.0)) * smoothstep(0.0, 0.3, v))})


## The counter: half a log, cut face up, on two stones, with the day's takings on a leaf.
func _draw_stand(k: MeshKit) -> void:
	k.push_at(Vector3(0, 0.3, -0.58), Vector3(0, 0, PI / 2.0))
	k.surface(func(u: float, v: float) -> Vector3:
		var a := lerpf(-PI * 0.5, PI * 0.5, u)
		var y := lerpf(-0.8, 0.8, v)
		var rough := 1.0 + 0.05 * sin(u * 31.0) + 0.03 * sin(y * 17.0 + u * 9.0)
		var end := 1.0 if v > 0.0 and v < 1.0 else 0.0
		return Vector3(-cos(a) * 0.2 * rough * end, y, sin(a) * 0.24 * lerpf(1.0, rough, 0.5) * end), 14, 6, {"gloss": 0.05, "col": func(u: float, v: float, _p: Vector3) -> Color:
			return (BARK_CUT if v < 0.04 or v > 0.96 else BARK.lerp(BARK_DARK, 0.5 + 0.5 * sin(u * 31.0)))}, false)
	k.pop()
	k.push_at(Vector3(0, 0.3, -0.58))
	k.surface(func(u: float, v: float) -> Vector3:
		return Vector3(lerpf(-0.8, 0.8, u) + 0.02 * sin(v * 9.0), 0.012 * sin(v * PI), lerpf(-0.245, 0.245, v) * (1.0 + 0.09 * sin(u * 8.0 + v * 2.0) + 0.05 * sin(u * 19.0))), 20, 6, {"gloss": 0.15, "col": func(u: float, v: float, _p: Vector3) -> Color:
			var grain := 0.5 + 0.5 * sin(v * 40.0 + 2.2 * sin(u * 7.0))
			return BARK_CUT.lerp(BARK, 0.45 * grain + 0.5 * smoothstep(0.42, 0.5, absf(v - 0.5)))}, false)
	k.pop()
	for s: float in [-1.0, 1.0]:
		k.blob(Vector3(s * 0.52, 0.07, -0.57), Vector3(0.15, 0.11, 0.17), {"col": [Pal.SLATE_DARK, Pal.SLATE], "facet": true, "seg": 8, "ring": 5})
	_draw_takings(k)


func _draw_takings(k: MeshKit) -> void:
	k.push_at(Vector3(0.06, 0.322, -0.62), Vector3(-PI / 2.0, 0, 0.5))
	k.slab(PackedVector2Array([Vector2(-0.17, 0.0), Vector2(-0.08, -0.08), Vector2(0.06, -0.085), Vector2(0.2, 0.0), Vector2(0.06, 0.085), Vector2(-0.08, 0.08)]), 0.02, {"col": LEAF, "bevel": 0.006})
	k.pop()
	for q: Array in [[Vector3(0.03, 0.36, -0.61), 0.045], [Vector3(0.1, 0.355, -0.65), 0.038], [Vector3(0.08, 0.35, -0.57), 0.032], [Vector3(0.065, 0.415, -0.615), 0.034]]:
		k.blob(q[0], Vector3(q[1], q[1] * 0.85, q[1]), {"col": [Pal.WHEAT, Pal.CREAM], "facet": true, "seg": 6, "ring": 4})


# ---- Moving -----------------------------------------------------------------------------------
## Idle life; [param s] may be empty. Key "look" (yaw of the queen relative to him) turns his head.
func pose(s: Dictionary, dt: float) -> void:
	time += dt
	_nod = maxf(0.0, _nod - dt / NOD_TIME)
	var t := 1.0 - _nod
	var bow := sin(t * PI * 2.0) * sin(t * PI) if _nod > 0.0 else 0.0     # down, up, down again, settling
	var greet := _ease(minf(1.0, sin(t * PI) * 1.8)) if _nod > 0.0 else 0.0
	_gaze = lerpf(_gaze, clampf(s.get("look", 0.0), -0.6, 0.6), minf(1.0, dt * 3.0))
	var breath := sin(time * 1.35)
	body.position = Vector3(sin(time * 0.5) * 0.012, REST + 0.008 * breath, 0)
	body.scale = Vector3(1.0 + 0.008 * breath, 1.0 + 0.014 * breath, 1.0 + 0.012 * breath)
	body.rotation = Vector3(-0.03 * bow, 0, sin(time * 0.5) * 0.014)
	head.rotation = Vector3(0.36 + 0.03 * sin(time * 1.35 + 0.8) - 0.34 * maxf(0.0, bow) + 0.16 * maxf(0.0, -bow), _gaze + 0.13 * sin(time * 0.42), 0.05 * sin(time * 0.61) + 0.07 * greet)
	head.position.y = 0.86 + 0.012 * breath - 0.03 * maxf(0.0, bow)
	_pose_face(greet)
	_roll = spring(_roll[0], _roll[1], 0.03 * sin(time * 0.5) + 0.05 * bow, 60.0, 6.0, dt)
	pack.rotation = Vector3(_roll[0] * 0.6, 0, _roll[0] * 0.5)
	_swing = spring(_swing[0], _swing[1], 0.06 * sin(time * 1.1) + 0.5 * bow, 26.0, 1.8, dt)
	lamp.rotation = Vector3(0.05 * sin(time * 0.9), 0, _swing[0])
	_pose_lamp()
	_pose_arms(greet)
	legs.update(dt)


func _pose_face(greet: float) -> void:
	var beat := fposmod(time, 4.3)
	var blink := maxf(maxf(0.0, 1.0 - absf(beat - 0.1) / 0.09), maxf(0.0, 1.0 - absf(beat - 0.42) / 0.09) * float(int(time / 4.3) % 2))
	_lids.rotation.x = lerpf(1.02, -0.42, maxf(blink, 0.75 * greet))   # eyes crease shut when he is pleased
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_feelers[i].rotation = Vector3(0.1 + 0.12 * sin(time * 1.9 + i * 2.0) + 0.35 * greet, -side * (0.6 + 0.08 * sin(time * 1.3 + i)), -side * 0.35)


func _pose_lamp() -> void:
	glow = 0.9 + 0.07 * sin(time * 2.3) + 0.03 * sin(time * 7.1)
	var turned := basis.orthonormalized().inverse()
	halo.position = body.transform * (pack.transform * (lamp.position + Vector3(sin(_swing[0]) * 0.14, -0.14, 0))) - turned * Vector3(0, 0.1, 0.1)
	halo.basis = turned * Basis(Vector3.RIGHT, -0.82)
	halo.set_instance_shader_parameter("tint", Color(Pal.AMBER, 0.5 * glow))


## Hands on the wood, one tapping a slow finger; the right one lifts to wave a sale goodbye.
func _pose_arms(greet: float) -> void:
	var lg := legs as Ant.AntLegs
	lg.frame = body.transform
	var tap := maxf(0.0, sin(time * 5.0)) * smoothstep(0.55, 0.8, sin(time * 0.37))
	lg.hold(0, Vector3(-0.37 + 0.02 * sin(time * 0.8), 0.33 + 0.05 * tap, -0.52), 1.0, -0.2)
	var rest := Vector3(0.4, 0.33, -0.54 + 0.015 * sin(time * 0.7))
	var wave := Vector3(0.74 + 0.08 * sin(time * 13.0), 1.22, -0.36)
	lg.hold(1, rest.lerp(wave, greet) + Vector3(0.16, 0, -0.1) * sin(greet * PI), 1.0, -0.2)   # out and round, not through the counter
