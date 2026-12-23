extends RefCounted
## The seven playable ants side by side, close up. Extra arguments:
##   --yaw=N  heading in degrees   --only=kind   --side  low side view   --top  from above
const Mats := preload("res://src/kit/mats.gd")
const Pal := preload("res://src/kit/pal.gd")
const Sample := preload("res://tools/shots/sample.gd")
const Stage := preload("res://tools/shots/ours_set.gd")
const Ant := preload("res://src/view/models/ant.gd")
const KINDS := ["cracheuse", "reine", "legionnaire", "balle", "feu", "moissonneuse", "tisserande"]
var ants: Array = []


func build(root: Node3D, st) -> void:
	Stage.ground(root)
	var only := Stage.arg("only", "")
	var yaw := deg_to_rad(float(Stage.arg("yaw", "205")))
	var kinds: Array = KINDS if only == "" else [only]
	for i in kinds.size():
		var a := Ant.new(kinds[i])
		Stage.place(root, a, Stage.slot(i, kinds.size(), 1.9, 2.3), yaw)
		ants.append(a)
	if only != "":
		var up := 1.0 if Stage.has("side") else 4.2 if Stage.has("top") else 2.6
		st.look(Vector3(0, up, 0.1 if Stage.has("top") else 3.0), Vector3(0, 0.3, 0), 34)
	else:
		st.look(Vector3(0, 6.4, 6.6), Vector3(0, 0.1, 0.1), 34)


func frame(_i: int, t: float) -> void:
	for a in ants:
		a.pose(Sample.pose({"crumb": true, "walk": t}), 1.0 / 60.0)
