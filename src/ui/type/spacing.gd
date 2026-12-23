extends RefCounted
## Sets the letters side by side: bearings by the shape of each side, then kerning measured on the
## outlines themselves, so an "L'" or a "To" closes up as much as it looks open, and no more.

const Outline := preload("res://src/ui/type/outline.gd")
const Glyphs := preload("res://src/ui/type/glyphs.gd")

const ROW := 40.0            # height of one measuring slice
const LOW := -200.0
const ROWS := 28
const FAR := 190.0           # a gap deeper than this reads as open air, no matter how deep
const EVEN := 132.0          # mean gap between two straight stems: the rhythm of the text
const PULL := 0.62           # how much of the difference is corrected
const CLOSE := 52.0          # no pair ever comes closer than this
const LIMIT := 130.0


## A character drawn, accented and placed on its advance: {"code", "advance", "shape"}.
static func glyph(c: String) -> Dictionary:
	var g := {}
	if Glyphs.COMPOSED.has(c):
		var recipe: Array = Glyphs.COMPOSED[c]
		var shape := Outline.draw(recipe[0], Glyphs.BOOK)
		var x: float = recipe[2] - Outline.bounds(shape).position.x
		g = place(c, shape, recipe[0] if recipe[0] != "ı" else "i")
		_set_accent(g, recipe[1], x + Outline.bounds(g.shape).position.x, c != c.to_lower())
	else:
		g = place(c, Outline.draw(c, Glyphs.BOOK))
	g["code"] = c.unicode_at(0)
	return g


## Adds the accent after spacing, so an accented letter sits exactly like its plain sister.
static func _set_accent(g: Dictionary, accent: String, x: float, capital: bool) -> void:
	var y := 0.0
	var press := 1.0
	if accent != "_cedilla":
		y = Glyphs.ACCENT_HIGH if capital else Glyphs.ACCENT_LOW
		press = Glyphs.ACCENT_PRESS if capital else 1.0
	var mark := Outline.moved(Outline.draw(accent, Glyphs.BOOK), Transform2D(Vector2(1, 0), Vector2(0, press), Vector2(x, y)))
	for o: PackedVector2Array in mark.out:
		Outline.add(g.shape, o)


## Places [param shape] on its advance: {"advance", "shape"}.
static func place(name: String, shape: Dictionary, base := "") -> Dictionary:
	var key := base if base != "" else name
	var box := Outline.bounds(shape)
	if key in Glyphs.FIGURES:
		return {"advance": Glyphs.FIGURE_WIDTH, "shape": Outline.moved(shape, Transform2D(0.0, Vector2((Glyphs.FIGURE_WIDTH - box.size.x) * 0.5 - box.position.x, 0)))}
	var sides: String = Glyphs.SIDES.get(key, "ss")
	var big := 1.14 if key != key.to_lower() else 1.0
	var left: float = Glyphs.BEARING[sides[0]] * big
	var right: float = Glyphs.BEARING[sides[1]] * big
	return {"advance": left + box.size.x + right, "shape": Outline.moved(shape, Transform2D(0.0, Vector2(left - box.position.x, 0)))}


## Free space on each side of a placed glyph, slice by slice: [left, right], [constant FAR] where empty.
static func profile(g: Dictionary) -> Array:
	var left := PackedFloat32Array()
	var right := PackedFloat32Array()
	left.resize(ROWS)
	right.resize(ROWS)
	left.fill(INF)
	right.fill(INF)
	for c: PackedVector2Array in g.shape.out:
		var q := c[c.size() - 1]
		for p in c:
			var from := clampi(floori((minf(p.y, q.y) - LOW) / ROW), 0, ROWS - 1)
			var to := clampi(floori((maxf(p.y, q.y) - LOW) / ROW), 0, ROWS - 1)
			for r in range(from, to + 1):
				left[r] = minf(left[r], minf(p.x, q.x))
				right[r] = minf(right[r], g.advance - maxf(p.x, q.x))
			q = p
	return [left, right]


## Kerning of glyph pair (a, b) in 1/1000 em; 0 when they already sit well.
static func pair(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	var sum := 0.0
	var n := 0
	var tight := INF
	for r in ROWS:
		var x := a[r]
		var y := b[r]
		if x == INF and y == INF:
			continue
		if r > 0:  # neighbours one slice up or down can touch too
			tight = minf(tight, minf(x + b[r - 1], y + a[r - 1]))
		tight = minf(tight, x + y)
		if r >= 4:
			sum += minf(x + y, FAR)
			n += 1
	if n == 0 or tight == INF:
		tight = 60.0 + CLOSE
	var k := clampf((EVEN - sum / maxf(1.0, n)) * PULL, -LIMIT, 20.0)
	k = maxf(k, CLOSE - tight)
	return k if absf(k) > 5.0 else 0.0
