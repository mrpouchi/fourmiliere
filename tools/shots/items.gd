extends RefCounted
## Contact sheet of every item with its id underneath. Options after the studio's own:
##   --only=a,b,c   show just these, larger      --spin=0.8   yaw of every item in radians
const Mats := preload("res://src/kit/mats.gd")
const Pal := preload("res://src/kit/pal.gd")
const Items := preload("res://src/view/models/items.gd")


func build(root: Node3D, st) -> void:
	Mats.set_mood(1, Pal.FLOORS[1])
	Mats.set_fog(60, 90)
	var list: Array = Items.ids()
	var spin := 0.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			list = Array(a.substr(7).split(","))
		if a.begins_with("--spin="):
			spin = float(a.substr(7))
	var t0 := Time.get_ticks_usec()
	Items.prepare(list)
	print("saved models in ms: ", (Time.get_ticks_usec() - t0) / 1000.0)
	var cols := ceili(sqrt(list.size() * 1.75))
	var rows := ceili(float(list.size()) / cols)
	for i in list.size():
		var at := Vector3(i % cols - (cols - 1) * 0.5, -floorf(float(i) / cols) * 1.12 + (rows - 1) * 0.56, 0)
		var n := Items.upright(list[i])
		n.position = at + Vector3(0, 0.06, 0)
		n.rotation.y = Items.best_turn(list[i]) + spin
		root.add_child(n)
		var l := Label3D.new()
		l.text = list[i]
		l.font_size = 40
		l.pixel_size = 0.0028
		l.modulate = Pal.UI_DIM
		l.position = at + Vector3(0, -0.48, 0.3)
		root.add_child(l)
	Mats.set_lights([[Vector3(-cols * 0.3, rows, 5), 14.0, Color("#fff0d8"), 1.1]])
	var h := rows * 1.12 + 0.1
	st.look(Vector3(0, 0, maxf(h, (cols + 0.2) * 0.5625) / 2.0 / tan(deg_to_rad(8.0))), Vector3.ZERO, 16.0)
