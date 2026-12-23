extends RefCounted
## Catalogue of the room props. --set=floor1|floor2|floor3|special|walls picks the page.
const Mats := preload("res://src/kit/mats.gd")
const Pal := preload("res://src/kit/pal.gd")
const Props := preload("res://src/view/props.gd")
const PAGES := {
	"floor1": [1, [["leaf", 0], ["leaf", 1], ["leaf", 2], ["moss", 0], ["moss", 1], ["pebbles", 10], ["pebbles", 12], ["bones", 0], ["bones", 1]]],
	"floor2": [2, [["fern", 0], ["fern", 1], ["snail", 0], ["snail", 1], ["spires", 0], ["spires", 1], ["puddle", 0], ["puddle", 1], ["pebbles", 21]]],
	"floor3": [3, [["column", 0], ["column", 1], ["column", 3], ["cradle", 0], ["grub", 0], ["honey", 0], ["honey", 1], ["pebbles", 31], ["flame", 0]]],
	"special": [1, [["hoard", 0], ["rug", 0], ["crate", 0], ["skull", 0], ["thorns", 0], ["burst", 10], ["crystals", 0], ["claws", 0], ["shard", 0], ["brazier", 0], ["thorns", 3], ["shard", 1]]],
	"walls": [1, [["root_over", 0], ["root_over", 1], ["root_along", 0], ["bramble", 0], ["bramble_violet", 0], ["shelves", 0], ["comb", 0], ["drips", 0], ["stalk", 0], ["bunting", 0]]],
}
func build(root: Node3D, st) -> void:
	var page := "floor1"
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--set="):
			page = x.substr(6)
	var fl: int = PAGES[page][0]
	Mats.set_mood(fl, Pal.FLOORS[fl])
	Mats.set_fog(60, 90)
	Mats.set_lights([[Vector3(0, 4.0, 1.0), 9.0, Color.WHITE, 0.5]])
	var list: Array = PAGES[page][1]
	var wall := page == "walls"
	var gap := 2.7 if wall else 1.45
	var cols := 5 if wall else 4 if list.size() > 9 else 3
	for i in list.size():
		var m := MeshInstance3D.new()
		m.mesh = Props.mesh(list[i][0], list[i][1])
		m.material_override = Mats.liquid() if list[i][0] in ["puddle", "honey"] else Mats.solid()
		@warning_ignore("integer_division")
		m.position = Vector3((i % cols - (cols - 1) * 0.5) * gap, 0, (i / cols) * gap * (1.1 if not wall else 1.0))
		root.add_child(m)
	var p := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(30, 30)
	p.mesh = q
	p.material_override = Mats.stain("")
	p.set_instance_shader_parameter("tint", Color(0.09, 0.06, 0.06))
	p.position = Vector3(0, -0.02, 0)
	root.add_child(p)
	var c := Vector3(0, 0, 1.4)
	st.look(c + Vector3(0, 7.6, 6.5) * (1.45 if wall else 1.0), c + Vector3(0, 0.5 if wall else 0.1, 0), 30.0)
