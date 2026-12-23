extends RefCounted
## Builds every mesh of the game from code. No imported geometry anywhere.
##
## One MeshKit collects parts into a single surface; [method commit] returns the ArrayMesh.
## Conventions for every model: +Y up, -Z forward, +X right, 1 unit = 1 room tile, feet at y = 0.
##
## Every part takes an options dictionary (all optional):
##   col    Color, or Array of Colors spread along the part (v = 0..1), or Callable(u, v, p) -> Color
##   gloss  0..1  strength of the reflective sheen (shell, acid, metal)
##   glow   0..1  how much the vertex ignores the lighting (1 = fully self-lit)
##   seg    segments around; ring: segments along
##   facet  true = hard flat facets instead of smooth shading
##   deform Callable(p: Vector3, u, v) -> Vector3, applied before normals are computed
##   uv     Vector2 texture repeat (default 1, 1)
##   planar true = texture projected from above / the sides (rocks, terrain), uv is then repeats per unit
## Example:
##   var k := MeshKit.new()
##   k.blob(Vector3(0, 0.3, 0), Vector3(0.2, 0.15, 0.3), {"col": [Pal.JADE, Pal.JADE_DARK], "gloss": 0.6})
##   mesh_instance.mesh = k.commit()

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()  # x = gloss, y = glow
var _i := PackedInt32Array()
var _xf: Array[Transform3D] = [Transform3D.IDENTITY]


## Pushes a transform: every part added until [method pop] is placed relative to it.
func push(xf: Transform3D) -> void:
	_xf.append(_xf[-1] * xf)


## Shorthand for [method push] with a position, Euler angles (radians) and scale.
func push_at(pos: Vector3, rot := Vector3.ZERO, scl := Vector3.ONE) -> void:
	push(Transform3D(Basis.from_euler(rot).scaled_local(scl), pos))


func pop() -> void:
	_xf.pop_back()


## Number of vertices so far; pass it to [method paint] or [method warp] to edit only later parts.
func mark() -> int:
	return _v.size()


## The core primitive: a grid of (ring + 1) x (seg + 1) points given by [param f](u, v) -> Vector3,
## u around (0..1), v along (0..1). [param wrap_u] closes the seam so shading stays smooth.
func surface(f: Callable, seg: int, ring: int, o := {}, wrap_u := true) -> void:
	var xf: Transform3D = _xf[-1]
	var deform: Callable = o.get("deform", Callable())
	var col = o.get("col", Color.WHITE)
	var rep: Vector2 = o.get("uv", Vector2.ONE)
	var uv2 := Vector2(o.get("gloss", 0.0), o.get("glow", 0.0))
	var planar: bool = o.get("planar", false)
	var w := seg + 1
	var pts := PackedVector3Array()
	pts.resize(w * (ring + 1))
	for r in ring + 1:
		var v := float(r) / ring
		for s in w:
			var u := float(s % seg if wrap_u else s) / seg
			var p: Vector3 = f.call(u, v)
			if deform.is_valid():
				p = deform.call(p, u, v)
			pts[r * w + s] = p
	var tris := PackedInt32Array()
	for r in ring:
		for s in seg:
			var a := r * w + s
			var b := a + 1
			var c := a + w
			var d := c + 1
			tris.append_array([a, b, c, b, d, c])
	var cols := PackedColorArray()
	cols.resize(pts.size())
	for r in ring + 1:
		for s in w:
			cols[r * w + s] = _pick(col, float(s) / seg, float(r) / ring, pts[r * w + s])
	if o.get("facet", false):
		_emit_facets(pts, tris, cols, uv2, w, seg, ring, rep, xf)
		return
	var nrm := PackedVector3Array()
	nrm.resize(pts.size())
	for t in range(0, tris.size(), 3):
		var a := tris[t]
		var b := tris[t + 1]
		var c := tris[t + 2]
		var fn := (pts[c] - pts[a]).cross(pts[b] - pts[a])
		nrm[a] += fn
		nrm[b] += fn
		nrm[c] += fn
	if wrap_u:
		for r in ring + 1:
			var m := nrm[r * w] + nrm[r * w + seg]
			nrm[r * w] = m
			nrm[r * w + seg] = m
	for r in [0, ring]:  # a collapsed row (pole) shares one normal
		if pts[r * w].distance_squared_to(pts[r * w + seg / 2]) < 1e-9:
			var m := Vector3.ZERO
			for s in w:
				m += nrm[r * w + s]
			for s in w:
				nrm[r * w + s] = m
	var base := _v.size()
	var nb := xf.basis.inverse().transposed()
	var flip := xf.basis.determinant() < 0.0
	for r in ring + 1:
		for s in w:
			var k := r * w + s
			_v.append(xf * pts[k])
			_n.append((nb * nrm[k]).normalized())
			_c.append(cols[k])
			_uv.append(Vector2(float(s) / seg, float(r) / ring) * rep if not planar else _planar(pts[k], nrm[k], rep))
			_uv2.append(uv2)
	for t in range(0, tris.size(), 3):
		_i.append(base + tris[t])
		_i.append(base + tris[t + (2 if flip else 1)])
		_i.append(base + tris[t + (1 if flip else 2)])


func _emit_facets(pts: PackedVector3Array, tris: PackedInt32Array, cols: PackedColorArray, uv2: Vector2, w: int, seg: int, ring: int, rep: Vector2, xf: Transform3D) -> void:
	for t in range(0, tris.size(), 3):
		var q: Array[Vector3] = [xf * pts[tris[t]], xf * pts[tris[t + 1]], xf * pts[tris[t + 2]]]
		var n := (q[2] - q[0]).cross(q[1] - q[0])
		if n.length_squared() < 1e-14:
			continue
		if xf.basis.determinant() < 0.0:
			n = -n
		var c := (cols[tris[t]] + cols[tris[t + 1]] + cols[tris[t + 2]]) / 3.0
		var base := _v.size()
		for k in 3:
			var id := tris[t + k]
			_v.append(q[k])
			_n.append(n.normalized())
			_c.append(c)
			@warning_ignore("integer_division")
			_uv.append(Vector2(float(id % w) / seg, float(id / w) / ring) * rep)
			_uv2.append(uv2)
		if xf.basis.determinant() < 0.0:
			_i.append_array([base, base + 2, base + 1])
		else:
			_i.append_array([base, base + 1, base + 2])


static func _planar(p: Vector3, n: Vector3, rep: Vector2) -> Vector2:
	var a := n.abs()
	if a.y >= maxf(a.x, a.z) * 0.8:
		return Vector2(p.x, p.z) * rep
	return (Vector2(p.x, -p.y) if a.z > a.x else Vector2(p.z, -p.y)) * rep


static func _pick(col, u: float, v: float, p: Vector3) -> Color:
	if col is Color:
		return col
	if col is Array:
		var f: float = v * (col.size() - 1)
		var i := mini(int(f), col.size() - 2)
		return (col[i] as Color).lerp(col[i + 1], f - i)
	return col.call(u, v, p)


# ---- Parts ---------------------------------------------------------------------------------
## An ellipsoid. v runs from the back (+Z) to the front (-Z), so a colour array shades tail to head.
func blob(center: Vector3, radii: Vector3, o := {}) -> void:
	surface(func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var b := v * PI
		return center + Vector3(-sin(a) * sin(b) * radii.x, cos(a) * sin(b) * radii.y, cos(b) * radii.z),
		o.get("seg", 12), o.get("ring", 8), o)


## A solid of revolution around +Y: [param profile] lists (radius, height) from bottom to top.
func lathe(profile: Array, o := {}) -> void:
	var n := profile.size() - 1
	var fine: int = o.get("ring", n)
	surface(func(u: float, v: float) -> Vector3:
		var f := v * n
		var i := mini(int(f), n - 1)
		var q: Vector2
		if fine == n:
			q = (profile[i] as Vector2).lerp(profile[i + 1], f - i)
		else:
			q = (profile[i] as Vector2).cubic_interpolate(profile[i + 1], profile[maxi(i - 1, 0)], profile[mini(i + 2, n)], f - i)
		return Vector3(-sin(u * TAU) * q.x, q.y, cos(u * TAU) * q.x),
		o.get("seg", 12), fine, o)


## A tube through [param path]; [param radii] is one radius per point (or a single float).
## Option smooth (default true) runs a curve through the points; flat squashes the section (0..1);
## up is the reference direction for the section. Ends are closed.
func tube(path: Array, radii, o := {}) -> void:
	var n := path.size() - 1
	var ring: int = o.get("ring", n * (3 if o.get("smooth", true) and n > 1 else 1))
	var smooth: bool = o.get("smooth", true) and n > 1
	var flat: float = o.get("flat", 1.0)
	var pos := func(v: float) -> Vector3:
		var f := clampf(v, 0.0, 1.0) * n
		var i := mini(int(f), n - 1)
		if smooth:
			return (path[i] as Vector3).cubic_interpolate(path[i + 1], path[maxi(i - 1, 0)], path[mini(i + 2, n)], f - i)
		return (path[i] as Vector3).lerp(path[i + 1], f - i)
	var rad := func(v: float) -> float:
		if radii is float or radii is int:
			return float(radii)
		var f: float = clampf(v, 0.0, 1.0) * (radii.size() - 1)
		var i := mini(int(f), radii.size() - 2)
		return lerpf(radii[i], radii[i + 1], f - i)
	# parallel-transported frames keep the tube from twisting
	var cs: Array[Vector3] = []
	var xs: Array[Vector3] = []
	var ys: Array[Vector3] = []
	var ref: Vector3 = o.get("up", Vector3.UP)
	for r in ring + 1:
		var v := float(r) / ring
		var t: Vector3 = (pos.call(v + 0.01) - pos.call(v - 0.01)).normalized()
		if r == 0 and absf(t.dot(ref)) > 0.95:
			ref = Vector3.FORWARD if absf(t.dot(Vector3.FORWARD)) < 0.95 else Vector3.RIGHT
		var x := t.cross(ref).normalized()
		if x.length_squared() < 0.5:
			x = xs[-1]
		ref = x.cross(t).normalized()
		cs.append(pos.call(v))
		xs.append(x)
		ys.append(ref)
	var last := ring + 2  # one extra collapsed row at each end closes the tube
	surface(func(u: float, v: float) -> Vector3:
		var r := int(round(v * last))
		var i := clampi(r - 1, 0, ring)
		var rr: float = 0.0 if r == 0 or r == last else rad.call(float(i) / ring)
		return cs[i] + (ys[i] * cos(u * TAU) * flat - xs[i] * sin(u * TAU)) * rr,
		o.get("seg", 6), last, o)


## A box with bevelled edges, centred on [param center].
func box(center: Vector3, size: Vector3, o := {}) -> void:
	var b: float = minf(o.get("bevel", 0.0), minf(size.x, minf(size.y, size.z)) * 0.49)
	var h := size * 0.5
	var prof := [Vector2(0, -h.y), Vector2(1, -h.y), Vector2(2, -h.y + b), Vector2(2, h.y - b), Vector2(1, h.y), Vector2(0, h.y)]
	var corners := [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
	var oo := o.duplicate()
	oo["facet"] = true
	surface(func(u: float, v: float) -> Vector3:
		var row: Vector2 = prof[int(round(v * 5))]
		var c: Vector2 = corners[int(round(u * 8)) / 2 % 4]
		var second := int(round(u * 8)) % 2 == 1
		if row.x == 0.0:
			return center + Vector3(0, row.y, 0)
		var inset := b if row.x == 1.0 else 0.0
		var x := c.x * (h.x - inset)
		var z := c.y * (h.z - inset)
		if row.x == 2.0 and b > 0.0:  # cut the vertical edges
			var flipc := (int(round(u * 8)) / 2) % 2 == 1
			if second != flipc:
				x -= c.x * b
			else:
				z -= c.y * b
		return center + Vector3(x, row.y, z),
		8, 5, oo)


## A flat polygon (points in the XY plane, counter-clockwise) extruded along Z, centred, bevelled.
## Good for leaves, plates, keys, letters. Convex or concave.
func slab(poly: PackedVector2Array, depth: float, o := {}) -> void:
	var bev: float = o.get("bevel", 0.0)
	if Geometry2D.is_polygon_clockwise(poly):
		poly = poly.duplicate()
		poly.reverse()
	var n := poly.size()
	var rows: Array = []
	var inner := PackedVector2Array()
	for i in n:
		var e1 := (poly[i] - poly[(i + n - 1) % n]).normalized()
		var e2 := (poly[(i + 1) % n] - poly[i]).normalized()
		var nr := (Vector2(-e1.y, e1.x) + Vector2(-e2.y, e2.x)).normalized()
		inner.append(poly[i] + nr * bev)
	var d := depth * 0.5
	rows = [[inner, d], [poly, d - bev], [poly, -d + bev], [inner, -d]]
	var oo := o.duplicate()
	oo["facet"] = o.get("facet", true)
	surface(func(u: float, v: float) -> Vector3:
		var row: Array = rows[int(round(v * 3))]
		var q: Vector2 = row[0][int(round(u * n)) % n]
		return Vector3(q.x, q.y, row[1]), n, 3, oo)
	var tri := Geometry2D.triangulate_polygon(inner)
	var xf: Transform3D = _xf[-1]
	var col = o.get("col", Color.WHITE)
	var uv2 := Vector2(o.get("gloss", 0.0), o.get("glow", 0.0))
	var flip := xf.basis.determinant() < 0.0
	for side in [1.0, -1.0]:
		var base := _v.size()
		for q in inner:
			var p := Vector3(q.x, q.y, d * side)
			_v.append(xf * p)
			_n.append((xf.basis * Vector3(0, 0, side)).normalized())
			_c.append(_pick(col, 0.5, 0.0 if side > 0 else 1.0, p))
			_uv.append(q)
			_uv2.append(uv2)
		for t in range(0, tri.size(), 3):
			var a := tri[t]
			var b := tri[t + 1]
			var c := tri[t + 2]
			if (inner[b] - inner[a]).cross(inner[c] - inner[a]) > 0.0:
				var tmp := b
				b = c
				c = tmp
			if (side < 0.0) != flip:
				var tmp := b
				b = c
				c = tmp
			_i.append_array([base + a, base + b, base + c])


## One two-sided-looking quad strip through pairs of points [[left, right], ...] (ribbons, grass).
func strip(pairs: Array, o := {}) -> void:
	var n := pairs.size() - 1
	surface(func(u: float, v: float) -> Vector3:
		var f := v * n
		var i := mini(int(f), n - 1)
		var a: Vector3 = (pairs[i][0] as Vector3).lerp(pairs[i + 1][0], f - i)
		var b: Vector3 = (pairs[i][1] as Vector3).lerp(pairs[i + 1][1], f - i)
		return a.lerp(b, u), o.get("seg", 1), o.get("ring", n), o, false)


# ---- Edits ----------------------------------------------------------------------------------
## Recolours vertices added since [param from]: [param f](position, normal, colour) -> Color.
func paint(f: Callable, from := 0) -> void:
	for k in range(from, _v.size()):
		_c[k] = f.call(_v[k], _n[k], _c[k])


## Darkens vertices near the ground and facing down: the cheap baked occlusion every model gets.
func ground_ao(height := 0.25, amount := 0.45, from := 0) -> void:
	paint(func(p: Vector3, n: Vector3, c: Color) -> Color:
		var k := 1.0 - amount * (1.0 - smoothstep(0.0, height, p.y)) * 0.6 - amount * 0.5 * maxf(0.0, -n.y)
		return Color(c.r * k, c.g * k, c.b * k, c.a), from)


## Mirrors everything added since [param from] across the X = 0 plane.
func mirror_x(from: int, first_index := -1) -> void:
	var nv := _v.size()
	var base := nv - from
	for k in range(from, nv):
		_v.append(_v[k] * Vector3(-1, 1, 1))
		_n.append(_n[k] * Vector3(-1, 1, 1))
		_c.append(_c[k])
		_uv.append(_uv[k])
		_uv2.append(_uv2[k])
	var start := first_index
	if start < 0:
		start = 0
	var ni := _i.size()
	for t in range(start, ni, 3):
		if _i[t] >= from:
			_i.append_array([_i[t] + base, _i[t + 2] + base, _i[t + 1] + base])


func triangle_count() -> int:
	@warning_ignore("integer_division")
	return _i.size() / 3


## The finished mesh (one surface, no material: views assign one from Mats).
func commit() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if _v.is_empty():
		return mesh
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_TEX_UV2] = _uv2
	a[Mesh.ARRAY_INDEX] = _i
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return mesh
