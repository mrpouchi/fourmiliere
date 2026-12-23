extends RefCounted
## The logo where it lives: the title scene.
const Mats := preload("res://src/kit/mats.gd")
const Diorama := preload("res://src/view/diorama.gd")
var scene: Node3D
var st


func build(root: Node3D, s) -> void:
	st = s
	scene = Diorama.new()
	root.add_child(scene)
	scene.title()


func frame(_i: int, _t: float) -> void:
	scene.update(1.0 / 60.0, st.cam, Vector2(st.view.size))
	Mats.set_lights(scene.lights())
