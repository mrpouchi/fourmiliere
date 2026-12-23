extends RefCounted
## The workbench an item is made on: one kit per material and the few shapes that many items share
## (drops, leaves, thorns, acorn cups, rings, eyes). Items are built upright, facing +Z.

const MeshKit := preload("res://src/kit/mesh_kit.gd")
const Pal := preload("res://src/kit/pal.gd")

const ACID_COLS := [Pal.ACID_DEEP, Pal.ACID, Pal.ACID, Pal.ACID_HOT]
const WOOD_COLS := [Pal.WHEAT_DARK, Pal.WHEAT]

var solid := MeshKit.new()
var glass := MeshKit.new()
var light := MeshKit.new()   # additive, for sparks and flames only
var lean := 0.3              # how far the item tips its top toward someone looking at it level
var turn := -0.3             # yaw of the item in its icon


## Local +Y along [param dir], origin at [param at].
static func aim(at: Vector3, dir: Vector3, twist := 0.0, scl := Vector3.ONE) -> Transform3D:
	var y := dir.normalized()
	var x := y.cross(Vector3.BACK if absf(y.dot(Vector3.BACK)) < 0.95 else Vector3.UP).normalized()
	return Transform3D(Basis(x, y, x.cross(y)) * Basis(Vector3.UP, twist) * Basis.from_scale(scl), at)


## Position, Euler angles and scale in one go.
static func at(pos: Vector3, rot := Vector3.ZERO, scl := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(rot) * Basis.from_scale(scl), pos)


## A point on a circle in the XY plane; angle 0 points up and grows clockwise.
static func dial(a: float, r: float, z := 0.0) -> Vector3:
	return Vector3(sin(a) * r, cos(a) * r, z)


## The three-tone paint: what faces down goes dark and violet. [param low] is the darkest factor.
func tone(k: MeshKit, from := 0, low := 0.56) -> void:
	k.paint(func(_p: Vector3, n: Vector3, c: Color) -> Color:
		return Pal.shade(c, low + (1.0 - low) * smoothstep(-0.75, 0.45, n.y)), from)


## A drop with its tip along [param dir]; [param long] stretches the tip.
func drop(pos: Vector3, r: float, dir := Vector3.UP, long := 1.0, cols: Array = ACID_COLS, glow := 0.5) -> void:
	solid.push(aim(pos, dir, 0.0, Vector3(r, r, r)))
	var t := [Vector2(0, -1), Vector2(0.6, -0.82), Vector2(0.96, -0.32), Vector2(0.97, 0.16), Vector2(0.72, 0.62 + 0.1 * long), Vector2(0.34, 0.8 + 0.5 * long), Vector2(0.0, 0.9 + 1.0 * long)]
	solid.lathe(t, {"col": cols, "gloss": 0.95, "glow": glow, "seg": 12, "ring": 12})
	solid.pop()


## A run of thick liquid along [param path].
func goo(path: Array, radii, cols: Array = ACID_COLS, glow := 0.5, seg := 8) -> void:
	solid.tube(path, radii, {"col": cols, "gloss": 0.95, "glow": glow, "seg": seg})


## A closed leaf or petal growing along +Y of [param xf], face toward its +Z.
## [param cols] = [base, tip, midrib]. Options: curl (tip toward +Z), fold (sides toward +Z),
## thick, tip (0 round .. 1 pointed), gloss, glow, ring, seg.
func leaf(k: MeshKit, xf: Transform3D, length: float, width: float, cols: Array, o := {}) -> void:
	var curl: float = o.get("curl", 0.0)
	var fold: float = o.get("fold", 0.25)
	var thick: float = o.get("thick", 0.02)
	var tip: float = o.get("tip", 0.6)
	k.push(xf)
	k.surface(func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var w := pow(sin(PI * pow(v, lerpf(1.0, 0.72, tip))), lerpf(0.55, 0.85, tip)) if v > 0.0 and v < 1.0 else 0.0
		var x := -sin(a) * w * width * 0.5
		return Vector3(x, v * length, cos(a) * thick * minf(1.0, w * 2.0) + absf(x) * fold + curl * v * v * length),
		o.get("seg", 8), o.get("ring", 8),
		{"gloss": o.get("gloss", 0.35), "glow": o.get("glow", 0.0), "col": func(u: float, v: float, _p: Vector3) -> Color:
			var c := (cols[0] as Color).lerp(cols[1], v)
			return c.lerp(cols[2], (1.0 - smoothstep(0.0, 0.13, absf(sin(u * TAU)) * 0.5)) * (1.0 - v * 0.6))})
	k.pop()


## A cone with a slight swell: thorns, spines, teeth.
func thorn(pos: Vector3, dir: Vector3, length: float, r: float, cols: Array, gloss := 0.5, seg := 6) -> void:
	solid.push(aim(pos, dir))
	solid.lathe([Vector2(r, 0), Vector2(r * 0.62, length * 0.4), Vector2(r * 0.25, length * 0.78), Vector2(0, length)], {"col": cols, "gloss": gloss, "seg": seg})
	solid.pop()


## An acorn cup, mouth down at the origin of [param xf], stalk up. [param r] is its radius.
func cup(xf: Transform3D, r: float, stalk := true) -> void:
	solid.push(xf * Transform3D(Basis.from_scale(Vector3(r, r, r)), Vector3.ZERO))
	solid.lathe([Vector2(0.7, 0.1), Vector2(0.98, 0.0), Vector2(1.08, 0.16), Vector2(1.0, 0.42), Vector2(0.72, 0.68), Vector2(0.3, 0.8), Vector2(0.0, 0.82)],
		{"seg": 20, "ring": 12, "gloss": 0.25, "deform": func(p: Vector3, u: float, v: float) -> Vector3:
			var bump := 0.055 * sin(u * TAU * 10.0 + (PI if roundi(v * 12.0) % 2 == 0 else 0.0)) * smoothstep(0.1, 0.25, v) * smoothstep(1.0, 0.8, v)
			return Vector3(p.x * (1.0 + bump), p.y + bump * 0.4, p.z * (1.0 + bump)),
		"col": func(u: float, v: float, _p: Vector3) -> Color:
			var bump := sin(u * TAU * 10.0 + (PI if roundi(v * 12.0) % 2 == 0 else 0.0))
			return Pal.WHEAT_DARK.lerp(Pal.WHEAT, 0.42 + 0.34 * bump) if v > 0.12 else Pal.SHELL_DARK})
	if stalk:
		solid.tube([Vector3(0, 0.74, 0), Vector3(0.02, 1.0, 0), Vector3(0.12, 1.24, 0)], [0.17, 0.12, 0.14], {"col": [Pal.WHEAT_DARK, Pal.WHEAT], "seg": 7})
	solid.pop()


## An ellipsoid with its poles above and below, for round things seen from the front: the kit's own
## blob has a pole there, which shows as a small star in the paint and the gloss.
func ball(k: MeshKit, center: Vector3, radii: Vector3, o := {}) -> void:
	k.surface(func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r := sin(v * PI)
		return center + Vector3(-sin(a) * r * radii.x, -cos(v * PI) * radii.y, cos(a) * r * radii.z), o.get("seg", 16), o.get("ring", 11), o)


## A ring of radius [param big] and thickness [param r] around +Y of [param xf].
func ring(k: MeshKit, xf: Transform3D, big: float, r: float, o := {}) -> void:
	k.push(xf)
	k.surface(func(u: float, v: float) -> Vector3:
		var a := -v * TAU  # this way round the faces look outward
		var q := big + cos(u * TAU) * r
		return Vector3(cos(a) * q, sin(u * TAU) * r * o.get("tall", 1.0), sin(a) * q), o.get("around", 8), o.get("steps", 24), o)
	k.pop()


## A glossy eye looking along [param out], with its white glint up and to the left.
func eye(pos: Vector3, r: float, out := Vector3.BACK, col := Pal.EYE) -> void:
	solid.push(aim(pos, out))
	solid.blob(Vector3.ZERO, Vector3(r, r * 0.8, r), {"col": col, "gloss": 1.0, "seg": 10, "ring": 7})
	solid.pop()
	solid.blob(pos + out.normalized() * r * 0.72 + Vector3(-0.3, 0.42, 0.1) * r, Vector3.ONE * r * 0.27, {"col": Color.WHITE, "glow": 1.0, "seg": 6, "ring": 4})


## A blown-glass vessel of [param profile] standing on the origin of [param xf], filled with
## [param liquid] up to [param level] (0..1 of its height).
func vessel(xf: Transform3D, profile: Array, liquid: Color, level: float, o := {}) -> void:
	var top: float = (profile[-1] as Vector2).y
	var base: float = (profile[0] as Vector2).y
	var limit := lerpf(base, top, level)
	var inner := []
	for q: Vector2 in profile:
		inner.append(Vector2(minf(q.x * 0.88, maxf(0.0, q.x - 0.012)), minf(lerpf((top + base) * 0.5, q.y, 0.95), limit)))
	inner.append(Vector2(0, limit))
	solid.push(xf)
	solid.lathe(inner, {"seg": o.get("seg", 14), "ring": o.get("ring", profile.size() * 2), "gloss": 0.35, "glow": o.get("glow", 0.42),
		"col": [Pal.shade(liquid, 0.5), Pal.shade(liquid, 0.85), liquid, liquid.lerp(Color.WHITE, 0.22)]})
	solid.pop()
	glass.push(xf)
	glass.lathe(profile, {"seg": o.get("seg", 14), "ring": o.get("ring", profile.size() * 2), "gloss": 1.0, "col": Color(o.get("tint", Color(0.85, 0.95, 1.0)), 0.04)})
	glass.pop()


## A heart outline of about [param s] half-width: points for a slab, or radius by angle.
static func heart_point(a: float, s: float) -> Vector2:
	var x := 0.98 * pow(sin(a), 3.0)
	var y := 0.8 * cos(a) - 0.31 * cos(2.0 * a) - 0.12 * cos(3.0 * a) - 0.05 * cos(4.0 * a)
	return Vector2(x, y) * s


## A plump heart facing +Z, [param depth] thick at its middle.
func heart(k: MeshKit, xf: Transform3D, s: float, depth: float, o := {}) -> void:
	k.push(xf)
	k.surface(func(u: float, v: float) -> Vector3:
		var q := heart_point(-u * TAU, s)
		var c := Vector2(0, 0.12 * s)
		var r := sin(v * PI)
		return Vector3(lerpf(c.x, q.x, r), lerpf(c.y, q.y, r), cos(v * PI) * depth * 0.5), o.get("seg", 26), o.get("ring", 10), o)
	k.pop()


## A gold crown of five points standing on the origin of [param xf].
func crown(xf: Transform3D, r: float, h: float) -> void:
	solid.push(xf)
	solid.lathe([Vector2(r * 0.9, 0), Vector2(r, h * 0.02), Vector2(r * 1.12, h * 0.5), Vector2(r * 1.02, h * 0.5), Vector2(r * 0.84, h * 0.1)], {"seg": 40, "gloss": 1.0,
		"deform": func(p: Vector3, u: float, _v: float) -> Vector3:
			var up := smoothstep(h * 0.2, h * 0.5, p.y)
			var peak := 1.0 - 2.0 * absf(fposmod(u * 5.0 + 0.5, 1.0) - 0.5)
			return Vector3(p.x * (1.0 + 0.1 * up * peak), p.y + up * h * 0.5 * peak, p.z * (1.0 + 0.1 * up * peak)),
		"col": func(_u: float, v: float, _p: Vector3) -> Color: return Pal.GOLD.lerp(Pal.AMBER_LIGHT, 0.6 * smoothstep(0.2, 0.5, v)) if v < 0.7 else Pal.AMBER_DARK})
	for i in 5:
		var a := TAU * i / 5.0
		solid.blob(Vector3(-sin(a) * r * 1.22, h * 1.03, cos(a) * r * 1.22), Vector3.ONE * r * 0.17, {"col": Pal.AMBER_LIGHT, "gloss": 1.0, "seg": 7, "ring": 5})
	solid.pop()


## A torn hunk of golden bread: a toasted round crust, and pale flat faces full of holes where it broke.
func crumb(pos: Vector3, r: float, salt: int) -> void:
	var spin := Basis(Vector3.UP, 0.45 * sin(salt * 2.1)) * Basis(Vector3.BACK, 0.3 * sin(salt * 1.3))
	var tears := [[spin * Vector3(0.62, -0.02, 0.78).normalized(), 0.66], [spin * Vector3(-0.72, -0.2, 0.66).normalized(), 0.68],
		[spin * Vector3(0.1, -1.0, 0.15).normalized(), 0.66], [spin * Vector3(0.95, -0.25, -0.2).normalized(), 0.8]]
	var crust := func(d: Vector3) -> float: return 1.04 + 0.05 * sin(d.x * 4.0 + salt) * sin(d.z * 3.5 + 1.0) + 0.05 * d.y
	var reach := func(d: Vector3) -> float:
		var far: float = crust.call(d)
		for tear: Array in tears:
			var along := d.dot(tear[0])
			if along > 0.0:
				far = minf(far, float(tear[1]) / along)
		return far
	var fine := r > 0.1  # the smallest ones are only a few pixels wide
	ball(solid, pos, Vector3(r, r * 0.92, r), {"seg": 24 if fine else 12, "ring": 16 if fine else 8, "gloss": 0.3, "glow": 0.3,
		"deform": func(p: Vector3, _u: float, _v: float) -> Vector3: return pos + (p - pos) * float(reach.call(((p - pos) / r).normalized())),
		"col": func(_u: float, _v: float, p: Vector3) -> Color:
			var d := ((p - pos) / r).normalized()
			var torn := smoothstep(0.01, 0.07, float(crust.call(d)) - float(reach.call(d)))
			var toast := Pal.AMBER_DARK.lerp(Pal.AMBER, smoothstep(0.95, 0.2, d.y) * 0.75)
			return toast.lerp(Pal.AMBER_LIGHT.lerp(Pal.GOLD, 0.45 + 0.4 * sin(d.x * 9.0 + salt) * sin(d.y * 8.0)), torn)})
	for i in 12 if fine else 0:  # holes, on the two faces in front
		var tear: Vector3 = tears[i % 2][0]
		var a := i * 2.4 + salt
		var d := (tear + Vector3(cos(a), sin(a), -cos(a) * tear.x) * (0.16 + 0.3 * fposmod(i * 0.37, 1.0))).normalized()
		solid.push(aim(pos + d * float(reach.call(d)) * r * Vector3(1, 0.92, 1), tear))
		_hole(r * (0.05 + 0.05 * fposmod(i * 0.61, 1.0)))
		solid.pop()


## A shallow dark hole in a crumb, at the current transform.
func _hole(r: float) -> void:
	solid.blob(Vector3.ZERO, Vector3(r * 1.25, r * 0.3, r), {"col": Pal.AMBER.lerp(Pal.AMBER_DARK, 0.6), "seg": 7, "ring": 4})
