extends RefCounted
## The handful of tiny textures the game uses, computed at start-up (64 px and under, like the era).

const Jobs := preload("res://src/kit/jobs.gd")

static var _cache := {}


## Smooth tiling value noise in 0..1, [param cells] lattice cells across the texture.
static func _noise(x: float, y: float, cells: int, salt: int) -> float:
	var fx := x * cells
	var fy := y * cells
	var ix := floori(fx)
	var iy := floori(fy)
	var tx := fx - ix
	var ty := fy - iy
	tx = tx * tx * (3.0 - 2.0 * tx)
	ty = ty * ty * (3.0 - 2.0 * ty)
	var a := _h(posmod(ix, cells), posmod(iy, cells), salt)
	var b := _h(posmod(ix + 1, cells), posmod(iy, cells), salt)
	var c := _h(posmod(ix, cells), posmod(iy + 1, cells), salt)
	var d := _h(posmod(ix + 1, cells), posmod(iy + 1, cells), salt)
	return lerpf(lerpf(a, b, tx), lerpf(c, d, tx), ty)


static func _h(x: int, y: int, s: int) -> float:
	var h := (x * 374761393 + y * 668265263 + s * 1442695041) & 0xFFFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
	return float((h ^ (h >> 16)) & 0xFFFFFFFF) / 4294967296.0


static func _make(name: String, size: int, f: Callable, mip := false) -> ImageTexture:
	if _cache.has(name):
		return _cache[name]
	var im := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			im.set_pixel(x, y, f.call((x + 0.5) / size, (y + 0.5) / size))
	if mip:
		im.generate_mipmaps()
	var t := ImageTexture.create_from_image(im)
	_cache[name] = t
	return t


## Grain laid over every solid surface; mean 0.5 so it never shifts the paint.
static func grain() -> ImageTexture:
	return _make("grain", 64, func(u: float, v: float) -> Color:
		var n := _noise(u, v, 4, 1) * 0.45 + _noise(u, v, 9, 2) * 0.3 + _noise(u, v, 21, 3) * 0.25
		n = clampf(0.5 + (n - 0.5) * 1.25, 0.0, 1.0)
		return Color(n, n, n), true)


## The sphere map glossy shells reflect: a soft window top-left, a warm floor bounce, a thin rim.
static func sheen() -> ImageTexture:
	return _make("sheen", 64, func(u: float, v: float) -> Color:
		var p := Vector2(u - 0.5, v - 0.5) * 2.0
		var r := p.length()
		var w := smoothstep(0.42, 0.12, (p - Vector2(-0.34, -0.42)).length())
		var w2 := smoothstep(0.2, 0.05, (p - Vector2(0.28, -0.5)).length()) * 0.45
		var rim := smoothstep(0.72, 0.98, r) * smoothstep(0.3, -0.7, p.y) * 0.5
		var bounce := smoothstep(0.55, 0.95, r) * smoothstep(0.1, 0.9, p.y) * 0.35
		var c := Color(1.0, 0.97, 0.9) * (w + w2) + Color(0.62, 0.78, 1.0) * rim + Color(1.0, 0.6, 0.35) * bounce
		return Color(minf(c.r, 1.0), minf(c.g, 1.0), minf(c.b, 1.0)))


## Round soft falloff for halos and contact shadows.
static func halo() -> ImageTexture:
	return _make("halo", 64, func(u: float, v: float) -> Color:
		var k := clampf(1.0 - Vector2(u - 0.5, v - 0.5).length() * 2.0, 0.0, 1.0)
		k = k * k * (3.0 - 2.0 * k)
		return Color(k, k, k))


## A flatter disc with a soft edge: contact shadows and stains.
static func disc() -> ImageTexture:
	return _make("disc", 64, func(u: float, v: float) -> Color:
		var k := smoothstep(1.0, 0.45, Vector2(u - 0.5, v - 0.5).length() * 2.0)
		return Color(k, k, k))


## A four-point sparkle.
static func star() -> ImageTexture:
	return _make("star", 32, func(u: float, v: float) -> Color:
		var p := Vector2(absf(u - 0.5), absf(v - 0.5)) * 2.0
		var k := clampf(1.0 - (sqrt(p.x) + sqrt(p.y)), 0.0, 1.0) * 1.8 + maxf(0.0, 0.35 - p.length()) * 1.6
		k = minf(k, 1.0)
		return Color(k, k, k))


# ---- Ground and wall textures (one repeat covers 4.25 room tiles, light from the top left baked in) --
const RELIEF_SIZE := 256

static var _jobs := {}     # texture name -> [task id, result box]


## Nearest and second-nearest cell of a tiling jittered grid: [distance to the cell border, cell id].
static func _cells(u: float, v: float, n: int, jitter: float, salt: int, stretch := 1.0) -> Array:
	var x := u * n
	var y := v * n
	var ix := floori(x)
	var iy := floori(y)
	var d1 := 9.0
	var d2 := 9.0
	var id := 0
	var at := Vector2.ZERO
	for j in range(-1, 2):
		for i in range(-1, 2):
			var cx := ix + i
			var cy := iy + j
			var hx := posmod(cx, n)
			var hy := posmod(cy, n)
			var p := Vector2(cx + 0.5 + (_h(hx, hy, salt) - 0.5) * jitter - x, (cy + 0.5 + (_h(hx, hy, salt + 1) - 0.5) * jitter - y) * stretch)
			var d := p.length()
			if d < d1:
				d2 = d1
				d1 = d
				id = hx + hy * n
				at = p
			elif d < d2:
				d2 = d
	return [d2 - d1, id, at]


## Regular hexagon cells, [param cols] x [param rows] (rows even): [distance to the border 0..0.5, cell id].
static func _hex(u: float, v: float, cols: int, rows: int) -> Array:
	var tall := float(cols) / rows
	var p := Vector2(u * cols, v * rows)
	var best := 9.0
	var second := 9.0
	var id := 0
	for j in range(-1, 2):
		for i in range(-1, 2):
			var row := floori(p.y) + j
			var odd := posmod(row, 2)
			var col := floori(p.x - 0.5 * odd) + i
			var d := ((p - Vector2(col + 0.5 + 0.5 * odd, row + 0.5)) * Vector2(1.0, tall)).length()
			if d < best:
				second = best
				best = d
				id = posmod(col, cols) + posmod(row, rows) * cols
			elif d < second:
				second = d
	return [second - best, id]


## Height of the ground of a floor at a point: 1 packed earth, 2 worn wet stones, 3 wasp comb.
static func _ground_height(u: float, v: float, kind: int) -> float:
	var wob := (_noise(u, v, 9, 40) - 0.5) * 0.045
	var fine := _noise(u, v, 34, 41) * 0.55 + _noise(u, v, 71, 42) * 0.45
	var broad := _noise(u, v, 5, 43)
	match kind:
		2:
			var c := _cells(u + wob, v + wob * 0.8, 9, 0.85, 50)
			var lift := _h(c[1], 3, 51)
			var stone := 0.24 + smoothstep(0.0, 0.3, c[0]) * (0.3 + 0.28 * lift)
			var silt := smoothstep(0.5, 0.72, broad * 0.6 + _noise(u, v, 11, 52) * 0.4)
			return lerpf(stone, 0.52, silt * 0.8) + fine * 0.1
		3:
			var h := _hex(u + wob * 0.3, v - wob * 0.3, 10, 12)
			var rim := 1.0 - smoothstep(0.03, 0.17, h[0])
			var cap := _h(h[1], 7, 60)
			var inside := 0.5 if cap > 0.3 else 0.26
			var paper := smoothstep(0.52, 0.66, broad * 0.55 + _noise(u, v, 12, 61) * 0.45)
			return lerpf(rim * 0.62 + inside * (1.0 - rim), 0.55 + 0.1 * sin(v * TAU * 9.0 + broad * 14.0), paper * 0.75) + fine * 0.12
	var base := broad * 0.2 + _noise(u, v, 13, 44) * 0.2 + fine * 0.22 + 0.16
	var c := _cells(u + wob * 1.5, v + wob, 5, 0.95, 70)
	var open := smoothstep(0.46, 0.7, _noise(u, v, 4, 45))
	base -= (1.0 - smoothstep(0.0, 0.05, c[0])) * 0.15 * open
	return maxf(base, _pebble(u, v, 8, 0.55, 72, 0.15) + base * 0.6)


## A scatter of half-buried stones: height above the soil, 0 where there is none.
static func _pebble(u: float, v: float, n: int, keep: float, salt: int, size: float) -> float:
	var s := _cells(u, v, n, 0.8, salt)
	if _h(s[1], 5, salt) < keep:
		return 0.0
	var r := size * (0.6 + 0.9 * _h(s[1], 6, salt))
	var q: Vector2 = s[2]
	q = q.rotated(_h(s[1], 8, salt) * TAU) * Vector2(1.0, 1.35)
	var k := 1.0 - q.length_squared() / (r * r)
	return sqrt(k) * 0.42 if k > 0.0 else 0.0


## The ground of a floor.
static func ground(kind: int) -> ImageTexture:
	return _relief("ground%d" % kind, _ground_height.bind(kind))


## Height of the dug wall of a floor: 1 loam with stones, 2 smooth wet rock, 3 paper in layers.
static func _wall_height(u: float, v: float, kind: int) -> float:
	var broad := _noise(u, v, 5, 80)
	var fine := _noise(u, v, 30, 81) * 0.5 + _noise(u, v, 63, 82) * 0.5
	match kind:
		2:
			var bend := _noise(u, v, 4, 86) * 0.5 + _noise(u, v, 9, 87) * 0.2
			var fold := absf(fposmod(v * 5.0 + bend * 3.0, 1.0) - 0.5) * 2.0
			return smoothstep(0.0, 0.8, fold) * 0.5 + _noise(u, v, 12, 88) * 0.28 + fine * 0.12
		3:
			var y := v * 12.0 + _noise(u, v, 6, 89) * 1.6 + broad * 0.8
			var sheet := fposmod(y, 1.0)
			return sheet * smoothstep(1.0, 0.88, sheet) * 0.5 + 0.18 * _h(posmod(floori(y), 97), 2, 90) + fine * 0.16
	var layer := fposmod(v * 6.0 + broad * 1.3 + _noise(u, v, 11, 83) * 0.5, 1.0)
	layer *= smoothstep(1.0, 0.86, layer)
	var soil := layer * 0.42 + _noise(u, v, 14, 84) * 0.22 + fine * 0.24
	return maxf(soil + 0.1, maxf(_pebble(u, v, 6, 0.45, 91, 0.3), _pebble(u, v, 11, 0.6, 93, 0.24) * 0.8) * 1.15 + soil * 0.5)


## The dug wall of a floor.
static func wall(kind: int) -> ImageTexture:
	return _relief("wall%d" % kind, _wall_height.bind(kind))


## Starts computing every ground and wall texture on worker threads. Call it once at start-up:
## changing floor then never waits. Without it each texture is computed when first asked for.
static func warm() -> void:
	for kind in [1, 2, 3]:
		_start("ground%d" % kind, _ground_height.bind(kind))
		_start("wall%d" % kind, _wall_height.bind(kind))


static func _start(name: String, height: Callable) -> void:
	if _cache.has(name) or _jobs.has(name):
		return
	var box := []
	_jobs[name] = [Jobs.run(func() -> void: box.append(_relief_image(height))), box]


static func _relief(name: String, height: Callable) -> ImageTexture:
	if _cache.has(name):
		return _cache[name]
	_start(name, height)
	Jobs.wait(_jobs[name][0])
	var t := ImageTexture.create_from_image(_jobs[name][1][0])
	_jobs.erase(name)
	_cache[name] = t
	return t


## Turns a height function into a lit grey picture, mean about 0.5.
static func _relief_image(height: Callable) -> Image:
	var n := RELIEF_SIZE
	var h := PackedFloat32Array()
	h.resize(n * n)
	for y in n:
		if Jobs.stopping:
			break
		for x in n:
			h[y * n + x] = height.call((x + 0.5) / n, (y + 0.5) / n)
	var px := PackedByteArray()
	px.resize(n * n * 3)
	for y in n:
		for x in n:
			var c := h[y * n + x]
			var dx := h[y * n + (x + 1) % n] - h[y * n + (x + n - 1) % n]
			var dy := h[((y + 1) % n) * n + x] - h[((y + n - 1) % n) * n + x]
			var lit := clampf((dx + dy) * 0.75, -0.22, 0.22)
			var g := clampf(0.3 + c * 0.42 + lit, 0.05, 1.0)
			var i := (y * n + x) * 3
			px[i] = int(minf(1.0, g + maxf(0.0, lit) * 0.12) * 255.0)
			px[i + 1] = int(g * 255.0)
			px[i + 2] = int(minf(1.0, g + maxf(0.0, 0.36 - g) * 0.3) * 255.0)
	var im := Image.create_from_data(n, n, false, Image.FORMAT_RGB8, px)
	im.generate_mipmaps()
	return im
