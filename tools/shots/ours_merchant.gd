extends RefCounted
## The shopkeeper as the shop shows him. Arguments: --far for the game's camera distance, --nod for the
## nod, --yaw=N to walk around him.
const Mats := preload("res://src/kit/mats.gd")
const Pal := preload("res://src/kit/pal.gd")
const Stage := preload("res://tools/shots/ours_set.gd")
const Merchant := preload("res://src/view/models/merchant.gd")
var m: Node3D


func build(root: Node3D, st) -> void:
	Stage.ground(root)
	m = Merchant.new()
	Stage.place(root, m, Vector3.ZERO, PI + deg_to_rad(float(Stage.arg("yaw", "0"))))
	var d := 5.2 if Stage.has("far") else 1.0
	st.look(Vector3(0, 0.45, 0) + Vector3(0, 3.1, 2.9) * d, Vector3(0, 0.62, 0), 29)


func frame(i: int, _t: float) -> void:
	if i == 20 and Stage.has("nod"):
		m.nod()
	m.pose({}, 1.0 / 60.0)
	var l: Array = m.light()
	Mats.set_lights([[m.position + l[0], l[1], l[2], l[3]]])
