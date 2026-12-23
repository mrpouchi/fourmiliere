extends RefCounted
## The 3D title: from the front, turning when --count is given. TEXT and YAW come from the environment.
const Type := preload("res://src/ui/type.gd")
const Mats := preload("res://src/kit/mats.gd")
const Pal := preload("res://src/kit/pal.gd")
var logo: MeshInstance3D
var yaw := 0.0


func build(root: Node3D, st) -> void:
	Mats.set_mood(1, Pal.FLOORS[1])
	Mats.set_fog(9, 19)
	Mats.set_lights([[Vector3(-5.0, 1.3, -0.6), 6.0, Pal.TEAL, 1.5], [Vector3(4.7, 1.2, -0.9), 5.5, Pal.TEAL, 1.3], [Vector3(0, 5.0, 4.0), 9.0, Color("#ffd9a0"), 1.5],
		[Vector3(-3.0, 2.6, 4.0), 6.0, Color("#ffb060"), 0.6], [Vector3(0, 3.0, -2.2), 5.0, Color("#ff8a50"), 0.8]])
	var text := OS.get_environment("TEXT")
	var t0 := Time.get_ticks_msec()
	logo = MeshInstance3D.new()
	logo.mesh = Type.title_mesh(text if text != "" else "Fourmilière")
	@warning_ignore("integer_division")
	print("saved logo in ", Time.get_ticks_msec() - t0, " ms, ", logo.mesh.surface_get_array_index_len(0) / 3, " triangles, box ", logo.mesh.get_aabb())
	logo.material_override = Mats.solid()
	logo.position = Vector3(0, 2.65, 0.2)
	yaw = float(OS.get_environment("YAW"))
	logo.rotation = Vector3(-0.06, yaw, 0)
	root.add_child(logo)
	var near := OS.get_environment("NEAR")
	if near == "":
		st.look(Vector3(0, 2.7, 10.2), Vector3(0, 2.65, 0), 22.0)
	else:
		st.look(Vector3(float(near), 3.0, 4.2), Vector3(float(near), 2.75, 0), 34.0)
