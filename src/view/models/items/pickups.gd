extends RefCounted
## What falls on the ground, and the small pictures the interface needs beside the items.

const Bench := preload("res://src/view/models/items/bench.gd")
const MeshKit := preload("res://src/kit/mesh_kit.gd")
const Pal := preload("res://src/kit/pal.gd")
const IDS: Array[String] = ["food", "bigfood", "heart", "egg", "key", "heart_half", "heart_empty", "worker"]


## One golden crumb.
static func make_food(b: Bench) -> void:
	b.crumb(Vector3.ZERO, 0.3, 3)
	b.tone(b.solid, 0, 0.62)
	b.lean = 0.1


## A heap of three crumbs with a red berry on top.
static func make_bigfood(b: Bench) -> void:
	var k := b.solid
	b.crumb(Vector3(-0.17, -0.15, 0.05), 0.21, 2)
	b.crumb(Vector3(0.18, -0.17, 0.08), 0.19, 6)
	b.crumb(Vector3(0.02, -0.12, -0.17), 0.21, 9)
	b.leaf(k, Bench.at(Vector3(0.05, 0.27, 0.0), Vector3(0.6, 0.3, -0.95)), 0.2, 0.12, [Pal.JADE_DARK, Pal.JADE, Pal.JADE_LIGHT], {"curl": -0.2})
	k.tube([Vector3(0.01, 0.23, 0.02), Vector3(0.03, 0.32, 0.01), Vector3(0.0, 0.38, 0.0)], [0.02, 0.016, 0.024], {"col": [Pal.JADE_DARK, Pal.WHEAT_DARK], "seg": 6})
	b.tone(k, 0, 0.62)
	k.blob(Vector3(0.0, 0.11, 0.04), Vector3(0.165, 0.155, 0.16), {"col": func(_u: float, _v: float, p: Vector3) -> Color: return Pal.HEART_DARK.lerp(Pal.HEART, smoothstep(-0.04, 0.14, p.y)), "gloss": 1.0, "glow": 0.15, "seg": 16, "ring": 12, "deform": func(p: Vector3, _u: float, _v: float) -> Vector3:
		return p - Vector3(0, 0.05 * exp(-Vector2(p.x, p.z - 0.04).length() * 26.0) * float(p.y > 0.1), 0)})
	b.lean = 0.2


## A ruby heart ripened like a fruit: two lobes, a stalk with sepals, light inside.
static func make_heart(b: Bench) -> void:
	var red := func(_u: float, v: float, p: Vector3) -> Color:
		return Pal.HEART_DARK.lerp(Pal.HEART, smoothstep(-0.36, 0.02, p.y)).lerp(Pal.RUST_LIGHT, 0.55 * smoothstep(0.35, 0.0, Vector2(p.x + 0.05, p.y - 0.02).length()) * float(v < 0.5))
	b.heart(b.solid, Transform3D.IDENTITY, 0.36, 0.42, {"col": red, "gloss": 1.0, "glow": 0.38, "seg": 32, "ring": 16})
	_stalk(b, Pal.JADE_DARK, Pal.JADE)
	b.turn = -0.25


static func _stalk(b: Bench, dark: Color, pale: Color) -> void:
	var k := b.solid
	var from := k.mark()
	k.tube([Vector3(0, 0.12, 0), Vector3(0.0, 0.24, 0.0), Vector3(0.05, 0.35, 0.0)], [0.035, 0.03, 0.036], {"col": [dark, pale, dark], "gloss": 0.5, "seg": 8})
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		b.leaf(k, Bench.at(Vector3(sin(a) * 0.02, 0.19, cos(a) * 0.02), Vector3(0, a, 0)) * Bench.at(Vector3.ZERO, Vector3(1.05, 0, 0)), 0.17, 0.085, [dark, pale, pale], {"curl": -0.1, "gloss": 0.4})
	b.tone(k, from)


## A dark dry husk in the shape of the heart, open in front.
static func make_heart_empty(b: Bench) -> void:
	_husk(b, 0.0)
	_stalk(b, Pal.SHELL_DARK, Pal.SHELL)
	b.turn = -0.25


## The husk with its left half still ripe.
static func make_heart_half(b: Bench) -> void:
	_husk(b, 1.0)
	b.solid.surface(func(u: float, v: float) -> Vector3:
		var q := Bench.heart_point(-u * TAU, 0.345)
		var r := sin(v * PI)
		var y := q.y if q.x < 0.0 else clampf(q.y, -0.355, 0.11)  # the cut runs from the cleft to the tip
		return Vector3(minf(0.0, q.x * r), lerpf(0.04, y, r), cos(v * PI) * 0.17), 32, 16,
		{"gloss": 1.0, "glow": 0.38, "col": func(_u: float, v: float, p: Vector3) -> Color:
			if p.x > -0.002:
				return Pal.HEART_DARK
			return Pal.HEART_DARK.lerp(Pal.HEART, smoothstep(-0.36, 0.02, p.y)).lerp(Pal.RUST_LIGHT, 0.55 * smoothstep(0.35, 0.0, Vector2(p.x + 0.12, p.y - 0.02).length()) * float(v < 0.5))})
	_stalk(b, Pal.JADE_DARK, Pal.JADE)
	b.turn = -0.25


## A hollow heart: a thick rim around a sunken dark bed. [param half] keeps only the right side of the rim.
static func _husk(b: Bench, half: float) -> void:
	var k := b.solid
	k.surface(func(u: float, v: float) -> Vector3:
		var q := Bench.heart_point(-u * TAU, 0.36)
		var r: float = [0.0, 0.62, 0.8, 0.9, 1.0, 0.86, 0.0][roundi(v * 6.0)]
		var z: float = [-0.07, -0.05, 0.1, 0.14, 0.02, -0.14, -0.2][roundi(v * 6.0)]
		return Vector3(q.x * r, lerpf(0.04, q.y, r), z), 32, 6,
		{"gloss": 0.5, "col": func(_u: float, v: float, p: Vector3) -> Color:
			var rim: float = [0.0, 0.0, 0.75, 1.0, 0.55, 0.2, 0.0][roundi(v * 6.0)]
			var c := Pal.EYE.lerp(Pal.SHELL_LIGHT, 0.85 * rim)
			return c.lerp(Pal.HEART_DARK, half * 0.5 * float(p.x < 0.0))})
	b.tone(k, 0, 0.6)


## A pearly ant egg: milky white, blushing toward the ground, with a cool rim.
static func make_egg(b: Bench) -> void:
	b.solid.push_at(Vector3.ZERO, Vector3(0, 0, -0.35))
	b.solid.lathe([Vector2(0, -0.4), Vector2(0.14, -0.375), Vector2(0.255, -0.22), Vector2(0.28, -0.02), Vector2(0.235, 0.19), Vector2(0.13, 0.34), Vector2(0, 0.4)], {"seg": 20, "ring": 18, "gloss": 1.0, "glow": 0.5, "col": func(_u: float, _v: float, p: Vector3) -> Color:
		var side := (p.x * 0.8 - p.y) / 0.4
		return Pal.SILK.lerp(Pal.WORM, 0.55 * smoothstep(-0.05, 1.0, side)).lerp(Pal.COBALT_LIGHT, 0.35 * smoothstep(0.4, 1.0, -side)).lerp(Color.WHITE, smoothstep(0.22, 0.0, Vector2(p.x + 0.05, p.y - 0.08).length()) * float(p.z > 0.0))})
	b.solid.pop()
	b.tone(b.solid, 0, 0.72)
	b.lean = 0.15


## A key carved from one bone: a round bow, a knuckled shaft, two square teeth.
static func make_key(b: Bench) -> void:
	var k := b.solid
	var bone := [Pal.CREAM, Pal.SILK, Pal.CREAM]
	k.push_at(Vector3.ZERO, Vector3(0, 0, -0.6))
	b.ring(k, Bench.at(Vector3(0, 0.25, 0), Vector3(PI / 2, 0, 0), Vector3(1.12, 1, 0.95)), 0.135, 0.056, {"col": bone, "gloss": 0.6, "steps": 26, "around": 10})
	k.lathe([Vector2(0, -0.42), Vector2(0.05, -0.41), Vector2(0.068, -0.37), Vector2(0.054, -0.32), Vector2(0.052, -0.1), Vector2(0.056, 0.0), Vector2(0.09, 0.05), Vector2(0.09, 0.08), Vector2(0.06, 0.12)], {"seg": 14, "ring": 20, "col": bone, "gloss": 0.6})
	for s in [-1.0, 1.0]:  # the knuckle of the bone, under the bow
		b.ball(k, Vector3(s * 0.06, 0.075, 0), Vector3(0.062, 0.055, 0.066), {"col": bone, "gloss": 0.6, "seg": 12, "ring": 9})
	for q: Array in [[-0.335, 0.2], [-0.185, 0.155]]:
		k.box(Vector3(0.02 + q[1] * 0.5, q[0], 0), Vector3(q[1], 0.09, 0.085), {"col": Pal.SILK, "bevel": 0.022, "gloss": 0.5})
	b.tone(k, 0, 0.66)
	k.pop()
	b.turn = -0.1


## A worker ant seen from three quarters: stands for the swarm in the interface.
static func make_worker(b: Bench) -> void:
	var k := b.solid
	var coat := func(lo: float, hi: float) -> Callable:
		return func(_u: float, _v: float, p: Vector3) -> Color: return Pal.RUST_DARK.lerp(Pal.RUST, smoothstep(lo, lerpf(lo, hi, 0.6), p.y)).lerp(Pal.RUST_LIGHT, 0.7 * smoothstep(lerpf(lo, hi, 0.6), hi, p.y))
	k.push_at(Vector3(0, 0, 0), Vector3(0, 0.75, 0))
	k.blob(Vector3(0, 0.04, -0.3), Vector3(0.19, 0.18, 0.23), {"col": coat.call(-0.14, 0.22), "gloss": 0.9, "seg": 16, "ring": 12})
	k.blob(Vector3(0, 0.0, 0.0), Vector3(0.105, 0.1, 0.16), {"col": coat.call(-0.1, 0.1), "gloss": 0.7, "seg": 12, "ring": 9})
	k.blob(Vector3(0, 0.06, 0.26), Vector3(0.2, 0.17, 0.18), {"col": coat.call(-0.11, 0.23), "gloss": 0.85, "seg": 16, "ring": 12})
	for s in [-1.0, 1.0]:
		k.tube([Vector3(s * 0.07, -0.02, 0.4), Vector3(s * 0.1, -0.06, 0.5), Vector3(s * 0.01, -0.07, 0.54)], [0.036, 0.032, 0.004], {"col": [Pal.RUST_DARK, Pal.SHELL_DARK], "gloss": 0.8, "seg": 7})
		k.tube([Vector3(s * 0.08, 0.19, 0.34), Vector3(s * 0.14, 0.34, 0.38), Vector3(s * 0.25, 0.35, 0.5)], [0.02, 0.017, 0.024], {"col": Pal.RUST_DARK, "gloss": 0.4, "seg": 6})
		for i in 3:
			var z: float = [0.1, 0.0, -0.1][i]
			var out: float = [0.16, 0.0, -0.17][i]
			k.tube([Vector3(s * 0.08, -0.02, z), Vector3(s * 0.23, 0.05, z + out * 0.6), Vector3(s * 0.33, -0.25, z + out * 1.3)], [0.034, 0.028, 0.014], {"col": [Pal.RUST, Pal.RUST_DARK], "gloss": 0.5, "seg": 7})
	b.tone(k)
	b.eye(Vector3(-0.125, 0.1, 0.385), 0.056, Vector3(-0.6, 0.15, 1))
	b.eye(Vector3(0.125, 0.1, 0.385), 0.056, Vector3(0.6, 0.15, 1))
	k.pop()
	b.lean = 0.2
	b.turn = 0.0
