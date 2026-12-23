extends RefCounted
## The sixteen acid items. Sixteen different organs, seeds and vessels, not sixteen green drops.

const Bench := preload("res://src/view/models/items/bench.gd")
const MeshKit := preload("res://src/kit/mesh_kit.gd")
const Pal := preload("res://src/kit/pal.gd")
const IDS: Array[String] = ["split", "concentrated", "gland", "bounce", "pierce", "homing", "corrode", "puddle", "heavy", "double", "back", "sticky",
	"explosive", "orbit", "range", "rage"]


## Acide divisé: one gland, three spouts, three drops.
static func make_split(b: Bench) -> void:
	var k := b.solid
	k.blob(Vector3(0, -0.2, 0), Vector3(0.2, 0.18, 0.18), {"col": Pal.JADE, "gloss": 0.7, "seg": 14, "ring": 10})
	for i in 3:
		var side := i - 1.0
		var tip := Vector3(side * 0.31, 0.2 if i != 1 else 0.3, 0.02)
		k.tube([Vector3(side * 0.07, -0.13, 0), Vector3(side * 0.24, -0.04, 0.01), tip], [0.1, 0.066, 0.052, 0.05, 0.074], {"col": [Pal.JADE_DARK, Pal.JADE, Pal.JADE, Pal.JADE_LIGHT], "gloss": 0.7, "seg": 10, "ring": 9})
	b.tone(k)
	k.tube([Vector3(0, -0.3, 0), Vector3(0.01, -0.4, 0), Vector3(0.05, -0.47, 0)], [0.07, 0.05, 0.055], {"col": [Pal.JADE, Pal.JADE_DARK], "gloss": 0.4, "seg": 9})
	for s in [-1.0, 1.0]:
		b.leaf(k, Bench.at(Vector3(s * 0.03, -0.41, 0.03), Vector3(0.35, 0, -s * 1.25)), 0.32, 0.17, [Pal.JADE, Pal.JADE_LIGHT, Pal.JADE_DARK], {"curl": 0.3, "thick": 0.025, "gloss": 0.4, "tip": 0.9})
	for i in 3:
		var side := i - 1.0
		b.drop(Vector3(side * 0.33, 0.29 if i != 1 else 0.4, 0.02), 0.1, Vector3(side * 0.35, 1, 0), 0.9)
	b.turn = -0.15


## Acide concentré: a ripe poppy capsule, so full that it overflows.
static func make_concentrated(b: Bench) -> void:
	var k := b.solid
	var ribs := 9.0
	k.lathe([Vector2(0.05, -0.42), Vector2(0.05, -0.32), Vector2(0.15, -0.28), Vector2(0.27, -0.12), Vector2(0.28, 0.06), Vector2(0.2, 0.2), Vector2(0.13, 0.24)],
		{"seg": 36, "ring": 16, "gloss": 0.5, "deform": func(p: Vector3, u: float, _v: float) -> Vector3:
			var r := 1.0 + 0.055 * absf(cos(u * PI * ribs)) - 0.03
			return Vector3(p.x * r, p.y, p.z * r),
		"col": func(u: float, v: float, _p: Vector3) -> Color:
			return Pal.TEAL_DARK.lerp(Pal.JADE_LIGHT, 0.18 + 0.4 * absf(cos(u * PI * ribs)) * smoothstep(0.1, 0.6, v))})
	b.tone(k)
	for i in 6:  # the overflow, longer in front
		var a := TAU * i / 6.0 + 0.35
		var fall: float = [0.3, 0.14, 0.2, 0.12, 0.17, 0.2][i]
		var out := Vector3(sin(a), 0, cos(a))
		b.goo([out * 0.1 + Vector3(0, 0.25, 0), out * 0.2 + Vector3(0, 0.2, 0), out * 0.29 + Vector3(0, 0.2 - fall * 0.55, 0), out * 0.3 + Vector3(0, 0.2 - fall, 0)], [0.05, 0.05, 0.036, 0.034, 0.05, 0.036])
	b.ring(k, Bench.at(Vector3(0, 0.235, 0)), 0.15, 0.045, {"col": Pal.ACID, "gloss": 0.9, "glow": 0.5})
	var from := k.mark()
	k.lathe([Vector2(0.1, 0.24), Vector2(0.23, 0.3), Vector2(0.245, 0.325), Vector2(0.12, 0.36), Vector2(0, 0.37)], {"seg": 36, "gloss": 0.35, "deform": func(p: Vector3, u: float, v: float) -> Vector3:
			var r := 1.0 + 0.13 * cos(u * TAU * ribs) * smoothstep(0.1, 0.5, v)
			return Vector3(p.x * r, p.y, p.z * r),
		"col": func(u: float, _v: float, _p: Vector3) -> Color: return Pal.WHEAT_DARK.lerp(Pal.AMBER_LIGHT, 0.45 + 0.4 * cos(u * TAU * ribs))})
	b.tone(k, from)


## Glande rapide: a pink sac with a concertina neck that pumps.
static func make_gland(b: Bench) -> void:
	var k := b.solid
	k.push(Bench.at(Vector3.ZERO, Vector3(0, 0, -0.62)))
	k.lathe([Vector2(0, -0.42), Vector2(0.16, -0.38), Vector2(0.235, -0.24), Vector2(0.21, -0.08), Vector2(0.12, 0.01)], {"seg": 16, "ring": 12, "gloss": 0.85, "col": [Pal.WORM_DARK, Pal.WORM, Pal.WORM, Pal.WORM_DARK]})
	k.lathe([Vector2(0.1, 0.0), Vector2(0.165, 0.04), Vector2(0.1, 0.075), Vector2(0.15, 0.115), Vector2(0.09, 0.15), Vector2(0.135, 0.19), Vector2(0.08, 0.225), Vector2(0.07, 0.29), Vector2(0.095, 0.33), Vector2(0.05, 0.335)],
		{"seg": 14, "gloss": 0.6, "col": func(_u: float, v: float, p: Vector3) -> Color:
			return Pal.WORM_DARK.lerp(Pal.CREAM, smoothstep(0.08, 0.15, Vector2(p.x, p.z).length()) if v < 0.75 else 0.75)})
	for s in [-1.0, 1.0]:  # veins
		k.tube([Vector3(s * 0.05, 0.0, 0.12), Vector3(s * 0.12, -0.1, 0.17), Vector3(s * 0.07, -0.2, 0.215), Vector3(s * 0.13, -0.3, 0.155)], [0.014, 0.018, 0.013, 0.005], {"col": Pal.RUST_DARK, "gloss": 0.7, "seg": 6})
	b.tone(k)
	k.pop()
	var q := Basis(Vector3.BACK, -0.62) * Vector3(0, 0.42, 0)
	b.drop(q, 0.085, Vector3(0.58, 0.81, 0), 0.8)
	b.drop(q + Vector3(0.12, 0.15, 0), 0.05, Vector3(0.58, 0.81, 0), 0.8)
	b.turn = 0.0


## Acide rebondissant: a drop sitting on a coiled tendril.
static func make_bounce(b: Bench) -> void:
	var k := b.solid
	var path := []
	for i in 29:
		var a := i / 28.0 * TAU * 3.0
		var r := 0.2 - 0.045 * i / 28.0
		path.append(Vector3(cos(a) * r, -0.3 + 0.36 * i / 28.0, sin(a) * r))
	path.push_front(Vector3(0.3, -0.36, -0.1))
	k.tube(path, 0.036, {"col": [Pal.JADE_DARK, Pal.JADE, Pal.JADE_LIGHT, Pal.JADE_LIGHT], "gloss": 0.6, "seg": 7, "ring": 64})
	b.tone(k)
	b.leaf(k, Bench.at(Vector3(0.27, -0.36, -0.06), Vector3(-1.2, 0.9, 0)), 0.2, 0.13, [Pal.JADE_DARK, Pal.JADE, Pal.JADE_LIGHT], {"curl": 0.3})
	b.ball(k, Vector3(0, 0.23, 0), Vector3(0.2, 0.175, 0.2), {"col": func(_u: float, _v: float, p: Vector3) -> Color:
			return Pal.ACID_DEEP.lerp(Pal.ACID, smoothstep(0.06, 0.2, p.y)).lerp(Pal.ACID_HOT, 0.8 * smoothstep(0.3, 0.42, p.y)), "gloss": 1.0, "glow": 0.5, "seg": 20, "ring": 14})
	b.lean = 0.12


## Acide perforant: a bramble thorn through three scales.
static func make_pierce(b: Bench) -> void:
	var k := b.solid
	var dir := Vector3(0.62, 0.78, 0.12).normalized()
	k.tube([dir * -0.44 + Vector3(-0.05, 0.03, 0), dir * -0.2, dir * 0.1, dir * 0.5], [0.105, 0.075, 0.058, 0.042, 0.003], {"col": [Pal.RUST_DARK, Pal.RUST_DARK, Pal.RUST, Pal.RUST_LIGHT, Pal.CREAM], "gloss": 0.8, "seg": 10, "ring": 14})
	for i in 3:
		var r: float = [0.17, 0.15, 0.125][i]
		k.push(Bench.aim(dir * [-0.2, -0.03, 0.13][i], dir + Vector3(0.12 * (i - 1), 0, 0.3), i * 0.7))
		k.lathe([Vector2(0.03, -0.024), Vector2(r * 0.9, -0.03), Vector2(r, 0.0), Vector2(r * 0.86, 0.034), Vector2(0.03, 0.06)], {"seg": 18, "gloss": 0.9,
			"col": func(_u: float, v: float, _p: Vector3) -> Color: return Pal.COBALT_DARK.lerp(Pal.COBALT_LIGHT if v > 0.4 and v < 0.6 else Pal.COBALT, smoothstep(0.1, 0.6, v))})
		k.pop()
	b.tone(k)
	b.goo([dir * 0.16, dir * 0.25, dir * 0.36], [0.05, 0.085, 0.078, 0.05, 0.03])
	k.blob(dir * -0.43 + Vector3(-0.05, 0.03, 0), Vector3.ONE * 0.108, {"col": Pal.RUST_DARK, "gloss": 0.8, "seg": 12, "ring": 9})
	b.drop(dir * 0.3 + Vector3(0.05, -0.13, 0.05), 0.045, Vector3.UP, 1.0)
	b.turn = 0.0


## Acide chercheur: a drop that has grown feelers and a tail, and sniffs its way.
static func make_homing(b: Bench) -> void:
	var k := b.solid
	var skin := func(_u: float, _v: float, p: Vector3) -> Color:
		return Pal.JADE.lerp(Pal.ACID_DEEP, smoothstep(-0.34, -0.22, p.y)).lerp(Pal.ACID, smoothstep(-0.24, 0.12, p.y)).lerp(Pal.ACID_HOT, 0.6 * smoothstep(0.22, 0.34, p.y))
	k.tube([Vector3(-0.17, 0.15, 0.03), Vector3(0.02, 0.09, 0.01), Vector3(0.13, -0.1, 0), Vector3(0.03, -0.29, 0), Vector3(-0.17, -0.3, 0), Vector3(-0.21, -0.18, 0.01)],
		[0.175, 0.175, 0.16, 0.125, 0.09, 0.06, 0.03, 0.01], {"col": skin, "gloss": 1.0, "glow": 0.45, "seg": 14, "ring": 26})
	k.blob(Vector3(-0.17, 0.15, 0.03), Vector3(0.2, 0.185, 0.19), {"col": skin, "gloss": 1.0, "glow": 0.45, "seg": 16, "ring": 12})
	b.eye(Vector3(-0.28, 0.17, 0.165), 0.052, Vector3(-0.5, 0.1, 1))
	b.eye(Vector3(-0.11, 0.18, 0.2), 0.052, Vector3(0.25, 0.1, 1))
	var from := k.mark()
	for s in [-1.0, 1.0]:
		var o := Vector3(-0.17 + s * 0.07, 0.31, 0.06)
		k.tube([o, o + Vector3(s * 0.06 - 0.03, 0.11, 0.02), o + Vector3(s * 0.15 - 0.07, 0.13, 0.08)], [0.022, 0.018, 0.016], {"col": Pal.JADE_DARK, "gloss": 0.5, "seg": 6})
		k.blob(o + Vector3(s * 0.15 - 0.07, 0.13, 0.08), Vector3.ONE * 0.034, {"col": Pal.JADE_LIGHT, "gloss": 0.8, "seg": 8, "ring": 6})
	b.tone(k, from)
	b.turn = 0.1


## Acide qui ronge: a blue wing case with a bite melted out of it, its edge still running.
static func make_corrode(b: Bench) -> void:
	var k := b.solid
	var hole := Vector2(0.18, 0.17)
	var bite := 0.165
	var rim := func(u: float) -> float:  # how far the shell reaches in direction u before the bite
		var e := Vector2(-sin(u * TAU), cos(u * TAU))
		var full := 1.0 / Vector2(e.x / 0.31, e.y / 0.38).length()
		var along := e.dot(hole)
		var gap := along * along - hole.length_squared() + bite * bite
		return minf(full, along - sqrt(gap)) if gap > 0.0 and along > 0.0 else full
	var on_shell := func(q: Vector2) -> Vector3:  # the case is a dome that narrows toward its tip
		return Vector3(q.x * (1.0 - 0.32 * smoothstep(0.1, -0.38, q.y)), q.y, 0.2 * sqrt(maxf(0.0, 1.0 - Vector2(q.x / 0.31, q.y / 0.38).length_squared())))
	k.surface(func(u: float, v: float) -> Vector3:
		var reach: float = minf(1.0, v / 0.72) if v < 0.75 else (1.0 if v < 0.9 else 0.0)
		var q := Vector2(-sin(u * TAU), cos(u * TAU)) * float(rim.call(u)) * sin(reach * PI * 0.5)
		var p: Vector3 = on_shell.call(q)
		return Vector3(p.x, p.y, (p.z - 0.03 * exp(-absf(q.x) * 40.0)) if v < 0.75 else -0.05), 48, 14,
		{"gloss": 0.95, "col": func(_u: float, v: float, p: Vector3) -> Color:
			var burnt := smoothstep(bite + 0.1, bite + 0.02, (Vector2(p.x, p.y) - hole).length())
			var c := Pal.COBALT.lerp(Pal.COBALT_LIGHT, 0.75 * smoothstep(-0.25, 0.3, p.y)).lerp(Pal.COBALT_DARK, exp(-absf(p.x + 0.02) * 34.0) * 0.8)
			return c.lerp(Pal.INK, burnt * 0.85) if v < 0.95 else Pal.COBALT_DARK})
	b.tone(k)
	var edge := []
	var back := hole.angle() + PI
	var spread := acos(bite / hole.length())
	for i in 6:
		var a := back + lerpf(-spread, spread, (i + 0.5) / 6.0)
		edge.append((on_shell.call(hole + Vector2(cos(a), sin(a)) * bite) as Vector3) + Vector3(0, 0, -0.005))
	for s in [-1.0, 1.0]:  # from the round bottom of the bite straight out to the rim of the shell
		var out := hole.normalized().rotated(s * asin(bite / hole.length()))
		for far: float in [0.72, 0.95]:
			edge.insert(0 if s > 0.0 else edge.size(), on_shell.call(out * far / Vector2(out.x / 0.31, out.y / 0.38).length()))
	b.goo(edge, [0.03, 0.04, 0.046, 0.042, 0.048, 0.042, 0.03], [Pal.ACID, Pal.ACID], 0.5, 9)
	for q: Array in [[back + 0.1, 0.16, 0.038], [back + 0.85, 0.3, 0.046]]:
		var o := hole + Vector2(cos(q[0]), sin(q[0])) * bite
		var path := []
		for i in 4:
			path.append((on_shell.call(o - Vector2(0, q[1] * i / 3.0)) as Vector3) + Vector3(0, 0, 0.012))
		b.goo(path, [q[2], q[2] * 0.7, q[2] * 0.75, q[2] * 1.15, q[2]], [Pal.ACID, Pal.ACID, Pal.ACID_HOT])
	b.drop(Vector3(0.23, 0.22, 0.09), 0.07, Vector3(0.1, 1, 0), 0.9)
	b.turn = -0.25


## Flaque acide: a round leaf used as a saucer, about to spill.
static func make_puddle(b: Bench) -> void:
	var k := b.solid
	k.lathe([Vector2(0.02, -0.11), Vector2(0.17, -0.09), Vector2(0.31, -0.02), Vector2(0.41, 0.07), Vector2(0.4, 0.085), Vector2(0.3, 0.02), Vector2(0.16, -0.04), Vector2(0, -0.06)],
		{"seg": 32, "ring": 14, "gloss": 0.4, "deform": func(p: Vector3, u: float, _v: float) -> Vector3:
			var r := Vector2(p.x, p.z).length() / 0.41
			var lip := absf(u - 0.03)
			return p * Vector3(1, 1, 1) + Vector3(0, (0.035 * sin(u * TAU * 4.0 + 0.8) - 0.09 * exp(-lip * lip * 260.0)) * r * r, 0),
		"col": func(u: float, v: float, _p: Vector3) -> Color:
			var vein := pow(absf(cos(u * TAU * 4.0)), 10.0)
			return Pal.JADE_DARK.lerp(Pal.JADE_LIGHT, 0.75 * vein + 0.1) if v > 0.5 else Pal.JADE_DARK.lerp(Pal.JADE, 0.6 * vein)})
	k.tube([Vector3(0, -0.09, 0), Vector3(-0.04, -0.2, -0.02), Vector3(-0.16, -0.3, -0.03)], [0.045, 0.034, 0.03], {"col": [Pal.JADE, Pal.JADE_DARK], "gloss": 0.4, "seg": 8})
	b.tone(k)
	k.lathe([Vector2(0.31, 0.0), Vector2(0.325, 0.03), Vector2(0.28, 0.052), Vector2(0.0, 0.056)], {"seg": 28, "ring": 8, "gloss": 1.0, "glow": 0.5, "col": [Pal.ACID_DEEP, Pal.ACID_DEEP, Pal.ACID, Pal.ACID, Pal.ACID_HOT]})
	b.goo([Vector3(0.05, 0.03, 0.24), Vector3(0.06, 0.035, 0.37), Vector3(0.065, -0.05, 0.43), Vector3(0.065, -0.19, 0.44)], [0.06, 0.06, 0.044, 0.03, 0.052, 0.04])
	for q: Array in [[Vector3(-0.13, 0.06, 0.08), 0.052], [Vector3(-0.03, 0.055, -0.12), 0.036], [Vector3(0.15, 0.055, -0.03), 0.04]]:
		k.blob(q[0], Vector3(1, 0.75, 1) * q[1], {"col": Pal.ACID_HOT, "gloss": 1.0, "glow": 0.5, "seg": 10, "ring": 7})
	b.lean = 0.5
	b.turn = -0.1


## Goutte lourde: a stone weight with a root for a handle, filled with acid.
static func make_heavy(b: Bench) -> void:
	var k := b.solid
	k.blob(Vector3(0, -0.11, 0), Vector3(0.33, 0.28, 0.28), {"seg": 18, "ring": 14, "gloss": 0.3, "deform": func(p: Vector3, u: float, v: float) -> Vector3:
			var q := p + Vector3(0, 0.11, 0)
			q *= 1.0 + 0.05 * sin(u * TAU * 3.0 + v * 5.0) * sin(v * PI)
			return Vector3(q.x, maxf(q.y, -0.22), q.z) - Vector3(0, 0.11, 0),
		"col": func(_u: float, _v: float, p: Vector3) -> Color: return Pal.SLATE_DARK.lerp(Pal.SLATE, smoothstep(-0.3, 0.12, p.y))})
	k.tube([Vector3(-0.19, 0.05, 0), Vector3(-0.21, 0.27, 0.01), Vector3(-0.08, 0.38, 0), Vector3(0.1, 0.37, 0), Vector3(0.21, 0.26, -0.01), Vector3(0.19, 0.04, 0)], [0.075, 0.056, 0.05, 0.055, 0.05, 0.056, 0.08], {"col": [Pal.WHEAT_DARK, Pal.WHEAT, Pal.WHEAT, Pal.WHEAT_DARK], "gloss": 0.35, "seg": 9})
	b.leaf(k, Bench.at(Vector3(0.17, 0.32, 0.04), Vector3(0.3, 0, -1.1)), 0.17, 0.1, [Pal.JADE_DARK, Pal.JADE, Pal.JADE_LIGHT], {"curl": 0.2})
	b.tone(k)
	b.ring(k, Bench.at(Vector3(0, -0.12, 0.262), Vector3(PI / 2, 0, 0), Vector3(1, 1, 1.12)), 0.125, 0.03, {"col": Pal.SLATE_DARK, "gloss": 0.4})
	k.push_at(Vector3(0, -0.15, 0.285), Vector3.ZERO, Vector3(1, 1, 0.6))
	b.drop(Vector3.ZERO, 0.092, Vector3.UP, 0.7)
	k.pop()
	b.turn = -0.2


## Double glande: twin sacs tied together with silk, two nozzles.
static func make_double(b: Bench) -> void:
	var k := b.solid
	for s in [-1.0, 1.0]:
		k.push_at(Vector3(s * 0.165, -0.02, 0), Vector3(0, 0, -s * 0.1))
		k.lathe([Vector2(0.02, -0.4), Vector2(0.05, -0.36), Vector2(0.115, -0.27), Vector2(0.142, -0.1), Vector2(0.125, 0.06), Vector2(0.075, 0.15)], {"seg": 16, "ring": 16, "gloss": 0.95, "glow": 0.45, "col": [Pal.JADE_DARK, Pal.ACID_DEEP, Pal.ACID, Pal.ACID, Pal.ACID_HOT]})
		var from := k.mark()
		k.lathe([Vector2(0.115, 0.09), Vector2(0.13, 0.12), Vector2(0.095, 0.18), Vector2(0.05, 0.24), Vector2(0.046, 0.3), Vector2(0.085, 0.37), Vector2(0.07, 0.385), Vector2(0, 0.33)], {"seg": 14, "gloss": 0.75, "col": [Pal.VENOM_DARK, Pal.INK_LIGHT, Pal.VENOM_DARK, Pal.INK_LIGHT, Pal.INK_LIGHT, Pal.CREAM, Pal.INK, Pal.EYE]})
		for y in [-0.17, -0.12, -0.07]:
			b.ring(k, Bench.at(Vector3(0, y, 0), Vector3(0, 0, s * 0.1)), 0.138, 0.024, {"col": Pal.SILK, "gloss": 0.25, "steps": 20, "around": 6})
		b.tone(k, from)
		k.pop()
	var from := k.mark()
	k.blob(Vector3(0, -0.14, 0.05), Vector3(0.05, 0.085, 0.06), {"col": Pal.SILK, "gloss": 0.3})
	for s in [-1.0, 1.0]:
		b.leaf(k, Bench.at(Vector3(0, -0.15, 0.09), Vector3(0.2, 0, PI - s * 0.35)), 0.2, 0.06, [Pal.SILK, Pal.CREAM, Pal.SILK], {"tip": 0.1, "curl": 0.1})
	b.tone(k, from, 0.66)
	b.drop(Vector3(-0.2, 0.42, 0), 0.05, Vector3(-0.15, 1, 0), 1.0)
	b.drop(Vector3(0.2, 0.42, 0), 0.05, Vector3(0.15, 1, 0), 1.0)
	b.turn = -0.15


## Crachat arrière: a cut reed that spits from both ends.
static func make_back(b: Bench) -> void:
	var k := b.solid
	k.push(Bench.at(Vector3.ZERO, Vector3(0, 0, -PI / 2 + 0.62)))
	k.lathe([Vector2(0.09, -0.21), Vector2(0.155, -0.225), Vector2(0.16, -0.19), Vector2(0.138, -0.1), Vector2(0.142, -0.03), Vector2(0.172, 0.0), Vector2(0.142, 0.03), Vector2(0.138, 0.1), Vector2(0.16, 0.19), Vector2(0.155, 0.225), Vector2(0.09, 0.21)],
		{"seg": 18, "ring": 24, "gloss": 0.55, "col": [Pal.SHELL_DARK, Pal.SILK, Pal.CREAM, Pal.WHEAT, Pal.WHEAT_DARK, Pal.CREAM, Pal.WHEAT_DARK, Pal.WHEAT, Pal.CREAM, Pal.SILK, Pal.SHELL_DARK]})
	b.tone(k)
	for s in [-1.0, 1.0]:
		b.drop(Vector3(0, s * 0.29, 0), 0.135, Vector3(0, -s, 0), 0.7)
		b.drop(Vector3(0.02, s * 0.475, 0.0), 0.07, Vector3(0, -s, 0), 1.0)
	k.pop()
	var from := k.mark()
	b.leaf(k, Bench.at(Vector3(0.0, 0.13, 0.04), Vector3(0.25, 0, -0.45)), 0.3, 0.16, [Pal.JADE, Pal.JADE_LIGHT, Pal.JADE_DARK], {"curl": 0.25})
	b.leaf(k, Bench.at(Vector3(-0.05, 0.13, 0.02), Vector3(0.1, 0, 0.6)), 0.22, 0.13, [Pal.JADE, Pal.JADE_LIGHT, Pal.JADE_DARK], {"curl": 0.25})
	b.tone(k, from)
	b.turn = 0.0


## Acide collant: a sundew leaf, every hair tipped with glue.
static func make_sticky(b: Bench) -> void:
	var k := b.solid
	k.tube([Vector3(0.05, -0.44, -0.03), Vector3(-0.02, -0.28, -0.05), Vector3(0, -0.05, -0.02)], [0.04, 0.032, 0.04], {"col": [Pal.JADE_DARK, Pal.JADE], "gloss": 0.4, "seg": 8})
	k.blob(Vector3(0, 0.08, 0), Vector3(0.215, 0.205, 0.075), {"col": [Pal.RUST_DARK, Pal.HEART, Pal.HEART, Pal.HEART_DARK], "gloss": 0.6, "seg": 18, "ring": 8})
	var dew := []
	for i in 13:
		var a := TAU * i / 13.0
		var c := Vector3(0, 0.08, 0)
		var tip := c + Bench.dial(a, 0.335, 0.085)
		k.tube([c + Bench.dial(a, 0.19, 0.0), c + Bench.dial(a, 0.28, 0.02), tip], [0.022, 0.014, 0.012], {"col": [Pal.HEART_DARK, Pal.HEART, Pal.WORM], "gloss": 0.5, "seg": 5, "ring": 4})
		dew.append([tip, 0.043])
	for i in 6:
		var a := TAU * i / 6.0 + 0.3
		var tip := Vector3(0, 0.08, 0) + Bench.dial(a, 0.12, 0.17)
		k.tube([Vector3(0, 0.08, 0) + Bench.dial(a, 0.09, 0.05), tip], [0.018, 0.012], {"col": [Pal.HEART_DARK, Pal.WORM], "seg": 5})
		dew.append([tip, 0.04])
	b.tone(k)
	for d: Array in dew:
		k.blob(d[0], Vector3.ONE * d[1], {"col": [Pal.ACID_HOT, Pal.ACID, Pal.ACID], "gloss": 1.0, "glow": 0.5, "seg": 10, "ring": 7})
	b.turn = -0.15


## Acide explosif: a spiked husk splitting open on a burning core.
static func make_explosive(b: Bench) -> void:
	var k := b.solid
	for s in [-1.0, 1.0]:
		k.push_at(Vector3(s * 0.035, -0.18, 0), Vector3(0, 0, -s * 0.24))
		k.blob(Vector3(0, 0.18, 0), Vector3(0.27, 0.27, 0.27), {"seg": 16, "ring": 12, "gloss": 0.4,
			"deform": func(p: Vector3, _u: float, _v: float) -> Vector3: return Vector3(maxf(p.x * s, 0.02 + 0.02 * sin(p.y * 40.0)) * s, p.y, p.z),
			"col": func(_u: float, _v: float, p: Vector3) -> Color:
				return Pal.FLAME_HOT.lerp(Pal.FLAME_DARK, smoothstep(0.03, 0.055, p.x * s)).lerp(Pal.JADE_DARK.lerp(Pal.ACID_DEEP, 0.35 + 0.4 * smoothstep(0.1, 0.4, p.y)), smoothstep(0.05, 0.1, p.x * s))})
		for i in 15:  # spines spread evenly over the half shell
			var y := 1.0 - 2.0 * (i + 0.5) / 15.0
			var a := i * 2.4
			var n := Vector3(s * (0.16 + absf(cos(a))) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y)).normalized()
			b.thorn(Vector3(0, 0.18, 0) + n * 0.25, n + Vector3(0, 0.15, 0), 0.14, 0.042, [Pal.JADE_DARK, Pal.WHEAT, Pal.AMBER_LIGHT], 0.3, 5)
		k.pop()
	b.tone(k)
	b.ball(k, Vector3(0, 0.03, 0.0), Vector3(0.17, 0.215, 0.225), {"gloss": 0.8, "glow": 0.85, "seg": 18, "ring": 14, "col": func(_u: float, _v: float, p: Vector3) -> Color:
		var far := Vector2(p.x * 1.5, p.y - 0.05).length() + 0.02 * sin(p.y * 40.0)
		return Pal.ACID_HOT.lerp(Pal.FLAME_HOT, smoothstep(0.02, 0.11, far)).lerp(Pal.FLAME, smoothstep(0.1, 0.22, far))})
	b.drop(Vector3(0.01, 0.35, 0.02), 0.062, Vector3.UP, 1.2, [Pal.FLAME, Pal.FLAME_HOT, Pal.ACID_HOT], 0.8)
	b.drop(Vector3(-0.1, 0.42, 0), 0.035, Vector3(-0.3, 1, 0), 1.2, [Pal.FLAME, Pal.FLAME_HOT, Pal.ACID_HOT], 0.8)
	b.lean = 0.15
	b.turn = 0.12


## Goutte orbitale: a drop running around a hoop of bent twig.
static func make_orbit(b: Bench) -> void:
	var k := b.solid
	var tilt := Bench.at(Vector3.ZERO, Vector3(0.42, 0, -0.38))
	b.ring(k, tilt, 0.36, 0.028, {"col": func(_u: float, v: float, _p: Vector3) -> Color: return Pal.WHEAT_DARK.lerp(Pal.WHEAT, 0.5 + 0.5 * sin(v * TAU * 6.0)), "gloss": 0.4, "steps": 34, "around": 7})
	for v in [0.1, 0.62]:
		b.leaf(k, tilt * Bench.at(Vector3(cos(v * TAU) * 0.36, 0.02, sin(v * TAU) * 0.36), Vector3(0, 0, 0.3)), 0.13, 0.075, [Pal.JADE_DARK, Pal.JADE, Pal.JADE_LIGHT], {"curl": 0.3})
	k.lathe([Vector2(0, -0.2), Vector2(0.11, -0.15), Vector2(0.165, -0.02), Vector2(0.13, 0.11), Vector2(0.05, 0.18), Vector2(0, 0.21)], {"seg": 18, "ring": 14, "gloss": 0.9, "col": func(u: float, v: float, _p: Vector3) -> Color:
		return Pal.INK_LIGHT.lerp(Pal.VENOM, 0.25 + 0.3 * v).lerp(Pal.CREAM, 0.55 * smoothstep(0.75, 0.95, cos(u * TAU * 6.0)))})
	b.tone(k)
	var trail := []
	for i in 7:
		var a := 1.15 + i * 0.2
		trail.append(tilt * Vector3(cos(a) * 0.36, 0.0, sin(a) * 0.36))
	b.goo(trail, [0.09, 0.105, 0.075, 0.055, 0.04, 0.02, 0.004], [Pal.ACID, Pal.ACID, Pal.ACID_DEEP], 0.55, 10)
	b.ball(k, trail[0], Vector3.ONE * 0.135, {"col": [Pal.ACID_DEEP, Pal.ACID, Pal.ACID, Pal.ACID_HOT], "gloss": 1.0, "glow": 0.5, "seg": 18, "ring": 12})
	b.lean = 0.1
	b.turn = 0.0


## Glande longue: a gland drawn out into one long snout with gold hoops, spitting far.
static func make_range(b: Bench) -> void:
	var k := b.solid
	var path := [Vector3(-0.36, -0.36, 0), Vector3(-0.28, -0.22, 0), Vector3(-0.1, -0.08, 0.0), Vector3(0.05, 0.05, 0.01), Vector3(0.2, 0.2, 0.02)]
	k.tube(path, [0.06, 0.18, 0.215, 0.205, 0.16, 0.115, 0.092, 0.08, 0.072, 0.07, 0.1], {"seg": 16, "ring": 34, "gloss": 0.9, "col": func(u: float, v: float, _p: Vector3) -> Color:
			return Pal.TEAL_DARK.lerp(Pal.TEAL, 0.3 + 0.6 * v).lerp(Pal.SILK, 0.6 * smoothstep(0.6, 1.0, cos(u * TAU * 3.0)) * smoothstep(0.1, 0.5, v)) if v < 0.93 else Pal.CREAM})
	for q: Array in [[0.5, 0.118], [0.72, 0.085]]:
		b.ring(k, Bench.aim((path[2] as Vector3).lerp(path[4], q[0] * 2.0 - 1.0), Vector3(1, 1, 0.07)), q[1], 0.028, {"col": Pal.GOLD, "gloss": 1.0, "steps": 18, "around": 7})
	b.tone(k)
	for q: Array in [[Vector3(0.26, 0.26, 0.02), 0.092], [Vector3(0.37, 0.37, 0.025), 0.064], [Vector3(0.455, 0.455, 0.03), 0.042]]:
		b.drop(q[0], q[1], Vector3(-0.72, -0.7, 0), 1.0)
	b.turn = -0.1


## Rage de reine: her crowned head, red with anger, two embers for eyes.
static func make_rage(b: Bench) -> void:
	var k := b.solid
	b.ball(k, Vector3(0, -0.04, 0), Vector3(0.3, 0.29, 0.22), {"seg": 24, "ring": 16, "gloss": 0.85, "deform": func(p: Vector3, _u: float, _v: float) -> Vector3:
			var low := smoothstep(0.1, -0.33, p.y)
			return Vector3(p.x * (1.05 - 0.42 * low), p.y + 0.05 * smoothstep(0.05, 0.25, absf(p.x)) * smoothstep(0.0, 0.2, p.y), p.z),
		"col": func(_u: float, _v: float, p: Vector3) -> Color: return Pal.RUST_DARK.lerp(Pal.BLOOD, smoothstep(-0.3, 0.12, p.y)).lerp(Pal.RUST_LIGHT, 0.4 * smoothstep(0.12, 0.25, p.y))})
	for s in [-1.0, 1.0]:
		k.tube([Vector3(s * 0.1, -0.24, 0.1), Vector3(s * 0.2, -0.33, 0.17), Vector3(s * 0.14, -0.43, 0.2), Vector3(s * 0.02, -0.42, 0.2)], [0.055, 0.052, 0.036, 0.004], {"col": [Pal.RUST_DARK, Pal.SHELL_DARK, Pal.SHELL_LIGHT], "gloss": 0.9, "seg": 8})
		k.tube([Vector3(s * 0.2, 0.14, 0.05), Vector3(s * 0.33, 0.27, 0.02), Vector3(s * 0.45, 0.2, 0.06)], [0.032, 0.026, 0.024, 0.034], {"col": [Pal.RUST_DARK, Pal.RUST], "gloss": 0.6, "seg": 8})
		k.tube([Vector3(s * 0.27, 0.11, 0.12), Vector3(s * 0.16, 0.085, 0.2), Vector3(s * 0.045, 0.0, 0.225)], [0.03, 0.05, 0.026], {"col": [Pal.RUST_DARK, Pal.SHELL_DARK], "gloss": 0.6, "seg": 7})
	b.tone(k)
	for s in [-1.0, 1.0]:
		k.push(Bench.at(Vector3(s * 0.155, 0.01, 0.185), Vector3(0, s * 0.45, s * 0.42)))
		k.blob(Vector3(0, -0.006, 0), Vector3(0.09, 0.07, 0.05), {"col": Pal.EYE, "gloss": 0.6, "seg": 14, "ring": 8})
		k.blob(Vector3(0, -0.01, 0.02), Vector3(0.068, 0.05, 0.042), {"col": [Pal.FLAME, Pal.FLAME_HOT, Pal.ACID_HOT], "gloss": 0.9, "glow": 0.9, "seg": 14, "ring": 8})
		k.pop()
	var from := k.mark()
	b.crown(Bench.at(Vector3(0, 0.2, 0.0), Vector3(-0.1, 0, 0)), 0.17, 0.2)
	b.tone(k, from, 0.7)
	b.turn = -0.25
