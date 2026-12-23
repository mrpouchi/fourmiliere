extends RefCounted
## What belongs to the swarm: pheromone flasks (each its own vessel), eggs, jelly, the nest.

const Bench := preload("res://src/view/models/items/bench.gd")
const MeshKit := preload("res://src/kit/mesh_kit.gd")
const Pal := preload("res://src/kit/pal.gd")
const IDS: Array[String] = ["war", "speedph", "encircle", "guard", "jelly", "nest", "fireeggs", "honeypot", "aimant"]


## Phéromone de guerre: a squat red flask with a collar of thorns and a flame-shaped bud.
static func make_war(b: Bench) -> void:
	var k := b.solid
	b.vessel(Transform3D.IDENTITY, [Vector2(0, -0.36), Vector2(0.18, -0.36), Vector2(0.29, -0.27), Vector2(0.3, -0.15), Vector2(0.2, -0.02), Vector2(0.1, 0.06), Vector2(0.09, 0.13)], Pal.HEART.lerp(Pal.HEART_DARK, 0.3), 0.8, {"seg": 18, "ring": 14, "glow": 0.55})
	var from := k.mark()
	b.ring(k, Bench.at(Vector3(0, 0.05, 0)), 0.12, 0.034, {"col": [Pal.WHEAT_DARK, Pal.WHEAT, Pal.WHEAT_DARK], "steps": 18})
	for i in 7:
		var a := TAU * i / 7.0
		b.thorn(Vector3(sin(a) * 0.12, 0.05, cos(a) * 0.12), Vector3(sin(a), 0.4, cos(a)), 0.2, 0.05, [Pal.SHELL_DARK, Pal.SHELL_LIGHT, Pal.BONE], 0.7)
	for i in 5:
		var a := TAU * i / 5.0 + 0.3
		b.leaf(k, Bench.at(Vector3(sin(a) * 0.04, 0.09, cos(a) * 0.04), Vector3(0, a, 0)) * Bench.at(Vector3.ZERO, Vector3(0.45, 0, 0)), 0.32, 0.2, [Pal.HEART_DARK, Pal.BLOOD, Pal.FLAME], {"curl": -0.62, "fold": -0.25, "gloss": 0.6, "tip": 1.0})
	b.leaf(k, Bench.at(Vector3(0, 0.12, 0)), 0.33, 0.15, [Pal.FLAME, Pal.FLAME_HOT, Pal.FLAME_HOT], {"thick": 0.055, "fold": 0.0, "glow": 0.4})
	k.lathe([Vector2(0.17, -0.385), Vector2(0.24, -0.38), Vector2(0.265, -0.3), Vector2(0.24, -0.29)], {"seg": 16, "gloss": 0.3, "col": Pal.WHEAT_DARK})
	b.tone(k, from)


## Phéromone de vitesse: a slim vial with swept-back petals, leaning into the wind.
static func make_speedph(b: Bench) -> void:
	var k := b.solid
	var pose := Bench.at(Vector3(0.02, 0.0, 0), Vector3(0, 0, -0.68))
	b.vessel(pose, [Vector2(0, -0.27), Vector2(0.09, -0.24), Vector2(0.135, -0.12), Vector2(0.125, 0.04), Vector2(0.08, 0.2), Vector2(0.05, 0.28)], Pal.TEAL, 0.86, {"ring": 14, "glow": 0.55})
	k.push(pose)
	var from := k.mark()
	b.cup(Bench.at(Vector3(0, 0.25, 0)), 0.095)
	for i in 3:
		for s in [-1.0, 1.0]:
			b.leaf(k, Bench.at(Vector3(s * 0.085, [-0.04, -0.13, -0.21][i], 0.02 - 0.01 * i), Vector3(0.0, 0.0, s * [2.3, 2.6, 2.9][i])), [0.34, 0.31, 0.25][i], 0.135, [Pal.COBALT_LIGHT, Color.WHITE, Pal.COBALT], {"curl": 0.1, "gloss": 0.4, "tip": 0.8, "fold": 0.12, "glow": 0.35})
	b.ring(k, Bench.at(Vector3(0, -0.02, 0)), 0.132, 0.02, {"col": Pal.GOLD, "gloss": 1.0, "steps": 18})
	b.tone(k, from)
	k.pop()
	b.turn = 0.0


## Phéromone d'encerclement: a flask blown into a ring.
static func make_encircle(b: Bench) -> void:
	var k := b.solid
	var flat := Bench.at(Vector3(0, -0.06, 0), Vector3(PI / 2, 0, 0))
	b.ring(k, flat, 0.235, 0.078, {"col": func(u: float, _v: float, p: Vector3) -> Color: return Pal.VENOM_DARK.lerp(Pal.VENOM, 0.45 + 0.55 * sin(atan2(p.z, p.x) * 3.0) * 0.5 + 0.25).lerp(Color.WHITE, 0.15 * cos(u * TAU)), "gloss": 0.4, "glow": 0.5, "steps": 32, "around": 10})
	b.ring(b.glass, flat, 0.235, 0.1, {"col": Color(0.9, 0.85, 1.0, 0.16), "gloss": 1.0, "steps": 32, "around": 12})
	var from := k.mark()
	for a in [-2.2, 2.2]:
		b.ring(k, Bench.aim(Vector3(0, -0.06, 0) + Bench.dial(a, 0.235), Vector3(cos(a), -sin(a), 0)), 0.105, 0.022, {"col": Pal.GOLD, "gloss": 1.0, "steps": 16, "around": 6})
	b.cup(Bench.at(Vector3(0, 0.27, 0)), 0.1)
	k.lathe([Vector2(0.075, 0.2), Vector2(0.065, 0.25), Vector2(0.065, 0.3)], {"seg": 12, "col": Pal.CREAM})
	for s in [-1.0, 1.0]:
		b.leaf(k, Bench.at(Vector3(s * 0.05, 0.28, 0.03), Vector3(0.25, 0, -s * 1.35)), 0.2, 0.12, [Pal.VENOM_DARK, Pal.VENOM, Pal.SILK], {"curl": 0.25})
	b.tone(k, from)
	b.turn = -0.35


## Phéromone de garde: a blue flask shaped and bound like a shield.
static func make_guard(b: Bench) -> void:
	var k := b.solid
	var half := [Vector2(0, 0.235), Vector2(0.15, 0.25), Vector2(0.3, 0.29), Vector2(0.295, 0.1), Vector2(0.255, -0.09), Vector2(0.15, -0.28), Vector2(0, -0.41)]
	var edge := func(t: float) -> Vector2:  # shield outline, t = 0 at the top, clockwise
		t = fposmod(t, 1.0) * 2.0
		var f := (t if t <= 1.0 else 2.0 - t) * 6.0
		var i := mini(int(f), 5)
		return (half[i] as Vector2).lerp(half[i + 1], f - i) * Vector2(1.0 if t <= 1.0 else -1.0, 1.0)
	var body := func(depth: float, scale: float) -> Callable:
		return func(u: float, v: float) -> Vector3:
			var q: Vector2 = edge.call(1.0 - u) * pow(sin(v * PI), 0.7) * scale
			return Vector3(q.x, q.y, cos(v * PI) * depth)
	k.surface(body.call(0.12, 0.9), 24, 12, {"gloss": 0.6, "glow": 0.45, "col": func(_u: float, _v: float, p: Vector3) -> Color: return Pal.COBALT_DARK.lerp(Pal.COBALT, smoothstep(-0.4, -0.1, p.y)).lerp(Pal.COBALT_LIGHT, 0.75 * smoothstep(0.0, 0.25, p.y))})
	b.glass.surface(body.call(0.145, 0.97), 24, 12, {"gloss": 1.0, "col": Color(0.85, 0.95, 1.0, 0.1)})
	var from := k.mark()
	var rim := []
	for i in 25:
		var q: Vector2 = edge.call(i / 24.0)
		rim.append(Vector3(q.x, q.y, 0))
	k.tube(rim, 0.034, {"col": Pal.AMBER_DARK.lerp(Pal.GOLD, 0.7), "gloss": 1.0, "seg": 7, "ring": 48, "smooth": false})
	for s in [-1.0, 1.0]:  # two gold ants' jaws crossed over the glass
		k.tube([Vector3(s * 0.2, -0.2, 0.05), Vector3(s * 0.16, -0.02, 0.14), Vector3(0, 0.1, 0.17), Vector3(-s * 0.1, 0.12, 0.15)], [0.026, 0.034, 0.026, 0.004], {"col": [Pal.AMBER, Pal.GOLD, Pal.AMBER_LIGHT], "gloss": 1.0, "seg": 7})
	b.cup(Bench.at(Vector3(0, 0.27, 0)), 0.115)
	b.tone(k, from)


## Gelée royale: a wax cell brimming with pearly jelly, crowned.
static func make_jelly(b: Bench) -> void:
	var k := b.solid
	k.lathe([Vector2(0.0, -0.36), Vector2(0.19, -0.36), Vector2(0.25, -0.3), Vector2(0.31, 0.0), Vector2(0.335, 0.03), Vector2(0.32, 0.055), Vector2(0.27, 0.04), Vector2(0.25, -0.03)], {"seg": 6, "ring": 7, "gloss": 0.5,
		"col": [Pal.AMBER_DARK, Pal.AMBER_DARK, Pal.AMBER_DARK, Pal.AMBER, Pal.AMBER_LIGHT, Pal.AMBER_LIGHT, Pal.AMBER_DARK]})
	b.tone(k)
	var pearl := func(_u: float, v: float, p: Vector3) -> Color:
		return Pal.CREAM.lerp(Pal.SILK, smoothstep(0.0, 0.15, p.y)).lerp(Pal.WORM, 0.25 * (1.0 - v))
	k.lathe([Vector2(0.24, -0.02), Vector2(0.255, 0.04), Vector2(0.22, 0.11), Vector2(0.12, 0.15), Vector2(0, 0.16)], {"seg": 22, "ring": 12, "gloss": 1.0, "glow": 0.25, "col": pearl})
	b.goo([Vector3(-0.1, 0.09, 0.2), Vector3(-0.12, 0.075, 0.3), Vector3(-0.12, -0.05, 0.33), Vector3(-0.115, -0.18, 0.3)], [0.06, 0.065, 0.05, 0.036, 0.058, 0.045], [Pal.SILK, Pal.SILK, Pal.CREAM], 0.25)
	b.goo([Vector3(0.12, 0.09, 0.2), Vector3(0.14, 0.07, 0.29), Vector3(0.145, -0.06, 0.315)], [0.05, 0.05, 0.036, 0.04], [Pal.SILK, Pal.CREAM], 0.25)
	var from := k.mark()
	b.crown(Bench.at(Vector3(0.03, 0.14, 0), Vector3(0.05, 0.2, -0.16)), 0.135, 0.17)
	b.tone(k, from, 0.7)
	b.lean = 0.35


## Nid de soldates: an anthill with three soldiers looking out.
static func make_nest(b: Bench) -> void:
	var k := b.solid
	k.lathe([Vector2(0.4, -0.35), Vector2(0.41, -0.29), Vector2(0.33, -0.12), Vector2(0.22, 0.08), Vector2(0.13, 0.2), Vector2(0.09, 0.22), Vector2(0.05, 0.16), Vector2(0, 0.12)], {"seg": 26, "ring": 20, "gloss": 0.05,
		"deform": func(p: Vector3, u: float, v: float) -> Vector3:
			var r := 1.0 + 0.045 * sin(u * TAU * 5.0 + v * 9.0) + 0.035 * sin(u * TAU * 11.0 - v * 17.0)
			return Vector3(p.x * r, p.y, p.z * r),
		"col": func(u: float, v: float, _p: Vector3) -> Color:
			var g := 0.5 + 0.5 * sin(u * TAU * 11.0 - v * 17.0)
			return Pal.WHEAT_DARK.lerp(Pal.WHEAT, 0.2 + 0.45 * v + 0.25 * g) if v < 0.75 else Pal.WHEAT_DARK.lerp(Pal.EYE, smoothstep(0.75, 0.95, v))})
	var holes := [[Vector3(-0.14, -0.13, 0.27), 0.11, -0.45], [Vector3(0.17, -0.2, 0.29), 0.095, 0.5], [Vector3(0.0, 0.2, 0.05), 0.09, 0.05]]
	for i in 2:
		k.push_at(holes[i][0], Vector3(-0.5, holes[i][2], 0))
		b.ring(k, Bench.at(Vector3(0, 0, 0.0), Vector3(PI / 2, 0, 0)), holes[i][1], 0.035, {"col": Pal.WHEAT, "steps": 14, "around": 6})
		k.blob(Vector3(0, 0, -0.03), Vector3(holes[i][1], holes[i][1], 0.03), {"col": Pal.EYE, "seg": 12, "ring": 6})
		k.pop()
	b.tone(k, 0, 0.62)
	for h: Array in holes:
		k.push(Bench.at(h[0] + Vector3(0, 0.02, 0.02), Vector3(-0.1, h[2], 0), Vector3.ONE * h[1] / 0.11))
		_soldier_head(b)
		k.pop()
	b.lean = 0.2
	b.turn = 0.0


## A small rust ant face about 0.2 wide, looking along +Z.
static func _soldier_head(b: Bench) -> void:
	var k := b.solid
	var from := k.mark()
	k.blob(Vector3(0, 0, 0.02), Vector3(0.1, 0.088, 0.085), {"col": func(_u: float, _v: float, p: Vector3) -> Color: return Pal.RUST_DARK.lerp(Pal.RUST, 0.9).lerp(Pal.RUST_LIGHT, 0.5 * smoothstep(0.02, 0.09, p.y)), "gloss": 0.8, "seg": 12, "ring": 9,
		"deform": func(p: Vector3, _u: float, _v: float) -> Vector3: return Vector3(p.x * (1.0 - 0.3 * smoothstep(0.0, -0.08, p.y)), p.y, p.z)})
	for s in [-1.0, 1.0]:
		k.tube([Vector3(s * 0.035, 0.07, 0.06), Vector3(s * 0.06, 0.14, 0.08), Vector3(s * 0.12, 0.15, 0.12)], [0.013, 0.011, 0.014], {"col": Pal.RUST_DARK, "seg": 5, "ring": 4})
		k.tube([Vector3(s * 0.035, -0.05, 0.08), Vector3(s * 0.05, -0.09, 0.12), Vector3(s * 0.005, -0.105, 0.13)], [0.022, 0.018, 0.003], {"col": Pal.SHELL_DARK, "gloss": 0.7, "seg": 5, "ring": 4})
	b.tone(k, from)
	for s in [-1.0, 1.0]:
		b.eye(Vector3(s * 0.062, 0.018, 0.078), 0.03, Vector3(s * 0.6, 0.1, 1))


## Oeufs de feu: three eggs glowing like embers in charred twigs.
static func make_fireeggs(b: Bench) -> void:
	var k := b.solid
	for i in 9:
		var a := TAU * i / 9.0
		k.tube([Vector3(sin(a) * 0.34, -0.31 + 0.05 * (i % 2), cos(a) * 0.3), Vector3(sin(a + 0.5) * 0.36, -0.26, cos(a + 0.5) * 0.31), Vector3(sin(a + 1.0) * 0.33, -0.31 + 0.06 * (i % 3), cos(a + 1.0) * 0.3)], [0.034, 0.03, 0.022], {"col": [Pal.SHELL_DARK, Pal.SHELL, Pal.SHELL_DARK], "gloss": 0.2, "seg": 6, "ring": 5})
	b.tone(k)
	for q: Array in [[Vector3(-0.15, -0.08, 0.05), 0.2, 0.2], [Vector3(0.16, -0.1, 0.08), 0.18, -0.22], [Vector3(0.02, 0.09, -0.1), 0.2, 0.02]]:
		k.push(Bench.at(q[0], Vector3(0.1, 0, q[2]), Vector3.ONE * q[1]))
		k.lathe([Vector2(0, -1.15), Vector2(0.6, -1.0), Vector2(0.94, -0.4), Vector2(0.9, 0.25), Vector2(0.62, 0.95), Vector2(0.28, 1.3), Vector2(0, 1.38)], {"seg": 16, "ring": 14, "gloss": 0.9, "glow": 0.5, "col": func(u: float, v: float, _p: Vector3) -> Color:
			var tongue := 0.42 + 0.16 * absf(fposmod(u * 5.0, 1.0) * 2.0 - 1.0)
			return Pal.FLAME_HOT.lerp(Pal.FLAME, smoothstep(tongue - 0.22, tongue, v)).lerp(Pal.FLAME_DARK, smoothstep(tongue, tongue + 0.14, v))})
		k.pop()
	for q: Array in [[Vector3(0.02, 0.41, -0.1), 0.05], [Vector3(-0.21, 0.27, 0.03), 0.035], [Vector3(0.23, 0.24, 0.05), 0.03]]:
		b.drop(q[0], q[1], Vector3(0.15, 1, 0), 1.4, [Pal.FLAME, Pal.FLAME_HOT, Color.WHITE], 1.0)
	b.turn = 0.0


## Fourmi pot-de-miel: a little ant carrying a globe of honey far bigger than herself.
static func make_honeypot(b: Bench) -> void:
	var k := b.solid
	b.ball(k, Vector3(0.09, -0.08, -0.04), Vector3(0.28, 0.27, 0.27), {"seg": 26, "ring": 18, "gloss": 1.0, "glow": 0.45, "col": func(_u: float, _v: float, p: Vector3) -> Color:
		var c := Pal.AMBER_DARK.lerp(Pal.AMBER, smoothstep(-0.3, -0.05, p.y)).lerp(Pal.AMBER_LIGHT, 0.85 * smoothstep(-0.02, 0.16, p.y))
		return c})
	var from := k.mark()
	for i in 4:  # the stretched plates stay as dark bars on the skin
		var bar := []
		var along: float = [-0.16, -0.05, 0.07, 0.18][i]
		for j in 7:
			var e := lerpf(-0.6, 1.0, j / 6.0)
			var r := sqrt(1.0 - pow(along / 0.28, 2.0)) * 0.268
			bar.append(Vector3(along, cos(e) * r, sin(e) * r))
		k.push(Bench.at(Vector3(0.09, -0.08, -0.04), Vector3(0, 0, -0.35)))
		k.tube(bar, [0.012, 0.026, 0.028, 0.026, 0.012], {"col": Pal.SHELL_DARK, "gloss": 0.6, "seg": 7, "ring": 14})
		k.pop()
	var dark := [Pal.WHEAT_DARK, Pal.WHEAT]
	k.blob(Vector3(-0.17, 0.12, 0.05), Vector3(0.105, 0.09, 0.09), {"col": dark, "gloss": 0.6})
	k.blob(Vector3(-0.31, 0.2, 0.1), Vector3(0.12, 0.11, 0.11), {"col": func(_u: float, _v: float, p: Vector3) -> Color: return Pal.WHEAT_DARK.lerp(Pal.WHEAT, smoothstep(0.1, 0.24, p.y)), "gloss": 0.75, "seg": 14, "ring": 10})
	for s in [-1.0, 1.0]:
		k.tube([Vector3(-0.35, 0.28, 0.1 + s * 0.05), Vector3(-0.38, 0.4, 0.1 + s * 0.09), Vector3(-0.48, 0.42, 0.12 + s * 0.12)], [0.016, 0.014, 0.018], {"col": Pal.WHEAT_DARK, "seg": 6})
		for i in 3:
			var x := -0.24 + i * 0.075
			k.tube([Vector3(x, 0.08, 0.05 + s * 0.06), Vector3(x - 0.09 + i * 0.05, 0.02, 0.06 + s * 0.23), Vector3(x - 0.13 + i * 0.06, -0.2, 0.07 + s * 0.29)], [0.022, 0.018, 0.012], {"col": [Pal.WHEAT, Pal.SHELL_DARK], "gloss": 0.4, "seg": 6})
	b.tone(k, from)
	b.eye(Vector3(-0.36, 0.22, 0.18), 0.038, Vector3(-0.5, 0.15, 1))
	b.eye(Vector3(-0.25, 0.24, 0.195), 0.036, Vector3(0.35, 0.15, 1))
	b.lean = 0.15
	b.turn = 0.1


## Phéromone d'attraction: a horseshoe of rosy horn with a crumb held between its tips.
static func make_aimant(b: Bench) -> void:
	var k := b.solid
	var path := []
	for i in 11:
		var a := lerpf(-PI * 0.5, PI * 0.5, i / 10.0)
		path.append(Vector3(sin(a) * 0.24, -0.09 - cos(a) * 0.24, 0))
	path.push_front(Vector3(-0.24, 0.17, 0))
	path.append(Vector3(0.24, 0.17, 0))
	k.tube(path, 0.1, {"seg": 12, "ring": 40, "gloss": 0.95, "col": func(_u: float, v: float, _p: Vector3) -> Color:
		var end := minf(v, 1.0 - v)
		return Pal.SILK.lerp(Pal.VENOM_DARK, smoothstep(0.135, 0.15, end)).lerp(Pal.WORM_DARK.lerp(Pal.HEART, 0.6), smoothstep(0.17, 0.185, end))})
	for s in [-1.0, 1.0]:
		b.ring(k, Bench.at(Vector3(s * 0.24, 0.045, 0)), 0.1, 0.02, {"col": Pal.GOLD, "gloss": 1.0, "steps": 16})
	b.tone(k)
	var from := k.mark()
	b.crumb(Vector3(0, 0.23, 0), 0.115, 4)
	b.tone(k, from, 0.66)
	b.crumb(Vector3(-0.2, 0.34, 0.03), 0.042, 7)
	b.crumb(Vector3(0.19, 0.37, 0.0), 0.05, 8)
	b.turn = -0.3
