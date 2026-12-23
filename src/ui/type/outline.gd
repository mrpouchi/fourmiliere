extends RefCounted
## Cuts the letters: turns the compact drawing instructions of glyphs.gd into clean outlines.
##
## A shape is {"out": Array of outer contours, "in": Array of holes}, in units of 1/1000 em, y up,
## outer contours counter-clockwise, holes clockwise. Instructions run in order:
##   ["S", cap, cap, node, ...]     a stroke. node = [x, y, width], [x, y] = curve handle between nodes
##   ["I", x, y0, y1, width]        an upright stem whose left edge is x
##   ["O", x0, y0, x1, y1, side, top, bottom]  a bowl: outer box, then its thicknesses
##   ["E", x, y, rx, ry, tilt]      an egg, "-E" cuts one out
##   ["P", x, y, x, y, ...]         a polygon, "-P" cuts one out
##   ["=", glyph, dx, dy]           another glyph, moved
##   ["R", glyph, w, h]             another glyph, turned upside down in a w x h box
## Stroke caps: "b" square and hidden, "k" knife cut, "h" cut level, "v" cut upright, "o" round,
## "m" bitten like a pair of jaws. A number after the letter leans the cut, in degrees.

const FLARE := 0.19          # free ends of a stroke widen by this much, like the segments of an ant
const FLARE_LEN := 170.0
const BITE := 0.17           # depth of the jaw notch, as a share of the stroke width
const EGG := 0.13            # how much narrower the top of an egg is than its bottom
const SQUARE := 2.35         # exponent of the outer bowl: 2 is an ellipse, more is boxier
const SOFT_IN := 8.0         # radius that fills the inside of joints
const SOFT_OUT := 12.0       # radius that blunts the corners the knife leaves
const WEIGHT := 9.0          # added all around at the end: the chunkiness of the whole face


## The finished outline of a glyph: every instruction applied, then joints and corners softened.
static func draw(name: String, book: Dictionary) -> Dictionary:
	var s := _run(name, book, {"out": [], "in": []}, Transform2D.IDENTITY)
	return grow(grow(grow(s, SOFT_IN), -SOFT_IN - SOFT_OUT), SOFT_OUT + WEIGHT)


static func _run(name: String, book: Dictionary, s: Dictionary, xf: Transform2D) -> Dictionary:
	for op: Array in book[name]:
		match op[0]:
			"S":
				add(s, xf * _stroke(op[1], op[2], op.slice(3)))
			"I":
				var w: float = op[4]
				var x: float = op[1] + w * 0.5
				add(s, xf * _stroke("h", "h2", [[x, op[2], w], [x, op[3], w]]))
			"O":
				_bowl(s, op, xf)
			"E":
				add(s, xf * egg(Vector2(op[1], op[2]), Vector2(op[3], op[4]), op[5]))
			"-E":
				cut(s, xf * egg(Vector2(op[1], op[2]), Vector2(op[3], op[4]), op[5]))
			"P":
				add(s, xf * _poly(op))
			"-P":
				cut(s, xf * _poly(op))
			"=":
				_run(op[1], book, s, xf * Transform2D(0.0, Vector2(op[2], op[3])))
			"R":
				_run(op[1], book, s, xf * Transform2D(PI, Vector2(op[2], op[3])))
	return s


static func _poly(op: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in range(1, op.size(), 2):
		p.append(Vector2(op[i], op[i + 1]))
	return p


## A bowl is a squarish outside around an egg-shaped counter that leans back: the two never being
## parallel is what gives the round letters their hand-cut weight.
static func _bowl(s: Dictionary, op: Array, xf: Transform2D) -> void:
	var a := Vector2(op[1], op[2])
	var b := Vector2(op[3], op[4])
	var side: float = op[5]
	var mid := (a + b) * 0.5
	var r := (b - a) * 0.5
	var pts := PackedVector2Array()
	for i in 64:
		var c := cos(i * TAU / 64)
		var n := sin(i * TAU / 64)
		pts.append(mid + r * Vector2(signf(c) * pow(absf(c), 2.0 / SQUARE), signf(n) * pow(absf(n), 2.0 / SQUARE)))
	add(s, xf * pts)
	var low: float = a.y + op[7]
	var high: float = b.y - op[6]
	cut(s, xf * egg(Vector2(mid.x, (low + high) * 0.5), Vector2(r.x - side, (high - low) * 0.5), 9.0))


## An egg, narrow end up, leaning left by [param tilt] degrees.
static func egg(at: Vector2, r: Vector2, tilt: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	var turn := deg_to_rad(tilt)
	for i in 48:
		var a := i * TAU / 48
		var q := Vector2(cos(a) * (1.0 - EGG * sin(a)), sin(a))
		q = Vector2(signf(q.x) * pow(absf(q.x), 0.94), signf(q.y) * pow(absf(q.y), 0.94))
		p.append(at + (q * r).rotated(turn))
	return p


# ---- Strokes --------------------------------------------------------------------------------
static func _stroke(cap_a: String, cap_b: String, path: Array) -> PackedVector2Array:
	var at := PackedVector2Array()
	var dir := PackedVector2Array()
	var wide := PackedFloat32Array()
	_sample(path, at, dir, wide)
	var n := at.size()
	var run := PackedFloat32Array([0.0])
	for i in range(1, n):
		run.append(run[i - 1] + at[i].distance_to(at[i - 1]))
	var total := run[n - 1]
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in n:
		var w := wide[i] * (1.0 + _flare(cap_a, run[i]) + _flare(cap_b, total - run[i])) * 0.5
		var side := dir[i].orthogonal() * -w     # to the left of the direction of travel, y up
		_side(left, at[i] + side, dir[i])
		_side(right, at[i] - side, dir[i])
	var out := PackedVector2Array()
	_cap(out, right, left, -dir[0], cap_a, true)
	out.append_array(left.slice(1, left.size() - 1))
	_cap(out, left, right, dir[n - 1], cap_b, false)
	var back := right.slice(1, right.size() - 1)
	back.reverse()
	out.append_array(back)
	if _area(out) < 0.0:
		out.reverse()
	return out


## Adds a point to one side of a stroke unless the side runs backwards there (tight inner curves).
static func _side(line: PackedVector2Array, p: Vector2, dir: Vector2) -> void:
	if line.is_empty() or (p - line[-1]).dot(dir) > 0.05:
		line.append(p)


static func _flare(cap: String, away: float) -> float:
	if cap[0] in "bo" or away > FLARE_LEN:
		return 0.0
	var k := 1.0 - away / FLARE_LEN
	return FLARE * k * k


## Closes a stroke end between its last points on each side, walking from [param from] to [param to].
static func _cap(out: PackedVector2Array, from: PackedVector2Array, to: PackedVector2Array, dir: Vector2, cap: String, first: bool) -> void:
	var a := from[0] if first else from[-1]
	var b := to[0] if first else to[-1]
	var lean := deg_to_rad(float(cap.substr(1))) if cap.length() > 1 else 0.0
	var half := (b - a) * 0.5
	var mid := (a + b) * 0.5
	match cap[0]:
		"h", "v":  # slide both corners along the stroke until the cut is level (or upright)
			var line := (Vector2.RIGHT if cap[0] == "h" else Vector2.DOWN).rotated(lean)
			var t := half.dot(line.orthogonal()) / dir.dot(line.orthogonal())
			a = mid - half + dir * t
			b = mid + half - dir * t
		"k", "m":
			a -= dir * tan(lean) * half.length()
			b += dir * tan(lean) * half.length()
	if cap[0] == "o":
		for i in 13:
			var ang := PI * i / 12.0
			out.append(mid - half * cos(ang) + dir * half.length() * sin(ang))
		return
	out.append(a)
	if cap[0] == "m":
		for i in range(1, 8):
			var k := i / 8.0
			out.append(a.lerp(b, k) - dir * half.length() * 2.0 * BITE * 4.0 * k * (1.0 - k))
	out.append(b)


## Walks a path of nodes and handles; widths ease from node to node.
static func _sample(path: Array, at: PackedVector2Array, dir: PackedVector2Array, wide: PackedFloat32Array) -> void:
	var i := 0
	while i < path.size() - 1:
		var j := i + 1
		while path[j].size() == 2:
			j += 1
		var p0 := Vector2(path[i][0], path[i][1])
		var p3 := Vector2(path[j][0], path[j][1])
		var p1 := p0.lerp(p3, 1.0 / 3.0)
		var p2 := p0.lerp(p3, 2.0 / 3.0)
		if j == i + 2:
			var q := Vector2(path[i + 1][0], path[i + 1][1])
			p1 = p0.lerp(q, 2.0 / 3.0)
			p2 = p3.lerp(q, 2.0 / 3.0)
		elif j == i + 3:
			p1 = Vector2(path[i + 1][0], path[i + 1][1])
			p2 = Vector2(path[i + 2][0], path[i + 2][1])
		var steps := 14
		for k in range(0 if i == 0 else 1, steps + 1):
			var t := float(k) / steps
			at.append(p0.bezier_interpolate(p1, p2, p3, t))
			dir.append(p0.bezier_derivative(p1, p2, p3, t).normalized())
			wide.append(lerpf(path[i][2], path[j][2], smoothstep(0.0, 1.0, t)))
		i = j


# ---- Shapes ---------------------------------------------------------------------------------
static func _area(p: PackedVector2Array) -> float:
	var a := 0.0
	var q := p[p.size() - 1]
	for v in p:
		a += q.cross(v)
		q = v
	return a * 0.5


## Adds a counter-clockwise polygon to a shape. It must not float alone inside a hole.
static func add(s: Dictionary, poly: PackedVector2Array) -> void:
	var holes := []
	for h: PackedVector2Array in s["in"]:  # what the new part covers is no longer empty
		for q in Geometry2D.clip_polygons(_flip(h), poly):
			if _area(q) > 0.0:
				holes.append(_flip(q))
	var cur := poly
	var todo: Array = s.out
	var apart := []
	while not todo.is_empty():
		var o: PackedVector2Array = todo.pop_back()
		var solid := []
		var gaps := []
		for q in Geometry2D.merge_polygons(cur, o):
			if _area(q) > 0.0:
				solid.append(q)
			else:
				gaps.append(q)
		if solid.size() == 1:
			cur = solid[0]
			holes.append_array(gaps)
			todo.append_array(apart)  # the bigger piece may now reach what stood apart
			apart = []
		else:
			apart.append(o)
	apart.append(cur)
	s.out = apart
	s["in"] = holes


## Removes a counter-clockwise polygon from a shape.
static func cut(s: Dictionary, poly: PackedVector2Array) -> void:
	var tools: Array = [poly]
	for h: PackedVector2Array in s["in"]:
		tools.append(_flip(h))
	var outs: Array = s.out
	var holes := []
	for tool: PackedVector2Array in tools:
		var next := []
		for o: PackedVector2Array in outs:
			for q in Geometry2D.clip_polygons(o, tool):
				if _area(q) > 0.0:
					next.append(q)
				else:
					holes.append(q)
		outs = next
	s.out = outs
	s["in"] = _merge_holes(holes)


## Overlapping holes become one.
static func _merge_holes(holes: Array) -> Array:
	var s := {"out": [], "in": []}
	for h: PackedVector2Array in holes:
		add(s, _flip(h))
	return s.out.map(_flip)


## The shape grown (or shrunk) by [param d] with round corners.
static func grow(s: Dictionary, d: float) -> Dictionary:
	var r := {"out": [], "in": []}
	for o: PackedVector2Array in s.out:
		for q in Geometry2D.offset_polygon(o, d, Geometry2D.JOIN_ROUND):
			add(r, q)
	for h: PackedVector2Array in s["in"]:
		for q in Geometry2D.offset_polygon(_flip(h), -d, Geometry2D.JOIN_ROUND):
			cut(r, q)
	return r


## The same shape through a transform that does not mirror.
static func moved(s: Dictionary, xf: Transform2D) -> Dictionary:
	return {"out": s.out.map(func(p: PackedVector2Array) -> PackedVector2Array: return xf * p),
		"in": s["in"].map(func(p: PackedVector2Array) -> PackedVector2Array: return xf * p)}


## Bounding box of a shape.
static func bounds(s: Dictionary) -> Rect2:
	var r := Rect2()
	var first := true
	for o: PackedVector2Array in s.out:
		for p in o:
			if first:
				r = Rect2(p, Vector2.ZERO)
				first = false
			else:
				r = r.expand(p)
	return r


static func _flip(p: PackedVector2Array) -> PackedVector2Array:
	var q := p.duplicate()
	q.reverse()
	return q
