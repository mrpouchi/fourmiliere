extends RefCounted
## The seven ants as small carved heads seen from the front, for the row under the choice screen.
## Shapes are in a square of side 1 around the origin, jaws down.

const Carve := preload("res://src/ui/carve.gd")
const Pal := preload("res://src/kit/pal.gd")

## Shell colour, width of the forehead and of the chin, reach and thickness of the jaws, extra sign.
const LOOK := {
	"cracheuse": {"shell": Pal.JADE, "brow": 0.31, "chin": 0.19, "jaw": 0.17, "thick": 0.09, "extra": ""},
	"reine": {"shell": Pal.GOLD, "brow": 0.27, "chin": 0.18, "jaw": 0.12, "thick": 0.07, "extra": "crown"},
	"legionnaire": {"shell": Pal.SHELL_LIGHT, "brow": 0.35, "chin": 0.31, "jaw": 0.27, "thick": 0.13, "extra": "groove"},
	"balle": {"shell": Pal.RUST, "brow": 0.26, "chin": 0.24, "jaw": 0.18, "thick": 0.12, "extra": "stripe"},
	"feu": {"shell": Pal.FLAME, "brow": 0.29, "chin": 0.14, "jaw": 0.14, "thick": 0.07, "extra": "flame"},
	"moissonneuse": {"shell": Color("#e8bf72"), "brow": 0.34, "chin": 0.27, "jaw": 0.12, "thick": 0.12, "extra": "beard"},
	"tisserande": {"shell": Pal.SILK, "brow": 0.25, "chin": 0.12, "jaw": 0.13, "thick": 0.06, "extra": "long"},
}


static func cut(c: Carve, id: String, size: float) -> void:
	var a: Dictionary = LOOK[id]
	var shell: Color = a.shell
	var dark := Pal.shade(shell, 0.5)
	for side: float in [-1.0, 1.0]:
		_feelers(c, a, side, size, dark)
		_jaw(c, a, side, size)
	var face := _face(a)
	var big := Transform2D(0.0, Vector2.ONE * size, 0.0, Vector2.ZERO)
	c.poly(big * face, dark)
	c.poly(Transform2D(0.0, Vector2.ONE * size * 0.88, 0.0, Vector2(-0.012, -0.02) * size) * face, shell)
	_extra(c, a, size, dark)
	for side: float in [-1.0, 1.0]:
		var eye := Vector2(side * a.brow * 0.86, -0.02) * size
		c.oval(eye, Vector2(0.095, 0.12) * size, Pal.EYE)
		c.oval(eye + Vector2(-0.025, -0.045) * size, Vector2(0.03, 0.035) * size, Color.WHITE)


static func _face(a: Dictionary) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 28:
		var t := i * TAU / 28
		var way := Vector2.from_angle(t)
		var wide := lerpf(a.brow, a.chin, smoothstep(-0.5, 1.0, way.y))
		pts.append(Vector2(signf(way.x) * pow(absf(way.x), 0.8) * wide, way.y * 0.27))
	return pts


static func _feelers(c: Carve, a: Dictionary, side: float, size: float, col: Color) -> void:
	var out := 0.12 if a.extra == "long" else 0.0
	var root := Vector2(side * 0.1, -0.16)
	var elbow := Vector2(side * (0.24 + out), -0.4)
	var tip := Vector2(side * (0.4 + out * 0.5), -0.36 + out * 0.6)
	c.line(PackedVector2Array([root * size, elbow * size, tip * size]), PackedFloat32Array([0.05 * size, 0.05 * size, 0.075 * size]), col)


static func _jaw(c: Carve, a: Dictionary, side: float, size: float) -> void:
	var y := 0.2
	var pts := PackedVector2Array()
	for p: Vector2 in [Vector2(a.chin * 0.75, y), Vector2(a.chin * 0.95 + a.jaw * 0.2, y + a.jaw * 0.6), Vector2(a.chin * 0.6, y + a.jaw * 1.05), Vector2(0.03, y + a.jaw * 1.15)]:
		pts.append(Vector2(p.x * side, p.y) * size)
	var t: float = a.thick * size
	c.line(pts, PackedFloat32Array([t * 1.5, t * 1.5, t * 1.1, t * 0.4]), Pal.shade(Pal.CREAM_DARK, 0.5))
	c.line(pts, PackedFloat32Array([t, t, t * 0.6, t * 0.15]), Pal.CREAM_DARK)


## The mark by which she is known.
static func _extra(c: Carve, a: Dictionary, size: float, dark: Color) -> void:
	var big := Transform2D(0.0, Vector2.ONE * size, 0.0, Vector2.ZERO)
	match a.extra:
		"crown":
			c.poly(big * PackedVector2Array([Vector2(-0.17, -0.2), Vector2(-0.2, -0.42), Vector2(-0.08, -0.3), Vector2(0, -0.46), Vector2(0.08, -0.3), Vector2(0.2, -0.42), Vector2(0.17, -0.2)]), Pal.AMBER_DARK)
			c.poly(big * PackedVector2Array([Vector2(-0.13, -0.22), Vector2(-0.16, -0.36), Vector2(-0.07, -0.26), Vector2(0, -0.4), Vector2(0.07, -0.26), Vector2(0.16, -0.36), Vector2(0.13, -0.22)]), Pal.AMBER_LIGHT)
		"groove":
			c.nick(Vector2(0, -0.26) * size, Vector2(0, 0.12) * size, 0.07 * size, dark)
		"stripe":
			for x: float in [-0.07, 0.07]:
				c.nick(Vector2(x, -0.24) * size, Vector2(x, 0.02) * size, 0.05 * size, Pal.CREAM)
		"flame":
			c.poly(big * PackedVector2Array([Vector2(-0.1, -0.02), Vector2(-0.13, -0.16), Vector2(-0.04, -0.12), Vector2(0.01, -0.3), Vector2(0.06, -0.13), Vector2(0.13, -0.17), Vector2(0.1, -0.02), Vector2(0, 0.05)]), Pal.FLAME_HOT)
		"beard":
			for i in 5:
				var x := (i - 2) * 0.09
				c.nick(Vector2(x, 0.16) * size, Vector2(x * 1.25, 0.42) * size, 0.045 * size, dark)
