extends "res://src/view/models/boss.gd"
## Scolopendre: a ribbon of ten blood-brown plates on amber legs that walk in one travelling wave.
## The head is the rig itself; the nine body plates live in world space and follow the simulation.
## In phase 2 the seams between the plates burn. It dies plate by plate, from the tail to the head.

const COUNT := 9
const FLASH_TIME := 0.29          # seconds
const FLASHES := 4                 # plates that can flash at the same time while it dies
const GAIT_LENGTH := 0.72          # tiles walked in one full cycle of a leg
const WAVE := 0.95                 # phase lag from one pair of legs to the next
const HOT := Color("#ff8a2a")

## One plate and what hangs from it.
class Segment:
	var root: Node3D               # in world space
	var shell: Node3D              # bobs and rears
	var legs: Array[Node3D] = []   # left, right
	var seam: MeshInstance3D
	var at := Vector3.ZERO
	var yaw := 0.0

var head: Node3D
var fangs: Array[Node3D] = []
var whips: Array = []              # [base joint, tip joint, side]
var forks: Array[Node3D] = []
var drops: Array[MeshInstance3D] = []
var brow: MeshInstance3D
var _shades: MultiMeshInstance3D   # one contact shadow per plate, in a single draw
var _bursts: Array[MeshInstance3D] = []  # flashes, taken in turn by the plates that burst
var _segs: Array[Segment] = []
var _gait := 0.0
var _rear := 0.0
var _gape := 0.2
var _snap := 0.0
var _trail := [0.0, 0.0]


# ---- Building ------------------------------------------------------------------------------
func build() -> void:
	size = 1.0
	shadow = Vector2(1.0, 1.25)
	death_time = 1.6
	_build_head()
	for i in COUNT:
		_segs.append(_build_segment(i))
	_build_tail(_segs[-1])
	_build_shades()
	for i in FLASHES:
		_bursts.append(halo(self))


func _build_shades() -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = card()
	many.instance_count = COUNT
	_shades = MultiMeshInstance3D.new()
	_shades.multimesh = many
	_shades.material_override = Mats.stain()
	_shades.top_level = true
	_shades.custom_aabb = AABB(Vector3(-2, -1, -2), Vector3(22, 3, 14))  # the whole room: the plates roam far apart
	add_child(_shades)


static func _tone(k: float) -> Color:
	return Pal.RUST_DARK.lerp(Pal.RUST, 0.3 * k).lerp(Pal.SHELL_DARK, 0.4 * (1.0 - k))


## Plate columns across (fraction of the half width) and the arch they follow.
const ACROSS := [1.0, 0.985, 0.9, 0.7, 0.5, 0.41, 0.32, 0.15, 0.0, -0.15, -0.32, -0.41, -0.5, -0.7, -0.9, -0.985, -1.0]
## Plate rows from the free rear edge to the front, tucked under the previous plate: z, width, height.
const ALONG := [[0.29, 0.34, 0.31], [0.33, 0.4, 0.375], [0.3, 0.445, 0.425], [0.23, 0.465, 0.435], [0.08, 0.455, 0.43], [-0.1, 0.405, 0.4], [-0.22, 0.345, 0.35], [-0.32, 0.27, 0.27]]


static func _plate(k: MeshKit) -> void:
	k.surface(func(u: float, v: float) -> Vector3:
		var s: float = ACROSS[int(round(u * 16))]
		var row: Array = ALONG[int(round(v * 7))]
		var arch := pow(absf(s), 2.3)
		var bow := 0.055 * (1.0 - s * s) * (1.0 - v)  # the free edge is rounded, like a scale
		var groove := 0.022 * exp(-pow((absf(s) - 0.41) / 0.06, 2.0)) * (1.0 if v > 0.2 else 0.3)
		var ridge := 0.012 * exp(-pow(s / 0.2, 2.0))
		return Vector3(s * row[1], lerpf(row[2], 0.17 + 0.1 * row[2], arch) - groove + ridge - (0.05 if absf(s) == 1.0 else 0.0), row[0] + bow), 16, 7,
		{"gloss": 0.08, "col": func(u: float, v: float, _p: Vector3) -> Color:
			var s: float = absf(ACROSS[int(round(u * 16))])
			var r := int(round(v * 7))
			var c := _tone(1.0 - 0.4 * v).lerp(Pal.RUST_LIGHT, 0.3 * exp(-pow((v - 0.55) / 0.16, 2.0)) * smoothstep(0.36, 0.0, s))
			c = c.lerp(Pal.RUST, 0.6 * smoothstep(0.62, 0.95, s))
			if absf(s - 0.41) < 0.02:
				c = Pal.shade(c, 0.45)
			if r == 0:
				return Pal.SHELL_DARK
			if r <= 3:  # a thin worn rim, then the dark band that separates the plates at any distance
				c = [c, Pal.SHELL_DARK, Pal.RUST_LIGHT.lerp(Pal.RUST, 0.45), Pal.SHELL_DARK.lerp(Pal.RUST_DARK, 0.3)][r]
			return Pal.shade(c, 1.0 - 0.5 * smoothstep(0.6, 1.0, v))}, false)


func _segment_mesh() -> ArrayMesh:
	return shared("centi_segment", func(k: MeshKit) -> void:
		loft(k, [[0.38, 0.14, 0.07, 0.06, 0.24, 1.0], [0.26, 0.35, 0.1, 0.13, 0.24, 0.9], [-0.1, 0.33, 0.1, 0.13, 0.24, 0.8], [-0.36, 0.2, 0.06, 0.08, 0.24, 1.0]],
			{"seg": 8, "ring": 3, "col": [Pal.SHELL_DARK, Pal.AMBER_DARK, Pal.SHELL_DARK]})
		for s: float in [-1.0, 1.0]:  # the coxa, a warm shoulder each leg grows from
			k.push_at(Vector3(s * 0.35, 0.2, 0.0), Vector3(0, 0, s * 0.35))
			k.blob(Vector3.ZERO, Vector3(0.12, 0.085, 0.13), {"col": [Pal.AMBER_DARK, Pal.RUST, Pal.AMBER_DARK], "gloss": 0.5, "seg": 6, "ring": 4})
			k.pop()
		_plate(k)
		under(k, 0.45))


## A walking leg, one rigid arc from the hip (origin) to the claw, 0.2 below it.
func _leg_mesh(s: float) -> ArrayMesh:
	return shared("centi_leg%d" % s, func(k: MeshKit) -> void:
		k.tube([Vector3(0, 0, 0), Vector3(s * 0.22, 0.12, -0.04), Vector3(s * 0.46, 0.11, -0.02), Vector3(s * 0.7, -0.03, 0.05), Vector3(s * 0.88, -0.2, 0.14)],
			[0.068, 0.072, 0.078, 0.066, 0.05, 0.062, 0.05, 0.036, 0.034, 0.024, 0.004], {"seg": 5, "ring": 8, "gloss": 0.45,
			"col": [Pal.RUST_DARK, Pal.AMBER, Pal.AMBER_LIGHT, Pal.AMBER, Pal.RUST_DARK, Pal.AMBER, Pal.AMBER_LIGHT, Pal.AMBER_DARK, Pal.RUST, Pal.RUST_DARK, Pal.SHELL_DARK]})
		k.tube([Vector3(s * 0.42, 0.14, -0.01), Vector3(s * 0.5, 0.22, 0.05)], [0.026, 0.002], {"col": Pal.RUST_DARK, "seg": 4})
		under(k, 0.5))


## The burning edge: light spilling from under a plate's lip, and down its two furrows.
func _seam_mesh() -> ArrayMesh:
	return shared("centi_seam", func(k: MeshKit) -> void:
		var spill := func(_u: float, v: float, _p: Vector3) -> Color: return Color(1, 1, 1, [0.0, 1.0, 0.25, 0.0][int(round(v * 3))])
		k.surface(func(u: float, v: float) -> Vector3:
			var s := 1.0 - 2.0 * u
			var r := int(round(v * 3))
			var y := lerpf([0.4, 0.4, 0.44, 0.45][r], 0.22, pow(absf(s), 3.4))
			return Vector3(s * [0.42, 0.42, 0.435, 0.435][r], y, [0.47, 0.375, 0.32, 0.24][r]), 12, 3, {"col": spill}, false)
		for s: float in [-1.0, 1.0]:
			k.surface(func(u: float, v: float) -> Vector3:
				var x := (0.41 + (u - 0.5) * 0.12) * s
				return Vector3(x * lerpf(0.42, 0.37, v), lerpf(0.425, 0.37, v), lerpf(0.3, -0.2, v)), 2, 3,
				{"col": func(u: float, v: float, _p: Vector3) -> Color: return Color(1, 1, 1, (0.9 if absf(u - 0.5) < 0.1 else 0.0) * (1.0 - v))}, false))


func _build_segment(i: int) -> Segment:
	var g := Segment.new()
	g.root = joint(self)
	g.root.top_level = true
	g.shell = joint(g.root)
	part(g.shell, _segment_mesh())
	for s: float in [-1.0, 1.0]:
		var hip := joint(g.shell, Vector3(s * 0.37, 0.2, 0.0))
		part(hip, _leg_mesh(s))
		g.legs.append(hip)
	g.seam = lamp(g.shell, _seam_mesh())
	g.at = Vector3(0, 0, 0.5625 * (i + 1))
	return g


func _build_head() -> void:
	body.position.y = 0.0
	head = joint(body, Vector3(0, 0.27, 0.12))
	part(head, shared("centi_head", func(k: MeshKit) -> void:
		loft(k, [[0.3, 0.2, 0.05, 0.06, 0.0, 1.0], [0.24, 0.34, 0.12, 0.1, 0.0, 0.8], [0.02, 0.41, 0.17, 0.12, 0.0, 0.78], [-0.24, 0.385, 0.165, 0.11, 0.0, 0.8], [-0.44, 0.27, 0.12, 0.08, -0.01, 0.85], [-0.53, 0.1, 0.05, 0.04, -0.02, 1.0], [-0.55, 0.0, 0.0, 0.0, -0.02, 1.0]],
			{"seg": 16, "ring": 12, "gloss": 0.42, "deform": func(p: Vector3, _u: float, _v: float) -> Vector3:
				var furrow := 0.02 * exp(-pow((absf(p.x) - 0.15) / 0.035, 2.0)) * smoothstep(-0.42, -0.1, p.z) * smoothstep(0.0, 0.1, p.y)
				return p - Vector3(0, furrow + 0.02 * exp(-pow(p.x / 0.03, 2.0)) * smoothstep(-0.1, -0.4, p.z) * smoothstep(0.0, 0.05, p.y), 0),
			"col": func(_u: float, v: float, p: Vector3) -> Color:
				var c := _tone(1.0).lerp(Pal.RUST, 0.15 + 0.45 * smoothstep(0.4, 0.95, v))
				return Pal.shade(c, 1.0 - 0.45 * exp(-pow((absf(p.x) - 0.15) / 0.05, 2.0)) * smoothstep(-0.42, -0.1, p.z))})
		# the plate under the jaws that carries the fangs
		loft(k, [[0.1, 0.2, 0.03, 0.05, -0.1, 0.9], [-0.1, 0.34, 0.05, 0.08, -0.1, 0.8], [-0.4, 0.27, 0.05, 0.07, -0.1, 0.8], [-0.56, 0.12, 0.03, 0.04, -0.09, 0.9], [-0.6, 0.0, 0.0, 0.0, -0.09, 1.0]], {"seg": 10, "ring": 8, "gloss": 0.6, "col": [Pal.SHELL_DARK, Pal.RUST_DARK, Pal.RUST]})
		under(k, 0.45)
		for s: float in [-1.0, 1.0]:
			eye(k, Vector3(s * 0.31, 0.1, -0.31), Vector3(0.075, 0.072, 0.085), s, Pal.EYE, Pal.RUST_DARK)
			for q in [Vector3(0.375, 0.055, -0.2), Vector3(0.345, 0.12, -0.19)]:
				k.blob(q * Vector3(s, 1, 1), Vector3(0.036, 0.034, 0.038), {"col": Pal.EYE, "gloss": 1.0, "seg": 5, "ring": 4})))
	brow = lamp(head, shared("centi_brow", func(k: MeshKit) -> void:
		for s: float in [-1.0, 1.0]:
			k.surface(func(u: float, v: float) -> Vector3: return Vector3(s * (0.15 + (u - 0.5) * 0.08 + 0.02 * v), 0.172 - 0.035 * v * v, lerpf(0.16, -0.36, v)), 2, 4,
				{"col": func(u: float, v: float, _p: Vector3) -> Color: return Color(1, 1, 1, (1.0 if absf(u - 0.5) < 0.1 else 0.0) * sin(v * PI))}, false)))
	for s: float in [-1.0, 1.0]:
		_build_fang(s)
		_build_whip(s)


func _build_fang(s: float) -> void:
	var j := joint(head, Vector3(s * 0.2, -0.1, -0.4))
	part(j, shared("centi_fang%d" % s, func(k: MeshKit) -> void:
		k.tube([Vector3(-s * 0.05, 0, 0.1), Vector3(s * 0.11, 0.0, -0.05), Vector3(s * 0.17, 0.01, -0.22), Vector3(s * 0.1, 0.0, -0.38), Vector3(-s * 0.07, -0.03, -0.47)],
			[0.1, 0.115, 0.1, 0.082, 0.058, 0.03, 0.004], {"seg": 7, "ring": 10, "gloss": 0.95, "col": [Pal.RUST_DARK, Pal.RUST, Pal.RUST, Pal.RUST_DARK, Pal.SHELL_DARK, Pal.SHELL_DARK, Pal.VENOM_DARK]})
		under(k, 0.5)))
	fangs.append(j)
	drops.append(halo(j, Vector3(-s * 0.05, 0.0, -0.46)))


func _build_whip(s: float) -> void:
	var a := joint(head, Vector3(s * 0.12, 0.06, -0.47))
	var beads := func(k: MeshKit, len: float, r0: float, r1: float, cols: Array) -> void:
		k.surface(func(u: float, v: float) -> Vector3:
			var bead := 0.88 + 0.18 * absf(sin(v * PI * 6.0))
			var r := lerpf(r0, r1, v) * bead * (0.0 if v == 1.0 else 1.0)
			return Vector3(-sin(u * TAU) * r, cos(u * TAU) * r + 0.07 * len * sin(v * PI), -len * v), 5, 12, {"col": cols, "gloss": 0.5})
	part(a, shared("centi_whip0", func(k: MeshKit) -> void: beads.call(k, 0.5, 0.05, 0.038, [Pal.RUST, Pal.RUST_LIGHT])))
	var b := joint(a, Vector3(0, 0, -0.49))
	part(b, shared("centi_whip1", func(k: MeshKit) -> void: beads.call(k, 0.8, 0.038, 0.012, [Pal.RUST_LIGHT, Pal.AMBER, Pal.AMBER_LIGHT])))
	whips.append([a, b, s])


## The last pair of legs: long barbed forks that drag behind.
func _build_tail(g: Segment) -> void:
	for s: float in [-1.0, 1.0]:
		var j := joint(g.shell, Vector3(s * 0.17, 0.2, 0.3))
		part(j, shared("centi_fork%d" % s, func(k: MeshKit) -> void:
			k.tube([Vector3(0, 0, -0.05), Vector3(s * 0.12, 0.07, 0.2), Vector3(s * 0.23, 0.08, 0.5), Vector3(s * 0.2, -0.02, 0.8), Vector3(s * 0.1, -0.12, 1.0)],
				[0.075, 0.08, 0.075, 0.055, 0.058, 0.04, 0.028, 0.003], {"seg": 6, "ring": 9, "gloss": 0.7, "col": [Pal.RUST_DARK, Pal.RUST, Pal.AMBER, Pal.AMBER, Pal.RUST, Pal.RUST_DARK]})
			for q in [Vector3(0.2, 0.12, 0.24), Vector3(0.29, 0.12, 0.42), Vector3(0.28, 0.08, 0.6)]:
				k.tube([q * Vector3(s, 1, 1), (q + Vector3(0.07, 0.05, 0.07)) * Vector3(s, 1, 1)], [0.022, 0.002], {"col": Pal.RUST_DARK, "seg": 4})
			under(k, 0.5)))
		forks.append(j)


# ---- Moving --------------------------------------------------------------------------------
func pose(s: Dictionary, dt: float) -> void:
	feel(s, dt)
	var wind := _ease(s.k * 1.6) if s.state == &"wind" else 0.0
	var lunge: bool = s.state == &"lunge"
	_rear = lerpf(_rear, wind, 1.0 - exp(-dt * (14.0 if wind > _rear else 20.0)))
	_gait += minf(s.speed * dt / GAIT_LENGTH, dt * 8.0) * TAU * (1.0 + 0.15 * rage) + dt * (0.4 + 10.0 * _rear)
	var bite := bump(s.k, 0.72, 1.0) if lunge else 0.0
	_snap = maxf(maxf(_snap - dt * 5.0, s.act), bite)
	_place_segments(s)
	_pose_head(s, dt, lunge, bite)
	for i in COUNT:
		_pose_segment(i)
	_trail = spring(_trail[0], _trail[1], -s.turn * 0.09, 70.0, 7.0, dt)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		forks[i].rotation = Vector3(-0.05 + 0.06 * sin(time * 2.1 + i) - 0.35 * _rear, side * (0.12 + 0.05 * sin(time * 1.6) + 0.25 * _rear) + _trail[0], 0)
	_spawn_pose(s.spawn)
	_death_pose(s.dead)


## The simulation gives world places; without them (menus, portraits) the body trails straight behind.
func _place_segments(s: Dictionary) -> void:
	for i in COUNT:
		var g := _segs[i]
		if i < s.segs.size():
			g.at = s.segs[i][0]
			g.yaw = s.segs[i][1]
		elif s.segs.is_empty() and s.dead <= 0.0:
			g.at = global_transform * Vector3(0, 0, 0.5625 * (i + 1))
			g.yaw = global_rotation.y
		g.root.global_transform = Transform3D(Basis(Vector3.UP, g.yaw).scaled_local(Vector3.ONE * scale.x), Vector3(g.at.x, 0.0, g.at.z))
		var flat := Basis.from_euler(Vector3(-PI / 2.0, 0, 0)).scaled_local(Vector3(1.25, 0.95, 1.0))
		_shades.multimesh.set_instance_transform(i, g.root.global_transform * Transform3D(flat, Vector3(0, 0.045, 0)))
	_shades.set_instance_shader_parameter("tint", Color(0.02, 0.0, 0.03, 0.55 * (1.0 - s.spawn) * (1.0 - gone)))


func _pose_head(s: Dictionary, dt: float, lunge: bool, bite: float) -> void:
	var run := clampf(s.speed / 3.0, 0.0, 1.0)
	var low := 1.0 if lunge else 0.0
	var tremble := sin(time * 55.0) * 0.02 * _rear
	head.position = Vector3(tremble, 0.27 + 0.58 * _rear - 0.05 * low + 0.015 * sin(_gait * 0.5) * run, 0.12 + 0.1 * _rear - 0.1 * low)
	head.rotation = Vector3(0.62 * _rear - 0.08 * low + 0.05 * sin(time * 2.0) + 0.35 * jolt, 0.08 * sin(_gait * 0.5) * run + clampf(s.look, -0.4, 0.4) * 0.4 * (1.0 - low), 0.05 * sin(_gait * 0.5 + 1.0) + 0.12 * jolt)
	var open := 0.16 + 0.05 * sin(time * 3.4) + 0.75 * _rear + (0.7 * (1.0 - bite) if lunge else 0.0) - 0.3 * _snap
	_gape = lerpf(_gape, open, 1.0 - exp(-dt * 26.0))
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		fangs[i].rotation = Vector3(-0.1 * _rear, -side * _gape, 0)
		var w := time * 4.3 + i * 1.9
		var back := maxf(low, 0.0)
		whips[i][0].rotation = Vector3(0.35 + 0.18 * sin(w) + 0.25 * _rear + 0.5 * jolt, -side * (0.5 + 0.16 * sin(w * 0.63) + 1.3 * back + 0.35 * _rear), 0)
		whips[i][1].rotation = Vector3(-0.42 + 0.22 * sin(w - 0.9), -side * (0.35 + 0.2 * sin(w * 0.63 - 0.8) + 0.3 * back), 0)
		aim_halo(drops[i], 0.3)
		shine(drops[i], Pal.VENOM, 0.75 * maxf(_rear, s.tell) + 0.35 * rage)
	shine(brow, HOT, (0.75 + 0.25 * sin(time * 7.0)) * rage)


func _pose_segment(i: int) -> void:
	var g := _segs[i]
	var ripple := sin(time * 19.0 - i * 1.15)
	var lift := 0.4 * _rear * exp(-i * 0.8)
	g.shell.position = Vector3(0.05 * ripple * _rear, lift + 0.012 * sin(_gait - i * WAVE) + 0.055 * maxf(0.0, ripple) * _rear + 0.05 * jolt * exp(-i * 0.4), 0)
	g.shell.rotation = Vector3(0.55 * _rear * exp(-i * 0.7), 0, 0.045 * sin(_gait - i * WAVE) + 0.09 * ripple * _rear)
	g.shell.scale = Vector3.ONE * (1.0 + 0.012 * sin(time * 2.4 - i * 0.7)) * lerpf(1.0, 0.86, smoothstep(5.0, 8.0, i))
	for j in 2:
		var side := -1.0 if j == 0 else 1.0
		var c := fposmod((_gait - i * WAVE + (PI if j == 0 else 0.0)) / TAU, 1.0)
		var sweep := 1.0 - 2.0 * c / 0.62 if c < 0.62 else -cos((c - 0.62) / 0.38 * PI)
		var up := 0.0 if c < 0.62 else sin((c - 0.62) / 0.38 * PI)
		g.legs[j].rotation = Vector3(0, side * (0.36 * sweep - 0.06), side * (0.34 * up - lift * 0.9))
	var pulse := 0.62 + 0.38 * sin(time * 6.0 - i * 0.8)
	shine(g.seam, HOT, rage * pulse * (1.0 + 0.6 * _rear))


## Entrance: it leaps out of the ground head first and dives into its walk like a sea serpent.
func _spawn_pose(k: float) -> void:
	var p := 1.0 - k
	rupture(p if k > 0.0 else 1.0, 0.62, 1, global_position if is_inside_tree() else Vector3.ZERO)
	position.y = 0.0
	if k <= 0.0:
		body.position.y = 0.0
		body.rotation.x = 0.0
		return
	var h := _surge(p, -1)
	body.position.y = h.x
	body.rotation.x = h.y
	for i in COUNT:
		var g := _segs[i]
		var q := _surge(p, i)
		g.shell.position.y += q.x
		g.shell.rotation.x += q.y
		g.shell.visible = q.x > -0.8


## Height and pitch of plate [param i] at [param p] of the entrance.
static func _surge(p: float, i: int) -> Vector2:
	var q := clampf((p - 0.06 - (i + 1) * 0.045) / 0.42, 0.0, 1.0)
	var up := _ease(minf(1.0, q * 2.2))
	var arc := sin(q * PI) * 0.85 * exp(-(i + 1) * 0.12)
	return Vector2(-1.2 * (1.0 - up) + arc, cos(q * PI) * 0.75 * float(q < 1.0) * exp(-(i + 1) * 0.1))


## Death: a shudder runs forward and every plate bursts in turn, tail first; the head falls last.
func _death_pose(k: float) -> void:
	if k <= 0.0:
		return
	for burst in _bursts:
		shine(burst, HOT, 0.0)
	for i in COUNT:
		var from := 0.05 + (COUNT - 1 - i) * 0.055
		_burst_segment(_segs[i], i, (k - from) * death_time)
	var t := maxf(0.0, k - 0.54) / 0.46
	var agony := 1.0 - span(k, 0.5, 0.58)
	head.rotation += Vector3(0.55 * agony + 0.15 * sin(k * 60.0) * agony - 0.2 * t, 0.3 * sin(k * 38.0) * agony, 2.9 * span(t, 0.0, 0.4))
	head.position.y += 0.3 * agony + 0.5 * bump(t, 0.0, 0.42)
	for i in 2:
		fangs[i].rotation.y = (1.0 if i == 0 else -1.0) * (0.9 * agony + 0.2)


func _burst_segment(g: Segment, i: int, t: float) -> void:
	if t < 0.0:
		var near := span(t, -0.22, 0.0)  # it swells before it bursts
		g.shell.scale *= 1.0 + 0.16 * near
		shine(g.seam, HOT, 0.4 + 1.6 * near)
		return
	var side := 1.0 if i % 2 == 0 else -1.0
	var fall := Vector3(side * 1.5 * t, 4.0 * t - 7.5 * t * t, 0.25 * t)
	var landed := 4.0 / 7.5
	g.shell.position += Vector3(fall.x if t < landed else side * 1.5 * landed, maxf(fall.y, -0.02), fall.z)
	g.shell.rotation += Vector3(side * 3.0, 1.2, side * 9.0) * minf(t, landed) * 0.62
	for j in 2:
		var out := -1.0 if j == 0 else 1.0
		g.legs[j].rotation += Vector3(0, 0, -out * 1.3 * span(t, 0.0, 0.25))
	shine(g.seam, HOT, maxf(0.0, 1.6 - t * 3.0))
	if t < FLASH_TIME:
		var burst := _bursts[i % FLASHES]
		flare(burst, g.root.global_position + Vector3(0, 0.3, 0), 0.5 + 2.4 * sqrt(minf(1.0, t * 3.0)))
		shine(burst, HOT, 0.75 * (1.0 - t / FLASH_TIME))
