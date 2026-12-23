extends Node3D
## The two small scenes behind the menus: the title (the logo over a root where the colony marches)
## and the choice of an ant (one ant on a mound, under a shaft of light).

const MeshKit := preload("res://src/kit/mesh_kit.gd")
const Mats := preload("res://src/kit/mats.gd")
const Pal := preload("res://src/kit/pal.gd")
const Tex := preload("res://src/kit/tex.gd")
const RoomMesh := preload("res://src/view/room_mesh.gd")
const Type := preload("res://src/ui/type.gd")
const Ant := preload("res://src/view/models/ant.gd")
const Worker := preload("res://src/view/models/worker.gd")

const MARCH := ["soldier", "carrier", "nurse", "carrier", "honeypot", "soldier", "carrier", "kamikaze"]
const MARCH_SPEED := 0.62
const MARCH_GAP := 1.05
const SPAN := 15.0            # the marching line wraps over this length
const SWAP_TIME := 0.28
const MARCH_SCALE := 1.3      # the colony is seen from farther than in play
const HERO_SCALE := 1.12
const ROOT_Z := 0.75          # the root lies across the picture at this depth
const ROOT_R := 0.8
const CAVE_BACK := -3.4       # where the ground of the cave turns into its wall
const CAVE_BEND := 0.3        # share of the cave's surface that is ground

var sky := Color("#0d0813")

var _set: Node3D
var _logo: MeshInstance3D
var _walkers: Array = []      # [rig, offset along the root]
var _hero: Node3D
var _leaving: Node3D
var _swap := 1.0
var _mode := ""
var _t := 0.0
var _motes: MultiMeshInstance3D


## Clears the menu scene; the run takes the stage.
func close() -> void:
	_reset("")


func _reset(mode: String) -> void:
	_mode = mode
	_t = 0.0
	_walkers.clear()
	_hero = null
	_leaving = null
	_motes = null
	if _set != null:
		_set.queue_free()
		_set = null
	if mode == "":
		return
	_set = Node3D.new()
	add_child(_set)
	Mats.set_mood(1, Pal.FLOORS[1])


func _mesh(m: Mesh, mat: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = mat
	n.position = at
	_set.add_child(n)
	return n


# ---- Title --------------------------------------------------------------------------------
## Builds the title scene.
func title() -> void:
	if _mode == "title":
		return
	_reset("title")
	Mats.set_fog(11.0, 24.0)
	var look: Dictionary = Pal.FLOORS[1]
	_mesh(_cavern(look), Mats.wall())
	_mesh(_root_bridge(), Mats.wall())
	var k := MeshKit.new()
	for p: Array in [[Vector3(-5.0, 0.0, -1.4), 1.9, 3], [Vector3(4.7, 0.05, -1.7), 1.5, 5], [Vector3(6.1, 0.0, -0.4), 1.0, 8], [Vector3(-6.4, 0.0, 0.1), 1.0, 4]]:
		k.push_at(p[0], Vector3.ZERO, Vector3.ONE * p[1])
		RoomMesh.mushrooms(k, look, Vector3.ZERO, p[2])
		k.pop()
	_mesh(k.commit(), Mats.solid())
	_logo = _mesh(Type.title_mesh("Fourmilière"), Mats.solid(), Vector3(0, 2.65, 0.2))
	for i in MARCH.size() + 1:
		var a: Node3D = Ant.new("reine") if i == 0 else Worker.new(MARCH[i - 1])
		a.scale = Vector3.ONE * a.size * MARCH_SCALE * (0.8 if i == 0 else 1.0)
		var step := Node3D.new()   # carries the height: a rig sets its own when it poses
		_set.add_child(step)
		step.add_child(a)
		a.legs.ground = _root_top
		_walkers.append([a, -i * MARCH_GAP - (0.35 if i > 0 else 0.0)])
	_add_motes(90, Vector3(16, 5, 6))


func _bridge_height(x: float) -> float:
	return 0.34 + 0.16 * sin(x * 0.45 + 0.6) + 0.05 * sin(x * 1.3)


## Height of the root's bark under a point; the root is round, so it falls away on both sides.
func _root_top(p: Vector3) -> float:
	var side := minf(absf(p.z - ROOT_Z), ROOT_R * 0.8)
	return _bridge_height(p.x) - ROOT_R + sqrt(ROOT_R * ROOT_R - side * side)


func _root_bridge() -> ArrayMesh:
	var k := MeshKit.new()
	var bark := [Color("#8a5a3c"), Color("#6a4030"), Color("#9a6a44")]
	var line := []
	var rad := []
	for i in 23:
		var x := -11.0 + i
		line.append(Vector3(x, _bridge_height(x) - ROOT_R, ROOT_Z))
		rad.append(ROOT_R)
	k.tube(line, rad, {"col": bark, "seg": 14, "uv": Vector2(1.6, 9.0)})
	for side in [[-3.6, -1.0, 0.24], [2.2, 1.0, 0.2], [6.4, -1.0, 0.26], [-7.6, 1.0, 0.2]]:
		var x: float = side[0]
		var s: float = side[1]
		k.tube([Vector3(x, _bridge_height(x) - 0.5, 0.75), Vector3(x + 0.7 * s, -0.55, 1.3), Vector3(x + 1.7 * s, -1.15, 1.7), Vector3(x + 2.3 * s, -2.2, 1.6)], [side[2] * 1.5, side[2], side[2] * 0.7, 0.05], {"col": bark, "seg": 8, "uv": Vector2(1, 3)})
	k.paint(func(p: Vector3, n: Vector3, c: Color) -> Color: return Pal.shade(c, 0.35 + 0.65 * smoothstep(-0.5, 0.8, n.y) * smoothstep(-2.0, 0.2, p.y)))
	return k.commit()


## The back of the cave: the ground runs back from the camera, then rises into one broad curved wall,
## lit behind the scene and darkening toward the edges.
func _cavern(look: Dictionary) -> ArrayMesh:
	var k := MeshKit.new()
	var tones: Array = look.wall
	k.surface(func(u: float, v: float) -> Vector3:
		var x := (0.5 - u) * 34.0
		var bow := (u - 0.5) * (u - 0.5) * 10.0
		var lump := (RoomMesh.noise(u * 15.0, v * 7.0, 4) - 0.5) * 1.5 + (RoomMesh.noise(u * 40.0, v * 18.0, 9) - 0.5) * 0.5
		if v < CAVE_BEND:
			var q := v / CAVE_BEND
			return Vector3(x, -0.12 + lump * 0.12 * q, lerpf(9.4, CAVE_BACK, q) + bow)
		var a := (v - CAVE_BEND) / (1.0 - CAVE_BEND) * 2.0
		var grown := smoothstep(0.0, 0.5, a)
		return Vector3(x, -0.12 + (1.0 - cos(a)) * 5.4 + lump * 0.3 * grown, CAVE_BACK - sin(a) * 2.6 + lump * grown + bow), 64, 34,
		{"uv": Vector2(9.0, 4.4), "col": func(u: float, v: float, p: Vector3) -> Color:
			var c := (tones[1] as Color).lerp(tones[0], RoomMesh.noise(u * 20.0, v * 8.0, 5))
			var glow := exp(-pow((u - 0.5) * 3.0, 2.0)) * smoothstep(8.0, 1.0, p.y)
			return Pal.shade(c, (0.4 + 0.7 * glow) * smoothstep(8.5, 3.0, p.z))}, false)
	return k.commit()


func _add_motes(n: int, area: Vector3) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	mm.instance_count = n
	for i in n:
		mm.set_instance_color(i, Color(1.0, 0.86, 0.6, 0.35 + 0.4 * RoomMesh.hash2(i, 3)))
	_motes = MultiMeshInstance3D.new()
	_motes.multimesh = mm
	_motes.material_override = Mats.glow()
	_motes.set_meta("area", area)
	_set.add_child(_motes)


func _drift_motes(eye: Basis) -> void:
	if _motes == null:
		return
	var area: Vector3 = _motes.get_meta("area")
	for i in _motes.multimesh.instance_count:
		var h := Vector3(RoomMesh.hash2(i, 1), RoomMesh.hash2(i, 2), RoomMesh.hash2(i, 4))
		var p := Vector3(fposmod(h.x + _t * 0.006 * (0.5 + h.z), 1.0) - 0.5, fposmod(h.y + _t * 0.011 * (0.4 + h.x), 1.0), h.z - 0.5) * area
		p.x += sin(_t * 0.5 + i) * 0.15
		var size := 0.05 + 0.05 * h.y
		_motes.multimesh.set_instance_transform(i, Transform3D(eye.scaled(Vector3.ONE * size), p))


# ---- Choice of an ant ---------------------------------------------------------------------
## Builds the choice scene, or swaps the ant when it is already open.
func choose(char_id: String) -> void:
	if _mode != "choose":
		_reset("choose")
		Mats.set_fog(8.0, 17.0)
		var look: Dictionary = Pal.FLOORS[1]
		_mesh(_cavern(look), Mats.wall(), Vector3(0, -0.22, -1.0))
		_mesh(_mound(look), Mats.wall())
		var k := MeshKit.new()
		RoomMesh.mushrooms(k, look, Vector3(-2.0, -0.42, 0.6), 3)
		RoomMesh.mushrooms(k, look, Vector3(1.95, -0.42, 0.45), 6)
		_mesh(k.commit(), Mats.solid())
		_mesh(_shaft(), Mats.glow(""))
		_add_motes(50, Vector3(7, 4, 4))
	if _leaving != null:
		_leaving.queue_free()
	_leaving = _hero
	_hero = Ant.new(char_id)
	_hero.scale = Vector3.ONE * _hero.size * HERO_SCALE
	_set.add_child(_hero)
	_hero.add_child(_contact(_hero.shadow))
	_swap = 0.0


## The soft dark patch where a creature meets the ground, [param size] wide and long.
func _contact(size: Vector2) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	quad.orientation = PlaneMesh.FACE_Y
	var n := MeshInstance3D.new()
	n.mesh = quad
	n.material_override = Mats.stain()
	n.position.y = 0.04
	n.set_instance_shader_parameter("tint", Color(0.02, 0.0, 0.03, 0.6))
	return n


func _mound(look: Dictionary) -> ArrayMesh:
	var k := MeshKit.new()
	var tones: Array = look.floor
	k.lathe([Vector2(3.4, -0.75), Vector2(2.5, -0.42), Vector2(1.75, -0.3), Vector2(1.5, -0.06), Vector2(1.32, 0.0), Vector2(0.7, 0.02), Vector2(0.0, 0.02)],
		{"seg": 26, "ring": 18, "planar": true, "uv": Vector2(0.42, 0.42), "col": func(u: float, v: float, p: Vector3) -> Color:
			return Pal.shade((tones[1] as Color).lerp(tones[2], RoomMesh.noise(p.x * 2.0, p.z * 2.0, 3) * 0.7 + 0.3 * v), 0.4 + 0.65 * v),
		"deform": func(p: Vector3, _u: float, v: float) -> Vector3:
			var n := RoomMesh.noise(p.x * 1.7 + 7.0, p.z * 1.7 + 7.0, 8) - 0.5
			return p + Vector3(p.x, 0.25, p.z) * n * 0.3 * (1.0 - v)})
	return k.commit()


## A soft shaft of daylight falling from a hole in the ground above: slanted sheets facing the camera,
## each fading out toward its sides and its foot.
func _shaft() -> ArrayMesh:
	var k := MeshKit.new()
	for i in 4:
		var wide: float = [1.5, 0.75, 0.4, 0.95][i]
		var off: float = [0.0, -0.35, 0.5, 0.15][i]
		k.surface(func(u: float, v: float) -> Vector3:
			return Vector3((u - 0.5) * 2.0 * wide * (1.35 - 0.6 * v) + off - v * 1.3, v * 5.4 - 0.1, -0.9 - 0.12 * i), 14, 8,
			{"col": func(u: float, v: float, _p: Vector3) -> Color:
				return Color(1.0, 0.86, 0.6, 0.11 * pow(sin(u * PI), 2.0) * smoothstep(0.0, 0.6, v))})
	return k.commit()


# ---- Frame --------------------------------------------------------------------------------
## Animates the open scene and points [param cam] at it.
func update(dt: float, cam: Camera3D, size: Vector2) -> void:
	_t += dt
	var tall := maxf(1.0, (16.0 / 9.0) / (size.x / maxf(1.0, size.y)))
	if _mode == "title":
		cam.fov = 34.0 * tall
		var sway := Vector3(sin(_t * 0.17) * 0.35, sin(_t * 0.23) * 0.1, 0)
		cam.look_at_from_position(Vector3(0, 2.7, 10.2) + sway, Vector3(0, 1.75, 0))
		_logo.position.y = 2.65 + sin(_t * 0.9) * 0.03
		_logo.rotation = Vector3(-0.06, sin(_t * 0.35) * 0.09, 0)
		_march(dt)
	elif _mode == "choose":
		cam.fov = 30.0 * tall
		cam.look_at_from_position(Vector3(0, 2.6, 6.4), Vector3(0, 0.62, 0))
		_present(dt)
	_drift_motes(cam.global_basis)


func _march(dt: float) -> void:
	for w in _walkers:
		var x := fposmod(_t * MARCH_SPEED + w[1] + SPAN * 0.5 + 6.0, SPAN) - SPAN * 0.5
		var slope := (_bridge_height(x + 0.2) - _bridge_height(x - 0.2)) / 0.4
		var rig: Node3D = w[0]
		var step: Node3D = rig.get_parent()
		var wrapped := absf(step.position.x - x) > 2.0
		step.position = Vector3(x, _bridge_height(x), ROOT_Z)
		step.rotation = Vector3(atan(slope), -PI / 2, 0)
		if wrapped:
			rig.legs.reset()
		rig.pose(_pose(MARCH_SPEED, _t * MARCH_SPEED * 5.5 + w[1]), dt)


func _present(dt: float) -> void:
	_swap = minf(1.0, _swap + dt / SWAP_TIME)
	var e := 1.0 - pow(1.0 - _swap, 3.0)
	_hero.position = Vector3((1.0 - e) * 3.2, 0.03, 0)
	_hero.rotation.y = PI + 0.55 + sin(_t * 0.5) * 0.5
	_hero.pose(_pose((1.0 - e) * 6.0, _t * 9.0, fposmod(_t, 3.4) < 0.05), dt)
	if _leaving != null:
		_leaving.position.x -= dt * 14.0
		_leaving.pose(_pose(6.0, _t * 9.0), dt)
		if _swap >= 1.0:
			_leaving.queue_free()
			_leaving = null


static func _pose(speed: float, walk: float, act := false) -> Dictionary:
	return {"speed": speed, "walk": walk, "turn": 0.0, "state": &"walk", "k": 0.0, "tell": 0.0, "phase": 1, "hp": 1.0, "look": 0.0, "spawn": 0.0, "dead": 0.0,
		"act": 1.0 if act else 0.0, "slow": false, "champ": false, "dash": false, "hurt": 0.0, "win": false, "crumb": true, "atk": false, "regrow": false, "segs": []}


## Point lights of the open scene.
func lights() -> Array:
	var b := 1.0 + sin(_t * 1.3) * 0.06
	if _mode == "title":
		return [
			[Vector3(-5.0, 1.3, -0.6), 6.0, Pal.TEAL, 1.5 * b], [Vector3(4.7, 1.2, -0.9), 5.5, Pal.TEAL, 1.3 * b], [Vector3(6.2, 0.8, 0.4), 3.0, Pal.TEAL, 0.9],
			[Vector3(0, 5.0, 4.0), 9.0, Color("#ffd9a0"), 1.5], [Vector3(-3.0, 2.6, 4.0), 6.0, Color("#ffb060"), 0.6], [Vector3(0, 3.0, -2.2), 5.0, Color("#ff8a50"), 0.8],
		]
	return [
		[Vector3(-1.0, 4.6, 0.6), 7.0, Color("#ffe2b0"), 1.9], [Vector3(-2.2, 0.9, -0.4), 4.0, Pal.TEAL, 1.2 * b], [Vector3(2.4, 0.9, -0.8), 4.0, Pal.TEAL, 1.0 * b],
		[Vector3(1.6, 1.4, 3.0), 5.0, Color("#ffb070"), 0.6],
	]
