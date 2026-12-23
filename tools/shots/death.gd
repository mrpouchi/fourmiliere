extends RefCounted
## Death animation strip of the termite and the hero.
const Mats := preload("res://src/kit/mats.gd")
const Pal := preload("res://src/kit/pal.gd")
const Sample := preload("res://tools/shots/sample.gd")
var a: Array = []
func build(root: Node3D, st) -> void:
	Mats.set_mood(1, Pal.FLOORS[1])
	Mats.set_lights([])
	Mats.set_fog(40, 80)
	for i in 2:
		var r: Node3D = load(["res://src/view/models/termite.gd", "res://src/view/models/ant.gd"][i]).new()
		root.add_child(r)
		r.position.x = i * 1.8 - 0.9
		a.append(r)
	st.look(Vector3(0, 3.6, 3.6), Vector3(0, 0.2, 0), 32)
func frame(i: int, _t: float) -> void:
	for r in a:
		r.pose(Sample.pose({"dead": clampf((i - 4) / 33.0, 0.0, 1.0)}), 1.0 / 60.0)
