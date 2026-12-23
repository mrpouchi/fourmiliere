extends RefCounted
## The bosses on stage, driven like the simulation would. Options after the scene:
##   --kind=centi|rhino|tqueen|mantis|wqueen
##   --play=roam:1,wind:0.55,lunge:0.85   states and seconds; also spawn, dead, tell, act, hit
##   --cam=game|front|side|top|back|three   --near=1 (zoom)   --yaw=degrees (90 = faces the camera)
##   --phase=1   --still (plays in place)   --look=degrees   --up=0.4 (aim height)
##   --room (whole room seen by the game camera, with the hero for size)   --black (silhouette)
const MeshKit := preload("res://src/kit/mesh_kit.gd")
const Mats := preload("res://src/kit/mats.gd")
const Pal := preload("res://src/kit/pal.gd")
const Room := preload("res://src/view/room_mesh.gd")
const Sample := preload("res://tools/shots/sample.gd")
const Ant := preload("res://src/view/models/ant.gd")
const STEP := 1.0 / 60.0
const FLOOR := {"centi": 1, "rhino": 1, "tqueen": 2, "mantis": 2, "wqueen": 3}
const IDLE := {"centi": "roam", "rhino": "aim", "tqueen": "idle", "mantis": "walk", "wqueen": "hover"}
## Tiles per second in each state.
const SPEED := {"roam": 3.4, "wind": 0.9, "lunge": 8.75, "aim": 0.0, "charge": 13.1, "stun": 0.0, "idle": 0.0, "cast": 0.0, "walk": 2.8, "leap": 5.0, "hover": 0.6, "dive": 12.5}
const CAMS := {"game": Vector3(0, 0.76, 0.65), "front": Vector3(0, 0.3, 0.95), "side": Vector3(1, 0.32, 0.05), "top": Vector3(0, 1, 0.02), "back": Vector3(0.25, 0.55, -0.8), "three": Vector3(0.75, 0.5, 0.75)}

var opt := {"kind": "centi", "play": "", "cam": "game", "near": "1", "yaw": "60", "phase": "1", "still": "", "look": "0", "up": "0.4", "room": "", "black": "", "bend": "0", "floor": "", "at": "", "aim": "3"}
var st
var rig: Node3D
var hero: Node3D
var shade: MeshInstance3D
var hero_shade: MeshInstance3D
var pos := Vector3(8.5, 0, 4.5)
var dir := 0.0
var segs: Array = []
var plan: Array = []
var lamps: Array = []
var walk := 0.0
var act := 0.0
var hp := 1.0
var hit := 0.0
var _at := 0
var _t := 0.0


func build(root: Node3D, s) -> void:
	st = s
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if opt.has(kv[0]):
			opt[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var fl: int = int(opt.floor) if opt.floor != "" else FLOOR[opt.kind]
	var look: Dictionary = Pal.FLOORS[fl]
	Mats.set_mood(fl, look)
	Mats.set_fog(24, 38)
	dir = deg_to_rad(float(opt.yaw))
	if opt.at != "":
		pos = Vector3(float(opt.at.split(":")[0]), 0, float(opt.at.split(":")[1]))
	elif opt.room != "":
		pos = Vector3(8.5, 0, 3.0)
	_build_set(root, look, 5)
	for p in (opt.play if opt.play != "" else IDLE[opt.kind] + ":60").split(",", false):
		plan.append([p.split(":")[0], float(p.split(":")[1])])
	rig = load("res://src/view/models/%s.gd" % opt.kind).new()
	root.add_child(rig)
	rig.scale = Vector3.ONE * rig.size
	shade = _shadow(root)
	for i in 9:
		segs.append([pos - Vector3(cos(dir), 0, sin(dir)) * 0.5625 * (i + 1), dir])
	print("triangles %d, parts %d" % _count(rig))
	if opt.black != "":
		_blacken(root)


func _build_set(root: Node3D, look: Dictionary, seed_n: int) -> void:
	_add(root, Room.floor_mesh(look, seed_n, []), Mats.ground())
	if opt.room != "":
		_add(root, Room.wall_mesh(look, seed_n, ["n", "e", "w"]), Mats.wall())
		hero = Ant.new()
		root.add_child(hero)
		hero.scale = Vector3.ONE * hero.size
		hero_shade = _shadow(root)
	lamps = [[Vector3(3.5, 0.9, 6.5), 5.2, look.lamp, 1.5], [Vector3(13.5, 0.9, 2.5), 5.2, look.lamp, 1.5]] if opt.room != "" else [[Vector3(6.3, 1.6, 5.5), 5.5, look.lamp, 0.6]]


func _add(root: Node3D, m: Mesh, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	root.add_child(mi)


func _shadow(root: Node3D) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	q.orientation = PlaneMesh.FACE_Y
	m.mesh = q
	m.material_override = Mats.stain()
	root.add_child(m)
	return m


static func _count(n: Node) -> Array:
	var tris := 0
	var many := 0
	for c in n.find_children("*", "MeshInstance3D", true, false):
		many += 1
		var mesh: Mesh = c.mesh
		for i in mesh.get_surface_count():
			var a: Array = mesh.surface_get_arrays(i)
			var idx = a[Mesh.ARRAY_INDEX]
			@warning_ignore("integer_division")
			tris += (idx.size() if idx != null else a[Mesh.ARRAY_VERTEX].size()) / 3
	return [tris, many]


func _blacken(root: Node3D) -> void:
	for c in root.find_children("*", "MeshInstance3D", true, false):
		c.set_instance_shader_parameter("tint", Color.BLACK if rig.is_ancestor_of(c) else Color(6, 6, 6))


func frame(i: int, _time: float) -> void:
	var length: float = plan[_at][1]
	if i > 0:
		_t += STEP
	if _t >= length and _at < plan.size() - 1:
		_t -= length
		_at += 1
		length = plan[_at][1]
		if plan[_at][0] == "act":
			act = 1.0
		if plan[_at][0] == "hit":
			hp -= 0.05
			hit = 1.0
	var word: String = plan[_at][0]
	var k := clampf(_t / length, 0.0, 1.0)
	var state := word if SPEED.has(word) else String(IDLE[opt.kind])
	var speed: float = SPEED[state] if word not in ["spawn", "dead"] else 0.0
	dir += deg_to_rad(float(opt.bend)) * STEP
	if opt.still == "":
		pos += Vector3(cos(dir), 0, sin(dir)) * speed * STEP
	walk += speed * 16.0 / 5.0 * STEP
	_drag()
	act = maxf(0.0, act - STEP * 5.0)
	hit = maxf(0.0, hit - STEP * 12.0)
	var s := Sample.pose({"speed": speed, "walk": walk, "turn": -deg_to_rad(float(opt.bend)), "state": StringName(state), "k": k if word == state else 0.0, "phase": int(opt.phase), "hp": hp, "act": act, "look": -deg_to_rad(float(opt.look)),
		"tell": k if word == "tell" else 0.0, "spawn": 1.0 - k if word == "spawn" else 0.0, "dead": k if word == "dead" else 0.0})
	for g in segs:
		s.segs.append([g[0], -g[1] - PI / 2.0])
	rig.position = pos
	rig.rotation = Vector3(0, -dir - PI / 2.0, 0)
	rig.flash(maxf(0.0, 0.9 - k * 5.0) if word == "dead" else hit)
	rig.pose(s, STEP)
	if opt.black == "":
		rig.dissolve(smoothstep(0.66, 1.0, s.dead))
	_lay(shade, rig, (1.0 - s.spawn) * (1.0 - smoothstep(0.66, 1.0, s.dead)))
	Mats.set_lights(lamps)
	if opt.room != "":
		hero.position = Vector3(6.4, 0, 6.4)
		hero.rotation.y = -PI / 4.0
		hero.pose(Sample.pose({"speed": 0.0}), STEP)
		_lay(hero_shade, hero, 1.0)
		st.look(Vector3(8.5, 15.6, 18.0), Vector3(8.5, 0, 4.72), 29.0)
	else:
		var at := pos + Vector3(0, float(opt.up), 0)
		if opt.kind == "centi" and opt.still == "":
			at = segs[int(float(opt.aim))][0] + Vector3(0, float(opt.up), 0)
		st.look(at + (CAMS[opt.cam] as Vector3).normalized() * 8.0 / float(opt.near), at, 30.0)


## The centipede's body follows its head like beads on a rope, as in the simulation.
func _drag() -> void:
	var p := pos
	for g in segs:
		var d: Vector3 = p - g[0]
		if d.length() > 0.5625:
			g[0] = p - d.normalized() * 0.5625
		g[1] = atan2(d.z, d.x)
		p = g[0]


func _lay(m: MeshInstance3D, of: Node3D, k: float) -> void:
	m.position = Vector3(of.position.x, 0.045, of.position.z)
	m.rotation.y = of.rotation.y
	m.scale = Vector3(of.shadow.x * of.size, 1.0, of.shadow.y * of.size)
	m.set_instance_shader_parameter("tint", Color(0.02, 0.0, 0.03, 0.6 * k))
