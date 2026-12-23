extends RefCounted
## Cuts flat shapes with a soft edge into one small mesh for the screen. Polygons drawn by Godot
## have hard, jagged edges; here each shape carries a thin border that fades out, so the interface
## is smooth at any size without asking for multisampling.
##
## Usage: var c := Carve.new(); c.poly(points, colour); c.line(points, widths, colour); c.commit()

const SOFT := 0.45     # half the width of the fading border, in screen units

var _v := PackedVector3Array()
var _c := PackedColorArray()
var _i := PackedInt32Array()


## A filled outline, convex or not.
func poly(points: PackedVector2Array, col: Color) -> void:
	var n := points.size()
	if n < 3:
		return
	var p := points
	if not Geometry2D.is_polygon_clockwise(p):
		p = points.duplicate()
		p.reverse()
	var tris := Geometry2D.triangulate_polygon(p)
	var base := _v.size()
	var clear := Color(col, 0.0)
	for i in n:
		var out := _corner(p[(i + n - 1) % n], p[i], p[(i + 1) % n]) * SOFT
		_put(p[i] - out, col)
		_put(p[i] + out, clear)
	for t in tris:
		_i.append(base + t * 2)
	for i in n:
		var j := (i + 1) % n
		_quad(base + i * 2, base + i * 2 + 1, base + j * 2, base + j * 2 + 1)


## Direction in which a corner moves when the outline grows by one unit.
static func _corner(before: Vector2, at: Vector2, after: Vector2) -> Vector2:
	var a := (at - before).normalized().orthogonal()
	var b := (after - at).normalized().orthogonal()
	var m := a + b
	if m.length_squared() < 0.01:
		return a
	m = m.normalized()
	return m / maxf(0.5, m.dot(a))


## A stroke along [param points]. [param widths] is one width, or one per point.
func line(points: PackedVector2Array, widths: Variant, col: Color, closed := false) -> void:
	var n := points.size()
	if n < 2:
		return
	var base := _v.size()
	var clear := Color(col, 0.0)
	for i in n:
		var before := points[(i + n - 1) % n] if closed or i > 0 else points[0] * 2.0 - points[1]
		var after := points[(i + 1) % n] if closed or i < n - 1 else points[n - 1] * 2.0 - points[n - 2]
		var side := _corner(before, points[i], after)
		var w: float = (widths[i] if widths is PackedFloat32Array else widths) * 0.5
		var core := side * maxf(0.0, w - SOFT)
		var rim := side * (w + SOFT)
		_put(points[i] - rim, clear)
		_put(points[i] - core, col)
		_put(points[i] + core, col)
		_put(points[i] + rim, clear)
	for i in (n if closed else n - 1):
		var a := base + i * 4
		var b := base + (i + 1) % n * 4
		for k in 3:
			_quad(a + k, a + k + 1, b + k, b + k + 1)


## A stroke that is thickest in the middle and vanishes at both ends, like a cut of the blade.
func nick(from: Vector2, to: Vector2, width: float, col: Color, bend := 0.0) -> void:
	var pts := PackedVector2Array()
	var wid := PackedFloat32Array()
	var side := (to - from).orthogonal().normalized() * bend
	for i in 9:
		var k := i / 8.0
		pts.append(from.lerp(to, k) + side * sin(k * PI))
		wid.append(width * sin(clampf(k, 0.04, 0.96) * PI))
	line(pts, wid, col)


## An oval.
func oval(at: Vector2, radius: Vector2, col: Color, turn := 0.0) -> void:
	poly(oval_points(at, radius, turn), col)


static func oval_points(at: Vector2, radius: Vector2, turn := 0.0) -> PackedVector2Array:
	var n := clampi(int(maxf(radius.x, radius.y) * 1.6), 10, 40)
	var pts := PackedVector2Array()
	for i in n:
		pts.append(at + (Vector2.from_angle(i * TAU / n) * radius).rotated(turn))
	return pts


func _put(p: Vector2, col: Color) -> void:
	_v.append(Vector3(p.x, p.y, 0.0))
	_c.append(col)


func _quad(a: int, b: int, c: int, d: int) -> void:
	_i.append_array([a, b, c, b, d, c])


## The finished mesh; null when nothing was drawn.
func commit() -> ArrayMesh:
	if _i.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_COLOR] = _c
	arrays[Mesh.ARRAY_INDEX] = _i
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


## Draws the shapes at once, for those that change at every frame.
func spill(ci: CanvasItem) -> void:
	if _i.is_empty():
		return
	var flat := PackedVector2Array()
	flat.resize(_v.size())
	for i in _v.size():
		flat[i] = Vector2(_v[i].x, _v[i].y)
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), _i, flat, _c)
