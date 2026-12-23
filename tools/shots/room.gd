extends RefCounted
## A full room with the hero and three termites: the reference picture for the whole look.
const MeshKit := preload("res://src/kit/mesh_kit.gd")
const Mats := preload("res://src/kit/mats.gd")
const Pal := preload("res://src/kit/pal.gd")
const Room := preload("res://src/view/room_mesh.gd")
const Sample := preload("res://tools/shots/sample.gd")
const Ant := preload("res://src/view/models/ant.gd")
const Termite := preload("res://src/view/models/termite.gd")
var a: Node3D
var foes: Array = []
var lights: Array = []
var balls: Array = []
var st
var fl := 1
func build(root: Node3D, s) -> void:
	st = s
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--floor="):
			fl = int(x.substr(8))
	var look: Dictionary = Pal.FLOORS[fl]
	Mats.set_mood(fl, look)
	Mats.set_fog(26, 40)
	var rocks := [Vector2(4.5, 2.5), Vector2(5.5, 2.5), Vector2(12.5, 6.5), Vector2(11.5, 6.5), Vector2(12.5, 5.5)]
	var mush := [Vector2(3.5, 6.5), Vector2(13.5, 2.5)]
	var block: Array = []
	for r in rocks: block.append(Vector3(r.x, r.y, 0.62))
	for r in mush: block.append(Vector3(r.x, r.y, 0.4))
	_add(root, Room.floor_mesh(look, 5, block), Mats.ground())
	_add(root, Room.wall_mesh(look, 5, ["n", "e", "w"]), Mats.wall())
	var k := MeshKit.new()
	var kr := MeshKit.new()
	for i in rocks.size():
		Room.rock(kr, look, Vector3(rocks[i].x, 0, rocks[i].y), 1.0, i * 7 + 3)
	for i in mush.size():
		Room.mushrooms(k, look, Vector3(mush[i].x, 0, mush[i].y), i + 2)
		lights.append([Vector3(mush[i].x, 0.9, mush[i].y), 5.2, look.lamp, 1.5])
	_add(root, k.commit())
	_add(root, kr.commit(), Mats.wall())
	for q in mush:
		var g := MeshInstance3D.new()
		var pm := QuadMesh.new()
		pm.size = Vector2(5, 5)
		pm.orientation = PlaneMesh.FACE_Y
		g.mesh = pm
		g.material_override = Mats.glow()
		g.set_instance_shader_parameter("tint", Color(look.lamp, 0.16))
		g.position = Vector3(q.x, 0.08, q.y)
		root.add_child(g)
	a = Ant.new()
	root.add_child(a)
	_shadow(a, 1.1)
	a.scale = Vector3.ONE * a.size
	for i in 3:
		var t := Termite.new()
		root.add_child(t)
		_shadow(t, 0.9)
		t.scale = Vector3.ONE * t.size
		foes.append(t)
	for i in 3:
		var kb := MeshKit.new()
		kb.blob(Vector3.ZERO, Vector3(0.11, 0.11, 0.17), {"col": [Pal.ACID_DEEP, Pal.ACID, Pal.ACID_HOT], "gloss": 0.8, "glow": 0.8})
		var b := _add(root, kb.commit())
		var h := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(1.1, 1.1)
		q.orientation = PlaneMesh.FACE_Y
		h.mesh = q
		h.material_override = Mats.glow()
		h.set_instance_shader_parameter("tint", Color(Pal.ACID, 0.4))
		h.position.y = -0.3
		b.add_child(h)
		balls.append(b)
	st.look(Vector3(8.5, 15.6, 18.0), Vector3(8.5, 0, 4.72), 29.0)
func _shadow(n: Node3D, size: float) -> void:
	var h := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size * 1.35)
	q.orientation = PlaneMesh.FACE_Y
	h.mesh = q
	h.material_override = Mats.stain()
	h.set_instance_shader_parameter("tint", Color(0.02, 0.0, 0.03, 0.55))
	h.position.y = 0.05
	n.add_child(h)
func _add(root: Node3D, m: Mesh, mat: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat if mat else Mats.solid()
	root.add_child(mi)
	return mi
func frame(i: int, t: float) -> void:
	a.position = Vector3(6.5 + t * 1.5, 0, 5.2)
	a.rotation.y = -PI / 2 + 0.35
	a.pose(Sample.pose({"speed": 1.5, "walk": t * 5.0, "act": 0.6}), 1.0 / 60.0)
	var L := lights.duplicate()
	for j in 3:
		var p: Vector3 = [Vector3(11.2, 0, 3.4), Vector3(13.6, 0, 4.4), Vector3(9.0, 0, 1.6)][j]
		foes[j].position = p - Vector3(t, 0, -t * 0.3)
		foes[j].rotation.y = atan2(foes[j].position.x - a.position.x, foes[j].position.z - a.position.z)
		foes[j].pose(Sample.pose({"speed": 1.0, "walk": t * 4.0, "state": &"wind" if j == 0 else &"walk", "k": 1.0}), 1.0 / 60.0)
		balls[j].position = a.position + Vector3(0.9 + j * 1.05, 0.4, -0.33 - j * 0.38)
		balls[j].rotation.y = a.rotation.y
		L.append([balls[j].position, 2.4, Pal.ACID, 0.9])
	Mats.set_lights(L)
