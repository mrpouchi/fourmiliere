extends RefCounted
## Things found in the grass above the nest: seeds, sugar, shells, amber, bark, and rare gold.

const Bench := preload("res://src/view/models/items/bench.gd")
const MeshKit := preload("res://src/kit/mesh_kit.gd")
const Pal := preload("res://src/kit/pal.gd")
const IDS: Array[String] = ["sucre", "graine", "oeil", "trefle", "aiguillon", "ecorce", "ambre", "spores", "pollen", "cocon", "mue", "scarabee_or", "tempete", "cle_or"]


## Sucre de canne: two crossed lengths of cane with sugar crystals on their cut ends.
static func make_sucre(b: Bench) -> void:
	var k := b.solid
	for s in [-1.0, 1.0]:
		k.push(Bench.at(Vector3(0, -0.02, -s * 0.075), Vector3(0, 0, -s * 0.62)))
		k.lathe([Vector2(0.075, -0.4), Vector2(0.09, -0.39), Vector2(0.082, -0.22), Vector2(0.105, -0.18), Vector2(0.105, -0.15), Vector2(0.082, -0.11), Vector2(0.08, 0.06), Vector2(0.105, 0.1), Vector2(0.105, 0.13), Vector2(0.082, 0.17), Vector2(0.086, 0.37), Vector2(0.078, 0.385), Vector2(0, 0.375)],
			{"seg": 12, "gloss": 0.7, "col": func(_u: float, v: float, _p: Vector3) -> Color:
				if v > 0.9 or v < 0.05:
					return Pal.SILK
				var joint := smoothstep(0.075, 0.0, minf(absf(v - 0.29), absf(v - 0.625)))
				return Pal.ACID_DEEP.lerp(Pal.JADE_LIGHT, 0.4 + 0.3 * sin(v * 9.4)).lerp(Pal.WORM_DARK, joint)})
		k.pop()
	b.tone(k)
	for q: Array in [[Vector3(0.25, 0.32, -0.05), 0.085, 0.3], [Vector3(0.16, 0.36, -0.03), 0.055, 1.1], [Vector3(-0.25, 0.32, 0.09), 0.08, 0.7], [Vector3(-0.31, 0.24, 0.11), 0.05, 0.2], [Vector3(0.02, -0.03, 0.2), 0.07, 0.5], [Vector3(-0.07, -0.08, 0.19), 0.045, 1.4]]:
		k.push_at(q[0], Vector3(q[2], q[2] * 2.0, 0.5))
		k.box(Vector3.ZERO, Vector3.ONE * q[1] * 1.7, {"bevel": q[1] * 0.28, "gloss": 0.9, "glow": 0.35, "col": Color.WHITE.lerp(Pal.CREAM, 0.35)})
		k.pop()
	b.turn = -0.15


## Trèfle: four heart-shaped leaves on a crooked stem.
static func make_trefle(b: Bench) -> void:
	var k := b.solid
	k.tube([Vector3(0, 0.02, -0.02), Vector3(0.03, -0.16, 0.0), Vector3(0.0, -0.3, 0.02), Vector3(-0.1, -0.4, 0.04)], [0.03, 0.026, 0.028, 0.034], {"col": [Pal.JADE_LIGHT, Pal.JADE, Pal.JADE_DARK], "gloss": 0.4, "seg": 8})
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0 + 0.1
		k.push(Bench.at(Vector3(0, 0.05, 0), Vector3(0, 0, a)) * Bench.at(Vector3(0, 0.185, 0.02), Vector3(0.28, 0, 0)))
		k.surface(func(u: float, v: float) -> Vector3:
			var q := Bench.heart_point(-u * TAU, 0.185)
			var r := sin(v * PI)
			var x := q.x * r * 1.04
			return Vector3(x, q.y * r, cos(v * PI) * 0.028 + 0.22 * absf(x)), 22, 10,
			{"gloss": 0.35, "glow": 0.25, "col": func(_u: float, v: float, p: Vector3) -> Color:
				var arc := absf(Vector2(p.x, p.y + 0.16).length() - 0.17)
				return Pal.JADE.lerp(Pal.ACID_DEEP, 0.7 * smoothstep(0.02, 0.18, absf(p.x))).lerp(Pal.FERN_LIGHT, 0.95 * smoothstep(0.045, 0.012, arc) + 0.4 * smoothstep(0.02, 0.0, absf(p.x))) if v < 0.5 else Pal.JADE_DARK})
		k.pop()
	b.tone(k)
	k.blob(Vector3(0, 0.05, 0.035), Vector3(0.04, 0.04, 0.03), {"col": Pal.ACID_HOT, "gloss": 0.5, "seg": 10, "ring": 6})
	b.drop(Vector3(0.13, 0.2, 0.09), 0.035, Vector3.UP, 0.5, [Pal.COBALT_LIGHT, Color.WHITE, Color.WHITE], 0.5)
	b.lean = 0.45
	b.turn = 0.0


## Aiguillon: the banded tip of a wasp and its long sting.
static func make_aiguillon(b: Bench) -> void:
	var k := b.solid
	k.push(Bench.at(Vector3(-0.09, 0.1, 0), Vector3(0, 0, -2.36)))
	k.lathe([Vector2(0.0, -0.25), Vector2(0.17, -0.22), Vector2(0.22, -0.09), Vector2(0.2, 0.05), Vector2(0.13, 0.18), Vector2(0.05, 0.26)], {"seg": 18, "ring": 26, "gloss": 0.95,
		"deform": func(p: Vector3, _u: float, v: float) -> Vector3:
			var e := fposmod(v * 4.0, 1.0)
			var f := 0.97 + 0.07 * e - 0.05 * smoothstep(0.9, 1.0, e)
			return Vector3(p.x * f, p.y, p.z * f),
		"col": func(u: float, v: float, _p: Vector3) -> Color:
			var e := fposmod(v * 4.0 + 0.09 * absf(sin(u * TAU * 3.0)), 1.0)
			return Pal.WASP_DARK.lerp(Pal.WASP, smoothstep(0.36, 0.46, e)).lerp(Pal.AMBER_LIGHT, 0.4 * smoothstep(0.7, 1.0, e))})
	k.tube([Vector3(0, 0.2, 0), Vector3(0.0, 0.4, 0.01), Vector3(0.05, 0.66, 0.0)], [0.06, 0.05, 0.034, 0.003], {"col": [Pal.WASP_DARK, Pal.SHELL_DARK, Pal.SHELL_LIGHT, Pal.BONE], "gloss": 1.0, "seg": 9, "ring": 12})
	for s in [-1.0, 1.0]:
		b.thorn(Vector3(s * 0.05, 0.22, 0), Vector3(s * 0.55, 1, 0), 0.14, 0.035, [Pal.WASP_DARK, Pal.SHELL_LIGHT], 0.8)
	b.tone(k)
	k.pop()
	b.drop(Vector3(0.36, -0.39, 0.0), 0.055, Vector3(-0.1, 1, 0), 0.9, [Pal.VENOM_DARK, Pal.VENOM, Color.WHITE], 0.5)
	b.turn = 0.1


## Larme d'ambre: a tear of clear amber with a gnat caught in it.
static func make_ambre(b: Bench) -> void:
	var tear := [Vector2(0, -0.4), Vector2(0.17, -0.375), Vector2(0.275, -0.25), Vector2(0.285, -0.1), Vector2(0.2, 0.09), Vector2(0.09, 0.26), Vector2(0.03, 0.38), Vector2(0, 0.42)]
	b.solid.push_at(Vector3(0, 0, -0.03), Vector3.ZERO, Vector3(0.97, 0.97, 0.55))
	b.solid.lathe(tear, {"seg": 18, "ring": 18, "gloss": 0.3, "glow": 0.6, "col": func(_u: float, _v: float, p: Vector3) -> Color:
		return Pal.AMBER.lerp(Pal.AMBER_LIGHT, smoothstep(0.24, 0.0, Vector2(p.x, p.y + 0.12).length())).lerp(Pal.AMBER_DARK, smoothstep(0.16, 0.4, Vector2(p.x * 1.3, p.y + 0.1).length()) * 0.75)})
	b.solid.pop()
	b.glass.lathe(tear, {"seg": 20, "ring": 18, "gloss": 1.0, "glow": 0.3, "col": func(_u: float, _v: float, p: Vector3) -> Color: return Color(Pal.AMBER, 0.12 + 0.6 * smoothstep(0.17, 0.29, Vector2(p.x, p.z).length()))})
	var k := b.solid
	k.push_at(Vector3(0.015, -0.13, 0.15), Vector3(0, 0, 0.55))
	k.blob(Vector3(0, -0.055, 0), Vector3(0.033, 0.08, 0.03), {"col": Pal.SHELL_DARK, "gloss": 0.4, "seg": 8, "ring": 7})
	k.blob(Vector3(0, 0.045, 0.005), Vector3(0.042, 0.042, 0.035), {"col": Pal.SHELL_DARK, "gloss": 0.4, "seg": 8, "ring": 6})
	k.blob(Vector3(0, 0.1, 0.005), Vector3(0.03, 0.026, 0.026), {"col": Pal.SHELL_DARK, "gloss": 0.4, "seg": 8, "ring": 6})
	for s in [-1.0, 1.0]:
		b.leaf(k, Bench.at(Vector3(s * 0.02, 0.05, 0.02), Vector3(0, 0, -s * 2.0)), 0.16, 0.06, [Pal.AMBER_DARK, Pal.SHELL_LIGHT, Pal.SHELL_DARK], {"thick": 0.006})
		for i in 3:
			k.tube([Vector3(s * 0.02, 0.04 - i * 0.02, 0), Vector3(s * 0.085, 0.09 - i * 0.055, 0), Vector3(s * 0.11, 0.04 - i * 0.075, 0)], [0.009, 0.007, 0.005], {"col": Pal.SHELL_DARK, "seg": 4, "ring": 4})
	k.pop()
	for q: Array in [[Vector3(-0.12, 0.02, 0.13), 0.018], [Vector3(0.1, 0.1, 0.1), 0.014], [Vector3(-0.07, -0.27, 0.15), 0.016]]:
		k.blob(q[0], Vector3.ONE * q[1], {"col": Color.WHITE, "glow": 0.9, "seg": 6, "ring": 5})
	b.lean = 0.2
	b.turn = 0.0


## Spores: a spotted violet cap puffing out its dust.
static func make_spores(b: Bench) -> void:
	var k := b.solid
	for q: Array in [[Vector3(-0.05, -0.4, 0), 1.0, 0.1], [Vector3(0.2, -0.4, 0.09), 0.55, -0.35]]:
		k.push(Bench.at(q[0], Vector3(0.1, 0, q[2]), Vector3.ONE * q[1]))
		k.tube([Vector3(0, 0, 0), Vector3(0.01, 0.14, 0), Vector3(0, 0.3, 0)], [0.1, 0.07, 0.065], {"col": [Pal.CREAM_DARK, Pal.SILK, Pal.CREAM], "gloss": 0.2, "seg": 12})
		k.lathe([Vector2(0.05, 0.27), Vector2(0.24, 0.235), Vector2(0.31, 0.25), Vector2(0.315, 0.31), Vector2(0.25, 0.43), Vector2(0.14, 0.505), Vector2(0, 0.53)], {"seg": 20, "ring": 14, "gloss": 0.8,
			"col": func(_u: float, v: float, _p: Vector3) -> Color: return Pal.SILK.lerp(Pal.CREAM_DARK, smoothstep(0.0, 0.25, v)) if v < 0.27 else Pal.VENOM_DARK.lerp(Pal.VENOM, 0.35 + 0.55 * v)})
		for i in 7:
			var a := TAU * i / 6.0 + 0.5
			var up := 0.0 if i == 6 else 1.0
			var d := Vector3(cos(a) * 0.72 * up, 0.62 + 0.38 * (1.0 - up), sin(a) * 0.72 * up).normalized()
			k.push(Bench.aim(Vector3(0, 0.25, 0) + d * Vector3(0.318, 0.283, 0.318), d))
			k.blob(Vector3.ZERO, Vector3(0.052, 0.018, 0.052), {"col": Pal.SILK, "gloss": 0.4, "seg": 9, "ring": 6})
			k.pop()
		k.pop()
	b.tone(k)
	for q: Array in [[Vector3(-0.27, 0.23, 0.03), 0.045], [Vector3(-0.13, 0.34, 0.0), 0.06], [Vector3(0.08, 0.3, 0.05), 0.042], [Vector3(0.23, 0.2, 0.0), 0.05], [Vector3(0.02, 0.43, -0.02), 0.036], [Vector3(0.22, 0.37, 0.0), 0.03]]:
		k.blob(q[0], Vector3.ONE * q[1], {"col": [Pal.VENOM, Pal.VENOM.lerp(Color.WHITE, 0.6), Pal.VENOM], "gloss": 0.6, "glow": 0.65, "seg": 10, "ring": 8})
	b.turn = -0.1


## Pollen doré: a white flower with a heaped golden heart.
static func make_pollen(b: Bench) -> void:
	var k := b.solid
	for row in 2:
		for i in 8:
			var a := TAU * (i + 0.5 * row) / 8.0
			b.leaf(k, Bench.at(Vector3(0, 0, -0.03 * row), Vector3(0, 0, a)) * Bench.at(Vector3(0, 0.1, 0), Vector3(0.22 - 0.14 * row, 0, 0)), 0.3, 0.155, [Pal.WORM, Color.WHITE, Pal.SILK], {"tip": 0.0, "fold": 0.18, "curl": 0.1, "gloss": 0.35, "glow": 0.32, "thick": 0.016})
	b.tone(k, 0, 0.84)
	k.blob(Vector3(0, 0, 0.05), Vector3(0.16, 0.16, 0.12), {"col": [Pal.GOLD, Pal.AMBER, Pal.AMBER_DARK], "gloss": 0.5, "glow": 0.3, "seg": 16, "ring": 10})
	for i in 30:
		var z := 1.0 - 0.8 * (i + 0.5) / 30.0
		var a := i * 2.39996
		var r := sqrt(1.0 - z * z)
		k.blob(Vector3(cos(a) * r * 0.16, sin(a) * r * 0.16, 0.05 + z * 0.13), Vector3.ONE * 0.029, {"col": Pal.GOLD.lerp(Pal.AMBER_LIGHT, 0.5 + 0.5 * sin(i * 1.7)), "gloss": 0.7, "glow": 0.35, "seg": 7, "ring": 5})
	for q: Array in [[Vector3(0.2, 0.17, 0.2), 0.036], [Vector3(-0.17, 0.27, 0.18), 0.028], [Vector3(0.03, -0.24, 0.2), 0.032]]:
		k.blob(q[0], Vector3.ONE * q[1], {"col": Pal.AMBER_LIGHT, "gloss": 0.8, "glow": 0.5, "seg": 8, "ring": 6})
	b.lean = 0.5
	b.turn = -0.1


## Cocon: a silk cocoon wound on a twig.
static func make_cocon(b: Bench) -> void:
	var k := b.solid
	k.tube([Vector3(-0.42, 0.3, -0.06), Vector3(-0.1, 0.33, -0.03), Vector3(0.2, 0.28, -0.03), Vector3(0.42, 0.36, -0.06)], [0.045, 0.036, 0.04, 0.026], {"col": [Pal.WHEAT_DARK, Pal.WHEAT, Pal.WHEAT_DARK], "gloss": 0.2, "seg": 8})
	b.leaf(k, Bench.at(Vector3(0.3, 0.31, -0.03), Vector3(0.2, 0, -0.5)), 0.2, 0.11, [Pal.JADE_DARK, Pal.JADE, Pal.JADE_LIGHT], {"curl": 0.2})
	k.push_at(Vector3(0, -0.06, 0.01), Vector3(0, 0, 0.13))
	k.lathe([Vector2(0, -0.35), Vector2(0.11, -0.32), Vector2(0.195, -0.18), Vector2(0.205, 0.02), Vector2(0.15, 0.2), Vector2(0.07, 0.31), Vector2(0.05, 0.38)], {"seg": 22, "ring": 34, "gloss": 0.45, "glow": 0.12,
		"deform": func(p: Vector3, u: float, v: float) -> Vector3:
			var f := 1.0 + 0.04 * sin(v * 62.0 + sin(u * TAU) * 3.0)
			return Vector3(p.x * f, p.y, p.z * f),
		"col": func(u: float, v: float, _p: Vector3) -> Color: return Pal.CREAM.lerp(Pal.WORM_DARK, 0.18).lerp(Color.WHITE, 0.6 + 0.4 * sin(v * 62.0 + sin(u * TAU) * 3.0))})
	for i in 4:
		b.ring(k, Bench.at(Vector3(0, -0.2 + i * 0.12, 0), Vector3(0.35 * (-1 if i % 2 == 0 else 1), 0, 0.3 * (1 if i < 2 else -1))), [0.185, 0.218, 0.205, 0.158][i], 0.013, {"col": Color.WHITE, "gloss": 0.4, "steps": 22, "around": 5})
	k.pop()
	b.ring(k, Bench.at(Vector3(-0.045, 0.31, -0.03), Vector3(0, 0, PI / 2)), 0.052, 0.03, {"col": Pal.SILK, "tall": 1.8, "steps": 12, "around": 6})
	b.tone(k, 0, 0.6)
	b.turn = -0.15


## Mue: an empty skin, split down the back, still holding its pose.
static func make_mue(b: Bench) -> void:
	var g := b.glass
	var husk := func(c: Vector3, r: Vector3, bands: float, a: float) -> void:
		g.blob(c, r, {"seg": 16, "ring": 18, "gloss": 0.8, "glow": 0.25, "col": func(u: float, v: float, _p: Vector3) -> Color:
			var e := fposmod(v * bands, 1.0)
			var top := smoothstep(0.13, 0.05, absf(fposmod(u + 0.5, 1.0) - 0.5))
			return Color(Pal.AMBER.lerp(Pal.AMBER_LIGHT, 0.4 + 0.6 * smoothstep(0.75, 1.0, e)), (a + 0.35 * smoothstep(0.75, 1.0, e)) * (1.0 - 0.85 * top))})
	var pose := Bench.at(Vector3(0, 0.02, 0), Vector3(0.25, 0.75, 0))
	g.push(pose)
	b.solid.push(pose)
	husk.call(Vector3(0, 0.02, -0.24), Vector3(0.18, 0.17, 0.25), 5.0, 0.42)
	husk.call(Vector3(0, 0.0, 0.08), Vector3(0.13, 0.13, 0.16), 2.0, 0.45)
	husk.call(Vector3(0, 0.03, 0.3), Vector3(0.165, 0.14, 0.15), 1.0, 0.5)
	var k := b.solid
	for s in [-1.0, 1.0]:  # the dry lips of the split, and the hollow eyes
		k.tube([Vector3(s * 0.02, 0.15, 0.36), Vector3(s * 0.075, 0.165, 0.1), Vector3(s * 0.09, 0.2, -0.15), Vector3(s * 0.02, 0.17, -0.42)], [0.008, 0.02, 0.022, 0.006], {"col": [Pal.CREAM, Pal.AMBER_LIGHT, Pal.CREAM], "gloss": 0.7, "glow": 0.2, "seg": 6, "ring": 14})
		b.ring(k, Bench.aim(Vector3(s * 0.1, 0.06, 0.41), Vector3(s * 0.7, 0.2, 1)), 0.042, 0.012, {"col": Pal.CREAM, "gloss": 0.6, "glow": 0.2, "steps": 12, "around": 5})
		k.tube([Vector3(s * 0.06, 0.13, 0.38), Vector3(s * 0.12, 0.24, 0.45), Vector3(s * 0.2, 0.22, 0.54)], [0.012, 0.01, 0.013], {"col": Pal.AMBER, "gloss": 0.7, "glow": 0.15, "seg": 5})
		for i in 3:
			var z: float = [0.17, 0.05, -0.05][i]
			k.tube([Vector3(s * 0.1, -0.05, z), Vector3(s * 0.26, 0.04, z + 0.06 - i * 0.06), Vector3(s * 0.33, -0.21, z + 0.1 - i * 0.1)], [0.022, 0.018, 0.009], {"col": [Pal.AMBER, Pal.AMBER_LIGHT, Pal.AMBER_DARK], "gloss": 0.7, "glow": 0.15, "seg": 6})
	k.pop()
	g.pop()
	b.lean = 0.35
	b.turn = 0.0


## Scarabée d'or: a jewel beetle of solid gold.
static func make_scarabee_or(b: Bench) -> void:
	var k := b.solid
	k.blob(Vector3(0, -0.1, 0), Vector3(0.27, 0.29, 0.17), {"seg": 26, "ring": 14, "gloss": 1.0, "glow": 0.1, "col": func(_u: float, _v: float, p: Vector3) -> Color:
			var groove := exp(-absf(p.x) * 60.0) + 0.5 * exp(-absf(absf(p.x) - 0.1) * 70.0) + 0.5 * exp(-absf(absf(p.x) - 0.185) * 70.0)
			return Pal.AMBER.lerp(Pal.GOLD, smoothstep(-0.36, 0.0, p.y)).lerp(Pal.AMBER_LIGHT, 0.5 * smoothstep(-0.05, 0.15, p.y)).lerp(Pal.AMBER_DARK, minf(1.0, groove))})
	k.blob(Vector3(0, 0.17, 0.0), Vector3(0.215, 0.105, 0.14), {"col": func(_u: float, _v: float, p: Vector3) -> Color: return Pal.AMBER.lerp(Pal.AMBER_LIGHT, smoothstep(0.1, 0.24, p.y)), "gloss": 1.0, "seg": 18, "ring": 10})
	k.blob(Vector3(0, 0.285, 0.0), Vector3(0.125, 0.085, 0.1), {"col": Pal.AMBER, "gloss": 1.0, "seg": 14, "ring": 9})
	for s in [-1.0, 1.0]:
		b.thorn(Vector3(s * 0.05, 0.33, 0.02), Vector3(s * 0.35, 1, 0.1), 0.11, 0.035, [Pal.AMBER, Pal.AMBER_LIGHT], 1.0)
		for i in 3:
			var y: float = [0.15, -0.04, -0.2][i]
			var up: float = [0.09, 0.0, -0.09][i]
			k.tube([Vector3(s * 0.18, y, 0), Vector3(s * 0.31, y + up * 0.7, 0.03), Vector3(s * 0.36, y + up * 1.9 - 0.03, -0.02)], [0.038, 0.034, 0.016], {"col": [Pal.AMBER_DARK, Pal.GOLD, Pal.AMBER], "gloss": 1.0, "seg": 7})
	b.tone(k, 0, 0.62)
	for s in [-1.0, 1.0]:
		b.eye(Vector3(s * 0.095, 0.3, 0.065), 0.036, Vector3(s, 0.1, 0.9), Pal.HEART_DARK)
	k.blob(Vector3(0, 0.17, 0.13), Vector3(0.05, 0.045, 0.03), {"col": Pal.TEAL, "gloss": 1.0, "glow": 0.4, "seg": 12, "ring": 8})
	b.lean = 0.5
	b.turn = -0.25


## Tempête acide: a star anise, an acid bead ready in each of its eight pods.
static func make_tempete(b: Bench) -> void:
	var k := b.solid
	for i in 8:
		k.push(Bench.at(Vector3.ZERO, Vector3(0, 0, TAU * i / 8.0)))
		k.surface(func(u: float, v: float) -> Vector3:
			var t := u * TAU
			var w := pow(sin(PI * pow(v, 0.62)), 0.8) * 0.088 if v > 0.0 and v < 1.0 else 0.0
			var open := smoothstep(0.55, 1.0, cos(t)) * smoothstep(0.15, 0.35, v) * smoothstep(1.0, 0.75, v)
			return Vector3(-sin(t) * w, 0.05 + v * 0.36, cos(t) * w * 0.95 - open * w * 1.25 + 0.05 * v), 14, 10,
			{"gloss": 0.55, "col": func(u: float, v: float, _p: Vector3) -> Color:
				var inside := smoothstep(0.55, 0.9, cos(u * TAU))
				return Pal.SHELL.lerp(Pal.RUST, 0.45).lerp(Pal.WHEAT, 0.65 * smoothstep(0.3, 0.6, cos(u * TAU)) + 0.2 * v).lerp(Pal.SHELL_DARK, inside)})
		k.pop()
	k.blob(Vector3(0, 0, 0.03), Vector3(0.075, 0.075, 0.06), {"col": [Pal.WHEAT, Pal.WHEAT_DARK], "gloss": 0.5, "seg": 10, "ring": 7})
	b.tone(k)
	for i in 8:
		k.push(Bench.at(Vector3.ZERO, Vector3(0, 0, TAU * i / 8.0)) * Bench.at(Vector3(0, 0.215, 0.055)))
		k.blob(Vector3.ZERO, Vector3(0.056, 0.082, 0.055), {"col": [Pal.ACID_HOT, Pal.ACID, Pal.ACID_DEEP], "gloss": 1.0, "glow": 0.55, "seg": 10, "ring": 7})
		k.pop()
	b.lean = 0.45
	b.turn = -0.1


## Graine de vie: a striped seed split by its first sprout, two leaves opening like a heart.
static func make_graine(b: Bench) -> void:
	var k := b.solid
	k.push_at(Vector3(0, -0.19, 0), Vector3(0, 0, 0.16))
	k.lathe([Vector2(0, -0.23), Vector2(0.12, -0.2), Vector2(0.2, -0.09), Vector2(0.185, 0.04), Vector2(0.1, 0.15), Vector2(0.035, 0.22), Vector2(0, 0.23)], {"seg": 30, "ring": 16, "gloss": 0.85,
		"deform": func(p: Vector3, _u: float, _v: float) -> Vector3: return Vector3(p.x * 1.16, p.y, p.z * 0.72),
		"col": func(u: float, v: float, _p: Vector3) -> Color:
			var stripe := smoothstep(0.25, 0.6, cos(u * TAU * 7.0)) * smoothstep(0.05, 0.25, v) * smoothstep(1.0, 0.8, v)
			return Pal.SHELL_DARK.lerp(Pal.RUST_DARK, 0.75 * v).lerp(Pal.CREAM, stripe)})
	k.pop()
	k.tube([Vector3(-0.035, -0.02, 0.02), Vector3(-0.02, 0.05, 0.03), Vector3(0, 0.12, 0)], [0.055, 0.038, 0.044], {"col": [Pal.SILK, Pal.JADE_LIGHT], "gloss": 0.5, "seg": 8})
	for s in [-1.0, 1.0]:
		b.leaf(k, Bench.at(Vector3(s * 0.005, 0.09, 0), Vector3(0.12, 0, -s * 0.72)), 0.4, 0.28, [Pal.ACID_DEEP, Pal.JADE_LIGHT, Pal.ACID_HOT], {"tip": -0.35, "fold": 0.2, "curl": 0.18, "thick": 0.028, "gloss": 0.7, "glow": 0.1, "seg": 12, "ring": 12})
	b.tone(k, 0, 0.66)
	b.turn = -0.1


## Oeil composé: a dome of six-sided lenses in a dark thorned socket.
static func make_oeil(b: Bench) -> void:
	var k := b.solid
	k.push_at(Vector3(0, 0, -0.06), Vector3(PI / 2, 0, 0))
	k.lathe([Vector2(0.0, -0.1), Vector2(0.27, -0.1), Vector2(0.37, -0.02), Vector2(0.365, 0.05), Vector2(0.3, 0.08)], {"seg": 28, "ring": 10, "gloss": 0.9, "col": [Pal.INK, Pal.INK, Pal.INK_LIGHT, Pal.INK_LIGHT, Pal.INK]})
	k.pop()
	for i in 8:
		var a := TAU * i / 8.0
		b.thorn(Vector3(cos(a) * 0.34, sin(a) * 0.34, -0.05), Vector3(cos(a), sin(a), 0.4), 0.12, 0.04, [Pal.INK, Pal.INK_LIGHT, Pal.SLATE], 0.7)
	b.tone(k)
	k.blob(Vector3(0, 0, -0.03), Vector3(0.295, 0.295, 0.27), {"col": Pal.INK, "gloss": 0.3, "seg": 18, "ring": 12})
	var pitch := 0.29  # angle between neighbouring lenses
	for j in range(-5, 6):
		for i in range(-5, 6):
			var q := Vector2(i + j * 0.5, j * 0.8660254) * pitch
			if q.length() > 1.5:
				continue
			var d := Vector3(q.x, q.y, 0).normalized() * sin(q.length()) + Vector3(0, 0, cos(q.length()))
			var c := Pal.HEART.lerp(Pal.VENOM, smoothstep(-0.9, 0.3, d.y - d.x * 0.5)).lerp(Pal.TEAL, smoothstep(0.1, 1.1, d.y - d.x * 0.7))
			k.push(Transform3D(Basis(Quaternion(Vector3.BACK, d)) * Basis(Vector3.RIGHT, PI / 2), d * Vector3(0.3, 0.3, 0.275) + Vector3(0, 0, -0.03)))
			k.lathe([Vector2(0.05, -0.03), Vector2(0.049, 0.004), Vector2(0.036, 0.019), Vector2(0, 0.024)], {"seg": 6, "gloss": 0.9, "glow": 0.35, "col": [Pal.shade(c, 0.25), Pal.shade(c, 0.6), c, c.lerp(Color.WHITE, 0.3)]})
			k.pop()
	b.lean = 0.35
	b.turn = -0.35


## Écorce: a curved piece of bark, furrowed outside, pale wood on its broken edge, with moss, two shelf
## fungi and a young shoot.
static func make_ecorce(b: Bench) -> void:
	var k := b.solid
	var furrow := func(a: float, y: float) -> float:  # 1 on a ridge, 0 at the bottom of a crack
		var x := a * 2.3 + 0.16 * sin(y * 9.0 + a) + 0.5
		var column := floorf(x)
		var side := smoothstep(0.0, 0.2, 0.5 - absf(x - column - 0.5))
		var step := y * 3.1 + sin(column * 12.9) * 0.9
		return side * smoothstep(0.0, 0.14, 0.5 - absf(fposmod(step, 1.0) - 0.5))
	var ragged := func(a: float) -> float: return 0.035 * sin(a * 5.0 + 1.0) + 0.02 * sin(a * 11.0)
	var wrap := 1.2
	k.surface(func(u: float, v: float) -> Vector3:
		var out := u < 0.7
		var a := lerpf(wrap, -wrap, u / 0.7) if out else lerpf(-wrap, wrap, (u - 0.7) / 0.3)
		var y := lerpf(-0.4, 0.4, clampf((v - 0.06) / 0.88, 0.0, 1.0))
		y += float(ragged.call(a)) * absf(y) / 0.4
		var r := 0.3 + 0.045 * float(furrow.call(a, y)) if out else 0.2
		if v < 0.03 or v > 0.97:  # the broken edges close toward the middle of the thickness
			r = 0.25
		return Vector3(sin(a) * r, y, cos(a) * r - 0.2), 50, 20,
		{"gloss": 0.12, "col": func(u: float, v: float, p: Vector3) -> Color:
			if u > 0.7 or v < 0.05 or v > 0.95:
				return Pal.CREAM.lerp(Pal.WHEAT, 0.35)
			var a := lerpf(wrap, -wrap, u / 0.7)
			var ridge: float = furrow.call(a, p.y)
			var bark := Pal.SHELL_DARK.lerp(Pal.BARK, ridge).lerp(Pal.BARK_LIGHT, 0.55 * ridge * (0.5 + 0.5 * sin(p.x * 40.0 + p.y * 9.0)))
			var moss := smoothstep(0.0, 0.12, p.y * 0.7 - p.x * 0.75 - 0.2 + 0.03 * sin(p.x * 60.0) * sin(p.y * 50.0))
			return bark.lerp(Pal.MOSS_LIGHT.lerp(Pal.ACID_DEEP, 0.5), moss * (0.45 + 0.55 * ridge))})
	for q: Array in [[Vector3(0.1, -0.05, 0.1), 0.165], [Vector3(0.02, -0.23, 0.11), 0.12]]:
		k.push(Bench.at(q[0], Vector3(0.3, 0.3, 0), Vector3(1, 0.46, 0.9) * q[1]))
		k.lathe([Vector2(0.25, -0.6), Vector2(0.95, -0.2), Vector2(1.03, 0.08), Vector2(0.85, 0.36), Vector2(0.45, 0.55), Vector2(0, 0.6)], {"seg": 18, "ring": 12, "gloss": 0.6, "col": [Pal.CREAM_DARK, Pal.SILK, Pal.SILK, Pal.RUST_LIGHT, Pal.RUST, Pal.RUST]})
		k.pop()
	b.leaf(k, Bench.at(Vector3(-0.15, 0.32, 0.06), Vector3(0.3, 0, 0.55)), 0.26, 0.15, [Pal.JADE, Pal.JADE_LIGHT, Pal.ACID_HOT], {"curl": 0.4})
	b.leaf(k, Bench.at(Vector3(-0.13, 0.32, 0.06), Vector3(0.3, 0, -0.45)), 0.22, 0.13, [Pal.JADE, Pal.JADE_LIGHT, Pal.ACID_HOT], {"curl": 0.4})
	b.tone(k)
	b.turn = -0.4


## Clé d'or: two gold keys on one ring.
static func make_cle_or(b: Bench) -> void:
	var k := b.solid
	b.ring(k, Bench.at(Vector3(0, 0.33, 0), Vector3(PI / 2, 0, 0)), 0.09, 0.022, {"col": Pal.SLATE, "gloss": 1.0, "steps": 20})
	for s in [-1.0, 1.0]:
		k.push(Bench.at(Vector3(s * 0.035, 0.31, s * 0.045), Vector3(0, 0, s * 0.46)))
		var from := k.mark()
		b.ring(k, Bench.at(Vector3(0, -0.12, 0), Vector3(PI / 2, 0, 0)), 0.095, 0.034, {"col": Pal.GOLD, "gloss": 1.0, "steps": 22, "around": 8})
		k.lathe([Vector2(0, -0.67), Vector2(0.036, -0.655), Vector2(0.036, -0.35), Vector2(0.062, -0.33), Vector2(0.062, -0.29), Vector2(0.038, -0.27), Vector2(0.038, -0.21)], {"seg": 10, "gloss": 1.0, "col": [Pal.AMBER, Pal.GOLD, Pal.GOLD, Pal.AMBER_LIGHT, Pal.AMBER_LIGHT, Pal.GOLD, Pal.GOLD]})
		for q: Array in [[-0.61, 0.15], [-0.5, 0.115]]:
			k.box(Vector3(s * (0.02 + q[1] * 0.5), q[0], 0), Vector3(q[1], 0.072, 0.06), {"col": Pal.GOLD, "bevel": 0.014, "gloss": 0.9})
		b.tone(k, from, 0.6)
		k.blob(Vector3(0, -0.12, 0), Vector3(0.064, 0.064, 0.04), {"col": Pal.HEART if s < 0 else Pal.TEAL, "gloss": 1.0, "glow": 0.4, "seg": 12, "ring": 8})
		k.pop()
	b.turn = -0.15
