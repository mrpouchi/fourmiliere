extends RefCounted
## What makes a queen stronger: parts of her body, the four objects used by hand, three companions.

const Bench := preload("res://src/view/models/items/bench.gd")
const MeshKit := preload("res://src/kit/mesh_kit.gd")
const Pal := preload("res://src/kit/pal.gd")
const IDS: Array[String] = ["wings", "carapace", "mandibles", "antennae", "bomb", "call", "shield", "honeyrain", "spitter", "aphid", "firefly"]


## Width of a wing along its length: quick to open, round at the tip.
static func _blade(v: float) -> float:
	return pow(sin(PI * pow(v, 0.7) * 0.97 + 0.03), 0.62) * sqrt(maxf(0.0, 1.0 - pow(maxf(0.0, v - 0.7) / 0.3, 3.0)))


## One wing in the XY plane, root at the origin, tip toward +Y: a clear blade and its raised veins.
static func wing(b: Bench, xf: Transform3D, length: float, width: float, tint: Color, vein: Color, alpha := 0.5) -> void:
	b.glass.push(xf)
	b.glass.surface(func(u: float, v: float) -> Vector3:
		var w := _blade(v) * width
		return Vector3(lerpf(-0.36, 0.64, u) * w, v * length, 0.05 * sin(u * PI) * length),
		6, 16, {"gloss": 0.9, "glow": 0.25, "col": func(u: float, v: float, _p: Vector3) -> Color:
			return Color(tint.lerp(Color.WHITE, 0.55 * absf(u - 0.5) * 2.0 * v), alpha + 0.25 * absf(u - 0.5) * 2.0)}, false)
	b.glass.pop()
	b.solid.push(xf)
	var line := func(u0: float, u1: float, v1: float, r: float) -> void:
		var path := []
		for i in 6:
			var v := v1 * i / 5.0
			var u := lerpf(u0, u1, i / 5.0)
			var w := _blade(v) * width
			path.append(Vector3(lerpf(-0.36, 0.64, u) * w, v * length, 0.05 * sin(u * PI) * length))
		b.solid.tube(path, [r, r * 0.8, r * 0.35], {"col": [vein, vein.lerp(Color.WHITE, 0.25)], "gloss": 0.6, "seg": 5, "ring": 7})
	line.call(0.02, 0.0, 0.96, 0.02)
	line.call(0.4, 0.42, 0.9, 0.013)
	line.call(0.7, 0.88, 0.7, 0.012)
	b.solid.pop()


## Ailes de reine: four wings pinned on an amber clasp.
static func make_wings(b: Bench) -> void:
	for s in [-1.0, 1.0]:
		var side := Vector3(s, 1, 1)
		wing(b, Bench.at(Vector3(s * 0.03, 0.02, 0), Vector3(0.1, 0, -s * 0.72), side), 0.6, 0.27, Pal.COBALT_LIGHT, Pal.AMBER)
		wing(b, Bench.at(Vector3(s * 0.04, -0.06, -0.02), Vector3(0.05, 0, -s * 1.75), side), 0.4, 0.21, Pal.TEAL, Pal.AMBER)
	b.solid.lathe([Vector2(0, -0.17), Vector2(0.05, -0.13), Vector2(0.075, -0.02), Vector2(0.06, 0.08), Vector2(0, 0.13)], {"seg": 12, "ring": 10, "gloss": 1.0, "glow": 0.2, "col": [Pal.AMBER_DARK, Pal.AMBER, Pal.AMBER_LIGHT]})
	b.turn = 0.0


## Carapace: a bronze cuirass, broad rounded shoulders over a waist of gold-edged bands, a heart set in it.
static func make_carapace(b: Bench) -> void:
	var k := b.solid
	var bronze := Pal.SHELL.lerp(Pal.RUST, 0.45)
	var plate := func(c: Vector3, r: Vector3, edge: float) -> void:
		b.ball(k, c, r, {"seg": 22, "ring": 14, "gloss": 0.95, "glow": 0.08, "col": func(_u: float, _v: float, p: Vector3) -> Color:
			var y := (p.y - c.y) / r.y
			return Pal.shade(bronze, 0.6).lerp(bronze, smoothstep(-0.4, 0.3, y)).lerp(Pal.RUST_LIGHT, 0.45 * smoothstep(0.2, 0.9, y)).lerp(Pal.AMBER_LIGHT, smoothstep(edge + 0.1, edge, y))})
	for i in 3:
		plate.call(Vector3(0, -0.29 + i * 0.105, -0.03 + 0.012 * i), Vector3([0.19, 0.235, 0.27][i], 0.105, [0.13, 0.155, 0.175][i]), -0.38)
	plate.call(Vector3(0, 0.1, 0.0), Vector3(0.315, 0.2, 0.2), -0.62)
	for s in [-1.0, 1.0]:
		k.push(Bench.at(Vector3(s * 0.255, 0.16, 0.0), Vector3(0, 0, -s * 0.5)))
		plate.call(Vector3.ZERO, Vector3(0.17, 0.12, 0.19), -0.4)
		k.pop()
	b.ring(k, Bench.at(Vector3(0, 0.275, -0.01), Vector3(0.25, 0, 0), Vector3(1, 1, 0.75)), 0.13, 0.034, {"col": Pal.GOLD, "gloss": 1.0, "steps": 24})
	k.lathe([Vector2(0.125, 0.265), Vector2(0.06, 0.277), Vector2(0, 0.279)], {"seg": 16, "col": Pal.EYE})
	b.tone(k, 0, 0.72)
	b.heart(k, Bench.at(Vector3(0, 0.08, 0.2), Vector3(-0.1, 0, 0)), 0.13, 0.12, {"col": [Pal.HEART.lerp(Color.WHITE, 0.25), Pal.HEART, Pal.HEART_DARK], "gloss": 1.0, "glow": 0.5, "seg": 24, "ring": 10})
	b.turn = -0.3


## Mandibules de reine: two great toothed sickles on a gold collar.
static func make_mandibles(b: Bench) -> void:
	var k := b.solid
	for s in [-1.0, 1.0]:
		k.tube([Vector3(s * 0.07, -0.3, 0), Vector3(s * 0.27, -0.12, 0.02), Vector3(s * 0.31, 0.13, 0.03), Vector3(s * 0.17, 0.34, 0.03), Vector3(s * 0.015, 0.4, 0.03)],
			[0.105, 0.115, 0.1, 0.075, 0.05, 0.004], {"col": [Pal.RUST_DARK, Pal.RUST, Pal.RUST_DARK, Pal.SHELL_DARK, Pal.SHELL_LIGHT, Pal.BONE], "gloss": 1.0, "seg": 10, "ring": 20, "up": Vector3.BACK, "flat": 0.72})
		for q: Array in [[Vector3(s * 0.23, 0.0, 0.02), 0.13], [Vector3(s * 0.24, 0.12, 0.03), 0.11], [Vector3(s * 0.2, 0.23, 0.03), 0.09]]:
			b.thorn(q[0], Vector3(-s, 0.35, 0), q[1], 0.045, [Pal.SHELL_DARK, Pal.SHELL_LIGHT, Pal.BONE], 0.9)
	k.lathe([Vector2(0, -0.42), Vector2(0.12, -0.4), Vector2(0.17, -0.33), Vector2(0.12, -0.26), Vector2(0, -0.24)], {"seg": 16, "ring": 10, "gloss": 0.7, "col": [Pal.RUST_DARK, Pal.RUST, Pal.RUST_DARK]})
	b.ring(k, Bench.at(Vector3(0, -0.33, 0)), 0.165, 0.035, {"col": Pal.GOLD, "gloss": 1.0})
	b.tone(k)
	b.turn = -0.2


## Antennes: a pair of elbowed feelers on a woven headband, tips alight.
static func make_antennae(b: Bench) -> void:
	var k := b.solid
	var band := []
	for i in 9:
		var a := lerpf(-1.75, 1.75, i / 8.0)
		band.append(Vector3(sin(a) * 0.26, -0.3 + cos(a) * 0.2, 0.0))
	k.tube(band, [0.03, 0.045, 0.05, 0.045, 0.03], {"col": func(_u: float, v: float, _p: Vector3) -> Color: return Pal.WHEAT.lerp(Pal.WHEAT_DARK, 0.5 + 0.5 * sin(v * 70.0)), "gloss": 0.35, "seg": 8, "ring": 32})
	for s in [-1.0, 1.0]:
		var o := Vector3(s * 0.1, -0.12, 0.0)
		k.blob(o, Vector3(0.062, 0.05, 0.06), {"col": Pal.JADE_DARK, "gloss": 0.7, "seg": 10, "ring": 7})
		k.tube([o, Vector3(s * 0.16, 0.05, -0.02), Vector3(s * 0.19, 0.18, -0.02)], [0.035, 0.028, 0.034], {"col": [Pal.JADE_DARK, Pal.JADE], "gloss": 0.6, "seg": 8})
		k.tube([Vector3(s * 0.19, 0.17, -0.02), Vector3(s * 0.27, 0.27, 0.03), Vector3(s * 0.36, 0.32, 0.1)], [0.034, 0.034, 0.045, 0.05], {"col": [Pal.JADE, Pal.JADE_LIGHT], "gloss": 0.6, "seg": 8})
	b.tone(k)
	for s in [-1.0, 1.0]:
		k.push(Bench.aim(Vector3(s * 0.385, 0.33, 0.115), Vector3(s * 0.8, 0.4, 0.5)))
		k.blob(Vector3.ZERO, Vector3(0.062, 0.095, 0.062), {"col": [Pal.TEAL, Pal.TEAL.lerp(Color.WHITE, 0.5), Pal.TEAL], "gloss": 0.9, "glow": 0.7, "seg": 12, "ring": 8})
		k.pop()
	b.turn = -0.1


## Bombe d'acide: a glass ball in a net of roots, acorn cap, burning fuse.
static func make_bomb(b: Bench) -> void:
	var k := b.solid
	var round := []
	for i in 11:
		var a := PI * i / 10.0
		round.append(Vector2(sin(a) * 0.29, -cos(a) * 0.29 - 0.1))
	b.vessel(Transform3D.IDENTITY, round, Pal.ACID.lerp(Pal.ACID_DEEP, 0.3), 0.8, {"seg": 18, "ring": 14, "glow": 0.6})
	var from := k.mark()
	for a in [0.55, -0.55, PI / 2 + 0.1]:
		b.ring(k, Bench.at(Vector3(0, -0.1, 0), Vector3(PI / 2, a, 0)), 0.296, 0.024, {"col": func(_u: float, v: float, _p: Vector3) -> Color: return Pal.WHEAT_DARK.lerp(Pal.WHEAT, 0.5 + 0.5 * sin(v * TAU * 9.0)), "steps": 26, "around": 6})
	b.ring(k, Bench.at(Vector3(0, -0.16, 0)), 0.288, 0.026, {"col": Pal.WHEAT_DARK.lerp(Pal.WHEAT, 0.4), "steps": 26, "around": 6})
	b.cup(Bench.at(Vector3(0, 0.12, 0), Vector3(0, 0, -0.06)), 0.17, false)
	k.tube([Vector3(0.0, 0.24, 0), Vector3(0.02, 0.33, 0), Vector3(0.12, 0.39, 0.01), Vector3(0.18, 0.36, 0.02)], [0.026, 0.02, 0.02, 0.018], {"col": [Pal.CREAM_DARK, Pal.CREAM, Pal.SHELL_DARK], "seg": 6})
	b.tone(k, from)
	b.drop(Vector3(0.19, 0.375, 0.02), 0.05, Vector3(0.2, 1, 0), 1.1, [Pal.FLAME, Pal.FLAME_HOT, Color.WHITE], 1.0)
	b.turn = 0.0


## Appel de l'essaim: a war horn with gold rings.
static func make_call(b: Bench) -> void:
	var k := b.solid
	var path := [Vector3(-0.38, 0.2, 0), Vector3(-0.32, -0.05, 0), Vector3(-0.13, -0.22, 0), Vector3(0.12, -0.17, 0.02), Vector3(0.29, 0.06, 0.05)]
	k.tube(path, [0.022, 0.05, 0.08, 0.115, 0.16], {"col": [Pal.SHELL_DARK, Pal.WHEAT_DARK, Pal.CREAM, Pal.CREAM, Pal.SILK], "gloss": 0.75, "seg": 14, "ring": 20})
	var way := Vector3(0.62, 0.77, 0.12)
	k.push(Bench.aim(Vector3(0.285, 0.055, 0.05), way))
	k.lathe([Vector2(0.155, -0.02), Vector2(0.2, 0.08), Vector2(0.245, 0.12), Vector2(0.235, 0.14), Vector2(0.17, 0.07), Vector2(0.1, -0.04), Vector2(0, -0.08)], {"seg": 18, "gloss": 0.8, "col": [Pal.GOLD, Pal.GOLD, Pal.AMBER_LIGHT, Pal.AMBER_LIGHT, Pal.AMBER_DARK, Pal.SHELL_DARK, Pal.EYE]})
	k.pop()
	for q: Array in [[Vector3(-0.305, -0.08, 0), Vector3(0.45, -0.75, 0), 0.056], [Vector3(-0.02, -0.222, 0.01), Vector3(1, 0.05, 0), 0.105]]:
		b.ring(k, Bench.aim(q[0], q[1]), q[2], 0.025, {"col": Pal.GOLD, "gloss": 1.0, "tall": 1.4, "steps": 18})
	for i in 2:  # red ribbon
		b.leaf(k, Bench.at(Vector3(-0.31, -0.1, 0.05), Vector3(0.0, 0.2, PI + 0.25 - i * 0.55)), 0.25 - i * 0.05, 0.09, [Pal.HEART_DARK, Pal.HEART, Pal.HEART_DARK], {"tip": 0.1, "curl": 0.15, "thick": 0.012})
	b.tone(k)
	b.turn = 0.25


## Carapace de verre: a beetle's back blown in clear blue glass, held by gold wire.
static func make_shield(b: Bench) -> void:
	var clear := func(p: Vector3, r: Vector3) -> float: return clampf(Vector2(p.x / r.x, p.y / r.y).length(), 0.0, 1.0)
	var back := Vector3(0.29, 0.31, 0.19)
	b.glass.blob(Vector3(0, -0.09, 0), back, {"gloss": 1.0, "glow": 0.35, "seg": 24, "ring": 14, "col": func(_u: float, _v: float, p: Vector3) -> Color:
		var e: float = clear.call(p + Vector3(0, 0.09, 0), back)
		return Color(Pal.COBALT_LIGHT.lerp(Color.WHITE, 0.25 * (1.0 - e)).lerp(Pal.COBALT, 0.5 * smoothstep(0.75, 1.0, e)), 0.3 + 0.45 * e * e)})
	var neck := Vector3(0.225, 0.13, 0.15)
	b.glass.blob(Vector3(0, 0.23, 0), neck, {"gloss": 1.0, "glow": 0.35, "seg": 20, "ring": 10, "col": func(_u: float, _v: float, p: Vector3) -> Color:
		var e: float = clear.call(p - Vector3(0, 0.23, 0), neck)
		return Color(Pal.TEAL.lerp(Color.WHITE, 0.35 * (1.0 - e)), 0.35 + 0.4 * e * e)})
	var g := b.solid
	var wire := {"col": Pal.GOLD.lerp(Pal.AMBER, 0.3), "gloss": 1.0, "steps": 40, "around": 6}
	b.ring(g, Bench.at(Vector3(0, -0.09, 0), Vector3(PI / 2, 0, 0), Vector3(1, 1, back.y / back.x)), back.x + 0.004, 0.019, wire)
	b.ring(g, Bench.at(Vector3(0, 0.23, 0), Vector3(PI / 2, 0, 0), Vector3(1, 1, neck.y / neck.x)), neck.x + 0.003, 0.017, wire)
	var seam := []
	for i in 8:
		var a := lerpf(0.55, PI, i / 7.0)
		seam.append(Vector3(0, cos(a) * back.y - 0.09, sin(a) * back.z + 0.004))
	g.tube(seam, 0.016, {"col": Pal.GOLD, "gloss": 1.0, "seg": 6, "ring": 18})
	for s in [-1.0, 1.0]:
		g.tube([Vector3(s * 0.05, 0.34, 0.02), Vector3(s * 0.09, 0.42, 0.03), Vector3(s * 0.17, 0.43, 0.05)], [0.018, 0.015, 0.02], {"col": Pal.GOLD, "gloss": 1.0, "seg": 6})
	b.tone(g, 0, 0.7)
	b.turn = -0.3


## Pluie de miel: a piece of comb, running with honey.
static func make_honeyrain(b: Bench) -> void:
	var k := b.solid
	var cell := 0.125
	for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(-1, 0), Vector2(0.5, 1), Vector2(-0.5, 1), Vector2(0.5, -1), Vector2(-0.5, -1), Vector2(1.5, 1)]:
		k.push(Bench.at(Vector3(q.x * cell * 1.78 - 0.04, 0.1 + q.y * cell * 1.54, 0), Vector3(PI / 2, 0, 0)))
		k.lathe([Vector2(0.0, -0.09), Vector2(cell * 1.02, -0.09), Vector2(cell * 1.02, 0.075), Vector2(cell * 0.93, 0.09), Vector2(cell * 0.74, 0.085), Vector2(cell * 0.72, 0.03)], {"seg": 6, "gloss": 0.4, "col": [Pal.AMBER_DARK, Pal.AMBER_DARK, Pal.AMBER, Pal.AMBER_LIGHT, Pal.AMBER_LIGHT, Pal.AMBER_DARK]})
		k.pop()
	b.tone(k)
	var honey := [Pal.AMBER_LIGHT, Pal.AMBER, Pal.AMBER]
	for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(-1, 0), Vector2(-0.5, 1), Vector2(0.5, -1), Vector2(-0.5, -1), Vector2(0.5, 1)]:
		k.blob(Vector3(q.x * cell * 1.78 - 0.04, 0.1 + q.y * cell * 1.54, 0.045), Vector3(0.093, 0.093, 0.05), {"col": honey, "gloss": 1.0, "glow": 0.4, "seg": 12, "ring": 7})
	for q: Array in [[-0.16, -0.08, 0.17], [0.0, -0.1, 0.3], [0.13, -0.1, 0.1]]:
		b.goo([Vector3(q[0], q[1] + 0.09, 0.07), Vector3(q[0], q[1], 0.12), Vector3(q[0], q[1] - q[2] * 0.6, 0.11), Vector3(q[0], q[1] - q[2], 0.1)], [0.05, 0.055, 0.032, 0.03, 0.055, 0.04], honey, 0.4)
	b.drop(Vector3(-0.16, -0.36, 0.1), 0.045, Vector3.UP, 1.0, [Pal.AMBER, Pal.AMBER, Pal.AMBER_LIGHT], 0.4)
	b.drop(Vector3(0.13, -0.31, 0.1), 0.055, Vector3.UP, 1.0, [Pal.AMBER, Pal.AMBER, Pal.AMBER_LIGHT], 0.4)
	b.turn = -0.25


## Larve cracheuse: a plump grub curled up, a drop at its lips.
static func make_spitter(b: Bench) -> void:
	var k := b.solid
	var path := [Vector3(-0.09, 0.18, 0.05), Vector3(0.12, 0.17, 0), Vector3(0.23, -0.03, -0.01), Vector3(0.13, -0.22, 0), Vector3(-0.08, -0.26, 0.02), Vector3(-0.24, -0.19, 0.04)]
	k.tube(path, [0.13, 0.15, 0.17, 0.165, 0.13, 0.085, 0.03], {"seg": 14, "ring": 42, "gloss": 0.7, "col": func(_u: float, v: float, _p: Vector3) -> Color:
			var e := fposmod(v * 8.0, 1.0)
			return Pal.SILK.lerp(Pal.JADE_LIGHT, 0.75).lerp(Pal.ACID, 0.1 + 0.3 * v).lerp(Pal.JADE, 0.8 * (1.0 - smoothstep(0.0, 0.16, minf(e, 1.0 - e))))})
	k.blob(Vector3(-0.16, 0.17, 0.07), Vector3(0.175, 0.165, 0.165), {"col": func(_u: float, _v: float, p: Vector3) -> Color: return Pal.AMBER_DARK.lerp(Pal.AMBER, smoothstep(0.0, 0.18, p.y)), "gloss": 0.9, "seg": 16, "ring": 12})
	k.blob(Vector3(-0.2, 0.08, 0.215), Vector3(0.05, 0.036, 0.03), {"col": Pal.SHELL_DARK, "gloss": 0.5, "seg": 10, "ring": 6})
	for i in 3:
		k.blob(Vector3(-0.02 + i * 0.085, 0.0 - i * 0.04, 0.12), Vector3(0.028, 0.05, 0.03), {"col": Pal.AMBER_DARK, "gloss": 0.5, "seg": 8, "ring": 6})
	b.tone(k)
	b.eye(Vector3(-0.255, 0.2, 0.185), 0.046, Vector3(-0.45, 0.15, 1))
	b.eye(Vector3(-0.1, 0.21, 0.215), 0.046, Vector3(0.3, 0.15, 1))
	b.drop(Vector3(-0.24, 0.045, 0.27), 0.06, Vector3(0.4, 0.7, -0.6), 0.7)
	b.turn = 0.1


## Puceron: a round mint aphid with rosy cheeks, a bead of honeydew on each of its two horns.
static func make_aphid(b: Bench) -> void:
	var k := b.solid
	var mint := Pal.JADE_LIGHT
	k.blob(Vector3(0.02, 0.0, -0.05), Vector3(0.27, 0.26, 0.29), {"seg": 18, "ring": 14, "gloss": 0.85, "deform": func(p: Vector3, _u: float, _v: float) -> Vector3:
			var front := smoothstep(-0.05, 0.24, p.z)
			return Vector3(lerpf(p.x, p.x * 0.72, front), lerpf(p.y, p.y * 0.75 - 0.03, front), p.z),
		"col": func(_u: float, _v: float, p: Vector3) -> Color: return Pal.JADE.lerp(mint, smoothstep(-0.2, 0.1, p.y)).lerp(Pal.SILK, 0.5 * smoothstep(0.12, 0.26, p.y))})
	k.blob(Vector3(0.02, -0.06, 0.26), Vector3(0.16, 0.13, 0.12), {"col": mint, "gloss": 0.8, "seg": 14, "ring": 10})
	for s in [-1.0, 1.0]:
		k.blob(Vector3(0.02 + s * 0.115, -0.09, 0.345), Vector3(0.035, 0.026, 0.02), {"col": Pal.WORM, "seg": 8, "ring": 6})
		k.tube([Vector3(0.02 + s * 0.13, 0.17, -0.18), Vector3(0.02 + s * 0.17, 0.32, -0.24)], [0.034, 0.026, 0.034], {"col": [Pal.JADE, Pal.JADE_DARK], "gloss": 0.6, "seg": 7})
		k.tube([Vector3(0.02 + s * 0.06, 0.04, 0.32), Vector3(0.02 + s * 0.16, 0.2, 0.34), Vector3(0.02 + s * 0.27, 0.23, 0.26)], [0.02, 0.017, 0.022], {"col": Pal.JADE, "seg": 6})
		for i in 3:
			var z: float = [0.17, 0.02, -0.14][i]
			k.tube([Vector3(0.02 + s * 0.12, -0.18, z), Vector3(0.02 + s * 0.22, -0.2, z + 0.03), Vector3(0.02 + s * 0.23, -0.31, z + 0.05)], [0.03, 0.024, 0.02], {"col": [Pal.JADE, Pal.JADE_DARK], "gloss": 0.5, "seg": 6})
	b.tone(k)
	for s in [-1.0, 1.0]:
		b.eye(Vector3(0.02 + s * 0.105, -0.01, 0.34), 0.05, Vector3(s * 0.55, 0.15, 1))
	for s in [-1.0, 1.0]:  # a bead of honeydew on each horn, the left one ready to fall
		b.ball(k, Vector3(0.02 + s * 0.175, 0.36, -0.255), Vector3.ONE * (0.068 if s < 0.0 else 0.045), {"col": [Pal.AMBER_DARK, Pal.AMBER, Pal.AMBER_LIGHT], "gloss": 1.0, "glow": 0.45, "seg": 12, "ring": 9})
	b.lean = 0.2
	b.turn = -0.45


## Luciole: dark wing cases thrown open over a burning tail.
static func make_firefly(b: Bench) -> void:
	var k := b.solid
	k.blob(Vector3(0, 0.1, 0.0), Vector3(0.12, 0.16, 0.11), {"col": Pal.SHELL_DARK, "gloss": 0.7, "seg": 12, "ring": 8})
	k.blob(Vector3(0, 0.27, 0.02), Vector3(0.155, 0.095, 0.11), {"col": func(_u: float, _v: float, p: Vector3) -> Color: return Pal.RUST.lerp(Pal.RUST_LIGHT, smoothstep(0.25, 0.35, p.y)).lerp(Pal.SHELL_DARK, smoothstep(0.05, 0.02, absf(p.x))), "gloss": 0.9, "seg": 16, "ring": 10})
	k.blob(Vector3(0, 0.36, 0.06), Vector3(0.085, 0.07, 0.075), {"col": Pal.SHELL_DARK, "gloss": 0.8, "seg": 12, "ring": 8})
	for s in [-1.0, 1.0]:
		k.push_at(Vector3(s * 0.06, 0.2, 0.0), Vector3(0.12, 0, s * 0.72))
		k.blob(Vector3(s * 0.01, -0.21, 0.01), Vector3(0.095, 0.24, 0.045), {"col": func(_u: float, _v: float, p: Vector3) -> Color: return Pal.INK.lerp(Pal.AMBER, smoothstep(0.045, 0.085, p.x * s)), "gloss": 1.0, "seg": 14, "ring": 8})
		k.pop()
		k.tube([Vector3(s * 0.04, 0.41, 0.07), Vector3(s * 0.11, 0.5, 0.08), Vector3(s * 0.19, 0.5, 0.1)], [0.014, 0.013, 0.016], {"col": Pal.SHELL_DARK, "seg": 6})
	b.tone(k)
	for i in 3:
		var y: float = [-0.05, -0.18, -0.29][i]
		var r: float = [0.135, 0.125, 0.09][i]
		k.blob(Vector3(0, y, 0.01), Vector3(r, 0.085, r * 0.92), {"col": [Pal.FLAME_HOT, Pal.ACID_HOT, Pal.GOLD], "gloss": 0.8, "glow": 0.95, "seg": 14, "ring": 9})
	for s in [-1.0, 1.0]:
		b.eye(Vector3(s * 0.06, 0.375, 0.12), 0.035, Vector3(s * 0.6, 0.1, 1), Pal.EYE)
		wing(b, Bench.at(Vector3(s * 0.05, 0.16, -0.05), Vector3(-0.1, 0, -s * 2.35), Vector3(s, 1, 1)), 0.42, 0.17, Pal.AMBER_LIGHT, Pal.AMBER_DARK, 0.4)
	b.turn = -0.15
