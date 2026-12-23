extends "res://src/view/rig.gd"
## The three companions: spitter (a fat larva full of acid that inches along), aphid (a soft green pear
## with long feelers and two honey tubes) and firefly (a hovering beetle with a pulsing lantern).
## They measure their own speed, so the caller only has to move them.

const Ant := preload("res://src/view/models/ant.gd")
const LARVA := Color("#f3e8bf")
const LARVA_DARK := Color("#b9a35e")
const APHID := Color("#9be05a")
const APHID_DARK := Color("#3f8f3a")
const APHID_LIGHT := Color("#e2ffb0")
const FAT := [0.115, 0.15, 0.17, 0.168, 0.15, 0.118]   # the larva's rings, mouth to tail
const GAP := 0.105                                     # distance between two rings
const HOVER := 0.72                                    # height of the firefly before scaling

var kind := ""
var head: Node3D
var rings: Array[Node3D] = []
var mouth: Node3D
var feelers: Array[Node3D] = []
var shells: Array[Node3D] = []
var wings: Array[Node3D] = []
var lantern: MeshInstance3D
var halo: MeshInstance3D
var pool: MeshInstance3D
var glow := 1.0                  # brightness of the firefly's lantern, 0..1
var _speed := 0.0
var _phase := 0.0
var _was := Vector3.INF
var _bend := [0.0, 0.0]
var _kick := [0.0, 0.0]
var _act := 0.0


func _init(k := "spitter") -> void:
	kind = k
	super()


func build() -> void:
	match kind:
		"spitter":
			_build_spitter()
		"aphid":
			_build_aphid()
		_:
			_build_firefly()


## Light given off, for the room's lighting: [offset from the rig, radius, colour, energy], or empty.
func light() -> Array:
	return [Vector3(0, 0.5, 0), 2.6, Pal.FLAME_HOT, 0.9 * glow] if kind == "firefly" else []


static func _eye(k: MeshKit, at: Vector3, out: Vector3, r: float) -> void:
	k.push(Transform3D(Basis.looking_at(out.normalized(), Vector3.UP), at))
	Ant.dome(k, Vector3(r, r, r), 0.3, {"col": Pal.EYE, "gloss": 0.8, "seg": 10, "ring": 6})
	k.pop()
	var d := Vector3(signf(at.x) * 0.2, 0.8, -0.56).normalized()
	k.push(Transform3D(Basis.looking_at(d, Vector3.FORWARD), at + d * r * 1.02))
	Ant.dome(k, Vector3(0.32, 0.32, 0.08) * r, 0.5, {"col": Color.WHITE, "glow": 1.0, "seg": 8, "ring": 2})
	k.pop()


# ---- Spitter ----------------------------------------------------------------------------------
func _build_spitter() -> void:
	size = 0.86
	shadow = Vector2(0.5, 0.95)
	for i in FAT.size():
		var j := joint(body, Vector3(0, FAT[i], (i - 2.0) * GAP))
		part(j, shared("spitter_ring%d" % i, _draw_ring.bind(i)))
		rings.append(j)
	head = joint(rings[0], Vector3(0, 0.02, -0.05))
	part(head, shared("spitter_head", _draw_larva_head))
	mouth = joint(head, Vector3(0, -0.025, -0.115))
	part(mouth, shared("spitter_mouth", func(k: MeshKit) -> void:
		k.push_at(Vector3.ZERO, Vector3(-PI / 2.0 - 0.15, 0, 0))   # a cup opening forward, acid at the bottom
		k.lathe([Vector2(0.035, 0.0), Vector2(0.062, 0.012), Vector2(0.066, 0.035), Vector2(0.05, 0.045), Vector2(0.04, 0.03)], {"col": [LARVA_DARK, Pal.TERMITE_HEAD, Pal.RUST_LIGHT, Pal.RUST_DARK], "gloss": 0.5, "seg": 11, "ring": 6})
		k.pop()
		k.blob(Vector3(0, 0, -0.028), Vector3(0.043, 0.043, 0.022), {"col": [Pal.ACID, Pal.ACID_HOT], "glow": 0.9, "gloss": 0.8, "seg": 10, "ring": 5})))


## One soft ring of fat: a dark crease at both edges, the acid of the gut showing through the back,
## a breathing hole on each side.
func _draw_ring(k: MeshKit, i: int) -> void:
	var r: float = FAT[i]
	k.blob(Vector3.ZERO, Vector3(r * 1.08, r, GAP * (0.92 if i < 5 else 1.15)), {"seg": 13, "ring": 7, "gloss": 0.55, "glow": 0.12,
		"col": func(u: float, v: float, _p: Vector3) -> Color:
			var top := smoothstep(0.55, 0.98, cos(u * TAU))
			var edge := absf(v - 0.5) * 2.0
			var c := LARVA.lerp(LARVA_DARK, 0.75 * smoothstep(0.42, 0.72, edge))
			return c.lerp(Pal.ACID, 0.75 * top * smoothstep(0.75, 0.3, edge))})
	Ant._tone(k, Pal.SILK, 0, 0.22, 0.62)
	for s: float in [-1.0, 1.0]:
		k.blob(Vector3(s * r * 1.0, r * 0.12, 0), Vector3(0.014, 0.02, 0.02), {"col": Pal.TERMITE_HEAD, "gloss": 0.4, "seg": 5, "ring": 3})
		if i >= 1 and i <= 3:   # stubby feet under the front
			k.tube([Vector3(s * r * 0.55, -r * 0.6, 0), Vector3(s * r * 0.8, -r * 0.98, -0.02)], [0.035, 0.014], {"col": [LARVA, Pal.TERMITE_HEAD], "seg": 6})


func _draw_larva_head(k: MeshKit) -> void:
	k.blob(Vector3(0, 0.005, -0.05), Vector3(0.1, 0.092, 0.085), {"col": [Pal.TERMITE_HEAD, Pal.AMBER, Pal.AMBER], "gloss": 0.75, "seg": 14, "ring": 9})
	Ant._tone(k, Pal.AMBER_LIGHT, 0, 0.4)
	for s: float in [-1.0, 1.0]:
		_eye(k, Vector3(s * 0.066, 0.05, -0.085), Vector3(s * 0.6, 0.45, -0.7), 0.036)
		k.tube([Vector3(s * 0.05, -0.02, -0.11), Vector3(s * 0.085, -0.03, -0.155), Vector3(s * 0.05, -0.035, -0.19)], [0.02, 0.016, 0.004], {"col": [Pal.TERMITE_HEAD, Pal.SHELL_DARK], "gloss": 0.7, "seg": 6, "ring": 5})


## Inching: a wave of lift and squeeze runs from the tail to the head, faster when it moves.
func _pose_spitter() -> void:
	var kick: float = _kick[0]
	var go := clampf(_speed / 2.5, 0.0, 1.0)
	for i in rings.size():
		var w := _phase + i * 0.95
		var lift := maxf(0.0, sin(w))
		var amount := lerpf(0.12, 1.0, go)
		var r: float = FAT[i]
		var back := float(i) / (rings.size() - 1)
		var swell := 1.0 + 0.16 * lift * amount + 0.2 * kick * sin(clampf(back * 1.6 + 0.1, 0.0, 1.0) * PI)
		rings[i].scale = Vector3(lerpf(1.0, swell, 0.6), swell, 1.0 - 0.14 * lift * amount - 0.12 * kick * back)
		rings[i].position = Vector3(_bend[0] * back * back * 0.5, r * swell + 0.05 * lift * amount, (i - 2.0) * GAP + 0.032 * cos(w) * amount - 0.05 * kick * (1.0 - back))
		rings[i].rotation.y = _bend[0] * back * 1.1
	rings[0].position.y += 0.07 + 0.02 * sin(time * 1.7) + 0.1 * maxf(kick, 0.0)
	rings[1].position.y += 0.03 + 0.04 * maxf(kick, 0.0)
	head.rotation = Vector3(0.1 + 0.35 * kick + sin(time * 1.3) * 0.06, sin(time * 0.8) * 0.22 * (1.0 - go), 0)
	mouth.scale = Vector3.ONE * (1.0 + 0.06 * sin(time * 3.0) + 0.45 * maxf(kick, 0.0))


# ---- Aphid ------------------------------------------------------------------------------------
func _build_aphid() -> void:
	size = 0.78
	shadow = Vector2(0.6, 0.85)
	body.position.y = 0.24
	part(body, shared("aphid_body", _draw_aphid))
	head = joint(body, Vector3(0, 0.02, -0.19))
	part(head, shared("aphid_head", func(k: MeshKit) -> void:
		k.blob(Vector3(0, 0, -0.045), Vector3(0.115, 0.1, 0.1), {"col": [APHID_DARK, APHID, APHID], "gloss": 0.55, "glow": 0.08, "seg": 14, "ring": 8})
		Ant._tone(k, APHID_LIGHT, 0, 0.5)
		for s: float in [-1.0, 1.0]:
			_eye(k, Vector3(s * 0.09, 0.035, -0.075), Vector3(s * 0.8, 0.35, -0.5), 0.047)
		k.tube([Vector3(0, -0.05, -0.12), Vector3(0, -0.12, -0.11)], [0.022, 0.008], {"col": [APHID_DARK, Pal.SHELL_DARK], "seg": 6})))
	for s: float in [-1.0, 1.0]:
		var f := joint(head, Vector3(s * 0.045, 0.07, -0.11))
		part(f, shared("aphid_feeler%d" % s, func(k: MeshKit) -> void:   # up, out, then swept back clear of the round body
			k.tube([Vector3.ZERO, Vector3(s * 0.05, 0.1, -0.07), Vector3(s * 0.14, 0.18, 0.0), Vector3(s * 0.27, 0.2, 0.16), Vector3(s * 0.36, 0.13, 0.34)], [0.02, 0.017, 0.016, 0.018, 0.009], {"col": [APHID, APHID, APHID_DARK, APHID_DARK, Pal.SHELL_DARK], "gloss": 0.3, "seg": 5, "ring": 9})))
		feelers.append(f)
	var lg := Ant.AntLegs.new()
	legs = lg
	add_child(lg)
	lg.reach = 0.09
	lg.step_height = 0.08
	lg.step_time = 0.1
	for i in 3:
		var foot := Vector2([0.27, 0.34, 0.29][i], [-0.24, 0.02, 0.28][i])
		var hip := Vector3(0.09, -0.05, [-0.11, 0.0, 0.09][i])
		var bones := Ant.AntLegs.measure(hip + Vector3(0, 0.24, 0), Vector3(foot.x, 0, foot.y), 0.17)
		var femur := shared("aphid_femur%d" % i, _draw_twig.bind(0.022, 0.017, APHID, APHID_DARK, bones.x))
		var tibia := shared("aphid_tibia%d" % i, _draw_twig.bind(0.017, 0.008, APHID_DARK, Pal.SHELL_DARK, bones.y))
		for s: float in [-1.0, 1.0]:
			lg.add_bones(Vector3(s * hip.x, hip.y, hip.z), Vector3(s * foot.x, 0, foot.y), 0.24, (i + (0 if s < 0 else 1)) % 2, femur, tibia, 0.17)


## A soft pear, wider behind, faint folds, a pale stripe on the back and two tubes tipped with honeydew.
func _draw_aphid(k: MeshKit) -> void:
	k.blob(Vector3(0, 0.03, 0.05), Vector3(0.215, 0.195, 0.27), {"seg": 15, "ring": 13, "gloss": 0.6, "glow": 0.1,
		"deform": func(p: Vector3, _u: float, v: float) -> Vector3:
			var front := smoothstep(0.1, -0.25, p.z)
			var fold := 1.0 + 0.012 * cos(v * 34.0)
			return Vector3(p.x * (1.0 - 0.34 * front) * fold, (p.y - 0.03) * (1.0 - 0.3 * front) * fold + 0.03 - 0.01 * front, p.z),
		"col": func(u: float, v: float, _p: Vector3) -> Color:
			var c := APHID.lerp(APHID_DARK, 0.28 * smoothstep(0.2, 1.0, cos(v * 34.0 + PI)))
			return c.lerp(APHID_LIGHT, 0.6 * smoothstep(0.82, 0.98, cos(u * TAU)))})
	Ant._tone(k, APHID_LIGHT, 0, 0.35)
	for s: float in [-1.0, 1.0]:
		k.tube([Vector3(s * 0.09, 0.14, 0.2), Vector3(s * 0.115, 0.22, 0.27), Vector3(s * 0.13, 0.27, 0.33)], [0.03, 0.022, 0.024], {"col": [APHID, APHID_DARK, Pal.SHELL_DARK], "gloss": 0.4, "seg": 7})
		k.blob(Vector3(s * 0.134, 0.288, 0.345), Vector3(0.03, 0.03, 0.03), {"col": Pal.AMBER_LIGHT, "glow": 0.55, "gloss": 0.9, "seg": 8, "ring": 6})
	k.tube([Vector3(0, 0.03, 0.29), Vector3(0, 0.06, 0.37)], [0.045, 0.006], {"col": [APHID, APHID_DARK], "seg": 7})


## A plain leg segment one unit long with a rounded end.
func _draw_twig(k: MeshKit, r0: float, r1: float, c0: Color, c1: Color, real: float) -> void:
	k.tube([Vector3(0, 0, 0.02), Vector3(0, 0, -0.5), Vector3(0, 0, -1.0)], [r0, lerpf(r0, r1, 0.4), r1], {"col": [c0, c1], "gloss": 0.35, "seg": 5, "ring": 3})
	k.blob(Vector3(0, 0, -1.0), Vector3(r1 * 1.1, r1 * 1.1, r1 * 1.1 / real), {"col": c1, "seg": 5, "ring": 3})


func _pose_aphid(s: Dictionary, dt: float) -> void:
	var go := clampf(_speed / 3.0, 0.0, 1.0)
	var kick: float = _kick[0]
	var hop := maxf(0.0, kick)
	var step := sin(_phase)
	var breath := 1.0 + 0.018 * sin(time * 2.4) - 0.1 * hop
	body.position = Vector3(0, 0.24 + 0.02 * absf(step) * go + 0.14 * hop, 0)
	body.scale = Vector3(2.0 - breath, breath + 0.03 * absf(step) * go, 1.0)
	body.rotation = Vector3(0.05 * kick, 0, 0.06 * step * go + _bend[0] * 0.15)
	head.rotation = Vector3(-0.08 + sin(time * 1.6) * 0.06, sin(time * 0.9) * 0.25 * (1.0 - go), sin(time * 0.7) * 0.1)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		feelers[i].rotation = Vector3(-0.08 + sin(time * 2.1 + i * 1.3) * 0.12 - 0.12 * go + 0.4 * kick, side * (0.1 + sin(time * 1.4 + i) * 0.1), 0)
	if s.dead > 0.0:
		_tip_over(s.dead)
	(legs as Ant.AntLegs).frame = body.transform
	legs.update(dt)


## The aphid rolls onto its round back and its legs fold in.
func _tip_over(k: float) -> void:
	var roll := _ease(k * 1.9)
	body.rotation = body.rotation.lerp(Vector3(-0.05, 0.2, PI * 0.92), roll)
	body.position.y = lerpf(body.position.y, 0.2, roll) + 0.24 * sin(roll * PI)
	for f in feelers:   # folded back along the body, or they would stick into the ground
		f.rotation = f.rotation.lerp(Vector3(0.95, 0, 0), roll)
	var lg := legs as Ant.AntLegs
	for i in 6:
		@warning_ignore("integer_division")
		var row := i / 2
		var side := -1.0 if i % 2 == 0 else 1.0
		var open := Vector3(side * 0.3, -0.24, -0.2 + 0.2 * row)
		lg.hold(i, open.lerp(Vector3(side * 0.07, -0.25, -0.1 + 0.09 * row), _ease(k * 1.8 - 0.4)), _ease(k * 6.0))


# ---- Firefly ----------------------------------------------------------------------------------
func _build_firefly() -> void:
	size = 0.74
	shadow = Vector2(0.45, 0.6)
	part(body, shared("firefly_body", _draw_firefly))
	for s: float in [-1.0, 1.0]:
		var e := joint(body, Vector3(s * 0.05, 0.1, -0.09))
		part(e, shared("firefly_shell%d" % s, _draw_shell.bind(s)))
		shells.append(e)
		var w := joint(body, Vector3(s * 0.06, 0.09, -0.02))
		part(w, shared("firefly_wing%d" % s, _draw_fly_wing.bind(s)), Vector3.ZERO, Mats.glass())
		wings.append(w)
		var f := joint(body, Vector3(s * 0.045, 0.045, -0.27))
		part(f, shared("firefly_feeler", func(k: MeshKit) -> void:
			k.tube([Vector3.ZERO, Vector3(0, 0.06, -0.1), Vector3(0, 0.05, -0.22)], [0.016, 0.014, 0.02, 0.02, 0.006], {"col": [Pal.INK, Pal.INK_LIGHT], "seg": 5, "ring": 7})))
		feelers.append(f)
	lantern = part(body, shared("firefly_lantern", func(k: MeshKit) -> void:
		k.blob(Vector3(0, -0.035, 0.2), Vector3(0.125, 0.11, 0.19), {"seg": 14, "ring": 14, "glow": 0.95, "gloss": 0.5,
			"deform": func(p: Vector3, _u: float, v: float) -> Vector3: return p * (1.0 + 0.02 * cos(v * 26.0)),
			"col": func(_u: float, v: float, _p: Vector3) -> Color: return Pal.FLAME_HOT.lerp(Pal.FLAME, 0.7 * smoothstep(0.55, 0.95, v)).lerp(Pal.ACID_HOT, 0.6 * smoothstep(0.5, 0.2, v))})))
	halo = _halo(Vector2(0.95, 0.95), Pal.FLAME_HOT)
	pool = _halo(Vector2(2.1, 2.1), Pal.AMBER)


func _halo(quad_size: Vector2, col: Color) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = quad_size
	var m := MeshInstance3D.new()
	m.mesh = q
	m.material_override = Mats.glow()
	m.set_instance_shader_parameter("tint", Color(col, 0.0))
	add_child(m)
	return m


## A small dark beetle: amber collar, big eyes, folded legs hanging under it.
func _draw_firefly(k: MeshKit) -> void:
	k.blob(Vector3(0, 0.01, 0.02), Vector3(0.115, 0.1, 0.19), {"col": [Pal.INK, Pal.INK_LIGHT], "gloss": 0.6, "seg": 12, "ring": 8})
	k.blob(Vector3(0, 0.035, -0.14), Vector3(0.135, 0.085, 0.1), {"col": [Pal.RUST, Pal.AMBER, Pal.AMBER_LIGHT], "gloss": 0.8, "seg": 14, "ring": 8})
	k.blob(Vector3(0, 0.005, -0.235), Vector3(0.09, 0.075, 0.075), {"col": Pal.INK, "gloss": 0.7, "seg": 12, "ring": 7})
	Ant._tone(k, Pal.CREAM, 0, 0.28)
	for s: float in [-1.0, 1.0]:
		_eye(k, Vector3(s * 0.075, 0.025, -0.25), Vector3(s * 0.8, 0.3, -0.5), 0.05)
		for i in 3:
			var z := -0.12 + 0.09 * i
			k.tube([Vector3(s * 0.07, -0.05, z), Vector3(s * 0.15, -0.09, z + 0.01), Vector3(s * 0.12, -0.19, z + 0.05)], [0.016, 0.015, 0.006], {"col": [Pal.INK_LIGHT, Pal.INK], "seg": 5, "ring": 5, "gloss": 0.4})


## One wing case: a hollow half shell, pivoting at the shoulder.
func _draw_shell(k: MeshKit, s: float) -> void:
	k.blob(Vector3(s * 0.045, 0.012, 0.17), Vector3(0.085, 0.034, 0.19), {"col": [Pal.RUST, Pal.INK_LIGHT, Pal.INK], "gloss": 0.95, "seg": 12, "ring": 8})
	k.paint(func(p: Vector3, n: Vector3, c: Color) -> Color: return c.lerp(Pal.AMBER, 0.85 * smoothstep(0.055, 0.075, absf(p.x - s * 0.045))) if n.y > -0.2 else Pal.INK)


func _draw_fly_wing(k: MeshKit, s: float) -> void:
	k.surface(func(u: float, v: float) -> Vector3:
		var wide := 0.17 * pow(sin(PI * pow(clampf(v, 0.0, 1.0), 0.7)), 0.7)
		return Vector3(s * v * 0.4, 0.015 * sin(v * PI), 0.02 + 0.1 * v + (u - 0.3) * wide), 3, 9,
		{"gloss": 0.5, "glow": 0.4, "col": func(_u: float, v: float, _p: Vector3) -> Color: return Color(Pal.SILK, 0.42 - 0.18 * v)}, false)


func _pose_firefly(s: Dictionary) -> void:
	var kick: float = _kick[0]
	var go := clampf(_speed / 3.0, 0.0, 1.0)
	var fall := _ease(s.dead)
	var y := (HOVER + sin(time * 2.6) * 0.06 + sin(time * 4.3) * 0.02) * (1.0 - fall) + 0.1 * fall
	body.position = Vector3(sin(time * 1.9) * 0.03, y, -0.06 * kick)
	body.rotation = Vector3(0.24 - 0.2 * go + 0.2 * kick, 0, sin(time * 1.9 + 0.6) * 0.08 + _bend[0] * 0.5 + fall * 2.6)
	var beat := sin(time * 78.0) * (1.0 - fall)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		wings[i].rotation = Vector3(0, 0, side * (0.3 + 0.62 * beat))
		wings[i].scale = Vector3.ONE * maxf(0.01, 1.0 - _ease((s.dead - 0.5) / 0.35))   # glass cannot dissolve
		shells[i].rotation = Vector3(-0.5 * (1.0 - fall) + sin(time * 78.0 + 1.0) * 0.03, side * 0.75 * (1.0 - fall), side * 0.55 * (1.0 - fall))
		feelers[i].rotation = Vector3(0.2 + sin(time * 5.0 + i) * 0.15, -side * 0.5, 0)
	# a slow double pulse, like the real signal, brightest just after it has burnt something
	var p := fposmod(time * 0.55, 1.0)
	glow = clampf(0.45 + 0.4 * exp(-pow((p - 0.2) * 9.0, 2.0)) + 0.55 * exp(-pow((p - 0.42) * 8.0, 2.0)) + 0.5 * kick, 0.0, 1.3) * (1.0 - fall)
	var tone := 0.55 + 0.6 * glow
	lantern.set_instance_shader_parameter("tint", Color(_tint.r * tone, _tint.g * tone, _tint.b * tone))
	# behind the beetle as the camera sees it, so the light never veils the legs
	halo.position = body.transform * Vector3(0, -0.03, 0.2) - basis.orthonormalized().inverse() * Vector3(0, 0.26, 0.24)
	halo.position.y = maxf(halo.position.y, 0.44)   # never cut by the ground when it falls
	halo.global_basis = Basis(Vector3.RIGHT, -0.82) * Basis.from_scale(Vector3.ONE * global_basis.get_scale().x * (0.8 + 0.35 * glow))
	halo.set_instance_shader_parameter("tint", Color(Pal.FLAME_HOT, 0.52 * glow))
	pool.position = Vector3(0, 0.07, 0.1)
	pool.rotation.x = -PI / 2.0
	pool.set_instance_shader_parameter("tint", Color(Pal.AMBER, 0.22 * glow))


# ---- Common -----------------------------------------------------------------------------------
func pose(s: Dictionary, dt: float) -> void:
	time += dt
	_measure(dt)
	if s.act > _act + 0.3:
		_kick[1] += 26.0
	_act = s.act
	_kick = spring(_kick[0], _kick[1], 0.0, 200.0, 14.0, dt)
	_bend = spring(_bend[0], _bend[1], clampf(-s.turn * 0.12, -0.6, 0.6), 60.0, 9.0, dt)
	match kind:
		"spitter":
			_pose_spitter()
		"aphid":
			_pose_aphid(s, dt)
		_:
			_pose_firefly(s)
	appear(s.spawn)
	if s.dead > 0.0 and kind == "spitter":   # the larva simply deflates
		body.scale = Vector3(1.0 + 0.35 * s.dead, 1.0 - 0.75 * _ease(s.dead), 1.0 + 0.2 * s.dead)


## Speed over the ground and the gait phase that goes with it, from the rig's own movement.
func _measure(dt: float) -> void:
	var at := global_position
	if _was == Vector3.INF or at.distance_to(_was) > 1.5:
		_was = at
	if dt > 0.0:
		_speed = lerpf(_speed, Vector2(at.x - _was.x, at.z - _was.z).length() / dt, minf(1.0, dt * 12.0))
	_was = at
	_phase += dt * (2.2 + minf(_speed, 6.0) * 3.6)
