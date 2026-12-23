extends RefCounted
## Shared set for the pictures of our side: a patch of floor, neutral light, contact shadows, arguments.
const Mats := preload("res://src/kit/mats.gd")
const Pal := preload("res://src/kit/pal.gd")
const Room := preload("res://src/view/room_mesh.gd")


## Value of the user argument --name=value, or [param other].
static func arg(name: String, other: String) -> String:
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--%s=" % name):
			return x.substr(name.length() + 3)
	return other


## True when --name was given.
static func has(name: String) -> bool:
	return "--%s" % name in OS.get_cmdline_user_args()


## Lays the floor of --floor=N (default 1) around the origin and sets its light.
static func ground(root: Node3D) -> void:
	var fl := int(arg("floor", "1"))
	Mats.set_mood(fl, Pal.FLOORS[fl])
	Mats.set_lights([[Vector3(-4.0, 1.6, 1.5), 6.0, Pal.FLOORS[fl].lamp, 0.6]])
	Mats.set_fog(40, 80)
	var m := MeshInstance3D.new()
	m.mesh = Room.floor_mesh(Pal.FLOORS[fl], 5, [])
	m.material_override = Mats.ground()
	m.position = Vector3(-8.5, 0, -4.5)
	root.add_child(m)


## Adds a rig at [param at] with its scale and contact shadow, as the game does.
static func place(root: Node3D, rig: Node3D, at: Vector3, yaw: float) -> void:
	root.add_child(rig)
	rig.position = at
	rig.rotation.y = yaw
	rig.scale = Vector3.ONE * rig.size
	var h := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = rig.shadow
	q.orientation = PlaneMesh.FACE_Y
	h.mesh = q
	h.material_override = Mats.stain()
	h.set_instance_shader_parameter("tint", Color(0.02, 0.0, 0.03, 0.6))
	h.position.y = 0.045
	rig.add_child(h)


## Position of item [param i] of [param n] on two staggered rows.
static func slot(i: int, n: int, dx: float, dz: float) -> Vector3:
	if n <= 4:
		return Vector3((i - (n - 1) * 0.5) * dx, 0, 0)
	var top := ceili(n / 2.0)
	var row := 0 if i < top else 1
	var count := top if row == 0 else n - top
	return Vector3(((i if row == 0 else i - top) - (count - 1) * 0.5) * dx, 0, (row - 0.5) * dz)
