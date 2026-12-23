extends RefCounted
## The signs carved in the interface, drawn in a square of side 1 around the origin.
## [method cut] adds one to a mesh; a positive [param fat] draws it thicker, for its outline.

const Carve := preload("res://src/ui/carve.gd")

## Strokes: [points..., width]. Fills are in FILLS.
const STROKES := {
	&"waves": [[Vector2(-0.34, -0.4), Vector2(-0.34, 0.4), 0.17], [Vector2(0.0, -0.4), Vector2(0.0, 0.4), 0.17], [Vector2(0.34, -0.4), Vector2(0.34, 0.4), 0.17]],
	&"crack": [[Vector2(0.14, -0.5), Vector2(-0.16, -0.14), Vector2(0.18, 0.06), Vector2(-0.12, 0.5), 0.2]],
	&"veins": [[Vector2(-1.0, 0.04), Vector2(-0.3, -0.14), Vector2(0.4, -0.32), Vector2(1.0, -0.36), 0.06], [Vector2(-0.3, -0.12), Vector2(0.2, -0.08), Vector2(0.75, -0.1), 0.06], [Vector2(-0.7, 0.29), Vector2(-0.1, 0.4), Vector2(0.45, 0.4), 0.05]],
	&"thorn": [[Vector2(-0.38, -0.38), Vector2(0.38, 0.38), 0.18], [Vector2(0.38, -0.38), Vector2(-0.38, 0.38), 0.18]],
	&"left": [[Vector2(0.2, -0.46), Vector2(-0.2, 0.0), Vector2(0.2, 0.46), 0.2]],
	&"right": [[Vector2(-0.2, -0.46), Vector2(0.2, 0.0), Vector2(-0.2, 0.46), 0.2]],
	&"plus": [[Vector2(-0.4, 0.0), Vector2(0.4, 0.0), 0.2], [Vector2(0.0, -0.4), Vector2(0.0, 0.4), 0.2]],
	&"minus": [[Vector2(-0.4, 0.0), Vector2(0.4, 0.0), 0.2]],
	&"pause": [[Vector2(-0.2, -0.4), Vector2(-0.2, 0.4), 0.22], [Vector2(0.2, -0.4), Vector2(0.2, 0.4), 0.22]],
	&"sound": [[Vector2(0.18, -0.22), Vector2(0.27, 0.0), Vector2(0.18, 0.22), 0.09], [Vector2(0.34, -0.38), Vector2(0.48, 0.0), Vector2(0.34, 0.38), 0.09]],
	&"mute": [[Vector2(0.18, -0.18), Vector2(0.48, 0.18), 0.1], [Vector2(0.48, -0.18), Vector2(0.18, 0.18), 0.1]],
}
const FANG := [Vector2(0.06, 0.5), Vector2(0.36, 0.42), Vector2(0.54, 0.12), Vector2(0.48, -0.24), Vector2(0.08, -0.54), Vector2(0.26, -0.18), Vector2(0.27, 0.04), Vector2(0.18, 0.18)]
const HORN := [Vector2(-0.46, -0.16), Vector2(-0.24, -0.16), Vector2(0.06, -0.42), Vector2(0.06, 0.42), Vector2(-0.24, 0.16), Vector2(-0.46, 0.16)]


static func cut(c: Carve, name: StringName, size: float, col: Color, fat: float) -> void:
	for s: Array in STROKES.get(name, []):
		var pts := PackedVector2Array()
		for i in s.size() - 1:
			pts.append(s[i] * size)
		if fat > 0.0:
			pts[0] += (pts[0] - pts[1]).normalized() * fat * 0.5
			pts[-1] += (pts[-1] - pts[-2]).normalized() * fat * 0.5
		c.line(pts, s[-1] * size + fat, col)
	match name:
		&"sound", &"mute":
			_fill(c, PackedVector2Array(HORN), size, col, fat)
		&"jaws":
			for side in [-1.0, 1.0]:
				_fill(c, Transform2D(Vector2(side, 0), Vector2(0, 1), Vector2.ZERO) * PackedVector2Array(FANG), size, col, fat)
		&"drop":
			_fill(c, _teardrop(), size, col, fat)
		&"crumbs":
			for p: Vector2 in [Vector2(-0.24, 0.2), Vector2(0.26, 0.22), Vector2(0.02, -0.24)]:
				c.oval(p * size, Vector2.ONE * (size * 0.24 + fat * 0.5), col)
		&"wing":
			for w in wings():
				_fill(c, w, size, col, fat)


static func _fill(c: Carve, points: PackedVector2Array, size: float, col: Color, fat: float) -> void:
	var p := Transform2D(0.0, Vector2.ONE * size, 0.0, Vector2.ZERO) * points
	if fat > 0.0:
		var grown := Geometry2D.offset_polygon(p, fat * 0.5)
		if not grown.is_empty():
			p = grown[0]
	c.poly(p, col)


static func _teardrop() -> PackedVector2Array:
	var pts := PackedVector2Array([Vector2(0.0, -0.52)])
	for i in 15:
		var a := -0.5 + i * (PI + 1.0) / 14.0
		pts.append(Vector2(cos(a) * 0.36, 0.14 + sin(a) * 0.36))
	return pts


## The two wings of one side of an ant, roots on the left, 2.4 wide for 1 tall.
static func wings() -> Array[PackedVector2Array]:
	return [
		PackedVector2Array([
			Vector2(-1.2, 0.02), Vector2(-0.8, -0.12), Vector2(-0.3, -0.34), Vector2(0.2, -0.5), Vector2(0.7, -0.58), Vector2(1.05, -0.52), Vector2(1.2, -0.36),
			Vector2(1.16, -0.18), Vector2(0.94, 0.0), Vector2(0.6, 0.12), Vector2(0.2, 0.17), Vector2(-0.3, 0.15), Vector2(-0.8, 0.1), Vector2(-1.2, 0.12),
		]),
		PackedVector2Array([
			Vector2(-1.1, 0.2), Vector2(-0.6, 0.23), Vector2(0.0, 0.27), Vector2(0.45, 0.24), Vector2(0.68, 0.3), Vector2(0.66, 0.44),
			Vector2(0.4, 0.56), Vector2(0.05, 0.58), Vector2(-0.35, 0.5), Vector2(-0.75, 0.36), Vector2(-1.1, 0.28),
		]),
	]
