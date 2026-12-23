extends "res://src/view/rig.gd"
## What the five bosses share: wounds they feel, anger that rises with the phase, light that lives in
## the body (additive parts), films (wings, silk), broken earth, dust, and a lofted-shell builder.

const BossLegs := preload("res://src/view/models/boss_legs.gd")
const CAMERA_PITCH := 0.82         # radians; quads that must face the player lean by this much

var jolt := 0.0                    # spring kicked by every wound, about -1..1
var rage := 0.0                    # 0..1, eases in when phase 2 starts
var fury := 0.0                    # 0..1, eases in when phase 3 starts
var gone := 0.0                    # 0..1, how far the body has dissolved
var _hp := 1.0
var _glint := 0.0                  # strength of the light flash being shown
var _jolt_v := 0.0
var _films: Array[MeshInstance3D] = []
var _dust: Array[Dictionary] = []
var _dust_next := 0
var _clods: Array[Dictionary] = []
var _crater: MeshInstance3D


# ---- Life ----------------------------------------------------------------------------------
## Call first in pose(): keeps time, notices wounds, lets anger rise.
func feel(s: Dictionary, dt: float) -> void:
	time += dt * (0.65 if s.slow else 1.0)
	if s.hp < _hp - 0.0005 and s.dead <= 0.0:
		_jolt_v = minf(_jolt_v + 7.0, 11.0)
	_hp = s.hp
	var q := spring(jolt, _jolt_v, 0.0, 260.0, 15.0, dt)
	jolt = clampf(q[0], -1.0, 1.0)
	_jolt_v = q[1]
	rage = move_toward(rage, 1.0 if s.phase >= 2 else 0.0, dt * 1.6)
	fury = move_toward(fury, 1.0 if s.phase >= 3 else 0.0, dt * 1.6)
	_drift_dust(dt)


## 0..1 progress of [param k] through the window [param from]..[param to], eased at both ends.
static func span(k: float, from: float, to: float) -> float:
	return smoothstep(from, to, k)


## A bump: 0 at [param from], 1 in the middle, 0 at [param to].
static func bump(k: float, from: float, to: float) -> float:
	return sin(clampf((k - from) / (to - from), 0.0, 1.0) * PI)


func dissolve(k: float) -> void:
	gone = k
	super(k)


## A boss is hit several times a second. A light flash (up to a half) therefore brightens its own paint
## instead of veiling it in flat colour, which would wash out the dark shells for the whole fight.
func flash(k: float, col := Color.WHITE) -> void:
	var glint := k if k <= 0.5 else 0.0
	super(k * 0.3 if glint > 0.0 else k, col)
	if glint != _glint:
		_glint = glint
		var lit := Color(_tint.r, _tint.g, _tint.b) * (1.0 + 2.6 * glint)
		_each(func(g: GeometryInstance3D) -> void: g.set_instance_shader_parameter("tint", lit))
	for m in _films:
		m.set_instance_shader_parameter("flash", Color(col, clampf(k, 0.0, 1.0) * 0.6))


# ---- Light and films -----------------------------------------------------------------------
## An additive part: light coming out of the body. Dark until [method shine] is called.
func lamp(parent: Node3D, mesh: Mesh, at := Vector3.ZERO, shape := "") -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = Mats.glow(shape)
	m.position = at
	m.visible = false
	parent.add_child(m)
	return m


## Sets the colour and strength of a [method lamp].
func shine(m: MeshInstance3D, col: Color, k: float) -> void:
	k *= 1.0 - gone
	m.visible = k > 0.004
	if m.visible:
		m.set_instance_shader_parameter("tint", Color(col, k))


## A round halo that faces the camera; move it with [method aim_halo].
func halo(parent: Node3D, at := Vector3.ZERO, shape := "halo") -> MeshInstance3D:
	return lamp(parent, card(), at, shape)


## A unit quad in the XY plane, shared by halos, dust and shadows.
static func card() -> QuadMesh:
	if not _meshes.has("boss_card"):
		_meshes["boss_card"] = QuadMesh.new()
	return _meshes["boss_card"]


## Turns a halo to the camera at [param width] tiles across.
func aim_halo(m: Node3D, width: float) -> void:
	if m.is_inside_tree():
		m.global_basis = Basis(Vector3.RIGHT, -CAMERA_PITCH).scaled_local(Vector3.ONE * maxf(width, 0.001))


## Same, but hung in front of [param at] (world) so a wide flash is never cut by the ground.
func flare(m: Node3D, at: Vector3, width: float) -> void:
	if m.is_inside_tree():
		var basis_cam := Basis(Vector3.RIGHT, -CAMERA_PITCH)
		m.global_transform = Transform3D(basis_cam.scaled_local(Vector3.ONE * maxf(width, 0.001)), at + basis_cam.z * width * 0.48)


## A translucent part (wing, silk). It keeps out of the model's tint so its opacity can be driven.
func film(parent: Node3D, mesh: Mesh, at := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = Mats.glass()
	m.position = at
	parent.add_child(m)
	_films.append(m)
	return m


## Opacity of a [method film], multiplied by the model's tint.
func veil(m: MeshInstance3D, k: float, col := Color.WHITE) -> void:
	k *= 1.0 - smoothstep(0.0, 0.75, gone)  # a film fades evenly, so it must go before the eaten body
	m.visible = k > 0.004
	if m.visible:
		m.set_instance_shader_parameter("tint", Color(_tint.r * col.r, _tint.g * col.g, _tint.b * col.b, k))


# ---- Dust and broken earth -----------------------------------------------------------------
## Prepares [param count] puffs of dust.
func make_dust(count: int) -> void:
	for i in count:
		var m := MeshInstance3D.new()
		m.mesh = card()
		m.material_override = Mats.stain("halo")
		m.top_level = true
		m.visible = false
		add_child(m)
		_dust.append({"m": m, "t": 1.0, "life": 1.0, "vel": Vector3.ZERO, "size": 1.0, "col": Color.WHITE, "at": Vector3.ZERO})


## Throws one puff at [param at] (world).
func puff(at: Vector3, vel: Vector3, width: float, life: float, col: Color) -> void:
	if _dust.is_empty() or not is_inside_tree():
		return
	var d: Dictionary = _dust[_dust_next]
	_dust_next = (_dust_next + 1) % _dust.size()
	d.merge({"t": 0.0, "life": life, "vel": vel, "size": width, "col": col}, true)
	d.at = at


func _drift_dust(dt: float) -> void:
	for d in _dust:
		if d.t >= 1.0:
			continue
		var m: MeshInstance3D = d.m
		d.t = minf(1.0, d.t + dt / d.life)
		d.vel *= maxf(0.0, 1.0 - dt * 3.5)
		m.visible = d.t < 1.0
		d.at += d.vel * dt
		flare(m, d.at, d.size * (0.45 + 0.75 * sqrt(d.t)))
		m.set_instance_shader_parameter("tint", Color(d.col, d.col.a * (1.0 - d.t) * minf(1.0, d.t * 9.0)))


## The ground breaking open under a boss that climbs out: a crater that swells then settles, and
## clods thrown around. [param p] goes 0 to 1; everything is freed at 1. [param r] is the hole's radius.
func rupture(p: float, r: float, floor_n: int, at := Vector3.ZERO) -> void:
	if p >= 1.0:
		if _crater != null:
			_crater.queue_free()
			_crater = null
			for c in _clods:
				(c.m as Node).queue_free()
			_clods.clear()
		return
	if _crater == null:
		_open_ground(r, floor_n)
	var swell := span(p, 0.0, 0.16) * (1.0 - span(p, 0.62, 1.0))
	_crater.global_transform = Transform3D(Basis.from_scale(Vector3(r * (0.7 + 0.3 * swell), swell + 0.001, r * (0.7 + 0.3 * swell))), Vector3(at.x, -0.07 * (1.0 - swell), at.z))
	for c in _clods:
		var t := maxf(0.0, p - c.at) * 1.6
		var pos: Vector3 = Vector3(at.x, 0.1, at.z) + c.from + c.vel * t + Vector3.DOWN * 5.2 * t * t
		var shrink := (1.0 - span(p, 0.72, 0.98)) * (1.0 if t > 0.0 else 0.0)
		pos.y = maxf(pos.y, 0.03)
		(c.m as Node3D).global_transform = Transform3D(Basis.from_euler(c.spin * minf(t, c.land)).scaled(Vector3.ONE * maxf(c.size * shrink, 0.001)), pos)


func _open_ground(r: float, floor_n: int) -> void:
	_crater = MeshInstance3D.new()
	_crater.mesh = _crater_mesh(floor_n)
	_crater.material_override = Mats.ground()
	_crater.top_level = true
	add_child(_crater)
	for i in 11:
		var m := MeshInstance3D.new()
		m.mesh = _clod_mesh(floor_n)
		m.material_override = Mats.ground()
		m.top_level = true
		add_child(m)
		var a := i * 2.4
		var push := 0.9 + 0.7 * absf(sin(i * 5.3))
		var up := 1.7 + 1.1 * absf(sin(i * 3.1))
		_clods.append({"m": m, "at": 0.06 + 0.02 * (i % 5), "from": Vector3(cos(a), 0, sin(a)) * r * 0.6, "vel": Vector3(cos(a) * push, up, sin(a) * push),
			"land": up / 5.2, "spin": Vector3(sin(i * 1.7), cos(i * 2.9), sin(i * 4.3)) * 9.0, "size": 0.7 + 0.6 * absf(sin(i * 7.7))})


static func _crater_mesh(floor_n: int) -> ArrayMesh:
	return shared("boss_crater%d" % floor_n, func(k: MeshKit) -> void:
		var tones: Array = Pal.FLOORS[floor_n].floor
		k.lathe([Vector2(1.5, -0.04), Vector2(1.28, 0.05), Vector2(1.02, 0.2), Vector2(0.86, 0.16), Vector2(0.74, 0.075), Vector2(0.0, 0.07)],
			{"seg": 26, "ring": 10, "planar": true, "uv": Vector2.ONE * 0.8, "deform": func(p: Vector3, u: float, v: float) -> Vector3:
				var n := 1.0 + (0.08 * sin(u * TAU * 5.0 + 1.0) + 0.06 * sin(u * TAU * 11.0)) * (1.0 - v)
				return Vector3(p.x * n, p.y * (0.7 + 0.5 * absf(sin(u * TAU * 4.5 + 2.0))), p.z * n),
			"col": func(_u: float, v: float, p: Vector3) -> Color:
				return Pal.shade((tones[0] as Color).lerp(tones[2], smoothstep(0.05, 0.2, p.y)), lerpf(0.9, 0.12, smoothstep(0.5, 0.85, v)))}))


static func _clod_mesh(floor_n: int) -> ArrayMesh:
	return shared("boss_clod%d" % floor_n, func(k: MeshKit) -> void:
		var tones: Array = Pal.FLOORS[floor_n].floor
		k.blob(Vector3.ZERO, Vector3(0.13, 0.09, 0.11), {"seg": 7, "ring": 5, "planar": true, "uv": Vector2.ONE,
			"deform": func(p: Vector3, u: float, v: float) -> Vector3: return p * (1.0 + 0.25 * sin(u * TAU * 2.0 + 1.0) * sin(v * PI) + 0.14 * sin(u * TAU * 3.0)),
			"col": func(_u: float, _v: float, p: Vector3) -> Color: return Pal.shade((tones[0] as Color).lerp(tones[2], smoothstep(0.0, 0.07, p.y)), 0.7 + 0.35 * smoothstep(-0.07, 0.05, p.y))}))


# ---- Building ------------------------------------------------------------------------------
## A shell swept along Z. Each row is [z, half width, height above, depth below, y, squareness]
## from the back (+Z) to the front; rows are joined by a smooth curve. Squareness 1 = ellipse,
## under 1 = boxier. Same options as every MeshKit part.
static func loft(k: MeshKit, rows: Array, o := {}) -> void:
	var n := rows.size() - 1
	var ring: int = o.get("ring", n * 2)
	var at := func(v: float) -> PackedFloat32Array:
		var f := clampf(v, 0.0, 1.0) * n
		var i := mini(int(f), n - 1)
		var t := f - i
		var out := PackedFloat32Array()
		for c in 6:
			var a: float = rows[maxi(i - 1, 0)][c]
			var b: float = rows[i][c]
			var d: float = rows[i + 1][c]
			var e: float = rows[mini(i + 2, n)][c]
			out.append(cubic_interpolate(b, d, a, e, t))
		return out
	k.surface(func(u: float, v: float) -> Vector3:
		var r: PackedFloat32Array = at.call(v)
		var a := u * TAU
		var sx := -sin(a)
		var cy := cos(a)
		var x := signf(sx) * pow(absf(sx), r[5]) * maxf(r[1], 0.0)
		var y := signf(cy) * pow(absf(cy), r[5]) * maxf(r[2] if cy > 0.0 else r[3], 0.0)
		return Vector3(x, y + r[4], r[0]), o.get("seg", 14), ring, o)


## Darkens everything that faces down: the first tone of every body.
static func under(k: MeshKit, low := 0.5, from := 0) -> void:
	k.paint(func(_p: Vector3, n: Vector3, c: Color) -> Color:
		return Pal.shade(c, low + (1.0 - low) * smoothstep(-0.75, 0.35, n.y)), from)


## A glossy eye with its glint toward the light. [param side] -1 left, 1 right. [param lid] is the size
## of the socket: 1 wraps the eye, less leaves it bare.
static func eye(k: MeshKit, at: Vector3, radii: Vector3, side: float, col: Color, socket: Color, rot := Vector3.ZERO, lid := 1.0) -> void:
	k.push_at(at, rot)
	k.blob(Vector3(-side * radii.x * 0.36, -radii.y * 0.08, radii.z * 0.26), radii * Vector3(0.94, 1.02, 0.98) * lid, {"col": socket, "gloss": 0.4, "seg": 9, "ring": 5})
	k.blob(Vector3.ZERO, radii, {"col": [Pal.shade(col, 0.55), col, Pal.shade(col, 0.8)], "gloss": 1.0, "seg": 11, "ring": 7})
	k.pop()
	var up := Basis.from_euler(rot) * Vector3(side * radii.x * 0.45, radii.y * 0.72, -radii.z * 0.42)
	k.blob(at + up, Vector3.ONE * minf(radii.x, radii.y) * 0.24, {"col": Color.WHITE, "glow": 1.0, "seg": 6, "ring": 4})
