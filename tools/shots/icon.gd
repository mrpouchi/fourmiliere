extends RefCounted
## The app icon: a portrait of the heroine, big eyes, antennae in a V, her acid glowing behind her.
## Rendered square by tools/make_app.sh. It has to read at 32 px: check that size first.
const Mats := preload("res://src/kit/mats.gd")
const Pal := preload("res://src/kit/pal.gd")
const Sample := preload("res://tools/shots/sample.gd")
const Ant := preload("res://src/view/models/ant.gd")
const NIGHT := Color("#2a1430")
const DUSK := Color("#6a2f4a")
var a: Node3D


func build(root: Node3D, s) -> void:
	Mats.set_mood(1, Pal.FLOORS[1])
	Mats.set_fog(50, 60)
	a = Ant.new()
	root.add_child(a)
	a.rotation.y = PI - 0.2
	a.legs.visible = false
	s.look(Vector3(-0.03, 1.0, 2.6), Vector3(-0.03, 0.5, 0.1), 22.5)
	_backdrop(root, s.cam)
	Mats.set_lights([[Vector3(0.7, 1.3, 1.5), 3.2, Color("#fff0d0"), 1.5], [Vector3(-1.0, 0.8, 0.9), 2.4, Pal.ACID, 0.7], [Vector3(0.0, 0.9, -0.9), 1.8, Pal.ACID_HOT, 1.0]])


## Plum night, one warm glow behind her head.
func _backdrop(root: Node3D, cam: Camera3D) -> void:
	var k := Ant.MeshKit.new()
	k.surface(func(u: float, v: float) -> Vector3:
		return Vector3(cos(u * TAU), sin(u * TAU), 0) * v * 3.0, 40, 12,
		{"glow": 1.0, "col": func(_u: float, v: float, _p: Vector3) -> Color: return DUSK.lerp(NIGHT, smoothstep(0.05, 0.42, v))}, false)
	var n := MeshInstance3D.new()
	n.mesh = k.commit()
	n.material_override = Mats.solid()
	root.add_child(n)
	n.global_transform = cam.global_transform.translated_local(Vector3(0, 0.05, -5.0))


func frame(_i: int, _t: float) -> void:
	a.pose(Sample.pose({"walk": 0.0, "act": 0.0}), 1.0 / 60.0)
	a.gaster.rotation.x = 0.62                 # raised, so the acid shows above her head
	for f: Array in a.feel:
		f[0].rotation = Vector3(1.35, -f[2] * 0.45, -f[2] * 0.3)
		f[1].rotation = Vector3(0.25, -f[2] * 0.35, 0)
