class_name Art
extends RefCounted
## Pixel art drawn in code: shapes rasterised into textures (every rotation stays crisp),
## the 5x7 pixel font and the palette. Visual only: nothing here touches gameplay.
## Example: [code]Art.blit(self, Art.fig("soldier", 6), 100, 80)[/code]

const OUT := Color("#120b0c")
const COL := {
	"ui": Color("#f2e6cc"), "dim": Color("#9c8c74"), "gold": Color("#ffd66b"), "red": Color("#ff5a4a"),
	"green": Color("#b8ff3c"), "teal": Color("#4fe0c0"), "purple": Color("#d08aff"), "panel": Color("#140e12"),
	"edge": Color("#4a3a44"), "off": Color("#5c5048"), "out": Color("#120b0c"),
}
## Three tones per material: light, base, dark.
const RAMPS := {
	"gold": ["#ffe08a", "#e3a33a", "#9c5a1e"], "red": ["#e46a4a", "#ab3428", "#661b1c"],
	"orange": ["#ffd06a", "#ff8a2a", "#b0461a"], "nurse": ["#c8ecb4", "#7fbf7a", "#3f7048"],
	"carrier": ["#c8784a", "#8c4a2c", "#55291a"], "honey": ["#fff0a0", "#f2b830", "#a8681a"],
	"pale": ["#fff6da", "#e2d2a6", "#a08a5e"], "termhead": ["#c48a48", "#7a4a24", "#462812"],
	"nasute": ["#7a5a3a", "#4a3020", "#26160c"], "beetle": ["#7fa6ff", "#3557b8", "#1a2860"],
	"spider": ["#5a4c66", "#2a2232", "#110c16"], "centi": ["#f0905a", "#b4442a", "#5c1c16"],
	"queenT": ["#fff6e6", "#ecd6b4", "#a89070"], "egg": ["#ffffff", "#efe8d4", "#b8ad92"],
	"acid": ["#eaffb0", "#b8ff3c", "#5fb82a"], "teal": ["#c8fff4", "#4fe0c0", "#1f8a7a"],
	"stem": ["#f4ecd8", "#d0c4a8", "#8a7c64"], "rock": ["#6a5d72", "#463c4e", "#2a2230"],
	"rock2": ["#5c6c84", "#3a465c", "#222a3a"], "rock3": ["#b09858", "#7a6834", "#43381a"],
	"wing": ["#f0f8ff", "#b8d0e8", "#7890a8"], "shell": ["#8a6448", "#5a3c2a", "#33201a"],
	"purple": ["#e0a8ff", "#a04ad8", "#5a2080"], "blue": ["#a8d8ff", "#4a90e0", "#1e4a90"],
	"flame": ["#fff0a0", "#ff9a2a", "#c0401a"], "heart": ["#ff9a9a", "#e03a3a", "#8a1a22"],
	"resin": ["#f2b85a", "#c47a28", "#7a4214"], "merchant": ["#a8a0b4", "#6c6478", "#3a3444"],
	"jade": ["#c8f4a8", "#62b04e", "#2c5e2c"], "wormR": ["#ffb0b8", "#d8707e", "#8a3a48"],
}
const SOIL := {
	1: ["#3b2518", "#4a2f1e", "#57381f", "#653f24", "#7a5030"],
	2: ["#241c18", "#2e241e", "#3a2c24", "#46362c", "#54443a"],
	3: ["#3a2c10", "#4a3814", "#5a461a", "#6a5420", "#7c6428"],
}
const WALL := {
	1: ["#0e0a10", "#231c28", "#342a3a", "#3c3142", "#4c4054", "#55485e"],
	2: ["#0a0c12", "#1c2230", "#283244", "#2e384c", "#3e4c64", "#465670"],
	3: ["#120c04", "#2a2010", "#3a2e16", "#44361a", "#5a4a26", "#665430"],
}
const FRAMEP := ["#060407", "#110c13", "#18121c", "#1c1620", "#241d2a", "#282030"]

static var _tex := {}
static var _img := {}
static var _figs := {}
static var _glyph := {}
static var _ramp_cols := {}


# ---- Shapes -------------------------------------------------------------------------------
## An ellipse: centre, radii, a ramp name or a hex colour, an optional rotation.
static func E(x: float, y: float, rx: float, ry: float, c: String, rot := 0.0) -> Dictionary:
	return {"t": 0, "x": x, "y": y, "rx": rx, "ry": ry, "c": c, "rot": rot}


## A line segment of half-width [param w], in ramp tone [param k] (0 light, 1 base, 2 dark).
static func L(x0: float, y0: float, x1: float, y1: float, c: String, w := 0.55, k := 2) -> Dictionary:
	return {"t": 1, "x0": x0, "y0": y0, "x1": x1, "y1": y1, "c": c, "w": w, "k": k}


static func _tones(c: String) -> Array:
	if _ramp_cols.has(c):
		return _ramp_cols[c]
	var out = []
	if RAMPS.has(c):
		for h in RAMPS[c]:
			out.append(Color(h))
	else:
		var one = Color(c)
		out = [one, one, one]
	_ramp_cols[c] = out
	return out


## Rasterises shapes into an image, lit from the screen's top left, with a 1 px dark outline.
static func raster(size: int, prims: Array, angle := 0.0, flash := false) -> Image:
	var img = Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var n = size * size
	var have = PackedByteArray()
	have.resize(n)
	var cols = PackedColorArray()
	cols.resize(n)
	var ca = cos(angle)
	var sa = sin(angle)
	var h = size / 2.0
	var tones = []
	for p in prims:
		tones.append(_tones(p.c))
	for y in size:
		for x in size:
			var sx = x + 0.5 - h
			var sy = y + 0.5 - h
			var lx = sx * ca + sy * sa
			var ly = -sx * sa + sy * ca
			var got = false
			var col = Color()
			for i in prims.size():
				var p: Dictionary = prims[i]
				if p.t == 0:
					var dx: float = lx - p.x
					var dy: float = ly - p.y
					if p.rot != 0.0:
						var cr = cos(p.rot)
						var sr = sin(p.rot)
						var ex = dx * cr + dy * sr
						dy = -dx * sr + dy * cr
						dx = ex
					if (dx * dx) / (p.rx * p.rx) + (dy * dy) / (p.ry * p.ry) > 1.0:
						continue
					var k = 1
					var big: float = maxf(p.rx, p.ry)
					if RAMPS.has(p.c) and big >= 1.6:
						var cx: float = p.x * ca - p.y * sa
						var cy: float = p.x * sa + p.y * ca
						var s: float = (-(sx - cx) - (sy - cy)) / (big * 1.414)
						k = 0 if s > 0.38 else (2 if s < -0.42 else 1)
					col = tones[i][k]
					got = true
				else:
					var vx: float = p.x1 - p.x0
					var vy: float = p.y1 - p.y0
					var l2: float = vx * vx + vy * vy
					if l2 == 0.0:
						l2 = 1.0
					var tt: float = clampf(((lx - p.x0) * vx + (ly - p.y0) * vy) / l2, 0.0, 1.0)
					var qx: float = p.x0 + vx * tt - lx
					var qy: float = p.y0 + vy * tt - ly
					if qx * qx + qy * qy <= p.w * p.w:
						col = tones[i][p.k]
						got = true
			if got:
				have[y * size + x] = 1
				cols[y * size + x] = col
	for i in n:
		var x = i % size
		@warning_ignore("integer_division")
		var y = i / size
		if have[i]:
			img.set_pixel(x, y, Color.WHITE if flash else cols[i])
		elif (x > 0 and have[i - 1]) or (x < size - 1 and have[i + 1]) or (y > 0 and have[i - size]) or (y < size - 1 and have[i + size]):
			img.set_pixel(x, y, OUT)
	return img


## A cached sprite texture: [param build] returns the shapes for a walk frame.
static func spr(key: String, size: int, build: Callable, dir := 0, frame := 0, flash := false) -> ImageTexture:
	var k = "%s|%d|%d|%d" % [key, dir, frame, 1 if flash else 0]
	if _tex.has(k):
		return _tex[k]
	var img = raster(size, build.call(frame), dir * PI / 4.0, flash)
	_img[k] = img
	var t = ImageTexture.create_from_image(img)
	_tex[k] = t
	return t


## The image behind a cached sprite (used to paint rocks and mushrooms into room pictures).
static func spr_img(key: String, size: int, build: Callable, dir := 0, frame := 0) -> Image:
	spr(key, size, build, dir, frame, false)
	return _img["%s|%d|%d|0" % [key, dir, frame]]


## Snaps an angle to one of 8 directions.
static func dir8(a: float) -> int:
	return posmod(roundi(a / (PI / 4.0)), 8)


## Draws a texture centred on (x, y), on whole pixels.
static func blit(ci: CanvasItem, t: Texture2D, x: float, y: float) -> void:
	ci.draw_texture(t, Vector2(roundi(x - t.get_width() / 2.0), roundi(y - t.get_height() / 2.0)))


# ---- Figures --------------------------------------------------------------------------------
## Ant shapes: forward is +x so a sprite turns to face where it goes.
static func ant(o: Dictionary, frame: int) -> Array:
	var s: float = o.s
	var f = 1.0 if frame else -1.0
	var P = []
	var leg_c: String = o.get("legC", RAMPS[o.c][2])
	var legs = [[1.4, 2.6, 4.4], [0.2, 0.2, 4.9], [-1.0, -2.6, 4.4]]
	for i in 3:
		var l: Array = legs[i]
		for side in [-1, 1]:
			var sw = (f if (i + (1 if side > 0 else 0)) % 2 else -f) * 1.2
			P.append(L(l[0] * s, side * 0.8 * s, (l[1] + sw) * s, side * l[2] * s, leg_c, 0.62))
	for side in [-1, 1]:
		P.append(L(4.6 * s, side * 0.9 * s, 6.2 * s, side * 2.4 * s, leg_c, 0.55))
		P.append(L(6.2 * s, side * 2.4 * s, 8.0 * s, side * 1.7 * s, leg_c, 0.55))
	var ab: Array = o.get("ab", [3.6, 2.8])
	P.append(E(-4.8 * s, 0, ab[0] * s, ab[1] * s, o.get("abC", o.c)))
	if o.get("crumb", false):
		P.append(E(-4.6 * s, 0, 1.7 * s, 1.5 * s, "honey"))
	if o.get("wings", false):
		for side in [-1, 1]:
			P.append(E(-3.6 * s, side * 2.3 * s, 3.9 * s, 1.3 * s, "wing", side * 0.45))
	P.append(E(-1.7 * s, 0, 0.9 * s, 0.7 * s, o.c))
	P.append(E(0, 0, 2.1 * s, 1.75 * s, "shell" if o.get("plate", false) else o.c))
	var mand: float = o.get("mand", 0.0)
	if mand > 0.0:
		for side in [-1, 1]:
			P.append(L(4.8 * s, side * 1.0 * s, (5.6 + mand) * s, side * 0.2 * s, leg_c, 0.55))
	var hd: float = o.get("hd", 1.9)
	P.append(E(3.3 * s, 0, hd * s, hd * 0.92 * s, o.get("hc", o.c)))
	return P


static func termite(frame: int, nasute: bool) -> Array:
	var s = 1.1
	var f = 1.0 if frame else -1.0
	var P = []
	var leg_c = "#9a7a4a"
	var legs = [[1.0, 2.2, 3.9], [0.0, 0.0, 4.3], [-1.0, -2.2, 3.9]]
	for i in 3:
		var l: Array = legs[i]
		for side in [-1, 1]:
			var sw = (f if (i + (1 if side > 0 else 0)) % 2 else -f) * 1.0
			P.append(L(l[0] * s, side * 1.0 * s, (l[1] + sw) * s, side * l[2] * s, leg_c, 0.6))
	for side in [-1, 1]:
		if nasute:
			P.append(L(3.6 * s, side * 1.6 * s, 5.6 * s, side * 3.6 * s, leg_c, 0.55))
		else:
			P.append(L(4.6 * s, side * 1.0 * s, 7.4 * s, side * 2.8 * s, leg_c, 0.55))
	P.append(E(-3.9 * s, 0, 4.3 * s, 3.1 * s, "pale"))
	for k in [-2.2, -0.2, 1.8]:
		var hh = 3.1 * s * sqrt(maxf(0.0, 1.0 - pow(k / 4.3, 2))) - 0.7
		P.append(L((-3.9 + k) * s, -hh, (-3.9 + k) * s, hh, "pale", 0.45, 2))
	P.append(E(0, 0, 2.1 * s, 1.9 * s, "pale"))
	if not nasute:
		for side in [-1, 1]:
			P.append(L(4.2 * s, side * 1.4 * s, 6.8 * s, -side * 0.3 * s, "#3a2010", 0.6))
		P.append(E(3.0 * s, 0, 2.2 * s, 2.0 * s, "termhead"))
	else:
		P.append(L(3.6 * s, 0, 7.6 * s, 0, "nasute", 0.9, 1))
		P.append(E(2.6 * s, 0, 2.4 * s, 2.4 * s, "nasute"))
		P.append(E(7.6 * s, 0, 1.0 * s, 1.0 * s, "nasute"))
	return P


static func beetle(frame: int) -> Array:
	var s = 1.1
	var f = 1.0 if frame else -1.0
	var P = []
	var legs = [[2.0, 3.6, 6.4], [0.0, 0.4, 6.8], [-2.2, -3.4, 6.4]]
	for i in 3:
		var l: Array = legs[i]
		for side in [-1, 1]:
			var sw = (f if (i + (1 if side > 0 else 0)) % 2 else -f) * 0.9
			P.append(L(l[0] * s, side * 2 * s, (l[1] + sw) * s, side * l[2] * s, "#3a4a90", 0.65))
	P.append(E(-0.6 * s, 0, 6.6 * s, 5.4 * s, "beetle"))
	P.append(L(-7 * s, 0, 3.0 * s, 0, "#101838", 0.5))
	P.append(E(4.4 * s, 0, 2.4 * s, 3.4 * s, "beetle"))
	P.append(L(6.4 * s, 0, 9.0 * s, 0, "#101838", 0.7))
	P.append(E(6.6 * s, 0, 1.4 * s, 1.8 * s, "spider"))
	P.append(E(9.0 * s, 0, 0.8 * s, 0.8 * s, "beetle"))
	return P


static func spider(frame: int) -> Array:
	var s = 1.15
	var f = 1.0 if frame else -1.0
	var P = []
	for i in 4:
		for side in [-1, 1]:
			var bx = 2.0 - i * 1.0
			var sw = (f if (i + (1 if side > 0 else 0)) % 2 else -f) * 0.9
			var kx = bx + (1.6 - i * 1.2)
			var ky = side * 4.4
			var fx = bx + (3.2 - i * 2.4) + sw
			var fy = side * 7.4
			P.append(L(bx * s, side * 1.2 * s, kx * s, ky * s, "#5a4c66", 0.65))
			P.append(L(kx * s, ky * s, fx * s, fy * s, "#5a4c66", 0.6))
	P.append(E(-3.6 * s, 0, 4.2 * s, 3.6 * s, "spider"))
	P.append(E(-3.8 * s, 0, 1.0 * s, 1.7 * s, "heart"))
	P.append(E(1.6 * s, 0, 2.6 * s, 2.2 * s, "spider"))
	for side in [-1, 1]:
		P.append(E(3.4 * s, side * 0.8 * s, 0.7, 0.7, "#ff3a3a"))
	return P


static func wasp(frame: int, s: float) -> Array:
	var P = []
	var f = 1.0 if frame else -1.0
	for side in [-1, 1]:
		P.append(L(0.4 * s, side * 1.2 * s, (1 + f * side) * s, side * 3.6 * s, "#3a2a10", 0.5))
	P.append(L(-8 * s, 0, -10 * s, 0, "#2a1a08", 0.55 * s))
	P.append(E(-4.6 * s, 0, 3.8 * s, 2.6 * s, "honey"))
	for x in [-6.0, -4.2, -2.6]:
		var hh = 2.6 * s * sqrt(maxf(0.0, 1.0 - pow((x + 4.6) / 3.8, 2))) - 0.5
		P.append(L(x * s, -hh, x * s, hh, "#2a1a08", 0.5 * s))
	P.append(E(-0.8 * s, (-3.4 if frame else -2.8) * s, 3.6 * s, 1.4 * s, "wing", -0.6))
	P.append(E(-0.8 * s, (3.4 if frame else 2.8) * s, 3.6 * s, 1.4 * s, "wing", 0.6))
	P.append(E(0, 0, 1.9 * s, 1.6 * s, "nasute"))
	P.append(E(2.8 * s, 0, 1.6 * s, 1.7 * s, "honey"))
	P.append(E(3.4 * s, -1 * s, 0.6 * s, 0.6 * s, "#2a1a08"))
	P.append(E(3.4 * s, 1 * s, 0.6 * s, 0.6 * s, "#2a1a08"))
	return P


static func rock(c: String, v: int, moss: String) -> Array:
	var crack = "#18121c"
	if v == 0:
		return [E(0.4, 2, 7.2, 5.2, c), E(-2.6, -0.6, 4.6, 4.4, c), E(3, -0.8, 3.8, 3.8, c), E(0.6, -3.4, 3.2, 2.4, c), L(-1.2, -2.6, 0.4, 0.2, crack, 0.5), L(0.4, 0.2, 2.6, 1.2, crack, 0.5), E(2.8, 5.2, 2.4, 0.9, moss), E(-3.8, -3, 1.2, 0.7, "#8a7c94")]
	return [E(-0.6, 1.6, 6.8, 5.4, c), E(2.6, -1.4, 4.2, 4, c), E(-3.2, -1.8, 3.2, 3, c), L(1.4, -4, 2.2, -1.2, crack, 0.5), L(2.2, -1.2, 1, 1.6, crack, 0.5), L(-4, 1.8, -2, 2.6, crack, 0.45), E(-4.4, 4.8, 2.2, 0.8, moss), E(1.6, -4.4, 1.2, 0.7, "#8a7c94")]


static func _chords(cx: float, rx: float, ry: float, xs: Array, c: String) -> Array:
	var P = []
	for x in xs:
		var hh = ry * sqrt(maxf(0.0, 1.0 - pow((x - cx) / rx, 2))) - 0.6
		P.append(L(x, -hh, x, hh, c, 0.45, 2))
	return P


static func centi_head(f: int) -> Array:
	var s = 1.1
	var P = []
	for side in [-1, 1]:
		P.append(L(2.4 * s, side * 1.2 * s, 7.6 * s, side * 3.6 * s, "#c08840", 0.45))
		P.append(L(2.0 * s, side * 2.4 * s, 4.4 * s, side * 2.2 * s, "#2a0a08", 0.7))
		P.append(L(4.4 * s, side * 2.2 * s, 5.4 * s, side * 0.6 * s, "#2a0a08", 0.6))
		P.append(L(-0.5 * s, side * 2.8 * s, (-1.4 + (0.8 if f else -0.8) * side) * s, side * 5.4 * s, "#c08840", 0.5))
	P.append(E(0, 0, 3.2 * s, 3.8 * s, "centi"))
	P.append(E(1.4 * s, 0, 1.2 * s, 2.0 * s, "centi"))
	return P


static func centi_seg(f: int) -> Array:
	var s = 1.1
	var P = []
	for side in [-1, 1]:
		var sw = (1.0 if f else -1.0) * side * 0.9
		P.append(L(0, side * 3.4 * s, (-1.2 + sw) * s, side * 6.4 * s, "#c08840", 0.5))
	P.append(E(0, 0, 3.0 * s, 4.2 * s, "centi"))
	P.append(L(-0.6 * s, -3.6 * s, -0.6 * s, 3.6 * s, "centi", 0.45, 2))
	return P


static func tqueen(f: int) -> Array:
	var P = []
	for side in [-1, 1]:
		for i in 3:
			var sw = (1.0 if f else -1.0) * (1.0 if i % 2 else -1.0) * 0.8
			P.append(L(11 - i * 1.6, side * 3, 10.5 - i * 2.4 + sw, side * 7.5, "#5a4428", 0.6))
	for side in [-1, 1]:
		P.append(L(19, side * 1.5, 24, side * 5.5, "#5a4428", 0.5))
	P.append(E(-6, 0, 16, 12, "queenT"))
	P += _chords(-6, 16, 12, [-18.0, -13.5, -9.0, -4.5, 0.0, 4.5], "queenT")
	P.append(E(-10, -4, 4.5, 2.4, "#fffaf0"))
	P.append(E(12, 0, 3.4, 4.2, "pale"))
	for side in [-1, 1]:
		P.append(L(19, side * 1.6, 22.5, -side * 0.4, "#3a2010", 0.7))
	P.append(E(17.5, 0, 3.2, 3.0, "termhead"))
	return P


static func rhino(f: int) -> Array:
	var P = []
	var legs = [[4.0, 7.0, 12.0], [0.0, 0.5, 13.0], [-4.4, -6.8, 12.0]]
	for i in 3:
		var l: Array = legs[i]
		for side in [-1, 1]:
			var sw = (1.0 if (i + (1 if side > 0 else 0)) % 2 else -1.0) * (1.6 if f else -1.6)
			P.append(L(l[0], side * 4, l[1] + sw, side * l[2], "#3a2414", 1.0))
	P += [E(-1.2, 0, 12.5, 10, "shell"), L(-13, 0, 6, 0, "#1a0e08", 0.8), E(8.6, 0, 4.6, 6.4, "shell"), L(11, 0, 19.5, 0, "#1a0e08", 1.5), L(19.5, 0, 21, -3.5, "#1a0e08", 1.1), E(12.4, 0, 2.6, 3.4, "spider")]
	return P


static func mantis(f: int) -> Array:
	var P = []
	var w = 1.5 if f else -1.5
	for side in [-1, 1]:
		P += [L(-1, side * 1.6, -3 + w * side, side * 9, "#2c5e2c", 0.8), L(-3.5, side * 1.6, -9 - w * side, side * 8, "#2c5e2c", 0.8), L(4, side * 1.4, 9, side * 6, "#2c5e2c", 1.0), L(9, side * 6, 12.5, side * 2, "#2c5e2c", 0.9)]
	P += [E(-6, 0, 9, 3.8, "jade"), E(-5, -3.6, 6, 2, "wing", -0.25), E(-5, 3.6, 6, 2, "wing", 0.25), E(2.5, 0, 5.4, 1.8, "jade"), E(8.6, 0, 2.4, 3, "jade"), E(9.4, -2.2, 1.1, 1.1, "#ffe060"), E(9.4, 2.2, 1.1, 1.1, "#ffe060")]
	return P


static func merchant() -> Array:
	var P = []
	for side in [-1, 1]:
		P.append(L(5.5, side * 1.5, 8.8, side * 4.2, "#2a2232", 0.5))
	P.append(E(0, 0, 6.4, 4.8, "merchant"))
	P += _chords(0, 6.4, 4.8, [-4.2, -2.0, 0.2, 2.4], "merchant")
	P.append(E(5.4, 0, 1.6, 3.0, "merchant"))
	return P


static func _setup_figs() -> void:
	if not _figs.is_empty():
		return
	_figs = {
		"soldier": [22, func(f): return ant({"s": 1.0, "c": "red", "hd": 2.4, "mand": 1.3}, f)],
		"kamikaze": [22, func(f): return ant({"s": 0.95, "c": "red", "abC": "orange", "ab": [4.4, 3.5]}, f)],
		"nurse": [22, func(f): return ant({"s": 0.92, "c": "nurse"}, f)],
		"carrier": [22, func(f): return ant({"s": 0.95, "c": "carrier", "crumb": true}, f)],
		"honeypot": [22, func(f): return ant({"s": 0.95, "c": "carrier", "abC": "honey", "ab": [4.8, 4.2]}, f)],
		"larva": [10, func(_f): return [E(0, 0, 2.8, 1.9, "egg"), L(-0.8, -1.6, -0.8, 1.6, "egg", 0.4, 2), L(0.8, -1.6, 0.8, 1.6, "egg", 0.4, 2)]],
		"termite": [24, func(f): return termite(f, false)],
		"nasute": [24, func(f): return termite(f, true)],
		"beetle": [26, func(f): return beetle(f)],
		"spider": [26, func(f): return spider(f)],
		"wasp": [24, func(f): return wasp(f, 1.0)],
		"wqueen": [56, func(f): return wasp(f, 2.3)],
		"gnat": [10, func(f): return [E(-0.4, 1.8 if f else -1.8, 1.5, 0.7, "wing"), E(-0.4, -1.6 if f else 1.6, 1.3, 0.6, "wing"), E(0, 0, 1.7, 1.2, "spider")]],
		"worm": [18, func(_f): return [E(-3, 0, 3, 3, "wormR"), E(1, 0, 3.4, 3.4, "wormR"), E(3, 0, 1.4, 1.7, "#3a0a10"), L(-1.4, -2.6, -1.4, 2.6, "wormR", 0.4, 2)]],
		"mound": [16, func(_f): return [E(0, 0, 6, 4, "carrier"), E(-2, -1, 2.2, 1.4, "carrier"), E(2.6, 1, 1.6, 1.1, "carrier")]],
		"roller": [16, func(_f): return [E(0, 0, 5.6, 5.6, "merchant")] + _chords(0, 5.6, 5.6, [-3.0, -1.0, 1.0, 3.0], "merchant")],
		"centiHead": [22, func(f): return centi_head(f)],
		"centiSeg": [18, func(f): return centi_seg(f)],
		"tqueen": [52, func(f): return tqueen(f)],
		"rhino": [46, func(f): return rhino(f)],
		"mantis": [42, func(f): return mantis(f)],
		"merchant": [20, func(_f): return merchant()],
		"spitter": [12, func(_f): return [E(0, 0, 3.4, 2.4, "acid"), L(-1, -2, -1, 2, "acid", 0.4, 2), L(1.2, -2, 1.2, 2, "acid", 0.4, 2), E(3.4, 0, 1.2, 1.2, "jade")]],
		"aphid": [12, func(_f): return [L(-2, 2.6, -3.6, 4.4, "#3f7048", 0.45), L(-2, -2.6, -3.6, -4.4, "#3f7048", 0.45), E(-0.6, 0, 3.4, 2.8, "nurse"), E(3, 0, 1.5, 1.4, "nurse")]],
		"firefly": [12, func(f): return [E(-0.6, 2.4 if f else -2.4, 2.2, 0.9, "wing"), E(-0.6, -2.2 if f else 2.2, 2, 0.8, "wing"), E(-2, 0, 2.6, 2, "honey"), E(1.6, 0, 1.6, 1.4, "spider")]],
		"egg": [10, func(_f): return [E(0, 0, 3.1, 2.3, "egg")]],
		"food": [8, func(_f): return [E(-0.4, 0.3, 2.0, 1.5, "honey"), E(1.2, -0.6, 1.1, 0.9, "honey")]],
		"bigfood": [10, func(_f): return [E(0, 0, 3.2, 2.3, "honey", 0.4), E(-0.9, -0.7, 1.0, 0.6, "#fff4c0")]],
		"keyp": [11, func(_f): return [E(-2, -2, 2, 2, "gold"), E(-2, -2, 0.8, 0.8, "#120b0c"), L(-0.6, -0.6, 3.4, 3.4, "#e3a33a", 0.65), L(2.4, 2.4, 3.6, 1.2, "#e3a33a", 0.55)]],
		"pedestal": [18, func(_f): return [E(0, 1.5, 7, 4.4, "rock"), E(0, 0, 5.4, 3.0, "stem")]],
		"trap": [26, func(_f): return [E(0, 0, 11, 7.5, "rock"), E(0, 0.5, 9, 5.8, "#050304"), E(0, 2.5, 6, 2.6, "#140a0c")]],
		"plug": [18, func(_f): return [E(0, 0, 8.2, 8.2, "resin"), L(-6, -2.5, 6, -2.5, "resin", 0.45, 2), L(-6, 2.5, 6, 2.5, "resin", 0.45, 2), L(0, -2.5, 0, 2.5, "resin", 0.45, 2), E(-3, -4.5, 1.8, 1.0, "#ffe0a0")]],
		"rock0": [18, func(_f): return rock("rock", 0, "#4a6a3a")],
		"rock1": [18, func(_f): return rock("rock", 1, "#5a7a40")],
		"rock2a": [18, func(_f): return rock("rock2", 0, "#6a88a8")],
		"rock2b": [18, func(_f): return rock("rock2", 1, "#6a88a8")],
		"rock3a": [18, func(_f): return rock("rock3", 0, "#c8a860")],
		"rock3b": [18, func(_f): return rock("rock3", 1, "#c8a860")],
		"mush": [16, func(_f): return [E(-2.2, 3, 0.9, 2.4, "stem"), E(2.6, 3.6, 0.8, 2.0, "stem"), E(0.4, 1, 1.0, 2.8, "stem"), E(-2.4, 0.6, 3.0, 2.2, "teal"), E(2.8, 1.8, 2.4, 1.7, "teal"), E(0.4, -2.4, 3.8, 2.7, "teal"), E(-0.6, -3.2, 0.7, 0.5, "#e8fff8"), E(1.8, -2.0, 0.6, 0.5, "#e8fff8"), E(-3, 0, 0.6, 0.5, "#e8fff8")]],
	}


## A named figure's texture, facing [param dir] (0-7), walk [param frame], white when [param flash].
static func fig(name: String, dir := 0, frame := 0, flash := false) -> ImageTexture:
	_setup_figs()
	var F: Array = _figs[name]
	return spr(name, F[0], F[1], dir, frame, flash)


## The image of a named figure, for painting into room pictures.
static func fig_img(name: String) -> Image:
	_setup_figs()
	var F: Array = _figs[name]
	return spr_img(name, F[0], F[1])


## A playable ant's sprite; [param mods] adds wings, plates, mandibles or venom from items.
static func hero(id: String, dir: int, frame: int, flash: bool, mods: Dictionary) -> ImageTexture:
	var C: Dictionary = Content.CHARS[id]
	var wings: bool = mods.get("wings", false) or C.get("wings", false)
	var key = "pc-%s%s%s%s%s" % [id, "w" if wings else "", "m" if mods.get("dash_hurt", false) else "", "p" if mods.get("plate", false) else "", "v" if mods.get("venom", false) else ""]
	var o = {"s": C.s, "c": C.color, "hd": C.get("hd", 1.9), "abC": "purple" if mods.get("venom", false) else C.get("abC", C.color), "crumb": C.get("crumb", false), "mand": 1.7 if mods.get("dash_hurt", false) else C.mand, "wings": wings, "plate": mods.get("plate", false)}
	return spr(key, 30, func(f): return ant(o, f), dir, frame, flash)


## An item's 14 px icon.
static func icon(id: String) -> ImageTexture:
	return spr("icon:" + id, 14, func(_f): return ItemIcons.icon(id))


## A HUD heart: 0 empty, 1 half, 2 full.
static func heart(v: int) -> ImageTexture:
	var k = "heart%d" % v
	if _tex.has(k):
		return _tex[k]
	var rows = [".##.##.", "#######", "#######", ".#####.", "..###..", "...#..."]
	var img = Image.create_empty(9, 8, false, Image.FORMAT_RGBA8)
	var filled = {}
	for r in rows.size():
		for x in 7:
			if rows[r][x] == "#":
				filled[Vector2i(x + 1, r + 1)] = true
	for y in 8:
		for x in 9:
			var p = Vector2i(x, y)
			if filled.has(p):
				var full = v == 2 or (v == 1 and x <= 4)
				var c = Color("#3a2830")
				if full:
					c = Color("#ffc0c0") if (x == 2 and y == 2) else (Color("#a82230") if (y >= 5 or x == 7) else Color("#e8383a"))
				img.set_pixel(x, y, c)
			elif filled.has(p + Vector2i(1, 0)) or filled.has(p - Vector2i(1, 0)) or filled.has(p + Vector2i(0, 1)) or filled.has(p - Vector2i(0, 1)):
				img.set_pixel(x, y, OUT)
	var t = ImageTexture.create_from_image(img)
	_tex[k] = t
	return t


## A dithered oval shadow of half-width [param rx].
static func shadow(rx: int) -> ImageTexture:
	var k = "shadow%d" % rx
	if _tex.has(k):
		return _tex[k]
	var ry = maxf(1.5, rx * 0.45)
	var w = rx * 2 + 1
	var h = ceili(ry * 2) + 1
	var img = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var dx = (x + 0.5 - w / 2.0) / rx
			var dy = (y + 0.5 - h / 2.0) / ry
			if dx * dx + dy * dy <= 1.0 and (x + y) % 2 == 1:
				img.set_pixel(x, y, Color("#0a0506"))
	var t = ImageTexture.create_from_image(img)
	_tex[k] = t
	return t


## A spider web or silk trap.
static func web() -> ImageTexture:
	if _tex.has("web"):
		return _tex["web"]
	var img = Image.create_empty(24, 24, false, Image.FORMAT_RGBA8)
	var c = Color("#d8d0e0")
	for k in 8:
		var a = k * PI / 4.0 + 0.2
		for r in range(1, 11):
			img.set_pixel(clampi(roundi(12 + cos(a) * r), 0, 23), clampi(roundi(12 + sin(a) * r), 0, 23), c)
	for rr in [4.0, 7.5, 10.5]:
		var a = 0.0
		while a < TAU:
			if hash01(roundi(a * 10), int(rr * 10), 3) > 0.25:
				img.set_pixel(clampi(roundi(12 + cos(a) * rr), 0, 23), clampi(roundi(12 + sin(a) * rr), 0, 23), c)
			a += 0.6 / rr
	var t = ImageTexture.create_from_image(img)
	_tex["web"] = t
	return t


## Stable visual noise in [0, 1), independent of the gameplay random sequence.
static func hash01(x: int, y: int, s: int) -> float:
	var h = (x * 374761393 + y * 668265263 + s * 1442695041) & 0xFFFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
	return float((h ^ (h >> 16)) & 0xFFFFFFFF) / 4294967296.0


# ---- Font: 5x7 glyphs, white textures tinted at draw time --------------------------------
const GL := {
	"A": ".###. #...# #...# ##### #...# #...# #...#", "B": "####. #...# #...# ####. #...# #...# ####.",
	"C": ".###. #...# #.... #.... #.... #...# .###.", "D": "####. #...# #...# #...# #...# #...# ####.",
	"E": "##### #.... #.... ####. #.... #.... #####", "F": "##### #.... #.... ####. #.... #.... #....",
	"G": ".###. #...# #.... #.### #...# #...# .####", "H": "#...# #...# #...# ##### #...# #...# #...#",
	"I": ".###. ..#.. ..#.. ..#.. ..#.. ..#.. .###.", "J": "..### ...#. ...#. ...#. ...#. #..#. .##..",
	"K": "#...# #..#. #.#.. ##... #.#.. #..#. #...#", "L": "#.... #.... #.... #.... #.... #.... #####",
	"M": "#...# ##.## #.#.# #.#.# #...# #...# #...#", "N": "#...# #...# ##..# #.#.# #..## #...# #...#",
	"O": ".###. #...# #...# #...# #...# #...# .###.", "P": "####. #...# #...# ####. #.... #.... #....",
	"Q": ".###. #...# #...# #...# #.#.# #..#. .##.#", "R": "####. #...# #...# ####. #.#.. #..#. #...#",
	"S": ".#### #.... #.... .###. ....# ....# ####.", "T": "##### ..#.. ..#.. ..#.. ..#.. ..#.. ..#..",
	"U": "#...# #...# #...# #...# #...# #...# .###.", "V": "#...# #...# #...# #...# #...# .#.#. ..#..",
	"W": "#...# #...# #...# #.#.# #.#.# #.#.# .#.#.", "X": "#...# #...# .#.#. ..#.. .#.#. #...# #...#",
	"Y": "#...# #...# .#.#. ..#.. ..#.. ..#.. ..#..", "Z": "##### ....# ...#. ..#.. .#... #.... #####",
	"0": ".###. #...# #..## #.#.# ##..# #...# .###.", "1": "..#.. .##.. ..#.. ..#.. ..#.. ..#.. .###.",
	"2": ".###. #...# ....# ...#. ..#.. .#... #####", "3": "####. ....# ....# .###. ....# ....# ####.",
	"4": "...#. ..##. .#.#. #..#. ##### ...#. ...#.", "5": "##### #.... ####. ....# ....# #...# .###.",
	"6": ".###. #.... #.... ####. #...# #...# .###.", "7": "##### ....# ...#. ..#.. .#... .#... .#...",
	"8": ".###. #...# #...# .###. #...# #...# .###.", "9": ".###. #...# #...# .#### ....# ....# .###.",
	".": "..... ..... ..... ..... ..... .##.. .##..", ",": "..... ..... ..... ..... .##.. ..#.. .#...",
	":": "..... .##.. .##.. ..... .##.. .##.. .....", "!": "..#.. ..#.. ..#.. ..#.. ..#.. ..... ..#..",
	"?": ".###. #...# ....# ...#. ..#.. ..... ..#..", "'": "..#.. ..#.. .#... ..... ..... ..... .....",
	"-": "..... ..... ..... .###. ..... ..... .....", "+": "..... ..#.. ..#.. ##### ..#.. ..#.. .....",
	"/": "....# ...#. ...#. ..#.. .#... .#... #....", "(": "...#. ..#.. .#... .#... .#... ..#.. ...#.",
	")": ".#... ..#.. ...#. ...#. ...#. ..#.. .#...", "%": "##..# ##.#. ...#. ..#.. .#... .#.## #..##",
	">": ".#... ..#.. ...#. ....# ...#. ..#.. .#...", "<": "...#. ..#.. .#... #.... .#... ..#.. ...#.",
	"=": "..... ..... ##### ..... ##### ..... .....", "\"": ".#.#. .#.#. ..... ..... ..... ..... .....",
	"*": "..... #...# .#.#. ..#.. .#.#. #...# .....", "·": "..... ..... ..... ..#.. ..... ..... .....",
}
const ACC := {
	"É": ["E", [3, -2, 2, -1]], "È": ["E", [1, -2, 2, -1]], "Ê": ["E", [1, -1, 2, -2, 3, -1]], "Ë": ["E", [1, -1, 3, -1]],
	"À": ["A", [1, -2, 2, -1]], "Â": ["A", [1, -1, 2, -2, 3, -1]], "Î": ["I", [1, -1, 2, -2, 3, -1]], "Ï": ["I", [1, -1, 3, -1]],
	"Ô": ["O", [1, -1, 2, -2, 3, -1]], "Û": ["U", [1, -1, 2, -2, 3, -1]], "Ù": ["U", [1, -2, 2, -1]], "Ç": ["C", [2, 7, 1, 8]],
}


static func _glyph_tex(ch: String) -> ImageTexture:
	if _glyph.has(ch):
		return _glyph[ch]
	var base = ch
	var extra: Array = []
	if ACC.has(ch):
		base = ACC[ch][0]
		extra = ACC[ch][1]
	var t: ImageTexture = null
	if GL.has(base):
		var img = Image.create_empty(5, 11, false, Image.FORMAT_RGBA8)  # rows -2..8 so accents fit
		var rows: PackedStringArray = GL[base].split(" ")
		for r in rows.size():
			for c in 5:
				if rows[r][c] == "#":
					img.set_pixel(c, r + 2, Color.WHITE)
		for j in range(0, extra.size(), 2):
			img.set_pixel(extra[j], extra[j + 1] + 2, Color.WHITE)
		t = ImageTexture.create_from_image(img)
	_glyph[ch] = t
	return t


## Upper-cases text and maps characters the font lacks.
static func norm(s: String) -> String:
	return s.to_upper().replace("Œ", "OE").replace("’", "'").replace("«", "\"").replace("»", "\"")


## The width of [param s] in pixels at scale [param sc].
static func tw(s: String, sc := 1) -> int:
	s = norm(s)
	return 0 if s.is_empty() else (s.length() * 6 - 1) * sc


static func _glyphs(ci: CanvasItem, s: String, x: int, y: int, col: Color, sc: int) -> void:
	for i in s.length():
		var t = _glyph_tex(s[i])
		if t != null:
			ci.draw_texture_rect(t, Rect2(x + i * 6 * sc, y - 2 * sc, 5 * sc, 11 * sc), false, col)


## Draws pixel text, with a dark drop shadow unless [param sh] is transparent.
static func text(ci: CanvasItem, s: String, x: float, y: float, sc := 1, col: Color = COL.ui, align := "left", sh: Color = OUT) -> void:
	s = norm(s)
	var w = tw(s, sc)
	var xi = roundi(x - w / 2.0) if align == "center" else (roundi(x - w) if align == "right" else roundi(x))
	var yi = roundi(y)
	if sh.a > 0.0:
		_glyphs(ci, s, xi, yi + 1, sh, sc)
		if sc > 1:
			_glyphs(ci, s, xi + 1, yi + 1, sh, sc)
	_glyphs(ci, s, xi, yi, col, sc)


## Splits [param s] into lines of at most [param max_chars].
static func wrap(s: String, max_chars: int) -> Array:
	var lines = []
	var cur = ""
	for w in norm(s).split(" "):
		var n = w if cur.is_empty() else cur + " " + w
		if n.length() > max_chars and not cur.is_empty():
			lines.append(cur)
			cur = w
		else:
			cur = n
	if not cur.is_empty():
		lines.append(cur)
	return lines


## A bordered panel.
static func panel(ci: CanvasItem, x: float, y: float, w: float, h: float, edge: Color = COL.edge) -> void:
	ci.draw_rect(Rect2(x - 1, y - 1, w + 2, h + 2), OUT)
	ci.draw_rect(Rect2(x, y, w, h), COL.panel)
	ci.draw_rect(Rect2(x, y, w, 1), edge)
	ci.draw_rect(Rect2(x, y + h - 1, w, 1), edge)
	ci.draw_rect(Rect2(x, y, 1, h), edge)
	ci.draw_rect(Rect2(x + w - 1, y, 1, h), edge)


## A dithered darkening: [param k] of 4 pixels per 2x2 cell (4 = solid).
static func shade(ci: CanvasItem, x: float, y: float, w: float, h: float, k := 2) -> void:
	var key = "dither%d" % k
	if not _tex.has(key):
		var img = Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
		for yy in 64:
			for xx in 64:
				var cell = (yy % 2) * 2 + (xx % 2)
				var on = k >= 4 or (k >= 1 and cell == 0) or (k >= 2 and cell == 3) or (k >= 3 and cell == 1)
				if on:
					img.set_pixel(xx, yy, Color("#050304"))
		_tex[key] = ImageTexture.create_from_image(img)
	ci.draw_texture_rect(_tex[key], Rect2(x, y, w, h), true)
