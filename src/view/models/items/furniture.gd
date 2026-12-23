extends RefCounted
## What the loot stands on or hides in: four stands, a price board with carved digits, a seed-pod
## chest. Measures are room tiles, the ground is y = 0, the front looks toward +Z.

const Bench := preload("res://src/view/models/items/bench.gd")
const MeshKit := preload("res://src/kit/mesh_kit.gd")
const Pal := preload("res://src/kit/pal.gd")

## Height of the top of each stand.
const TOP := {"root": 0.46, "thorn": 0.38, "stump": 0.4, "stone": 0.38}
## Pivot of the chest's lid.
const HINGE := Vector3(0, 0.27, -0.27)

## Strokes of the digits in a box one unit high; true = the stroke is a smooth curve.
const DIGITS := [
	[[true, Vector2(0.32, 1), Vector2(0.06, 0.8), Vector2(0.04, 0.3), Vector2(0.3, 0), Vector2(0.56, 0.2), Vector2(0.58, 0.72), Vector2(0.32, 1)]],
	[[false, Vector2(0.1, 0.76), Vector2(0.36, 1), Vector2(0.36, 0)]],
	[[true, Vector2(0.06, 0.78), Vector2(0.28, 1), Vector2(0.56, 0.8), Vector2(0.42, 0.42), Vector2(0.05, 0.02)], [false, Vector2(0.05, 0.02), Vector2(0.6, 0.02)]],
	[[true, Vector2(0.06, 0.9), Vector2(0.36, 1), Vector2(0.54, 0.77), Vector2(0.24, 0.55)], [true, Vector2(0.24, 0.55), Vector2(0.6, 0.36), Vector2(0.42, 0.02), Vector2(0.04, 0.1)]],
	[[false, Vector2(0.4, 1), Vector2(0.04, 0.32), Vector2(0.62, 0.32)], [false, Vector2(0.45, 0.62), Vector2(0.45, 0)]],
	[[false, Vector2(0.56, 1), Vector2(0.12, 1), Vector2(0.08, 0.58)], [true, Vector2(0.08, 0.58), Vector2(0.42, 0.62), Vector2(0.58, 0.32), Vector2(0.36, 0), Vector2(0.04, 0.1)]],
	[[true, Vector2(0.5, 0.98), Vector2(0.16, 0.72), Vector2(0.05, 0.3), Vector2(0.3, 0), Vector2(0.58, 0.26), Vector2(0.34, 0.54), Vector2(0.07, 0.36)]],
	[[false, Vector2(0.04, 1), Vector2(0.6, 1), Vector2(0.24, 0)]],
	[[true, Vector2(0.32, 0.54), Vector2(0.08, 0.76), Vector2(0.32, 1), Vector2(0.55, 0.76), Vector2(0.32, 0.54), Vector2(0.04, 0.26), Vector2(0.32, 0), Vector2(0.6, 0.26), Vector2(0.32, 0.54)]],
	[[true, Vector2(0.56, 0.62), Vector2(0.3, 0.46), Vector2(0.06, 0.74), Vector2(0.34, 1), Vector2(0.57, 0.7), Vector2(0.5, 0.3), Vector2(0.2, 0)]],
]


## A root crown in full flare carrying a gilded dish lined with moss: treasure and boss rooms.
static func root(b: Bench) -> void:
	var k := b.solid
	var grain := func(u: float, v: float, _p: Vector3) -> Color: return Pal.WHEAT_DARK.lerp(Pal.WHEAT, clampf(0.3 + 0.5 * v + 0.3 * sin(u * TAU * 3.0 + v * 5.0), 0.0, 1.0))
	for i in 6:
		var a := TAU * i / 6.0 + 0.26
		var far := 0.62 + 0.07 * sin(i * 2.6)
		var dir := func(da: float, r: float, y: float) -> Vector3: return Vector3(cos(a + da) * r, y, sin(a + da) * r)
		k.tube([dir.call(0.3 - 0.6 * (i % 2), far, 0.09), dir.call(0.1, far * 0.72, 0.13), dir.call(0.0, 0.27, 0.17), dir.call(0.0, 0.17, 0.32)], [0.025, 0.07, 0.1, 0.12], {"seg": 9, "ring": 14, "gloss": 0.25, "col": grain})
	k.lathe([Vector2(0.24, 0.1), Vector2(0.19, 0.22), Vector2(0.24, 0.35), Vector2(0.27, 0.38)], {"seg": 20, "ring": 8, "gloss": 0.25, "col": grain})
	var from := k.mark()
	k.lathe([Vector2(0.24, 0.34), Vector2(0.34, 0.385), Vector2(0.385, 0.42), Vector2(0.385, 0.455), Vector2(0.355, 0.475), Vector2(0.315, 0.46), Vector2(0.3, 0.43)], {"seg": 36, "ring": 14, "gloss": 1.0,
		"col": [Pal.AMBER_DARK, Pal.AMBER, Pal.GOLD, Pal.GOLD, Pal.AMBER_LIGHT, Pal.GOLD, Pal.AMBER_DARK]})
	k.lathe([Vector2(0.32, 0.42), Vector2(0.25, 0.45), Vector2(0.12, 0.462), Vector2(0, 0.465)], {"seg": 26, "ring": 9, "gloss": 0.05, "col": func(u: float, v: float, _p: Vector3) -> Color:
		return Pal.JADE_DARK.lerp(Pal.JADE, clampf(0.35 + 0.5 * v + 0.3 * sin(u * 80.0) * sin(v * 23.0), 0.0, 1.0))})
	b.tone(k, from)
	k.ground_ao(0.22, 0.55)
	for i in 6:
		var a := TAU * (i + 0.5) / 6.0 + 0.26
		k.blob(Vector3(cos(a) * 0.385, 0.43, sin(a) * 0.385), Vector3.ONE * 0.036, {"col": Pal.TEAL, "gloss": 1.0, "glow": 0.55, "seg": 8, "ring": 6})


## A cracked black altar in a cage of thorns: curse rooms.
static func thorn(b: Bench) -> void:
	var k := b.solid
	k.lathe([Vector2(0.38, -0.02), Vector2(0.36, 0.08), Vector2(0.27, 0.16), Vector2(0.25, 0.24), Vector2(0.31, 0.33), Vector2(0.31, 0.375), Vector2(0.26, 0.385), Vector2(0, 0.375)], {"seg": 7, "facet": false, "gloss": 0.5,
		"col": [Pal.EYE, Pal.INK, Pal.INK_LIGHT, Pal.INK, Pal.INK_LIGHT, Pal.SLATE_DARK, Pal.INK, Pal.EYE]})
	for i in 5:
		var a := TAU * i / 5.0 + 0.94
		var dir := func(da: float, r: float, y: float) -> Vector3: return Vector3(cos(a + da) * r, y, sin(a + da) * r)
		k.tube([dir.call(0.0, 0.34, -0.03), dir.call(0.1, 0.47, 0.15), dir.call(0.25, 0.44, 0.4), dir.call(0.4, 0.33, 0.6)], [0.085, 0.07, 0.045, 0.003], {"seg": 8, "ring": 14, "gloss": 0.85, "col": [Pal.INK, Pal.INK, Pal.RUST_DARK, Pal.BLOOD, Pal.RUST_LIGHT]})
		b.thorn(dir.call(0.12, 0.49, 0.2), dir.call(0.0, 1.0, 0.35), 0.13, 0.035, [Pal.INK, Pal.RUST_DARK, Pal.RUST_LIGHT], 0.8)
	b.tone(k)
	k.ground_ao(0.2, 0.5)
	for i in 7:  # embers in the cracks
		var a := TAU * (i + 0.5) / 7.0
		k.tube([Vector3(cos(a) * 0.1, 0.38, sin(a) * 0.1), Vector3(cos(a + 0.12) * 0.24, 0.39, sin(a + 0.12) * 0.24), Vector3(cos(a) * 0.295, 0.33, sin(a) * 0.295), Vector3(cos(a + 0.1) * 0.25, 0.22, sin(a + 0.1) * 0.25)], [0.006, 0.013, 0.013, 0.004], {"col": [Pal.BLOOD, Pal.FLAME, Pal.BLOOD], "glow": 1.0, "seg": 5})


## A slice of log with its rings showing: the merchant's stands.
static func stump(b: Bench) -> void:
	var k := b.solid
	k.lathe([Vector2(0.42, -0.02), Vector2(0.37, 0.07), Vector2(0.345, 0.2), Vector2(0.355, 0.35), Vector2(0.345, 0.39), Vector2(0.325, 0.4)], {"seg": 48, "ring": 10, "gloss": 0.15,
		"deform": func(p: Vector3, u: float, v: float) -> Vector3:
			var f := 1.0 + (0.035 * sin(u * TAU * 12.0) + 0.02 * sin(u * TAU * 5.0 + v * 4.0)) * smoothstep(1.0, 0.75, v)
			return Vector3(p.x * f, p.y, p.z * f),
		"col": func(u: float, v: float, _p: Vector3) -> Color: return Pal.SHELL_DARK.lerp(Pal.SHELL_LIGHT, clampf(0.45 + 0.45 * sin(u * TAU * 12.0) + 0.25 * v, 0.0, 1.0)).lerp(Pal.WHEAT, smoothstep(0.85, 1.0, v))})
	var face := []
	for i in 12:
		face.append(Vector2(0.33 * (1.0 - i / 11.0), 0.4 + 0.008 * sin(i / 11.0 * PI)))
	k.lathe(face, {"seg": 30, "gloss": 0.1, "col": func(_u: float, v: float, _p: Vector3) -> Color:
		return (Pal.WHEAT_DARK if roundi(v * 11.0) % 2 == 0 else Pal.CREAM).lerp(Pal.WHEAT, 0.42)})
	b.tone(k)
	k.ground_ao(0.2, 0.6)


## Two river stones and moss: rewards found anywhere else.
static func stone(b: Bench) -> void:
	var k := b.solid
	for q: Array in [[Vector3(0, 0.09, 0), Vector3(0.42, 0.15, 0.38), 0.0], [Vector3(0.02, 0.28, 0.0), Vector3(0.33, 0.115, 0.31), 1.7]]:
		k.push_at(q[0], Vector3(0.0, q[2], 0.03))
		k.blob(Vector3.ZERO, Vector3.ONE, {"seg": 18, "ring": 14, "gloss": 0.35, "planar": true, "uv": Vector2(1.4, 1.4), "deform": func(p: Vector3, _u: float, _v: float) -> Vector3:
				var y := signf(p.y) * pow(absf(p.y), 0.6)
				return Vector3(p.x * (1.0 + 0.06 * sin(p.z * 3.0 + q[2])), y, p.z * (1.0 + 0.05 * sin(p.x * 4.0))) * q[1],
			"col": func(_u: float, _v: float, p: Vector3) -> Color:
				var c := Pal.SLATE_DARK.lerp(Pal.SLATE, smoothstep(-0.1, 0.08, p.y)).lerp(Pal.CREAM, 0.25 * smoothstep(0.05, 0.12, p.y))
				return c.lerp(Pal.JADE, 0.85 * smoothstep(0.12, 0.3, -p.x * 0.8 + p.z * 0.25 + 0.05 * sin(p.z * 30.0)) * smoothstep(-0.02, 0.06, p.y))})
		k.pop()
	b.leaf(k, Bench.at(Vector3(0.3, 0.12, 0.2), Vector3(0.6, 0.9, 0.0)), 0.19, 0.09, [Pal.JADE_DARK, Pal.JADE, Pal.JADE_LIGHT], {"curl": 0.5})
	b.leaf(k, Bench.at(Vector3(0.31, 0.12, 0.17), Vector3(0.6, 1.9, 0.0)), 0.15, 0.08, [Pal.JADE_DARK, Pal.JADE, Pal.JADE_LIGHT], {"curl": 0.5})
	b.tone(k)
	k.ground_ao(0.2, 0.6)


## A bark board on a stake, leaning back to be read from above. Its face centre is the origin.
static func board(b: Bench) -> void:
	var k := b.solid
	k.tube([Vector3(0, -0.02, -0.03), Vector3(0.01, -0.3, -0.05)], [0.03, 0.026], {"col": [Pal.WHEAT, Pal.WHEAT_DARK], "seg": 7})
	var edge := PackedVector2Array()
	for i in 22:
		var a := TAU * i / 22.0
		var q := Vector2(signf(cos(a)) * pow(absf(cos(a)), 0.45) * 0.27, signf(sin(a)) * pow(absf(sin(a)), 0.45) * 0.15)
		edge.append(q * (1.0 + 0.045 * sin(i * 2.7)))
	k.slab(edge, 0.055, {"bevel": 0.014, "gloss": 0.2, "facet": false, "col": func(_u: float, v: float, p: Vector3) -> Color: return Pal.SHELL_DARK.lerp(Pal.SHELL, 0.55 + 0.35 * sin(p.y * 60.0 + p.x * 6.0)) if v < 0.2 else Pal.WHEAT})
	b.tone(k)


## [param price] in rounded gold strokes beside a crumb, centred on the board.
static func price(b: Bench, value: int) -> void:
	var text := str(value)
	var high := 0.165
	var wide := 0.1 + text.length() * high * 0.8
	var x := -wide * 0.5
	b.crumb(Vector3(x + 0.03, 0.0, 0.05), 0.068, 3)
	x += 0.115
	for c in text:
		_digit(b, int(c), Vector3(x, -high * 0.5, 0.045), high)
		x += high * 0.8


static func _digit(b: Bench, n: int, at: Vector3, high: float) -> void:
	for stroke: Array in DIGITS[n]:
		var path := []
		for q: Vector2 in stroke.slice(1):
			path.append(at + Vector3(q.x, q.y, 0) * high)
		b.solid.tube(path, 0.0165, {"smooth": stroke[0], "col": Pal.AMBER_LIGHT, "gloss": 0.6, "glow": 0.6, "seg": 7})


## A red cross of two twigs: sold.
static func sold(b: Bench) -> void:
	for s in [-1.0, 1.0]:
		b.solid.tube([Vector3(-s * 0.1, -0.075, 0.045), Vector3(0.005 * s, 0.0, 0.055), Vector3(s * 0.1, 0.075, 0.045)], [0.022, 0.028, 0.02], {"col": [Pal.RUST_DARK, Pal.BLOOD, Pal.RUST], "gloss": 0.5, "glow": 0.25, "seg": 7})


## Half of the seed pod: a ribbed bowl with a pale lip, a matt lining and golden straps. The lid is
## the same bowl upside down.
static func _pod(b: Bench, deep: float, lining: Array) -> void:
	var k := b.solid
	k.lathe([Vector2(0, -deep), Vector2(0.16, -deep * 0.94), Vector2(0.26, -deep * 0.68), Vector2(0.31, -deep * 0.3), Vector2(0.325, -0.015), Vector2(0.31, 0.005), Vector2(0.265, 0.0)], {"seg": 36, "ring": 12, "gloss": 0.6,
		"deform": func(p: Vector3, u: float, v: float) -> Vector3:
			var rib := 1.0 + 0.04 * cos(u * TAU * 9.0) * smoothstep(0.0, 0.3, v) * smoothstep(0.85, 0.6, v)
			return Vector3(p.x * rib * 1.42, p.y, p.z * rib),
		"col": func(u: float, v: float, _p: Vector3) -> Color:
			return Pal.CREAM if v > 0.74 else Pal.RUST_DARK.lerp(Pal.WHEAT_DARK.lerp(Pal.RUST, 0.5), 0.5 + 0.5 * cos(u * TAU * 9.0)).lerp(Pal.WHEAT, 0.3 * v)})
	k.lathe([Vector2(0.27, 0.0), Vector2(0.24, -deep * 0.35), Vector2(0.14, -deep * 0.72), Vector2(0, -deep * 0.8)], {"seg": 24, "ring": 8, "col": lining, "deform": func(p: Vector3, _u: float, _v: float) -> Vector3: return Vector3(p.x * 1.42, p.y, p.z)})
	for x in [-0.22, 0.22]:  # gold straps
		var path := []
		for i in 9:
			var a := lerpf(-PI * 0.5, PI * 0.5, i / 8.0)
			path.append(Vector3(x, -cos(a) * deep * 0.93 - 0.01, sin(a) * 0.3))
		k.tube(path, 0.034, {"col": Pal.GOLD, "gloss": 1.0, "seg": 7, "flat": 0.6, "ring": 18})


## The lower half of the chest, standing on three knobs of root.
static func chest_body(b: Bench) -> void:
	var k := b.solid
	k.push_at(Vector3(0, 0.27, 0))
	_pod(b, 0.25, [Pal.AMBER_DARK, Pal.SHELL_DARK, Pal.EYE])
	k.pop()
	for q: Vector2 in [Vector2(-0.27, 0.16), Vector2(0.27, 0.16), Vector2(-0.24, -0.17), Vector2(0.24, -0.17)]:
		k.blob(Vector3(q.x, 0.035, q.y), Vector3(0.08, 0.065, 0.07), {"col": [Pal.WHEAT_DARK, Pal.SHELL_DARK], "gloss": 0.4, "seg": 9, "ring": 6})
	b.tone(k)
	k.ground_ao(0.2, 0.55)


## The lid, with its clasp; origin on the hinge.
static func chest_lid(b: Bench) -> void:
	var k := b.solid
	k.push(Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, 0.012, 0.27)))
	_pod(b, 0.24, [Pal.AMBER, Pal.AMBER_DARK, Pal.AMBER_DARK])
	k.pop()
	k.blob(Vector3(0, 0.02, 0.6), Vector3(0.085, 0.1, 0.045), {"col": [Pal.AMBER_LIGHT, Pal.GOLD, Pal.AMBER], "gloss": 1.0, "seg": 14, "ring": 9})
	b.tone(k)
	k.blob(Vector3(0, 0.035, 0.638), Vector3(0.024, 0.024, 0.014), {"col": Pal.EYE, "seg": 9, "ring": 6})
	k.tube([Vector3(0, 0.03, 0.642), Vector3(0, -0.025, 0.636)], [0.013, 0.02], {"col": Pal.EYE, "seg": 6})
