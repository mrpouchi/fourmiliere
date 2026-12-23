extends "res://src/view/rig.gd"
## The seven playable ants. One skeleton and one way of moving; ant_looks.gd and the _draw_*
## functions give each her own proportions, head, jaws, abdomen, legs and extras.
## worker.gd extends this file, so everything a small ant shares with a big one lives here once.

const Looks := preload("res://src/view/models/ant_looks.gd")
const AntLegs := preload("res://src/view/models/ant_legs.gd")
const WHEAT_RIPE := Looks.WHEAT_RIPE
const FINE := 0.85   # share of the nominal segments a playable ant gets
const BEARD := 7     # locks of the harvester's beard
const CREST := 5     # points of the queen's head ridge


var look := {}
var fine := 1.0                    # share of the segments round things get; small ants need fewer
var lit := 0.0                     # self-light of pale kinds, so silk and gold stay bright in dim rooms
var kind := ""
var thorax: Node3D
var head: Node3D
var gaster: Node3D
var mand: Array[Node3D] = []
var feel: Array = []               # antennae: [upper joint, lower joint, side]
var core: MeshInstance3D           # the glowing part of the abdomen, if any
var wings: Array[Node3D] = []
var thread: Node3D
var crumb: Node3D
var drop: Node3D
var _sway := [0.0, 0.0]
var _nod := [0.0, 0.0]
var _kick := [0.0, 0.0]
var _drag := [0.0, 0.0]
var _act := 0.0
var _dash := 0.0
var _win := 0.0
var _gaze := 0.0


func _init(k := "cracheuse") -> void:
	kind = k
	look = _looks()[k]
	lit = look.get("lit", 0.0)
	fine = look.get("fine", FINE)
	super()


## Override: the table of proportions this file's kinds live in.
func _looks() -> Dictionary:
	return Looks.LOOKS


# ---- Building ---------------------------------------------------------------------------------
func build() -> void:
	size = look.size
	shadow = look.shadow
	death_time = 1.25
	var key: String = "%s_" % kind
	body.position.y = look.stand
	thorax = joint(body)
	part(thorax, shared(key + "thorax", _draw_thorax))
	head = joint(thorax, look.neck)
	part(head, shared(key + "head", _draw_head))
	for s: float in [-1.0, 1.0]:
		var j := joint(head, _on_head(Vector3(s * 0.42, -0.3, -0.86)))
		part(j, shared(key + "jaw%d" % s, _draw_jaw.bind(s)))
		mand.append(j)
		var a0 := joint(head, _on_head(Vector3(s * 0.36, 0.5, -0.76)))
		part(a0, shared(key + "feel0", _draw_scape))
		var a1 := joint(a0, Vector3(0, 0, -look.feel[0]))
		part(a1, shared(key + "feel1", _draw_funicle))
		feel.append([a0, a1, s])
	gaster = joint(body, look.abd_at)
	part(gaster, shared(key + "gaster", _draw_gaster))
	_build_legs(key)
	_build_extras(key)


func _build_legs(key: String) -> void:
	var lg := AntLegs.new()
	legs = lg
	add_child(lg)
	lg.reach = 0.13 * size          # in room units: small ants take small steps
	lg.step_height = 0.14 * size
	var hz: Array = look.hips
	for i in 3:
		var foot2: Vector2 = look.feet[i]
		var bones := AntLegs.measure(Vector3(hz[0], look.stand - 0.03, hz[i + 1]), Vector3(foot2.x, 0, foot2.y), look.lift)
		var femur := shared(key + "femur%d" % i, _draw_femur.bind(bones.x))
		var tibia := shared(key + "tibia%d" % i, _draw_tibia.bind(bones.y))
		for s: float in [-1.0, 1.0]:
			lg.add_bones(Vector3(s * hz[0], -0.03, hz[i + 1]), Vector3(s * foot2.x, 0, foot2.y), look.stand, (i + (0 if s < 0 else 1)) % 2, femur, tibia, look.lift)


## What only one of the seven has: wings, silk thread, crumb, acid drop, embers.
func _build_extras(key: String) -> void:
	match kind:
		"cracheuse":
			core = part(gaster, shared(key + "core", _draw_tank))
			drop = joint(head, _on_head(Vector3(0, -0.42, -0.95)))
			part(drop, shared(key + "drop", func(k: MeshKit) -> void:
				k.blob(Vector3(0, -0.01, -0.04), Vector3(0.036, 0.036, 0.045), {"col": [Pal.ACID, Pal.ACID_HOT], "gloss": 0.9, "glow": 0.75, "seg": 8, "ring": 6})))
		"feu":
			core = part(gaster, shared(key + "core", _draw_embers))
		"reine":
			for s: float in [-1.0, 1.0]:
				var w := joint(thorax, Vector3(s * 0.06, 0.17, 0.02))
				part(w, shared(key + "wing%d" % s, _draw_wing.bind(s)), Vector3.ZERO, Mats.glass())
				wings.append(w)
		"moissonneuse":
			crumb = joint(head, _on_head(Vector3(0, -0.2, -1.0)) + Vector3(0, 0.03, -0.11))
			part(crumb, shared(key + "crumb", _draw_crumb))
		"tisserande":
			thread = joint(gaster, _on_abdomen(look.abd, 0.0, 0.985) + Vector3(0, -0.01, 0.03))
			part(thread, shared(key + "thread", _draw_thread))


## [param n] segments, scaled by [member fine].
func _seg(n: int) -> int:
	return maxi(4, roundi(n * fine))


## Three-tone paint for everything added since [param from]: violet-dark below, the given colour on
## the flanks, a wash of [param light] on top.
static func _tone(k: MeshKit, light: Color, from := 0, wash := 0.5, low := 0.52) -> void:
	k.paint(func(_p: Vector3, n: Vector3, c: Color) -> Color:
		return Pal.shade(c, low + (1.0 - low) * smoothstep(-0.75, 0.3, n.y)).lerp(light, wash * smoothstep(0.45, 1.0, n.y)), from)


func _draw_thorax(k: MeshKit) -> void:
	var t: Array = look.tone
	var n: int = look.thorax.size()
	for i in n:
		var b: Array = look.thorax[i]
		k.blob(b[0], b[1], {"col": [Pal.shade(t[1], 0.72), t[1], t[1]], "gloss": 0.5, "glow": lit, "seg": _seg(14), "ring": _seg(8)})
	k.blob(look.node[0], look.node[1], {"col": t[1].lerp(t[0], 0.4), "gloss": 0.4, "glow": lit, "seg": _seg(10), "ring": _seg(6)})
	match kind:
		"reine":  # the flight hump of a queen: a dark shield with a light line down the middle
			k.blob(Vector3(0, 0.135, -0.03), Vector3(0.105, 0.085, 0.12), {"col": [Pal.AMBER_DARK, Pal.AMBER_DARK, Pal.AMBER], "gloss": 0.8, "seg": 12, "ring": 7})
		"legionnaire":
			_draw_shoulders(k)
		"balle":  # knuckles along the back
			for q: Vector3 in [Vector3(0.06, 0.135, -0.15), Vector3(0.05, 0.115, 0.02), Vector3(0.045, 0.075, 0.2)]:
				for s: float in [-1.0, 1.0]:
					k.blob(q * Vector3(s, 1, 1), Vector3(0.026, 0.034, 0.034), {"col": Pal.RUST_LIGHT, "gloss": 0.5, "seg": 7, "ring": 5})
	_tone(k, t[2])


## The soldier's armour: a thick collar plate and a spiked guard on each shoulder.
func _draw_shoulders(k: MeshKit) -> void:
	k.blob(Vector3(0, 0.1, -0.1), Vector3(0.165, 0.1, 0.13), {"col": [Pal.SHELL_LIGHT, look.tone[1], look.tone[1]], "gloss": 0.75, "seg": 13, "ring": 7})
	for s: float in [-1.0, 1.0]:
		k.push_at(Vector3(s * 0.17, 0.09, -0.08), Vector3(0.1, s * 0.25, s * -0.6))
		k.blob(Vector3.ZERO, Vector3(0.1, 0.05, 0.13), {"col": [Pal.BONE, look.tone[1], look.tone[1], Pal.SHELL_LIGHT], "gloss": 0.8, "seg": 10, "ring": 7})
		k.pop()
		k.tube([Vector3(s * 0.2, 0.1, -0.09), Vector3(s * 0.3, 0.15, -0.08), Vector3(s * 0.36, 0.23, -0.03)], [0.045, 0.028, 0.003], {"col": [look.tone[1], Pal.BONE, Pal.BONE], "gloss": 0.7, "seg": 6})


## Maps a direction on the unit sphere to the surface of this kind's head (head space).
func _on_head(q: Vector3) -> Vector3:
	var r: Vector3 = look.head
	q = q.normalized()
	var e: float = look.box
	q /= pow(pow(absf(q.x), e) + pow(absf(q.y), e) + pow(absf(q.z), e), 1.0 / e)
	var f := smoothstep(0.1, -1.0, q.z)
	var back := smoothstep(0.0, 1.0, q.z)
	var x := q.x * (1.0 - float(look.narrow) * f)
	var y := q.y * (1.0 - 0.22 * f) - float(look.get("groove", 0.0)) * exp(-24.0 * q.x * q.x) * smoothstep(0.2, 0.7, q.y)
	return Vector3(x * r.x, y * r.y + 0.02, q.z * r.z - r.z * 0.72 + back * absf(q.x) * float(look.lobes))


func _draw_head(k: MeshKit) -> void:
	var t: Array = look.tone
	var r: Vector3 = look.head
	var mid := Vector3(0, 0.02, -r.z * 0.72)
	k.blob(mid, r, {"gloss": 0.55, "glow": lit, "seg": _seg(18), "ring": _seg(12),
		"deform": func(p: Vector3, _u: float, _v: float) -> Vector3: return _on_head((p - mid) / r),
		"col": func(_u: float, v: float, p: Vector3) -> Color:
			return _face_paint(absf(p.x) / r.x, v)})
	_tone(k, t[2], 0, 0.12 if kind == "balle" else 0.45)
	_draw_face(k)
	for s: float in [-1.0, 1.0]:
		var e: Array = look.eye
		_draw_eye(k, _on_head((e[0] as Vector3) * Vector3(s, 1, 1)), e[1], s)
		k.blob(_on_head(Vector3(s * 0.36, 0.5, -0.76)), Vector3.ONE * float(look.feel[2]) * 1.7, {"col": t[0], "gloss": 0.3, "seg": 8, "ring": 5})


## Colour of the head capsule: [param x] 0 middle .. 1 cheek, [param v] 0 nape .. 1 mouth.
func _face_paint(x: float, v: float) -> Color:
	var t: Array = look.tone
	var c: Color = (t[1] as Color).lerp(t[0], 0.35 * smoothstep(0.3, 0.0, v))
	if kind == "legionnaire":  # the flanks of the helmet catch the light
		c = c.lerp(t[2], 0.7 * smoothstep(0.7, 0.98, x))
	if kind == "balle":  # a black mask running from the brow to the mouth, rust cheeks
		return c.lerp(Pal.EYE, smoothstep(0.3, 0.44, v - 0.16 * x * x) * smoothstep(0.86, 0.62, x))
	var mouth := smoothstep(0.62, 0.95, v) * smoothstep(0.75, 0.3, x)
	return c.lerp(t[2], (0.85 if kind == "moissonneuse" else 0.55) * mouth)


## Part of an ellipsoid of radii [param r] around the origin, open at the back: what is left of a ball
## half sunk in a head. [param open] is where it starts, 0 = back pole (a whole ball) .. 1 = front pole.
static func dome(k: MeshKit, r: Vector3, open: float, o: Dictionary) -> void:
	k.surface(func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var b := lerpf(open, 1.0, v) * PI
		return Vector3(-sin(a) * sin(b) * r.x, cos(a) * sin(b) * r.y, cos(b) * r.z), o.seg, o.ring, o)


## A big wet eye: a black dome in a thin dark rim, with one clear glint on top (the game's camera is
## high) and, on the large models, a faint second one.
func _draw_eye(k: MeshKit, at: Vector3, r: float, s: float) -> void:
	var head_r: Vector3 = look.head
	var out := ((at - Vector3(0, 0.02, -head_r.z * 0.72)) / (head_r * head_r)).normalized()
	out = (out + Vector3(s * 0.1, 0.15, -0.25)).normalized()
	var rim := Pal.shade(look.tone[0], 0.75)
	k.push(Transform3D(Basis.looking_at(out, Vector3.UP), at - out * r * 0.12))
	dome(k, Vector3(r * 1.16, r, r), 0.36, {"gloss": 0.7, "seg": _seg(14), "ring": _seg(8), "col": func(_u: float, v: float, _p: Vector3) -> Color:
		return rim.lerp(Pal.EYE, smoothstep(0.18, 0.3, v))})
	k.pop()
	var glints: Array = [[Vector3(s * 0.2, 0.8, -0.56), 0.29, Color.WHITE], [Vector3(s * 0.72, 0.52, 0.3), 0.13, Color("#aab8e0")]]
	for spot: Array in glints.slice(0, 2 if fine > 0.7 else 1):
		var d: Vector3 = (spot[0] as Vector3).normalized()
		k.push(Transform3D(Basis.looking_at(d, Vector3.FORWARD), at - out * r * 0.12 + d * r * 1.03))
		dome(k, Vector3(spot[1], spot[1], 0.07) * r, 0.5, {"col": spot[2], "glow": 1.0, "seg": _seg(10), "ring": 2})
		k.pop()


## Features that belong to one face only.
func _draw_face(k: MeshKit) -> void:
	var r: Vector3 = look.head
	var from := k.mark()
	match kind:
		"reine":
			# the ridge at the back of a queen's head capsule grown into a crest of five points
			var ridge: Array = []
			for i in 7:
				ridge.append(_on_head(Vector3(lerpf(-0.8, 0.8, i / 6.0), 0.78, 0.42)) * Vector3(1, 1, 1) + Vector3(0, -0.012, 0))
			k.tube(ridge, [0.012, 0.03, 0.036, 0.03, 0.012], {"col": Pal.AMBER_DARK, "gloss": 0.6, "seg": 7})
			for i in CREST:
				var f := i / (CREST - 1.0) * 2.0 - 1.0
				var root := _on_head(Vector3(f * 0.74, 0.8, 0.4))
				var tall := 0.21 - 0.08 * absf(f)
				var out := Vector3(f * 0.5, 0.9, 0.42).normalized()
				k.tube([root - out * 0.03, root + out * tall * 0.5 + Vector3(0, 0, 0.015), root + out * tall + Vector3(-f * 0.02, 0.01, -0.01)], [0.052, 0.036, 0.004],
					{"col": [Pal.AMBER, Pal.GOLD, Pal.AMBER_LIGHT], "gloss": 0.7, "glow": 0.15, "seg": 6})
		"legionnaire":
			# a heavy brow over both eyes, like the visor of a helmet
			var brow: Array = []
			for i in 7:
				brow.append(_on_head(Vector3(lerpf(-0.98, 0.98, i / 6.0), 0.72, -0.66)) + Vector3(0, 0.0, 0.01))
			k.tube(brow, [0.012, 0.032, 0.036, 0.032, 0.012], {"col": [Pal.SHELL_LIGHT, Pal.BONE, Pal.BONE, Pal.SHELL_LIGHT], "gloss": 0.6, "seg": 6, "ring": 12})
			_tone(k, Pal.BONE, from, 0.3)
		"moissonneuse":
			_draw_beard(k)


## The psammophore: the basket of long hairs under the chin. One thick apron of hair combed into
## [constant BEARD] pointed locks, longest in the middle, gathered toward a point.
func _draw_beard(k: MeshKit) -> void:
	var lock := func(u: float) -> float:   # 1 in the middle of a lock .. 0 between two
		return sin(PI * fposmod((asin(clampf(-sin(u * TAU), -1.0, 1.0)) / PI + 0.5) * BEARD, 1.0))
	k.surface(func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var f := -sin(a)
		var root := _on_head(Vector3(f * 0.85, -0.5, -0.66))
		var long: float = (1.0 - 0.5 * f * f) * (1.0 - 0.3 * v * (1.0 - lock.call(u)))
		var thick: float = (0.07 + 0.018 * lock.call(u)) * sin(PI * (0.3 + 0.7 * v * v))
		var gather := 1.12 - 0.34 * v * v   # the sides come in toward the point
		return Vector3(root.x * gather, root.y + 0.02 - 0.17 * long * v * v + cos(a) * thick, root.z + 0.05 - 0.4 * long * v + 0.04 * v * v), BEARD * 8, 5,
		{"gloss": 0.1, "glow": 0.2, "col": func(u: float, v: float, _p: Vector3) -> Color:
			return Pal.AMBER.lerp(Pal.CREAM, smoothstep(0.0, 0.7, v)).lerp(Pal.WHEAT_DARK, 0.8 * (1.0 - v) * (1.0 - lock.call(u)))})


func _draw_jaw(k: MeshKit, s: float) -> void:
	var j: Dictionary = look.jaw
	var L: float = j.len
	var w: float = j.wide
	var th: float = j.thick
	var t: Array = look.tone
	var path := [Vector3(-s * 0.01, 0, 0.04), Vector3(s * w * 0.95, 0, -L * 0.3), Vector3(s * w * 0.8, -0.008, -L * 0.68), Vector3(-s * w * 0.55, -0.01, -L)]
	k.tube(path, [th * 0.95, th, th * 0.68, th * 0.08], {"col": [t[1], t[1].lerp(Pal.SHELL_DARK, 0.6), Pal.SHELL_DARK, Pal.SHELL_LIGHT, Pal.BONE], "gloss": 0.85, "seg": _seg(8), "flat": 0.72, "ring": _seg(9)})
	for i in int(j.teeth):
		var f := 0.42 + 0.17 * i
		var at := Vector3(s * w * (0.9 - 0.35 * f * f), -0.006, -L * f)
		k.tube([at, at + Vector3(-s * th * (1.45 - 0.2 * i), 0, -th * 0.25)], [th * 0.5, th * 0.05], {"col": [Pal.SHELL_DARK, Pal.BONE], "gloss": 0.7, "seg": 6})


func _draw_scape(k: MeshKit) -> void:
	var r: float = look.feel[2]
	k.tube([Vector3.ZERO, Vector3(0, 0.008, -look.feel[0] * 0.5), Vector3(0, 0, -look.feel[0])], [r * 0.8, r * 0.85, r * 1.05], {"col": [look.leg[1], look.leg[0]], "gloss": 0.3, "seg": 6, "ring": 4})


func _draw_funicle(k: MeshKit) -> void:
	var r: float = look.feel[2]
	var L: float = look.feel[1]
	k.tube([Vector3(0, 0, 0.01), Vector3(0, 0.01, -L * 0.45), Vector3(0, -0.012, -L)], [r * 0.9, r * 0.85, r * 1.15, r * 1.3, r * 0.5], {"col": [look.leg[0], look.leg[0], look.leg[2]], "gloss": 0.3, "seg": 6, "ring": 6})


## Thigh, one unit long, ending in a round knee. [param real] is its length in tiles.
func _draw_femur(k: MeshKit, real: float) -> void:
	var r: float = look.thick
	var c: Array = look.leg
	k.tube([Vector3(0, 0, 0.02), Vector3(0, 0, -0.14), Vector3(0, r * 0.12, -0.42), Vector3(0, 0, -0.95)], [r * 0.7, r * 1.02, r * 1.08, r * 0.66], {"col": [Pal.shade(c[1], 0.8), c[0], c[0], c[0]], "gloss": 0.4, "glow": lit, "seg": _seg(7), "ring": _seg(6)})
	k.blob(Vector3(0, 0, -0.98), Vector3(r * 0.78, r * 0.78, r * 0.85 / real), {"col": c[2], "gloss": 0.5, "seg": _seg(7), "ring": 4})


## Shin and foot, one unit long: a straight shin, a dark ankle and a small foot turned outward.
func _draw_tibia(k: MeshKit, real: float) -> void:
	var r: float = look.thick
	var c: Array = look.leg
	var out := 0.05 / maxf(real, 0.1) * real
	k.tube([Vector3(0, 0, 0), Vector3(0, r * 0.15, -0.3), Vector3(0, -out * 0.5, -0.8), Vector3(0, -out * 0.35, -0.9), Vector3(0, out * 0.25, -1.0)],
		[r * 0.62, r * 0.68, r * 0.4, r * 0.42, r * 0.14], {"col": [c[0], c[0], c[1], c[1], c[1]], "gloss": 0.35, "glow": lit, "seg": _seg(6), "ring": _seg(8)})


# ---- Abdomens ---------------------------------------------------------------------------------
## Point of an abdomen of radii [param r]: [param a] angle from the top, [param s] 0 front .. 1 rear.
func _on_abdomen(r: Vector3, a: float, s: float) -> Vector3:
	var b := s * PI
	var p := Vector3(sin(a) * sin(b), cos(a) * sin(b), -cos(b))
	var back := smoothstep(0.0, 1.0, p.z)
	var tip: float = look.tip
	return Vector3(p.x * r.x * (1.0 - tip * back), p.y * r.y * (1.0 - tip * 0.85 * back) - r.y * 0.12 * back, p.z * r.z + r.z * 0.94)


## The abdomen as overlapping rings: each swells toward its rear edge, then steps in under it.
## [param col] is (ring index, 0..1 along the ring, angle from the top) -> Color.
func _rings(k: MeshKit, r: Vector3, count: float, col: Callable, o := {}) -> void:
	var bulge: float = o.get("bulge", 0.055)
	var oo := {"seg": _seg(19), "ring": _seg(ceili(count * 5.6)), "gloss": 0.7, "glow": lit}
	oo.merge(o, true)
	oo["col"] = func(u: float, v: float, _p: Vector3) -> Color:
		var f := (1.0 - v) * count + 0.3
		return col.call(int(f), f - int(f), absf(wrapf(u * TAU, -PI, PI)))
	k.surface(func(u: float, v: float) -> Vector3:
		var f := (1.0 - v) * count + 0.3
		var e := f - int(f)
		var c := Vector3(0, 0, r.z * 0.94)
		return c + (_on_abdomen(r, -u * TAU, 1.0 - v) - c) * (0.965 + bulge * e - bulge * smoothstep(0.86, 1.0, e)), oo.seg, oo.ring, oo)


## A curved shell lying on the abdomen from [param s0] to [param s1], [param arc] radians to each side.
## Its outermost rows and columns drop straight through the skin, so the outline stays clean.
func _plate(k: MeshKit, r: Vector3, s0: float, s1: float, arc: float, thick: float, o: Dictionary) -> void:
	var c := Vector3(0, 0, r.z * 0.94)
	var rows := [0.0, 0.03, 0.4, 0.75, 0.96, 1.0]
	var seg: int = o.get("seg", 12)
	k.surface(func(u: float, v: float) -> Vector3:
		var row := roundi(v * 5.0)
		var col := roundi(u * seg)
		var side := -1.0 if col == 0 else 1.0 if col == seg else lerpf(-0.97, 0.97, (col - 1.0) / (seg - 2.0))
		var along: float = rows[row]
		var s := lerpf(s0, s1 - (s1 - s0) * 0.35 * side * side, along)
		var under := row == 0 or row == 5 or col == 0 or col == seg
		return c + (_on_abdomen(r, side * arc, s) - c) * (0.9 if under else 1.0 + thick * (0.5 + 0.5 * along)), seg, 5, o, false)


func _draw_gaster(k: MeshKit) -> void:
	var r: Vector3 = look.abd
	var t: Array = look.tone
	match kind:
		"cracheuse":  # jade saddles over a tank of acid (the tank itself is _draw_tank)
			for i in 3:
				_plate(k, r, [0.03, 0.31, 0.54][i], [0.2, 0.42, 0.62][i], [1.7, 1.15, 0.85][i], 0.05, {"col": [Pal.JADE_DARK, Pal.JADE, Pal.JADE_LIGHT], "gloss": 0.7})
			_tone(k, Pal.JADE_LIGHT, 0, 0.35)
		"reine":
			_rings(k, r, 5.2, func(_i: int, e: float, a: float) -> Color:
				var c := Pal.GOLD.lerp(Pal.AMBER_LIGHT, smoothstep(0.55, 0.85, e))
				return c.lerp(Pal.AMBER, 0.6 * smoothstep(1.2, 2.2, a)).lerp(Pal.shade(Pal.AMBER_DARK, 0.75), smoothstep(0.46, 0.28, e)), {"gloss": 0.8})
			_tone(k, Pal.AMBER_LIGHT, 0, 0.12)
		"legionnaire":
			_rings(k, r, 3.4, func(_i: int, e: float, _a: float) -> Color:
				return (t[1] as Color).lerp(t[0], smoothstep(0.45, 0.0, e)).lerp(Pal.BONE, 0.85 * smoothstep(0.66, 0.8, e)), {"bulge": 0.08})
			_tone(k, Pal.SHELL_LIGHT, 0, 0.3)
		"balle":
			_rings(k, r, 4.4, func(_i: int, e: float, _a: float) -> Color:
				return Pal.EYE.lerp(Pal.SHELL_DARK, e).lerp(Pal.RUST, smoothstep(0.66, 0.8, e)), {"gloss": 0.95})
			_tone(k, Pal.INK_LIGHT, 0, 0.3)
			var tip := _on_abdomen(r, 0.0, 0.97)
			k.tube([tip + Vector3(0, -0.01, -0.05), tip + Vector3(0, 0.005, 0.1), tip + Vector3(0, 0.05, 0.27)], [0.045, 0.02, 0.002], {"col": [Pal.EYE, Pal.RUST, Pal.BONE, Pal.SILK], "gloss": 0.9, "seg": 7})
		"feu":  # charred plates; the fire shows in the gaps (see _draw_embers)
			for i in 4:
				_plate(k, r, [0.02, 0.27, 0.46, 0.64][i], [0.21, 0.395, 0.565, 0.725][i], 3.12, 0.05, {"col": [Pal.RUST_DARK, Pal.FLAME_DARK, Pal.RUST], "gloss": 0.7, "seg": 15})
			_tone(k, Pal.RUST_LIGHT, 0, 0.25)
		"moissonneuse":
			_rings(k, r, 3.6, func(_i: int, e: float, a: float) -> Color:
				var c := WHEAT_RIPE.lerp(Pal.CREAM, smoothstep(0.55, 0.75, e) * smoothstep(2.4, 1.2, a))
				return c.lerp(Looks.HUSK, smoothstep(0.48, 0.3, e)), {"gloss": 0.6})
			_tone(k, Pal.CREAM, 0, 0.12)
		"tisserande":
			_rings(k, r, 3.2, func(_i: int, e: float, _a: float) -> Color:
				return Pal.SILK.lerp(Looks.THREAD_BLUE, smoothstep(0.42, 0.26, e)), {"gloss": 0.55})
			_tone(k, t[2], 0, 0.1, 0.62)
			for s: float in [-1.0, 1.0]:  # spinnerets
				var root := _on_abdomen(r, s * 0.9, 0.955)
				k.tube([root + Vector3(0, 0, -0.03), root + Vector3(s * 0.012, 0.005, 0.055)], [0.026, 0.01], {"col": [Pal.CREAM, Pal.CREAM_DARK], "seg": 7})


## The acid itself: a full, self-lit bag with a few bubbles pressed against its skin.
func _draw_tank(k: MeshKit) -> void:
	var r: Vector3 = look.abd * 0.985
	_rings(k, r, 3.4, func(_i: int, e: float, a: float) -> Color:
		var c := Pal.ACID.lerp(Pal.ACID_DEEP, 0.8 * smoothstep(0.2, 0.0, e) + 0.35 * smoothstep(1.3, 2.6, a))
		return c.lerp(Pal.ACID_HOT, 0.35 * smoothstep(0.35, 0.75, e) * smoothstep(1.2, 0.3, a)), {"glow": 0.42, "gloss": 0.95, "bulge": 0.05})
	for q: Vector3 in [Vector3(0.95, 0.72, 0.03), Vector3(-1.15, 0.62, 0.022), Vector3(0.6, 0.82, 0.019), Vector3(-0.35, 0.8, 0.026), Vector3(1.6, 0.5, 0.022)]:
		var skin := _on_abdomen(r, q.x, q.y)
		k.blob(skin + (Vector3(0, 0, r.z * 0.94) - skin).normalized() * q.z * 0.6, Vector3(q.z, q.z, q.z), {"col": Pal.ACID_HOT, "glow": 0.8, "gloss": 0.8, "seg": 6, "ring": 4})


func _draw_embers(k: MeshKit) -> void:
	var r: Vector3 = look.abd * 0.985
	_rings(k, r, 1.0, func(_i: int, _e: float, _a: float) -> Color: return Pal.FLAME, {"glow": 0.95, "gloss": 0.3, "bulge": 0.0, "ring": 10, "seg": 14})
	k.paint(func(p: Vector3, _n: Vector3, _c: Color) -> Color:
		return Pal.FLAME.lerp(Pal.FLAME_HOT, smoothstep(r.z * 0.4, r.z * 1.8, p.z)))


# ---- Extras -----------------------------------------------------------------------------------
## Fore and hind wing of one side, folded back: two long membranes with raised veins.
func _draw_wing(k: MeshKit, s: float) -> void:
	for w: Array in [[0.74, 0.17, 0.0, 0.02], [0.5, 0.125, -0.012, 0.0]]:
		var long: float = w[0]
		var wide: float = w[1]
		var at := func(u: float, v: float) -> Vector3:
			var half := wide * pow(sin(PI * clampf(pow(v, 0.62), 0.0, 1.0)), 0.75) + 0.012 * (1.0 - v)
			return Vector3(s * (0.02 + v * 0.05 + (u - 0.25) * half), w[2] + w[3] + 0.05 * sin(v * PI * 0.8) - 0.12 * v * v - 0.05 * u * u * half / 0.2, v * long)
		k.surface(func(u: float, v: float) -> Vector3: return at.call(u, v), 5, 11, {"gloss": 0.5, "glow": 0.25,
			"col": func(u: float, v: float, _p: Vector3) -> Color:
				return Color(Pal.SILK.lerp(Pal.AMBER_LIGHT, 0.5 - 0.4 * v), 0.34 + 0.2 * smoothstep(0.3, 0.0, v) + 0.16 * smoothstep(0.85, 1.0, u))}, false)
		for vein: Vector3 in [Vector3(0.0, 0.98, 0.009), Vector3(0.4, 0.9, 0.005), Vector3(0.75, 0.74, 0.005)]:
			var path: Array = []
			for i in 6:
				var v := i / 5.0 * vein.y
				path.append(at.call(vein.x * smoothstep(0.0, 0.35, v), v) + Vector3(0, 0.004, 0))
			k.tube(path, [vein.z * 1.4, vein.z, vein.z * 0.4], {"col": Color(Pal.AMBER_DARK, 0.85), "seg": 3, "ring": 5})


func _draw_crumb(k: MeshKit) -> void:
	k.blob(Vector3.ZERO, Vector3(0.125, 0.1, 0.105), {"seg": 9, "ring": 6, "facet": true, "glow": 0.3, "deform": func(p: Vector3, u: float, v: float) -> Vector3:
		var rough := sin(u * 40.0 + v * 23.0) * sin(u * 17.0 - v * 31.0)
		return p * (1.0 + 0.15 * rough * sin(v * PI))})
	k.paint(func(p: Vector3, n: Vector3, _c: Color) -> Color:   # golden crust, so it stands out from the beard
		return Pal.RUST.lerp(Pal.AMBER, smoothstep(-0.09, -0.02, p.y)).lerp(Pal.AMBER_LIGHT, smoothstep(0.03, 0.1, p.y + 0.06 * n.y)))


## A strand of silk trailing from the spinnerets, ending in a loose tuft.
func _draw_thread(k: MeshKit) -> void:
	k.tube([Vector3.ZERO, Vector3(0.015, -0.02, 0.12), Vector3(-0.03, -0.16, 0.26), Vector3(0.02, -0.33, 0.42), Vector3(0.09, -0.36, 0.56)], [0.013, 0.01, 0.01, 0.009, 0.006], {"col": Pal.SILK, "glow": 0.35, "seg": 5, "ring": 12})
	k.blob(Vector3(0.1, -0.362, 0.58), Vector3(0.028, 0.018, 0.036), {"col": Pal.SILK, "glow": 0.35, "seg": 7, "ring": 5})


# ---- Moving -----------------------------------------------------------------------------------
func pose(s: Dictionary, dt: float) -> void:
	time += dt
	var go := clampf(s.speed / 5.0, 0.0, 1.0)
	var dash: bool = s.get("dash", false)
	_dash = move_toward(_dash, 1.0 if dash else 0.0, dt * (16.0 if dash else 7.0))
	_win = move_toward(_win, 1.0 if s.get("win", false) else 0.0, dt * 2.4)
	if s.act > _act + 0.3:   # each new shot or bite kicks the springs once
		_kick[1] += 34.0 * float(look.get("punch", 1.0))
	_act = s.act
	_kick = spring(_kick[0], _kick[1], 0.0, 270.0, 17.0, dt)
	_kick[0] = minf(_kick[0], 1.5)
	_gaze = lerpf(_gaze, clampf(s.look, -0.75, 0.75), minf(1.0, dt * 10.0))
	var hurt: float = s.get("hurt", 0.0)
	_pose_body(s, go, hurt)
	_pose_head(s, go, hurt)
	_pose_gaster(s, go, hurt, dt)
	_pose_extras(s, go, dt)
	appear(s.spawn)
	_pose_legs(hurt)
	_fall(s.dead)
	(legs as AntLegs).frame = body.transform
	legs.update(dt)


func _pose_body(s: Dictionary, go: float, hurt: float) -> void:
	var stride: float = s.walk * 2.0
	var d := _ease(_dash)
	var w := _ease(_win)
	var breath := sin(time * 2.2)
	var cheer := absf(sin(time * 6.0)) * w
	var hit := hurt * hurt
	body.position = Vector3(0, look.stand + breath * 0.007 * (1.0 - go) + absf(sin(stride)) * 0.025 * go - 0.1 * d + 0.17 * w + 0.05 * cheer + 0.05 * hit, 0.09 * _kick[0] + 0.14 * hit + 0.06 * w)
	body.rotation = Vector3(-0.04 * go - 0.03 * d + 0.13 * _kick[0] + 0.36 * hit + 0.86 * w + 0.05 * cheer, 0.0, sin(stride) * 0.04 * go + clampf(s.turn * 0.025, -0.16, 0.16) + sin(time * 34.0) * 0.09 * hit + sin(time * 6.0) * 0.07 * w)
	body.scale = Vector3(1.0 - 0.07 * d + 0.07 * hit, 1.0 - 0.1 * d - 0.05 * hit, 1.0 + 0.15 * d - 0.07 * hit)


func _pose_head(s: Dictionary, go: float, hurt: float) -> void:
	var d := _ease(_dash)
	var w := _ease(_win)
	var kick: float = _kick[0]
	head.position = (look.neck as Vector3) + Vector3(0, -0.01 * kick, -0.07 * kick + 0.05 * hurt)
	head.rotation = Vector3(-0.1 - 0.34 * kick + 0.42 * hurt + 0.18 * d - 0.42 * w + sin(time * 1.7) * 0.03, _gaze + sin(time * 0.9) * 0.1 * (1.0 - go) * (1.0 - minf(1.0, absf(_gaze) * 4.0)) + sin(time * 3.0) * 0.16 * w, sin(time * 0.63) * 0.05 * (1.0 - go) + sin(time * 40.0) * 0.12 * hurt)
	var open := 0.1 + sin(time * 3.1) * 0.05 + 0.65 * maxf(kick, 0.0) + 0.5 * hurt + 0.25 * w - 0.08 * d
	if s.get("crumb", false) and crumb != null:
		open = 0.16 + sin(time * 3.1) * 0.02
	for i in 2:
		var side: float = feel[i][2]
		mand[i].rotation = Vector3(0, -side * open, 0)
		var t := time * 3.3 + i * 1.7
		var tap := maxf(0.0, sin(time * 1.1 + i * 2.4)) * (1.0 - go)   # one antenna at a time feels the ground
		var up := Vector3(0.62 + sin(t) * 0.07 - 0.2 * go - 0.2 * tap, -side * (0.62 + sin(t * 0.7) * 0.1), 0)
		var low := Vector3(-0.85 + sin(t + 0.8) * 0.12 - 0.25 * tap + 0.2 * go, side * 0.2, 0)
		up = up.lerp(Vector3(2.55, side * 0.3, 0), maxf(d, hurt * 0.55))   # past the vertical, so the yaw is mirrored
		low = low.lerp(Vector3(0.3, side * 0.1, 0), maxf(d, hurt * 0.6))
		up = up.lerp(Vector3(1.15 + sin(time * 9.0 + i * PI) * 0.4, -side * (0.7 + cos(time * 9.0 + i * PI) * 0.2), 0), w)
		low = low.lerp(Vector3(-0.35 + sin(time * 9.0 + i * PI + 1.0) * 0.4, side * 0.1, 0), w)
		feel[i][0].rotation = up
		feel[i][1].rotation = low


func _pose_gaster(s: Dictionary, go: float, hurt: float, dt: float) -> void:
	var stride: float = s.walk * 2.0
	var kick: float = _kick[0]
	var d := _ease(_dash)
	var w := _ease(_win)
	_sway = spring(_sway[0], _sway[1], clampf(-s.turn * 0.1, -0.5, 0.5) - sin(stride) * 0.07 * go, 120.0, 10.0, dt)
	_nod = spring(_nod[0], _nod[1], absf(sin(stride)) * 0.05 * go - 0.25 * hurt, 140.0, 11.0, dt)
	var tilt: float = look.abd_tilt
	match kind:
		"tisserande", "reine":  # these two work with the abdomen: it curls under to spin or to lay
			tilt -= 0.75 * kick
		"balle":  # the sting whips up as the whole body braces behind the heavy shot
			tilt += 0.22 * kick
		_:
			tilt -= 0.42 * kick
	gaster.rotation = Vector3(tilt * (1.0 - 0.7 * d) - 0.55 * w + _nod[0] + sin(time * 2.2 + 0.6) * 0.025, _sway[0] + sin(time * 6.0) * 0.12 * w, 0)
	var pump := kick * (0.35 if kind == "balle" else 1.0)
	var puff := 1.0 + sin(time * 2.2) * 0.014 + 0.17 * pump
	gaster.scale = Vector3(puff, puff, 1.0 - 0.24 * pump)


func _pose_extras(s: Dictionary, go: float, dt: float) -> void:
	var w := _ease(_win)
	if core != null:
		var beat := 1.0 + 0.09 * sin(time * 2.2) + (0.12 * sin(time * 9.0) * sin(time * 5.3) if kind == "feu" else 0.0) + 0.4 * maxf(_kick[0], 0.0)
		core.set_instance_shader_parameter("tint", Color(_tint.r * beat, _tint.g * beat, _tint.b * beat))
	if drop != null:  # leaves with the shot, then beads up again
		drop.scale = Vector3.ONE * clampf(1.0 - s.act * 1.4, 0.02, 1.0) * (1.0 + 0.08 * sin(time * 4.0))
	for i in wings.size():
		var side := -1.0 if i == 0 else 1.0
		var beat := sin(time * 46.0) * (0.5 * w + 0.12 * _dash + 0.05 * absf(_kick[0])) + sin(time * 1.6 + i) * 0.02
		wings[i].rotation = Vector3(0.1 - 1.0 * w + 0.03 * go * sin(s.walk * 2.0) + beat * 0.5, side * (0.13 + 0.7 * w - 0.05 * _dash), side * (0.12 + beat + 0.3 * w))
	if thread != null:
		_drag = spring(_drag[0], _drag[1], -_sway[0] * 1.6 + sin(time * 1.4) * 0.12, 40.0, 5.0, dt)
		thread.rotation = Vector3(0.22 * go + 0.3 * _dash - gaster.rotation.x, _drag[0], 0)
		thread.scale = Vector3(1, 1, 1.0 + 0.6 * maxf(_kick[0], 0.0))
	if crumb != null:
		crumb.visible = s.get("crumb", false)


func _pose_legs(hurt: float) -> void:
	var lg := legs as AntLegs
	var d := _ease(_dash)
	var w := _ease(_win)
	for i in 6:
		@warning_ignore("integer_division")
		var row := i / 2
		var side := -1.0 if i % 2 == 0 else 1.0
		var foot: Vector2 = look.feet[row]
		if d > 0.0:  # trailing flat behind, front pair tucked first
			lg.hold(i, Vector3(side * (foot.x * 0.5 + 0.04 * row), -0.13 + 0.02 * row, look.hips[row + 1] + 0.42 + 0.07 * row), d)
		elif w > 0.0 and row == 0:
			var t := time * 9.0 + (PI if side > 0 else 0.0)
			var up := Vector3(side * (0.74 + 0.1 * cos(t)), look.stand + 0.98 + 0.12 * sin(t), -0.2)   # wide of the head, to be seen from any side
			lg.hold(i, body.transform.affine_inverse() * up, w, -0.35)
		elif hurt > 0.0 and row == 0:
			lg.hold(i, Vector3(side * 0.42, 0.02, -0.4), hurt)
		else:
			lg.hold(i, Vector3.ZERO, 0.0)


## Death: a last start, a roll onto the back, legs folding one after the other, a final twitch.
func _fall(k: float) -> void:
	if k <= 0.0:
		return
	var start := sin(minf(1.0, k / 0.16) * PI) if k < 0.16 else 0.0
	var roll := _ease((k - 0.1) / 0.26)
	var bounce := absf(sin(clampf((k - 0.34) / 0.16, 0.0, 1.0) * PI)) * 0.05
	var twitch := sin(k * 90.0) * smoothstep(0.52, 0.55, k) * smoothstep(0.64, 0.58, k)
	var low: float = maxf(look.abd.y, look.head.y) + 0.03
	body.position.y = lerpf(body.position.y, low, roll) + sin(roll * PI) * 0.34 + 0.07 * start + bounce
	body.rotation = body.rotation.lerp(Vector3(-0.06, 0.25, PI * 0.93), roll) + Vector3(0.3 * start, 0, 0.03 * twitch)
	head.rotation = head.rotation.lerp(Vector3(0.38, 0.22, 0), roll)
	gaster.rotation = gaster.rotation.lerp(Vector3(0.1, -0.08, 0), roll)
	var lg := legs as AntLegs
	for i in 6:
		@warning_ignore("integer_division")
		var row := i / 2
		var side := -1.0 if i % 2 == 0 else 1.0
		var fold := _ease((k - 0.14 - 0.035 * float((i * 5) % 6)) / 0.34)
		var at := Vector3(side * (0.1 + 0.03 * twitch), -0.26 - 0.03 * twitch, look.hips[row + 1] + [-0.1, 0.0, 0.1][row])
		var splay := Vector3(side * 0.5, -0.32, look.hips[row + 1] * 2.2)
		lg.hold(i, splay.lerp(at, fold), _ease((k - 0.06) / 0.12))
	for i in 2:
		var limp := _ease((k - 0.3) / 0.35)
		feel[i][0].rotation = feel[i][0].rotation.lerp(Vector3(0.15, -feel[i][2] * 0.9, 0), limp)
		feel[i][1].rotation = feel[i][1].rotation.lerp(Vector3(-0.25, feel[i][2] * 0.6, 0), limp)
	var gone := 1.0 - _ease((k - 0.66) / 0.3)   # glass cannot dissolve: wings and drop shrink away instead
	for g in wings:
		g.scale = Vector3.ONE * maxf(gone, 0.01)
	if thread != null:   # the strand falls limp: turned back upright while the body lies on its back
		thread.rotation = thread.rotation.lerp(Vector3(-0.25, 0.3, -PI * 0.93), roll)
		thread.scale = Vector3(1.0, lerpf(1.0, 0.55, roll), 1.0)
