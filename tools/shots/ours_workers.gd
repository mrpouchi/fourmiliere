extends RefCounted
## The five workers. Arguments: --yaw=N  --atk  --regrow  --act (bites)
## --walk (legs only)  --fam (the three companions instead).
const Mats := preload("res://src/kit/mats.gd")
const Sample := preload("res://tools/shots/sample.gd")
const Stage := preload("res://tools/shots/ours_set.gd")
const WORKERS := ["soldier", "kamikaze", "nurse", "carrier", "honeypot"]
const FAMILIARS := ["spitter", "aphid", "firefly"]
var cast: Array = []


func build(root: Node3D, st) -> void:
	Stage.ground(root)
	var fam := Stage.has("fam")
	var kinds: Array = FAMILIARS if fam else WORKERS
	var script: GDScript = load("res://src/view/models/%s.gd" % ("familiar" if fam else "worker"))
	var gap := 0.95 if fam else 0.86
	for i in kinds.size():
		var a: Node3D = script.new(kinds[i])
		Stage.place(root, a, Vector3((i - (kinds.size() - 1) * 0.5) * gap, 0, 0), deg_to_rad(float(Stage.arg("yaw", "215"))))
		cast.append(a)
	st.look(Vector3(0, 3.3, 3.3), Vector3(0, 0.08, 0.0), 17 if fam else 24)


func frame(i: int, t: float) -> void:
	for a in cast:
		var go := Stage.has("walk")
		a.pose(Sample.pose({"atk": Stage.has("atk"), "regrow": Stage.has("regrow"), "speed": 4.0 if go else 0.0, "walk": t * 14.0,
			"act": maxf(0.0, 1.0 - fposmod(i, 24) / 7.0) if Stage.has("act") else 0.0}), 1.0 / 60.0)
