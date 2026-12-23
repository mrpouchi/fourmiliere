extends RefCounted
## The things only special rooms hold: amber hoards, the shop's mats and crates, the bosses' arena and
## fire bowls, skulls and brambles, thorns, crystals, and the controls carved in the first room.
## Same conventions as props.gd, which builds and keeps these meshes too: ask it, not this file.

const MeshKit := preload("res://src/kit/mesh_kit.gd")
const Pal := preload("res://src/kit/pal.gd")
const Room := preload("res://src/view/room_mesh.gd")
const Props := preload("res://src/view/props.gd")
const WALL := Props.WALL


# ---- Special rooms --------------------------------------------------------------------------------
## A hoard of raw amber against a wall: one great lump with the light still in it, smaller ones that
## rolled off, crumbs at the foot.
static func hoard(k: MeshKit, n: int) -> void:
	for i in 9:
		var a := TAU * (i * 0.382 + Props.vary(n, i) * 0.1)
		var d := [0.0, 0.33, 0.36, 0.34, 0.5, 0.54, 0.5, 0.58, 0.56][i] as float
		var r := [0.31, 0.2, 0.16, 0.12, 0.075, 0.06, 0.05, 0.045, 0.06][i] as float * Props.vary(n, i + 9, 0.88, 1.12)
		nugget(k, Vector3(cos(a) * d, -r * 0.2, sin(a) * d * 0.8), r, n * 11 + i)
	Props.settle(k, 0, 0.08)


## Gold dust: flat flakes thrown in a ring about two tiles wide.
static func flakes(k: MeshKit, n: int) -> void:
	for i in 64:
		var a := TAU * Props.vary(n, i)
		var d := 1.25 + 0.34 * (Props.vary(n, i + 70) + Props.vary(n, i + 140) - 1.0) * 1.6
		var r := Props.vary(n, i + 210, 0.018, 0.05)
		k.push_at(Vector3(cos(a) * d * 1.2, 0.035, sin(a) * d), Vector3(Props.vary(n, i + 280, -0.25, 0.25), a * 5.0, 0))
		k.lathe([Vector2(r, 0.0), Vector2(r * 0.7, 0.012), Vector2(0.0, 0.014)], {"seg": 5, "gloss": 1.0, "glow": 0.3, "col": [Pal.AMBER_DARK, Pal.GOLD, Pal.AMBER_LIGHT]})
		k.pop()


## One lump of amber of radius [param r] sitting at [param at]: dark skin, a bright heart where the
## light pools, sides flattened as if split from a larger piece.
static func nugget(k: MeshKit, at: Vector3, r: float, seed_n: int) -> void:
	k.push_at(at + Vector3(0, r * 0.7, 0), Vector3(Props.vary(seed_n, 1, -0.35, 0.35), Props.vary(seed_n, 2) * TAU, 0))
	k.blob(Vector3.ZERO, Vector3(r, r * 0.88, r * 1.1), {"seg": 12, "ring": 9, "gloss": 0.8, "glow": 0.5,
		"deform": func(p: Vector3, _u: float, _v: float) -> Vector3:
			var q := p * (0.86 + 0.3 * Room.noise(p.x / r * 1.4 + 9.0, (p.y + p.z * 0.6) / r * 1.4 + 9.0, seed_n))
			return Vector3(minf(q.x, r * 0.72), q.y, maxf(q.z, -r * 0.78)),
		"col": func(_u: float, _v: float, p: Vector3) -> Color:
			var heart := smoothstep(0.75, 0.1, Vector2(p.x + r * 0.15, p.z - r * 0.35).length() / r) * smoothstep(-0.2, 0.5, p.y / r)
			return Pal.shade(Pal.AMBER_DARK, 0.8).lerp(Pal.AMBER.lerp(Pal.FLAME, 0.3), smoothstep(-0.8, 0.75, p.y / r) * 0.85).lerp(Pal.GOLD, heart * 0.6)})
	k.pop()


## A round mat of plaited grass with a dyed border and a short fringe: flat, so it reads as ground.
static func rug(k: MeshKit, n: int) -> void:
	var dye: Color = [Pal.RUST, Pal.JADE][n % 2]
	k.surface(func(u: float, v: float) -> Vector3:
		var r := v * 0.98
		if v > 0.99 and roundi(u * 56.0) % 2 == 1:
			r = 0.9
		return Vector3(sin(u * TAU) * r, 0.045 - 0.025 * smoothstep(0.85, 1.0, v), cos(u * TAU) * r), 56, 14,
		{"uv": Vector2(6, 3), "col": func(u: float, v: float, _p: Vector3) -> Color:
			var ring := roundi(v * 14.0)   # one coil of grass per ring, sewn down along straight spokes
			var c := Pal.WHEAT if ring % 2 == 0 else Pal.WHEAT.lerp(Pal.WHEAT_DARK, 0.65)
			if ring in [4, 10, 11]:
				c = dye if ring != 10 else Pal.shade(dye, 0.62)
			elif ring >= 13:
				c = Pal.WHEAT_DARK
			if roundi(u * 56.0) % 7 == 0:
				c = Pal.shade(c, 0.72)
			return Pal.shade(c, 0.86)})


## A crate of woven twigs full of seeds.
static func crate(k: MeshKit, n: int) -> void:
	var w := 0.32
	var h := 0.34
	for level in 4:
		for side in 4:
			var out := 0.02 if (level + side) % 2 == 0 else -0.015
			k.push_at(Vector3.ZERO, Vector3(0, side * PI / 2, 0))
			k.tube([Vector3(-w - 0.06, 0.05 + level * h / 3.4, w + out), Vector3(0, 0.055 + level * h / 3.4, w + out + 0.02), Vector3(w + 0.06, 0.05 + level * h / 3.4, w + out)], 0.044, {"seg": 6, "col": [Pal.BARK_DARK.lerp(Pal.BARK, 0.6), Pal.BARK.lerp(Pal.BARK_LIGHT, Props.vary(n, level * 4 + side)), Pal.BARK]})
			k.pop()
	for side in 4:
		k.push_at(Vector3.ZERO, Vector3(0, side * PI / 2, 0))
		k.tube([Vector3(w, -0.02, w), Vector3(w, h + 0.09, w)], [0.055, 0.045], {"seg": 6, "col": [Pal.BARK_DARK, Pal.BARK_LIGHT]})
		k.pop()
	k.blob(Vector3(0, h * 0.62, 0), Vector3(w, 0.12, w), {"col": Pal.BARK_DARK, "seg": 8, "ring": 5})
	for i in 13:
		var a := i * 2.4
		var d := 0.074 * sqrt(float(i))
		var ink: Color = [Pal.AMBER, Pal.RUST, Pal.CREAM][(i + n) % 3]
		k.blob(Vector3(cos(a) * d, h * 0.62 + 0.13 - d * 0.16, sin(a) * d), Vector3(0.085, 0.075, 0.075), {"col": [Pal.shade(ink, 0.6), ink, ink.lerp(Color.WHITE, 0.25)], "gloss": 0.5, "seg": 8, "ring": 6})
	Props.settle(k, 0, 0.2)


## Wall prop: a string of petals hung along three tiles of wall.
static func bunting(k: MeshKit, n: int) -> void:
	var sag := func(x: float) -> float: return WALL + 0.02 - 0.24 * (1.0 - pow(absf(x) / 1.5, 2.0))
	var line := []
	for i in 9:
		var x := -1.5 + i * 0.375
		line.append(Vector3(x, sag.call(x), 0.24))
	k.tube(line, 0.02, {"col": Pal.CREAM_DARK, "seg": 5})
	for i in 8:
		var x := -1.31 + i * 0.375
		var ink: Color = [Pal.RUST, Pal.AMBER, Pal.JADE, Pal.CREAM][(i + n) % 4]
		k.push_at(Vector3(x, sag.call(x), 0.26), Vector3(PI / 2 - 0.35, 0, (Props.vary(n, i) - 0.5) * 0.3))
		k.push_at(Vector3(0, 0, 0.17))
		Props.blade(k, 0.36, 0.13, 0.2, 0.02, [Pal.shade(ink, 0.75), ink, ink.lerp(Color.WHITE, 0.25)], 0, 7)
		k.pop()
		k.pop()


## The bleached head of a great ant, face up: heart-shaped, hollow eyes, jaws half shut.
static func skull(k: MeshKit, n: int) -> void:
	var pale := Pal.BONE.lerp(Pal.CURSE, 0.08)
	k.push_at(Vector3(0, 0.1, 0), Vector3(0.42, 0, Props.vary(n, 1, -0.2, 0.2)))
	k.blob(Vector3.ZERO, Vector3(0.27, 0.16, 0.31), {"seg": 18, "ring": 14, "gloss": 0.2, "deform": func(p: Vector3, _u: float, _v: float) -> Vector3:
		var front := smoothstep(0.12, -0.31, p.z)
		var notch := smoothstep(0.1, 0.0, absf(p.x)) * smoothstep(0.1, 0.31, p.z)
		return Vector3(p.x * (1.08 - 0.5 * front), p.y * (1.0 - 0.3 * front), p.z - notch * 0.13),
		"col": func(_u: float, _v: float, p: Vector3) -> Color:
			var seam := smoothstep(0.022, 0.0, absf(p.x + 0.02 * sin(p.z * 40.0))) * smoothstep(-0.05, 0.1, p.z)
			return Pal.shade(pale, (0.62 + 0.38 * smoothstep(-0.1, 0.1, p.y)) * (1.0 - 0.45 * seam))})
	for s in [-1.0, 1.0]:
		k.push_at(Vector3(s * 0.125, 0.095, -0.045), Vector3(0.1, s * 0.45, -s * 0.5))
		k.blob(Vector3.ZERO, Vector3(0.085, 0.05, 0.115), {"col": Pal.shade(Pal.CURSE_DARK, 0.32), "seg": 12, "ring": 8})
		k.pop()
		k.blob(Vector3(s * 0.035, 0.105, -0.2), Vector3(0.016, 0.02, 0.03), {"col": Pal.shade(Pal.CURSE_DARK, 0.4), "seg": 6, "ring": 4})
		k.tube([Vector3(s * 0.1, 0.0, -0.24), Vector3(s * 0.17, 0.01, -0.36), Vector3(s * 0.11, 0.02, -0.47), Vector3(s * 0.01, 0.02, -0.5)], [0.055, 0.052, 0.038, 0.006], {"col": [Pal.shade(pale, 0.8), pale, pale], "gloss": 0.25, "seg": 7})
		for i in 2:
			k.tube([Vector3(s * 0.13, 0.015, -0.37 - i * 0.05), Vector3(s * 0.055, 0.02, -0.39 - i * 0.045)], [0.022, 0.004], {"col": pale, "seg": 5})
	k.pop()
	Props.settle(k, 0, 0.1)


## A curved thorn from [param at], pointing along [param dir].
static func thorn(k: MeshKit, at: Vector3, dir: Vector3, r: float, tones: Array, gloss := 0.45) -> void:
	var bend := dir.cross(Vector3.UP).cross(dir).normalized() * dir.length() * 0.16
	k.tube([at - dir * 0.08, at + dir * 0.5 + bend * 0.7, at + dir], [r, r * 0.6, 0.004], {"col": tones, "gloss": gloss, "seg": 7})


## Wall prop: crimson brambles that crept over the wall (curse).
static func bramble(k: MeshKit, n: int) -> void:
	_creeper(k, n, Pal.CURSE)


## Wall prop: the violet kind (challenge).
static func bramble_violet(k: MeshKit, n: int) -> void:
	_creeper(k, n, Pal.VENOM)


static func _creeper(k: MeshKit, n: int, hue: Color) -> void:
	var s := -1.0 if n % 2 == 0 else 1.0
	var tones := [Pal.shade(Pal.SHELL_DARK, 1.1), Pal.SHELL_DARK.lerp(hue, 0.35), Pal.SHELL_DARK.lerp(hue, 0.75)]
	var runs := [
		[Vector3(-s * 1.0, WALL + 0.02, -1.0), Vector3(-s * 0.5, WALL + 0.24, -0.4), Vector3(0, WALL * 0.9, 0.14), Vector3(s * 0.32, WALL * 0.52, 0.2), Vector3(s * 0.2, WALL * 0.2, 0.18), Vector3(s * 0.62, 0.05, 0.34), Vector3(s * 0.95, 0.12, 0.3)],
		[Vector3(s * 0.8, WALL, -0.9), Vector3(s * 0.55, WALL + 0.26, -0.25), Vector3(s * 0.2, WALL * 0.76, 0.17), Vector3(-s * 0.26, WALL * 0.5, 0.18), Vector3(-s * 0.34, WALL * 0.24, 0.2)],
	]
	for i in 2:
		var line: Array = runs[i]
		Props.strand(k, line, 0.115 - i * 0.025, 0.03, n + i, tones, 8)
		for j in range(1, line.size()):
			for q in 2:
				var at := (line[j - 1] as Vector3).lerp(line[j], 0.3 + 0.45 * q)
				var a := Props.vary(n, i * 31 + j * 7 + q) * TAU
				thorn(k, at, Vector3(cos(a) * 0.27, 0.17, absf(sin(a)) * 0.2 + 0.08), 0.062, [tones[1], hue, hue.lerp(Color.WHITE, 0.45)])
	k.paint(func(_p: Vector3, nr: Vector3, c: Color) -> Color: return Pal.shade(c, 0.6 + 0.4 * smoothstep(-0.7, 0.4, nr.y)))


## A cluster of thorns bursting out of the ground: the spike trap (0-2) or the challenge's ring (3+).
static func thorns(k: MeshKit, n: int) -> void:
	var tip := Pal.BONE if n < 3 else Pal.VENOM.lerp(Color.WHITE, 0.4)
	var foot := Pal.shade(Pal.SHELL_DARK, 0.9)
	var count := 7
	for i in count:
		var a := TAU * i / (count - 1.0) + Props.vary(n, i, -0.2, 0.2)
		var out := Vector3(cos(a), 0, sin(a)) * (0.0 if i == count - 1 else 0.24)
		var h := 0.62 if i == count - 1 else Props.vary(n, i + 9, 0.34, 0.5)
		thorn(k, out - Vector3(0, 0.03, 0), Vector3(out.x * 0.75, h, out.z * 0.75), 0.075, [foot, Pal.SHELL_LIGHT, tip, tip.lerp(Color.WHITE, 0.4)], 0.55)


## Broken earth around a hole: clods pushed up in a ring, dark in the middle.
static func burst(k: MeshKit, n: int) -> void:
	@warning_ignore("integer_division")
	var tones: Array = Pal.FLOORS[clampi(n / 10, 1, 3)].floor
	for i in 9:
		var a := TAU * i / 9.0 + Props.vary(n, i, -0.2, 0.2)
		var r := Props.vary(n, i + 9, 0.07, 0.12)
		var d := Props.vary(n, i + 18, 0.33, 0.44)
		k.push_at(Vector3(cos(a) * d, 0.01, sin(a) * d), Vector3(Props.vary(n, i + 27, -0.5, 0.5), -a, Props.vary(n, i + 36, 0.2, 0.6)))
		k.box(Vector3.ZERO, Vector3(r * 2.0, r * 0.9, r * 1.7), {"bevel": 0.025, "col": func(_u: float, _v: float, p: Vector3) -> Color: return Pal.shade((tones[0] as Color).lerp(tones[2], 0.4), 0.55 + 0.5 * smoothstep(-0.03, 0.04, p.y))})
		k.pop()


## A bunch of teal crystals.
static func crystals(k: MeshKit, n: int) -> void:
	for i in 5:
		var a := TAU * (i / 4.0 + Props.vary(n, i) * 0.12)
		var tilt := 0.0 if i == 4 else Props.vary(n, i + 5, 0.3, 0.62)
		var s := Props.vary(n, i + 9, 0.85, 1.05) if i == 4 else Props.vary(n, i + 9, 0.42, 0.72)
		k.push_at(Vector3(cos(a), 0, sin(a)) * (0.0 if i == 4 else 0.1), Vector3(sin(a) * tilt, Props.vary(n, i + 14) * TAU, -cos(a) * tilt), Vector3.ONE * s)
		k.lathe([Vector2(0.1, -0.05), Vector2(0.135, 0.12), Vector2(0.13, 0.5), Vector2(0.0, 0.76)], {"seg": 6, "facet": true, "gloss": 0.8, "glow": 0.3, "col": [Pal.TEAL_DARK, Pal.TEAL_DARK.lerp(Pal.TEAL, 0.6), Pal.TEAL, Color.WHITE]})
		k.pop()


## Three parallel gouges torn into the ground. The variant's tens digit picks the floor.
static func claws(k: MeshKit, n: int) -> void:
	@warning_ignore("integer_division")
	var tones: Array = (Pal.FLOORS[clampi(n / 10, 1, 3)].floor as Array).map(func(c: Color) -> Color: return c.lerp(Pal.SHELL, 0.5))
	for i in 3:
		var x := (i - 1) * 0.24
		var bend := Props.vary(n, 1, -0.3, 0.3)
		var length := [0.8, 1.1, 0.9][i] as float
		k.surface(func(u: float, v: float) -> Vector3:
			var z := (v - 0.5) * 2.0 * length
			var w := 0.1 * sin(v * PI)
			var q := u * 2.0 - 1.0
			return Vector3(x + bend * (z * z - 0.4) + q * w * 1.6, 0.03 + 0.05 * exp(-pow((absf(q) - 0.72) * 5.0, 2.0)) * sin(v * PI), z + i * 0.08), 8, 12,
			{"col": func(u: float, _v: float, _p: Vector3) -> Color:
				var q := absf(u * 2.0 - 1.0)
				return Pal.shade(tones[1], 0.5).lerp((tones[0] as Color).lerp(tones[2], 0.3), smoothstep(0.3, 0.7, q)).lerp(tones[0], smoothstep(0.75, 1.0, q))}, false)


## A wing case torn from some great beetle, lying where it fell: domed, ribbed, broken at one end.
static func shard(k: MeshKit, n: int) -> void:
	var ink: Color = [Pal.SHELL, Pal.RUST_DARK, Pal.INK_LIGHT][n % 3]
	k.push_at(Vector3(0, -0.03, 0), Vector3(Props.vary(n, 1, -0.12, 0.12), 0, Props.vary(n, 2, -0.25, 0.25)))
	k.surface(func(u: float, v: float) -> Vector3:
		var a := (u - 0.5) * PI
		var w := 0.23 * pow(sin((v * 0.62 + 0.36) * PI), 0.7)
		var jag := (Room.noise(u * 9.0, 3.0, n) - 0.3) * 0.26 * smoothstep(0.35, 0.0, v)
		return Vector3(sin(a) * w + 0.05 * v * v, cos(a) * w * 0.75, (v - 0.5) * 0.8 + jag), 14, 10,
		{"gloss": 0.75, "col": func(u: float, v: float, _p: Vector3) -> Color:
			var rib := pow(absf(sin(u * PI * 5.0)), 6.0)
			return Pal.shade(ink, 0.7 + 0.45 * sin(u * PI)).lerp(ink.lerp(Pal.CREAM, 0.45), rib * 0.35).lerp(Pal.shade(Pal.BONE, 0.7), smoothstep(0.1, 0.0, v) * 0.8)}, false)
	k.pop()


## The arena of the bosses: flat stones sunk in the ground around the fight. The variant's tens digit
## picks the floor; the nest's are six-sided tiles of old wax.
static func arena(k: MeshKit, n: int) -> void:
	@warning_ignore("integer_division")
	var kind := clampi(n / 10, 1, 3)
	var tones: Array = Pal.FLOORS[kind].floor
	var stone: Color = (tones[2] as Color).lerp(Pal.FLOORS[kind].rock[0], 0.4).lerp(Pal.SHELL, 0.5)
	for i in 34:
		var a := TAU * (i + Props.vary(kind, i, -0.16, 0.16)) / 34.0
		if Props.vary(kind, i + 40) < 0.14:   # some are gone
			continue
		var r := Props.vary(kind, i + 80, 0.22, 0.31)
		var at := Vector3(cos(a) * 6.3, 0.0, sin(a) * 3.0)
		k.push_at(at, Vector3(Props.vary(kind, i + 120, -0.05, 0.05), -atan2(cos(a) * 3.0, -sin(a) * 6.3) if kind != 3 else 0.0, Props.vary(kind, i + 160, -0.05, 0.05)))
		k.lathe([Vector2(1.0, -0.03), Vector2(1.0, 0.025), Vector2(0.86, 0.045), Vector2(0.0, 0.05)], {"seg": 6, "ring": 3, "facet": kind == 3, "planar": true, "uv": Vector2(0.9, 0.9),
			"deform": func(p: Vector3, u: float, _v: float) -> Vector3:
				var wide := 1.0 if kind == 3 else 0.82 + 0.4 * Props.vary(kind, i * 7 + roundi(u * 6.0) % 6)
				return Vector3(p.x * r * wide * (1.0 if kind == 3 else 1.35), p.y, p.z * r * wide),
			"col": [Pal.shade(stone, 0.4), Pal.shade(stone, 0.5), Pal.shade(stone, 0.8), Pal.shade(stone, 0.72)]})
		k.pop()


## A bowl of living coals on three bent legs: the ring of lights around the bosses.
static func brazier(k: MeshKit, n: int) -> void:
	for i in 3:
		var a := TAU * (i + 0.25) / 3.0
		var d := Vector3(cos(a), 0, sin(a))
		k.tube([d * 0.27 + Vector3(0, -0.02, 0), d * 0.24 + Vector3(0, 0.16, 0), d * 0.14 + Vector3(0, 0.24, 0)], [0.03, 0.042, 0.05], {"col": [Pal.SHELL_DARK, Pal.SHELL], "gloss": 0.3, "seg": 6})
	k.lathe([Vector2(0.0, 0.18), Vector2(0.15, 0.2), Vector2(0.25, 0.31), Vector2(0.27, 0.39), Vector2(0.235, 0.4), Vector2(0.21, 0.35), Vector2(0.0, 0.33)], {"seg": 14, "gloss": 0.35,
		"col": [Pal.SHELL_DARK, Pal.SHELL_DARK, Pal.SHELL, Pal.SHELL_LIGHT, Pal.SHELL_LIGHT, Pal.FLAME_DARK, Pal.FLAME]})
	for i in 7:
		var a := i * 2.4
		var d := 0.062 * sqrt(float(i))
		var hot := Props.vary(n, i, 0.0, 1.0)
		k.blob(Vector3(cos(a) * d, 0.37, sin(a) * d), Vector3(0.065, 0.045, 0.055), {"seg": 6, "ring": 4, "glow": 0.95, "col": [Pal.FLAME_DARK, Pal.FLAME.lerp(Pal.FLAME_HOT, hot), Pal.FLAME_DARK]})


## The fire over a bowl of coals (additive light): three tongues, the origin at their foot.
static func flame(k: MeshKit, n: int) -> void:
	for i in 3:
		var a := TAU * i / 3.0 + n
		var h := [0.42, 0.3, 0.26][i] as float
		var foot := Vector3(cos(a), 0, sin(a)) * 0.06
		k.lathe([Vector2(0.0, -0.02), Vector2(0.085, 0.05), Vector2(0.075, h * 0.4), Vector2(0.03, h * 0.75), Vector2(0.0, h)], {"seg": 8, "ring": 10,
			"deform": func(p: Vector3, _u: float, v: float) -> Vector3: return p + foot * (1.0 - v) + Vector3(sin(v * 4.0 + n + i) * 0.03 * v, 0, 0),
			"col": [Color(Pal.FLAME_HOT, 0.5), Color(Pal.FLAME_HOT, 0.45), Color(Pal.FLAME, 0.4), Color(Pal.FLAME, 0.15)]})


# ---- The controls, carved in the ground of the first room ----------------------------------------------
## A groove along [param line] (x, z pairs): dark inside, with a lit far lip.
static func _groove(k: MeshKit, line: Array, width := 0.075) -> void:
	var pairs := []
	for i in line.size():
		var before: Vector2 = line[maxi(i - 1, 0)]
		var after: Vector2 = line[mini(i + 1, line.size() - 1)]
		var n := (after - before).normalized().orthogonal() * width * 0.5
		var p: Vector2 = line[i]
		pairs.append([Vector3(p.x - n.x, 0.0, p.y - n.y), Vector3(p.x + n.x, 0.0, p.y + n.y)])
	k.strip(pairs, {"col": Color(0.1, 0.045, 0.05, 0.8)})
	for q in pairs:
		q[0] += Vector3(0.012, -0.004, 0.024)
		q[1] += Vector3(0.012, -0.004, 0.024)
	k.strip(pairs, {"col": Color(0.9, 0.7, 0.48, 0.32)})


static func _loop(center: Vector2, half: Vector2, corner: float) -> Array:
	var line := []
	for q in 4:
		var c := Vector2([1, -1, -1, 1][q] * (half.x - corner), [1, 1, -1, -1][q] * (half.y - corner))
		for i in 5:
			line.append(center + c + Vector2.from_angle((q + i / 4.0) * PI / 2) * corner)
	line.append(line[0])
	return line


static func _arrow(k: MeshKit, at: Vector2, dir: Vector2, size: float) -> void:
	var side := dir.orthogonal()
	_groove(k, [at - dir * size, at + dir * size * 0.8], 0.06)
	_groove(k, [at + (side - dir * 0.1) * size * 0.75, at + dir * size, at - (side + dir * 0.1) * size * 0.75], 0.06)


## Carving (stain material): four keys to walk, a mouse to spit, a long key to dash; variant 1 shows
## the two thumbs of a touch screen instead.
static func carving(k: MeshKit, n: int) -> void:
	if n == 1:
		for s in [-1.0, 1.0]:
			_groove(k, _loop(Vector2(s * 3.2, 0), Vector2(0.75, 0.75), 0.75))
			_groove(k, _loop(Vector2(s * 3.2, 0), Vector2(0.28, 0.28), 0.28))
		for i in 4:
			var d := Vector2.from_angle(i * PI / 2)
			_arrow(k, Vector2(-3.2, 0) + d * 1.08, d, 0.16)
		_drop(k, Vector2(3.2, -1.1), 1.0)
		return
	for q in [[Vector2(-3.4, -0.36), Vector2(0, -1)], [Vector2(-4.1, 0.34), Vector2(-1, 0)], [Vector2(-3.4, 0.34), Vector2(0, 1)], [Vector2(-2.7, 0.34), Vector2(1, 0)]]:
		_groove(k, _loop(q[0], Vector2(0.31, 0.31), 0.1))
		_arrow(k, q[0], q[1], 0.13)
	_groove(k, _loop(Vector2(0, 0.05), Vector2(0.4, 0.58), 0.36))
	_groove(k, [Vector2(-0.39, -0.08), Vector2(0.39, -0.08)])
	_groove(k, [Vector2(0, -0.52), Vector2(0, -0.08)])
	k.surface(func(u: float, v: float) -> Vector3: return Vector3(lerpf(-0.31 + 0.13 * (1.0 - v), -0.06, u), 0.0, lerpf(-0.44, -0.14, v)), 2, 2, {"col": Color(Pal.ACID, 0.5)}, false)
	_drop(k, Vector2(-0.62, -0.62), 0.8)
	_drop(k, Vector2(-0.86, -0.9), 0.55)
	_groove(k, _loop(Vector2(3.4, 0.3), Vector2(0.95, 0.26), 0.1))
	for i in 3:
		var x := 3.0 + i * 0.36
		_groove(k, [Vector2(x - 0.12, -0.62), Vector2(x + 0.08, -0.4), Vector2(x - 0.12, -0.18)], 0.07)


static func _drop(k: MeshKit, at: Vector2, s: float) -> void:
	k.surface(func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r := 0.12 * s * v
		return Vector3(at.x + cos(a) * r, 0.0, at.y + sin(a) * r), 12, 2, {"col": Color(Pal.ACID, 0.55)})
