extends RefCounted
## Our side at game scale: the game's camera over a bare room. Arguments: --floor=N, --set=ants|others (workers,
## companions and the shopkeeper), --walk to make everyone march, --black for silhouettes.
const Mats := preload("res://src/kit/mats.gd")
const Pal := preload("res://src/kit/pal.gd")
const Room := preload("res://src/view/room_mesh.gd")
const Sample := preload("res://tools/shots/sample.gd")
const Stage := preload("res://tools/shots/ours_set.gd")
const Ant := preload("res://src/view/models/ant.gd")
const Worker := preload("res://src/view/models/worker.gd")
const Familiar := preload("res://src/view/models/familiar.gd")
const Merchant := preload("res://src/view/models/merchant.gd")
const KINDS := ["cracheuse", "reine", "legionnaire", "balle", "feu", "moissonneuse", "tisserande"]
const YAWS := [205.0, 90.0, 270.0, 335.0]
var cast: Array = []


func build(root: Node3D, st) -> void:
	var fl := int(Stage.arg("floor", "1"))
	var look: Dictionary = Pal.FLOORS[fl]
	Mats.set_mood(fl, look)
	Mats.set_fog(26, 40)
	Mats.set_lights([[Vector3(3.5, 0.9, 6.5), 5.2, look.lamp, 1.5], [Vector3(13.5, 0.9, 2.5), 5.2, look.lamp, 1.5]])
	for p: Array in [[Room.floor_mesh(look, 5, []), Mats.ground()], [Room.wall_mesh(look, 5, ["n", "e", "w"]), Mats.wall()]]:
		var m := MeshInstance3D.new()
		m.mesh = p[0]
		m.material_override = p[1]
		root.add_child(m)
	if Stage.arg("set", "ants") == "ants":
		for i in KINDS.size():
			for j in 4:
				_put(root, Ant.new(KINDS[i]), Vector3(1.6 + i * 2.3, 0, 1.3 + j * 2.1), YAWS[j])
	else:
		_others(root)
	st.look(Vector3(8.5, 15.6, 18.0), Vector3(8.5, 0, 4.72), 29.0)


func _put(root: Node3D, rig: Node3D, at: Vector3, yaw: float) -> void:
	Stage.place(root, rig, at, deg_to_rad(yaw))
	cast.append(rig)
	if Stage.has("black"):
		rig.flash(1.0, Color.BLACK)


func _others(root: Node3D) -> void:
	for j in 4:
		for i in 5:
			_put(root, Worker.new(["soldier", "kamikaze", "nurse", "carrier", "honeypot"][i]), Vector3(1.3 + i * 1.3, 0, 1.3 + j * 2.1), YAWS[j])
		for i in 3:
			_put(root, Familiar.new(["spitter", "aphid", "firefly"][i]), Vector3(8.3 + i * 1.6, 0, 1.3 + j * 2.1), YAWS[j])
	_put(root, Merchant.new(), Vector3(14.6, 0, 3.2), 180.0)
	_put(root, Ant.new("cracheuse"), Vector3(14.6, 0, 6.4), 0.0)


func frame(_i: int, t: float) -> void:
	var go := Stage.has("walk")
	for a in cast:
		if go:
			a.position -= a.basis.z.normalized() * 5.0 / 60.0
		a.pose(Sample.pose({"crumb": true, "speed": 5.0 if go else 0.0, "walk": t * 13.3}), 1.0 / 60.0)
