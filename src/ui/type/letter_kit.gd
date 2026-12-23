extends "res://src/kit/mesh_kit.gd"
## A MeshKit that also turns flat outlines (outline.gd) into solid letters with a rounded front edge.
## Outlines are in 1/1000 em; [constant UNIT] is the size of 1 em in the mesh.

const Outline := preload("res://src/ui/type/outline.gd")
const TrueType := preload("res://src/ui/type/truetype.gd")

const UNIT := 1.0
const STEP := 24.0                         # longest side along a contour
const GRAIN := 0.0004                      # the paint texture is stretched into slow clouds, as in amber
const ARC := [0.0, 42.0, 90.0]           # the rounded edge, in degrees from the flank to the face


## Adds a solid letter. [param front] and [param back] are z in 1/1000 em, [param round_] the radius of
## the edge, [param swell] how much the face shades as if it bulged, [param sheen] gloss and glow. [param col](p, n, k) -> Color gets
## the point in 1/1000 em (z included), its normal and k: 1 on the face, 0 at the edge, below 0 down the flank.
func letter(shape: Dictionary, front: float, back: float, round_: float, swell: float, sheen: Vector2, col: Callable) -> void:
	var mid := Outline.bounds(shape).get_center()
	var half := Outline.bounds(shape).size * 0.5
	var pts := PackedVector2Array()
	var base := mark()
	for a: float in ARC:
		var t := deg_to_rad(a)
		var ring := shape if a == 0.0 else Outline.grow(shape, -round_ * (1.0 - cos(t)))
		for c: PackedVector2Array in ring.out + ring["in"]:
			var line := _dense(c)
			for i in line.size():
				var p := line[i]
				var n2 := _outward(line, i)
				var bulge := (p - mid) / half * swell * sin(t)
				var n := Vector3(n2.x * cos(t) + bulge.x, n2.y * cos(t) + bulge.y, sin(t)).normalized()
				pts.append(p)
				_put(Vector3(p.x, p.y, front - round_ * (1.0 - sin(t))), n, col, sin(t), sheen)
	var tri := Geometry2D.triangulate_delaunay(pts)
	for t in range(0, tri.size(), 3):
		var a := pts[tri[t]]
		var b := pts[tri[t + 1]]
		var c := pts[tri[t + 2]]
		if not _inside(shape, (a + b + c) / 3.0):
			continue
		var turned := (b - a).cross(c - a) > 0.0
		_i.append_array([base + tri[t], base + tri[t + (2 if turned else 1)], base + tri[t + (1 if turned else 2)]])
	for c: PackedVector2Array in shape.out + shape["in"]:
		_flank(_dense(c), front - round_, back, col, sheen)


## The side of the letter, from just under the rounded edge to the back.
func _flank(line: PackedVector2Array, front: float, back: float, col: Callable, sheen: Vector2) -> void:
	var n := line.size()
	var base := mark()
	for r in 4:
		var k := r / 3.0
		for i in n + 1:
			var p := line[i % n]
			var n2 := _outward(line, i % n)
			_put(Vector3(p.x, p.y, lerpf(front, back, k)), Vector3(n2.x, n2.y, 0.0), col, -k, sheen)
	for r in 3:
		for i in n:
			var a := base + r * (n + 1) + i
			_i.append_array([a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1])


func _put(p: Vector3, n: Vector3, col: Callable, k: float, sheen: Vector2) -> void:
	var xf: Transform3D = _xf[-1]
	_v.append(xf * (p * 0.001 * UNIT))
	_n.append((xf.basis * n).normalized())
	_c.append(col.call(p, n, k))
	_uv.append(Vector2(p.x, p.y) * GRAIN)
	_uv2.append(sheen)


## Splits long sides so shading and colour have points to live on.
static func _dense(c: PackedVector2Array) -> PackedVector2Array:
	var q := TrueType.thin(c)
	var out := PackedVector2Array()
	var n := q.size()
	for i in n:
		var a := q[i]
		var b := q[(i + 1) % n]
		var parts := ceili(a.distance_to(b) / STEP)
		for k in parts:
			out.append(a.lerp(b, float(k) / parts))
	return out


## Away from the ink: outer contours run counter-clockwise and holes clockwise, so one rule fits both.
static func _outward(line: PackedVector2Array, i: int) -> Vector2:
	var n := line.size()
	var along := line[(i + 1) % n] - line[(i + n - 1) % n]
	return Vector2(along.y, -along.x).normalized()


static func _inside(shape: Dictionary, p: Vector2) -> bool:
	for h: PackedVector2Array in shape["in"]:
		if Geometry2D.is_point_in_polygon(p, h):
			return false
	for o: PackedVector2Array in shape.out:
		if Geometry2D.is_point_in_polygon(p, o):
			return true
	return false
