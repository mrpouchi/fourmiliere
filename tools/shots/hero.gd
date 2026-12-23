extends RefCounted
## Turntable of the hero ant, walking: the reference for creature quality.
const Mats := preload("res://src/kit/mats.gd")
const Pal := preload("res://src/kit/pal.gd")
const Sample := preload("res://tools/shots/sample.gd")
const Ant := preload("res://src/view/models/ant.gd")
var a: Node3D
var st
func build(root: Node3D, s) -> void:
	st = s
	Mats.set_mood(1, Pal.FLOORS[1])
	Mats.set_lights([[Vector3(-1.5, 1.5, 0.5), 5.0, Pal.TEAL, 0.7]])
	Mats.set_fog(40, 80)
	a = Ant.new()
	root.add_child(a)
func frame(i: int, t: float) -> void:
	var w := t * 3.0
	a.position = Vector3(sin(w) * 1.2, 0, cos(w) * 1.2)
	a.rotation.y = atan2(-cos(w), sin(w))
	a.pose(Sample.pose({"speed": 3.6, "walk": t * 9.0, "turn": 1.0, "act": 1.0 if i % 40 == 0 else 0.0}), 1.0 / 60.0)
	st.look(a.position + Vector3(0, 2.2, 2.0), a.position + Vector3(0, 0.25, 0))
