extends RefCounted
## The small world: every decorative thing found in the rooms, as shared meshes.
##
## [method mesh] returns one by name ("leaf", "fern", "snail"...) and variant; each is built once and
## reused, so a room is mostly made of copies. Two frames of reference are used:
##   ground props   origin on the floor, y up
##   wall props     origin at the foot of a wall 1.5 tiles tall, +Z into the room, the earth's top
##                  at y = 1.5 behind z = 0; the caller scales y to the wall at hand

const MeshKit := preload("res://src/kit/mesh_kit.gd")
const Pal := preload("res://src/kit/pal.gd")
const Room := preload("res://src/view/room_mesh.gd")

const WALL := 1.5
const BARK := [Pal.BARK_DARK, Pal.BARK, Pal.BARK_LIGHT]

## Drawn by props_special.gd.
const SPECIAL := [&"hoard", &"flakes", &"rug", &"crate", &"bunting", &"skull", &"bramble", &"bramble_violet", &"thorns", &"burst",
	&"crystals", &"claws", &"shard", &"arena", &"brazier", &"flame", &"carving"]

static var _made := {}
static var _lock := Mutex.new()


## The shared mesh of prop [param name], variant [param n]. Safe to call from worker threads.
static func mesh(name: StringName, n := 0) -> ArrayMesh:
	var from := "res://src/view/props_special.gd" if name in SPECIAL else "res://src/view/props.gd"
	return cached("%s%d" % [name, n], func(k: MeshKit) -> void: (load(from) as Script).call(name, k, n))


## The mesh kept under [param key]; [param fill](kit) draws it the first time.
static func cached(key: String, fill: Callable) -> ArrayMesh:
	_lock.lock()
	if not _made.has(key):
		var k := MeshKit.new()
		fill.call(k)
		_made[key] = k.commit()
	var m: ArrayMesh = _made[key]
	_lock.unlock()
	return m


## A fixed value between [param a] and [param b] for detail [param salt] of variant [param n].
static func vary(n: int, salt: int, a := 0.0, b := 1.0) -> float:
	return lerpf(a, b, Room.hash2(n, salt, 77))


## Darkens the parts that face down or touch the ground.
static func settle(k: MeshKit, from := 0, height := 0.2) -> void:
	k.paint(func(p: Vector3, nr: Vector3, c: Color) -> Color:
		return Pal.shade(c, (0.55 + 0.45 * smoothstep(-0.02, height, p.y)) * (0.68 + 0.32 * smoothstep(-0.7, 0.5, nr.y))), from)


# ---- Roots ----------------------------------------------------------------------------------------
## One root along [param path], thinning from [param r0] to [param r1], with bark in long strands.
static func strand(k: MeshKit, path: Array, r0: float, r1: float, seed_n: int, tones: Array = BARK, seg := 8) -> void:
	var rad := []
	var n := path.size() * 2
	for i in n:
		var v := float(i) / (n - 1)
		rad.append(lerpf(r0, r1, pow(v, 0.8)) * (1.0 + 0.16 * sin(i * 2.3 + seed_n)))
	var ph := seed_n * 1.7
	k.tube(path, rad, {"seg": seg, "uv": Vector2(1.0, 2.2), "col": func(u: float, v: float, _p: Vector3) -> Color:
		var s := 0.5 + 0.5 * sin(u * TAU * 3.0 + v * 7.0 + ph)
		return (tones[0] as Color).lerp(tones[1], 0.35 + 0.65 * s).lerp(tones[2], 0.45 * s * s * (1.0 - v * 0.4))})


## Wall prop: a thick root that crosses the top of the wall and hangs into the room.
static func root_over(k: MeshKit, n: int) -> void:
	var s := -1.0 if n % 2 == 0 else 1.0
	var h := WALL
	var r := vary(n, 1, 0.17, 0.24)
	var a := vary(n, 2, 0.5, 1.2)
	strand(k, [Vector3(-s * a, h - 0.1, -2.6), Vector3(-s * a * 0.55, h + 0.08, -1.5), Vector3(-s * 0.1, h + 0.16, -0.55), Vector3(s * 0.05, h + 0.03, 0.02), Vector3(s * 0.12, h * 0.66, 0.17), Vector3(s * 0.05, h * 0.3, 0.13), Vector3(s * 0.2, 0.05, 0.24), Vector3(s * 0.55, -0.02, 0.36)], r, 0.035, n, BARK, 9)
	strand(k, [Vector3(-s * 0.12, h + 0.14, -0.6), Vector3(-s * 0.34, h + 0.1, -0.1), Vector3(-s * 0.42, h * 0.72, 0.12), Vector3(-s * 0.36, h * 0.42, 0.13), Vector3(-s * 0.48, h * 0.24, 0.17)], r * 0.6, 0.012, n + 3)
	strand(k, [Vector3(s * 0.08, h * 0.78, 0.13), Vector3(s * 0.3, h * 0.58, 0.2), Vector3(s * 0.34, h * 0.34, 0.16), Vector3(s * 0.46, h * 0.2, 0.2)], r * 0.42, 0.01, n + 5, BARK, 6)
	k.paint(func(p: Vector3, nr: Vector3, c: Color) -> Color:
		var top := smoothstep(0.2, 0.9, nr.y) * smoothstep(-0.05, 0.35, Room.noise(p.x * 3.0, p.z * 3.0, n) - 0.35) * smoothstep(1.2, 1.5, p.y)
		return Pal.shade(c.lerp(Pal.MOSS_DARK.lerp(Pal.MOSS, 0.7), top * 0.6), (0.5 + 0.5 * smoothstep(-0.7, 0.4, nr.y)) * (0.6 + 0.4 * smoothstep(0.0, 0.5, p.y))))


## Wall prop: a thin root that runs along the wall's edge, dipping over it.
static func root_along(k: MeshKit, n: int) -> void:
	var s := -1.0 if n % 2 == 0 else 1.0
	strand(k, [Vector3(-s * 1.5, WALL - 0.15, -1.0), Vector3(-s * 0.95, WALL + 0.1, -0.55), Vector3(-s * 0.4, WALL + 0.12, -0.2), Vector3(s * 0.1, WALL * 0.93, 0.08), Vector3(s * 0.5, WALL * 0.95, 0.06), Vector3(s * 0.95, WALL + 0.1, -0.25), Vector3(s * 1.4, WALL - 0.15, -0.8)], 0.1, 0.06, n)
	strand(k, [Vector3(s * 0.12, WALL * 0.93, 0.08), Vector3(s * 0.2, WALL * 0.62, 0.13), Vector3(s * 0.08, WALL * 0.36, 0.12)], 0.05, 0.008, n + 1, BARK, 6)
	k.paint(func(_p: Vector3, nr: Vector3, c: Color) -> Color: return Pal.shade(c, 0.5 + 0.5 * smoothstep(-0.7, 0.4, nr.y)))


# ---- Leaves, moss, stones, bones ------------------------------------------------------------------
## One leaf lying along Z: [param wide] half width, [param cup] how much the sides rise,
## [param teeth] notches per side (0 = smooth edge).
static func blade(k: MeshKit, length: float, wide: float, cup: float, arch: float, tones: Array, teeth := 0, rows := 9) -> void:
	k.surface(func(u: float, v: float) -> Vector3:
		var x := u * 2.0 - 1.0
		var w := wide * pow(sin(clampf(v * 0.96 + 0.03, 0.0, 1.0) * PI), 0.75)
		if teeth > 0:
			w *= 0.55 + 0.45 * absf(sin(v * PI * teeth))
		return Vector3(x * w, cup * x * x * w + arch * sin(v * PI), (v - 0.5) * length - absf(x) * wide * (0.25 if teeth > 0 else 0.0)), 4, rows,
		{"gloss": 0.06, "col": func(u: float, v: float, _p: Vector3) -> Color:
			var x := absf(u * 2.0 - 1.0)
			var c := (tones[1] as Color).lerp(tones[0], smoothstep(0.25, 1.0, x))
			return c.lerp(tones[2], (1.0 - smoothstep(0.0, 0.3, x)) * 0.8).lerp(tones[0], 0.35 * v)}, false)


## A dead leaf, a little curled, with its stalk; one kind in three is notched like an oak's.
static func leaf(k: MeshKit, n: int) -> void:
	var c: Color = Pal.DEAD_LEAF[n % 3]
	var size := vary(n, 4, 0.56, 0.74)
	k.push_at(Vector3(0, 0.035, 0), Vector3(0, 0, vary(n, 7, -0.12, 0.12)))
	blade(k, size, size * [0.3, 0.24, 0.36][n % 3], vary(n, 5, 0.1, 0.28), vary(n, 6, 0.02, 0.07), [Pal.shade(c, 0.6), c, c.lerp(Pal.CREAM, 0.4)], [0, 0, 5][n % 3], [9, 9, 20][n % 3])
	k.tube([Vector3(0, 0.01, size * 0.42), Vector3(0.03, 0.0, size * 0.66)], [0.018, 0.01], {"col": Pal.shade(c, 0.6), "seg": 5})
	k.pop()


## A thin carpet of moss with a ragged edge that melts into the earth.
static func moss(k: MeshKit, n: int) -> void:
	var lump := func(u: float, v: float) -> float: return Room.noise(sin(u * TAU) * v * 5.5 + 20.0, cos(u * TAU) * v * 5.5 + 20.0, n)
	k.surface(func(u: float, v: float) -> Vector3:
		var b := u * TAU
		var r := 0.5 * v * (0.72 + 0.5 * Room.noise(cos(b) * 1.1 + 5.0, sin(b) * 1.1 + 5.0, n + 3))
		return Vector3(sin(b) * r * 1.25, 0.1 * (1.0 - pow(v, 3.0)) * (0.35 + 0.9 * (lump.call(u, v) as float)) - 0.015 * v, cos(b) * r), 24, 8,
		{"uv": Vector2(4, 2), "col": func(u: float, v: float, _p: Vector3) -> Color:
			var h: float = lump.call(u, v)
			return Pal.MOSS_DARK.lerp(Pal.MOSS, smoothstep(0.15, 0.75, h)).lerp(Pal.MOSS_LIGHT, smoothstep(0.55, 0.95, h) * 0.45).lerp(Pal.BARK_DARK, 0.15 + 0.6 * smoothstep(0.55, 1.0, v))})


## A few small stones. The variant's tens digit picks the floor's stone colours.
static func pebbles(k: MeshKit, n: int) -> void:
	@warning_ignore("integer_division")
	var tones: Array = Pal.FLOORS[clampi(n / 10, 1, 3)].rock
	for i in 3 + n % 3:
		var a := TAU * vary(n, i, 0.0, 1.0)
		var d := vary(n, i + 9, 0.0, 0.3)
		var r := vary(n, i + 20, 0.05, 0.12) if i > 0 else 0.14
		k.push_at(Vector3(cos(a) * d, r * 0.3, sin(a) * d), Vector3(vary(n, i + 30, -0.3, 0.3), a * 3.0, 0))
		k.blob(Vector3.ZERO, Vector3(r, r * 0.62, r * vary(n, i + 40, 0.75, 1.2)), {"seg": 9, "ring": 6, "gloss": 0.08, "col": func(_u: float, _v: float, p: Vector3) -> Color:
			return (tones[1] as Color).lerp(tones[0], smoothstep(-0.5, 0.2, p.y / r)).lerp(tones[2], smoothstep(0.2, 0.62, p.y / r) * 0.7)})
		k.pop()
	settle(k, 0, 0.08)


## The ribs of something small, half swallowed by the earth.
static func bones(k: MeshKit, n: int) -> void:
	var tone := [Pal.shade(Pal.BONE, 0.62), Pal.BONE]
	k.tube([Vector3(0, 0.0, 0.5), Vector3(0.02, 0.05, 0.2), Vector3(0, 0.05, -0.2), Vector3(-0.05, 0.0, -0.5)], [0.02, 0.045, 0.04, 0.018], {"col": tone, "seg": 7})
	for i in 5:
		var z := -0.34 + i * 0.17
		var w := [0.17, 0.25, 0.29, 0.26, 0.19][i] as float
		for s in [-1.0, 1.0]:
			if n % 2 == 1 and i == 3 and s > 0:   # one is missing
				continue
			k.tube([Vector3(0, 0.05, z), Vector3(s * w * 0.6, 0.2, z + 0.02), Vector3(s * w, 0.13, z + 0.05), Vector3(s * w * 0.92, -0.04, z + 0.08)], [0.026, 0.028, 0.024, 0.014], {"col": tone, "seg": 6, "gloss": 0.12})
	settle(k, 0, 0.14)


# ---- The damp galleries ---------------------------------------------------------------------------
## A rosette of fern fronds.
static func fern(k: MeshKit, n: int) -> void:
	var count := 6 + n % 2
	for i in count:
		var a := TAU * (i + vary(n, i, -0.25, 0.25)) / count
		var s := vary(n, i + 10, 0.75, 1.1)
		k.push_at(Vector3(sin(a), 0, cos(a)) * 0.05, Vector3(0, a, 0), Vector3.ONE * s)
		k.surface(func(u: float, v: float) -> Vector3:
			var x := u * 2.0 - 1.0
			var leaflet := absf(fposmod(v * 8.0, 1.0) * 2.0 - 1.0)
			var w := 0.17 * sin(minf(1.0, v * 0.85 + 0.15) * PI) * (0.3 + 0.7 * leaflet)
			return Vector3(x * w, 0.62 * sin(v * 2.35) * (1.0 - 0.25 * v) - absf(x) * w * 0.5, v * 0.78 - 0.18 * v * v + absf(x) * w * 0.7), 2, 32,
			{"gloss": 0.12, "col": func(u: float, v: float, _p: Vector3) -> Color:
				var rib := 1.0 - absf(u * 2.0 - 1.0)
				return Pal.FERN_DARK.lerp(Pal.FERN, smoothstep(0.0, 0.5, v)).lerp(Pal.FERN_LIGHT, rib * 0.45 * v + smoothstep(0.7, 1.0, v) * 0.35)}, false)
		k.pop()
	k.blob(Vector3(0, 0.03, 0), Vector3(0.08, 0.07, 0.08), {"col": Pal.FERN_DARK, "seg": 7, "ring": 4})


## An empty snail shell, resting on its side.
static func snail(k: MeshKit, n: int) -> void:
	var path := []
	var rad := []
	for i in 17:
		var v := i / 16.0
		var a := v * TAU * 2.4 + n
		var r := 0.02 + 0.2 * pow(v, 1.5)
		path.append(Vector3(cos(a) * r, 0.17 - 0.1 * v * v, sin(a) * r))
		rad.append(0.028 + 0.105 * pow(v, 1.4))
	k.push_at(Vector3(0, 0.02, 0), Vector3(0.35, n * 1.3, 0.12))
	k.tube(path, rad, {"seg": 10, "ring": 44, "gloss": 0.55, "col": func(u: float, v: float, _p: Vector3) -> Color:
		var band := smoothstep(0.6, 0.85, 0.5 + 0.5 * sin(u * TAU + 0.8)) * 0.6
		var growth := 0.12 * sin(v * 130.0)
		return Pal.shade(Pal.CREAM.lerp(Pal.RUST_DARK, band + growth * 0.5).lerp(Pal.COBALT, 0.12), 0.72 + 0.28 * v)})
	var mouth: Vector3 = path[-1]
	k.blob(mouth, Vector3.ONE * 0.1, {"col": Pal.shade(Pal.SHELL_DARK, 0.7), "seg": 8, "ring": 6})
	k.pop()
	settle(k, 0, 0.1)


## One wet stone spire with its foot at [param at]; [param dir] -1 hangs it.
static func spire(k: MeshKit, at: Vector3, r: float, h: float, tones: Array, seed_n: int, dir := 1.0) -> void:
	k.surface(func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var ring := 1.0 + 0.1 * sin(v * 22.0 + seed_n) * (1.0 - v)
		var rr := r * (pow(1.0 - v, 1.35) * 0.86 + 0.14 * (1.0 - v)) * ring * (1.0 + 0.16 * sin(a * 3.0 + seed_n))
		return at + Vector3(-sin(a) * rr + sin(v * 2.0 + seed_n) * 0.03, h * v * dir, cos(a) * rr * dir), 10, 11,
		{"gloss": 0.5, "col": func(_u: float, v: float, _p: Vector3) -> Color: return (tones[1] as Color).lerp(tones[0], smoothstep(0.0, 0.4, v)).lerp((tones[2] as Color).lerp(Color.WHITE, 0.2), smoothstep(0.4, 1.0, v))})


## A group of wet stone spires, for wall tops and corners.
static func spires(k: MeshKit, n: int) -> void:
	var tones: Array = Pal.FLOORS[2].rock
	spire(k, Vector3.ZERO, 0.2, vary(n, 1, 0.62, 0.85), tones, n)
	spire(k, Vector3(0.24, 0, 0.09), 0.13, vary(n, 2, 0.32, 0.46), tones, n + 1)
	if n % 2 == 0:
		spire(k, Vector3(-0.2, 0, 0.13), 0.11, vary(n, 3, 0.2, 0.34), tones, n + 2)
	settle(k, 0, 0.12)


## Wall prop: bracket fungus growing out of the rock face in steps, pale at the rim, lit from inside.
static func shelves(k: MeshKit, n: int) -> void:
	var lamp: Color = Pal.FLOORS[2].lamp
	var s := -1.0 if n % 2 == 0 else 1.0
	for i in 4:
		var w := [0.34, 0.27, 0.21, 0.15][i] as float * vary(n, i, 0.9, 1.1)
		var at := Vector3(s * ([-0.2, 0.18, -0.12, 0.2][i] as float), 0.4 + i * 0.24, -0.02)
		k.push_at(at, Vector3(0.22, vary(n, i + 13, -0.15, 0.15), 0))
		k.surface(func(u: float, v: float) -> Vector3:
			var a := (0.5 - u) * PI
			var q := roundi(v * 6.0)
			var r := w * ([0.0, 0.75, 1.0, 1.04, 0.92, 0.55, 0.0][q] as float)
			return Vector3(sin(a) * r, w * ([-0.3, -0.16, -0.03, 0.03, 0.08, 0.16, 0.22][q] as float), cos(a) * r * 0.9), 16, 6,
			{"gloss": 0.15, "glow": 0.4, "col": func(_u: float, v: float, _p: Vector3) -> Color:
				return [Pal.shade(lamp, 0.5), Pal.shade(lamp, 0.8), lamp.lerp(Color.WHITE, 0.4), lamp.lerp(Color.WHITE, 0.6), lamp, Pal.shade(lamp, 0.6), Pal.shade(lamp, 0.42)][roundi(v * 6.0)]}, false)
		k.pop()


## A shallow pool with a soft irregular edge, for the liquid material: water, dark where the ground is
## soaked and pale where it holds the light of the cave.
static func puddle(k: MeshKit, n: int) -> void:
	_pool(k, n, 0.7, [Color(0.04, 0.1, 0.16, 0.0), Color(0.07, 0.2, 0.3, 0.8), Color(0.34, 0.62, 0.74, 0.62)], 0.55)


## A pool of honey, thick and domed, for the liquid material.
static func honey(k: MeshKit, n: int) -> void:
	_pool(k, n, 0.6, [Color(Pal.AMBER_LIGHT, 0.95), Color("#c25a14", 0.92), Color("#8f3210", 0.92)], 1.0, 0.07)


static func _pool(k: MeshKit, n: int, r: float, tones: Array, gloss: float, dome := 0.012) -> void:
	k.surface(func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var edge := r * (0.95 + 0.11 * sin(a * 2.0 + n) + 0.07 * sin(a * 3.0 + n * 2.3) + 0.03 * sin(a * 5.0 - n))
		return Vector3(cos(a) * edge * v, 0.02 + dome * sqrt(maxf(0.0, 1.0 - pow(v, 5.0))), sin(a) * edge * v), 36, 7,
		{"uv": Vector2(1.4, 0.8), "gloss": gloss, "col": func(_u: float, v: float, _p: Vector3) -> Color:
			return (tones[2] as Color).lerp(tones[1], smoothstep(0.2, 0.72, v)).lerp(tones[0], smoothstep(0.72, 0.96, v))})


# ---- The wasps' nest ------------------------------------------------------------------------------
## One six-sided cell standing on the ground: [param fill] 0 empty, 1 honey, 2 sealed with wax.
static func cell(k: MeshKit, at: Vector3, r: float, h: float, fill: int, tone := 1.0) -> void:
	var rim := Pal.shade(Pal.WAX_LIGHT, tone)
	var side := Pal.shade(Pal.WAX, tone * 0.92)
	var foot := Pal.shade(Pal.WAX_DARK, tone * 0.62)
	var deep := Pal.shade(Pal.WAX_DARK, 0.3)
	k.push_at(at)
	k.lathe([Vector2(r, -0.05), Vector2(r, h * 0.5), Vector2(r, h - 0.03), Vector2(r - 0.02, h), Vector2(r - 0.05, h)], {"seg": 6, "facet": true, "gloss": 0.25, "col": [foot, side.lerp(foot, 0.35), side, rim, rim]})
	match fill:
		0:
			k.lathe([Vector2(r - 0.05, h), Vector2(r - 0.065, h - 0.16), Vector2(0.0, h - 0.24)], {"seg": 6, "facet": true, "col": [side, Pal.shade(Pal.WAX_DARK, 0.55), deep]})
		1:
			k.lathe([Vector2(r - 0.05, h), Vector2(r - 0.06, h - 0.045), Vector2((r - 0.06) * 0.5, h - 0.05), Vector2(0.0, h - 0.05)], {"seg": 6, "gloss": 1.0, "glow": 0.45, "col": [Pal.AMBER_DARK, Pal.AMBER_DARK, Pal.AMBER, Pal.FLAME_HOT]})
		2:
			k.lathe([Vector2(r - 0.05, h), Vector2(r - 0.07, h + 0.0), Vector2((r - 0.06) * 0.55, h + 0.05), Vector2(0.0, h + 0.06)], {"seg": 6, "gloss": 0.35, "col": [side, side, rim.lerp(Pal.PAPER, 0.4), rim]})
	k.pop()


## Low enough that whoever stands behind one still shows her head.
const COLUMN_LOW := 0.36
const COLUMN_STEP := 0.075


## Columns of old comb: the obstacle of the third floor. Variants differ by height and filling.
static func column(k: MeshKit, n: int) -> void:
	cell(k, Vector3.ZERO, 0.235, COLUMN_LOW + COLUMN_STEP * (n % 5), [2, 0, 2, 1, 2, 0, 2][n % 7], 0.9 + 0.05 * (n % 3))


## Wall prop: a slab of open comb clinging to the wall face.
static func comb(k: MeshKit, n: int) -> void:
	k.blob(Vector3(0, 0.76, 0.02), Vector3(0.7, 0.52, 0.1), {"col": Pal.shade(Pal.WAX_DARK, 0.6), "seg": 14, "ring": 6})
	var r := 0.15
	for row in 5:
		for col in 6:
			var x := (col - 2.5 + 0.5 * (row % 2)) * r * 1.74
			var y := 0.3 + row * r * 1.5
			var out := Vector2(x / 0.75, (y - 0.75) / 0.6).length() + vary(n, row * 7 + col, -0.25, 0.25)
			if out > 0.95:
				continue
			k.push_at(Vector3(x, y, 0.0), Vector3(PI / 2 - 0.1, 0, 0))
			cell(k, Vector3.ZERO, r, 0.2 - 0.08 * out, 1 if vary(n, row * 11 + col) > 0.72 else (2 if vary(n, row * 5 + col) > 0.6 else 0))
			k.pop()


## Wall prop: wax that ran over the edge as one sheet and set in long drops.
static func drips(k: MeshKit, n: int) -> void:
	const HALF := 0.72
	var fall := func(x: float) -> float:
		var y := 0.2
		for i in 5:
			var d := (x - (i - 2) * 0.27 - vary(n, i, -0.06, 0.06)) / vary(n, i + 9, 0.06, 0.09)
			y += WALL * vary(n, i + 5, 0.16, 0.72) * exp(-pow(absf(d), 2.6))
		return y * smoothstep(HALF, HALF * 0.72, absf(x))
	k.surface(func(u: float, v: float) -> Vector3:
		var x := (u * 2.0 - 1.0) * HALF
		var long: float = fall.call(x)
		var back := -0.12 - 0.34 * smoothstep(HALF, 0.2, absf(x)) * (0.8 + 0.3 * sin(x * 9.0 + n))
		if v < 0.4:
			return Vector3(x, WALL + 0.11 - 0.05 * (1.0 - v / 0.4), lerpf(back, 0.06, v / 0.4))
		var down := (v - 0.4) / 0.6
		var bead := exp(-pow((down - 0.9) * 7.0, 2.0)) * smoothstep(0.3, 0.7, long)
		return Vector3(x, WALL + 0.11 - long * pow(down, 0.9), 0.1 + 0.07 * smoothstep(0.25, 0.6, long) + 0.05 * bead - 0.1 * smoothstep(0.93, 1.0, down)), 60, 15,
		{"gloss": 0.55, "col": func(u: float, v: float, _p: Vector3) -> Color:
			var long: float = fall.call((u * 2.0 - 1.0) * HALF)
			return Pal.WAX_LIGHT.lerp(Pal.WAX, smoothstep(0.25, 0.6, v)).lerp(Pal.WAX_DARK, 0.75 * smoothstep(0.55, 0.2, long) * smoothstep(0.4, 0.6, v)).lerp(Pal.WAX_LIGHT, 0.5 * smoothstep(0.85, 0.97, v) * smoothstep(0.35, 0.6, long))}, false)


## A nursery cell on the ground, open, with room for one grub.
static func cradle(k: MeshKit, _n: int) -> void:
	k.push_at(Vector3.ZERO, Vector3(0, 0.3, 0))
	k.lathe([Vector2(0.44, -0.05), Vector2(0.4, 0.14), Vector2(0.38, 0.26), Vector2(0.345, 0.28), Vector2(0.31, 0.24), Vector2(0.29, 0.1), Vector2(0.0, 0.06)], {"seg": 6, "facet": true, "gloss": 0.25,
		"col": [Pal.shade(Pal.PAPER_DARK, 0.6), Pal.PAPER_DARK, Pal.PAPER, Pal.WAX_LIGHT, Pal.WAX, Pal.shade(Pal.WAX_DARK, 0.7), Pal.shade(Pal.WAX_DARK, 0.45)]})
	k.pop()


## The grub asleep in its cell, curled.
static func grub(k: MeshKit, _n: int) -> void:
	k.tube([Vector3(0.12, 0.17, -0.08), Vector3(0.14, 0.19, 0.06), Vector3(0.02, 0.2, 0.15), Vector3(-0.12, 0.19, 0.08), Vector3(-0.13, 0.17, -0.07), Vector3(-0.04, 0.15, -0.14)], [0.07, 0.1, 0.112, 0.108, 0.085, 0.045], {"seg": 10, "ring": 40, "gloss": 0.55, "glow": 0.12, "col": func(_u: float, v: float, _p: Vector3) -> Color:
		return Pal.shade(Pal.CREAM.lerp(Pal.WORM, 0.12), 0.72 + 0.28 * absf(sin(v * PI * 7.0)))})
	k.blob(Vector3(0.12, 0.18, -0.12), Vector3(0.062, 0.055, 0.055), {"col": Pal.AMBER, "gloss": 0.8, "seg": 9, "ring": 6})
	k.paint(func(_p: Vector3, nr: Vector3, c: Color) -> Color: return Pal.shade(c, 0.62 + 0.38 * smoothstep(-0.7, 0.4, nr.y)))


## A paper lantern hanging from its cord, which starts at the origin.
static func lantern(k: MeshKit, n: int) -> void:
	k.tube([Vector3.ZERO, Vector3(0.0, -0.3, 0.0)], 0.016, {"col": Pal.BARK_DARK, "seg": 5})
	k.push_at(Vector3(0, -0.55, 0))
	var warm: Color = [Pal.AMBER, Pal.FLAME, Pal.WASP][n % 3]
	k.lathe([Vector2(0.09, -0.21), Vector2(0.19, -0.16), Vector2(0.26, -0.04), Vector2(0.26, 0.05), Vector2(0.19, 0.16), Vector2(0.09, 0.21)], {"seg": 14, "ring": 25, "glow": 0.92,
		"deform": func(p: Vector3, _u: float, v: float) -> Vector3: return Vector3(p.x, p.y, p.z) * Vector3(1.0 - 0.05 * absf(sin(v * PI * 5.0)), 1.0, 1.0 - 0.05 * absf(sin(v * PI * 5.0))),
		"col": func(_u: float, v: float, _p: Vector3) -> Color:
			var heart := pow(sin(v * PI), 1.6)
			var rib := 1.0 - smoothstep(0.0, 0.45, absf(sin(v * PI * 5.0)))
			return Pal.shade(warm, 0.62).lerp(warm.lerp(Pal.FLAME_HOT, 0.6), heart).lerp(Pal.shade(warm, 0.55), rib * 0.55)})
	for s in [-1.0, 1.0]:
		k.lathe([Vector2(0.0, -0.035), Vector2(0.11, -0.03), Vector2(0.115, 0.02), Vector2(0.07, 0.045), Vector2(0.0, 0.05)], {"seg": 10, "col": [Pal.BARK_DARK, Pal.BARK, Pal.BARK_LIGHT], "deform": func(p: Vector3, _u: float, _v: float) -> Vector3: return p + Vector3(0, s * 0.215, 0)})
	k.tube([Vector3(0, -0.24, 0), Vector3(0.0, -0.4, 0)], [0.035, 0.006], {"col": [Pal.BARK, warm], "seg": 6})
	k.pop()


## Wall prop: a bent stalk leaning over the room, to hang things from. It ends at [constant HOOK].
const HOOK := Vector3(0.0, 2.0, 0.42)
static func stalk(k: MeshKit, n: int) -> void:
	strand(k, [Vector3(0.1, WALL - 0.2, -0.75), Vector3(0.04, WALL + 0.35, -0.6), Vector3(0.0, 2.1, -0.1), Vector3(0.0, 2.12, 0.28), HOOK], 0.085, 0.03, n)
