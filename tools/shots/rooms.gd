extends RefCounted
## One room as the player sees it, from the game's camera. Arguments:
##   --floor=1..3 --type=normal|start|treasure|... --grid=0..7 --doors=nswe --next=boss,shop,...
##   --shut --traps --secret=n --hit=0..1 (wall damage) --act=open|shut|burst|pit --cast (some actors) --close=x,z
const Mats := preload("res://src/kit/mats.gd")
const Pal := preload("res://src/kit/pal.gd")
const View := preload("res://src/view/room_view.gd")
const Fake := preload("res://tools/shots/rooms_fake.gd")
const Ant := preload("res://src/view/models/ant.gd")
const Termite := preload("res://src/view/models/termite.gd")
const Sample := preload("res://tools/shots/sample.gd")
var view: View
var run: Fake.Run
var act := ""
var cast: Array = []
var began := -1.0
func build(root: Node3D, st) -> void:
	var o := {"floor": "1", "type": "normal", "grid": "0", "doors": "new", "next": "", "secret": "", "hit": "0", "act": "", "close": ""}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		o[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var fl := int(o.floor)
	Mats.set_mood(fl, Pal.FLOORS[fl])
	Mats.set_fog(24.0, 38.0)
	run = Fake.make(fl, o.type, int(o.grid), o.doors, o.next.split(",", false))
	run.room.cleared = not o.has("shut")
	if o.has("traps"):
		Fake.add_traps(run.room)
	if o.secret != "":
		Fake.add_secret(run, o.secret, float(o.hit))
	act = o.act
	if act == "pitopen":
		run.room.trapdoor = true
	view = View.new()
	root.add_child(view)
	var t := Time.get_ticks_usec()
	view.build(run.room, run)
	var first := Time.get_ticks_usec() - t
	t = Time.get_ticks_usec()
	view.build(run.room, run)
	print("saved build ms first %.1f again %.1f nodes %d lights %d" % [first / 1000.0, (Time.get_ticks_usec() - t) / 1000.0, view.get_child(view.get_child_count() - 1).get_child_count(), view.lights().size()])
	if o.has("cast"):
		for q in [[Ant, Vector3(7.2, 0, 5.4), -1.2], [Termite, Vector3(10.4, 0, 4.1), 1.4], [Termite, Vector3(9.2, 0, 2.4), 2.6]]:
			var r: Node3D = q[0].new()
			root.add_child(r)
			r.position = q[1]
			r.rotation.y = q[2]
			r.scale = Vector3.ONE * r.size
			cast.append(r)
	if o.close != "":
		var c: PackedStringArray = o.close.split(",")
		var p := Vector3(float(c[0]), 0.3, float(c[1]))
		st.look(p + Vector3(0, 5.2, 4.6), p, 30.0)
	else:
		st.look(Vector3(8.5, 15.6, 18.0), Vector3(8.5, 0, 4.72), 31.4)
func frame(i: int, t: float) -> void:
	if i == 20:
		match act:
			"open": run.room.cleared = true
			"shut": run.room.cleared = false
			"burst": Fake.burst(run)
			"pit": run.room.trapdoor = true
	if run.wall != null:
		run.wall.hit_t = 0.1 if act == "hit" and i % 12 == 0 else 0.0
	for r in cast:
		r.pose(Sample.pose({"speed": 0.0}), 1.0 / 60.0)
	view.update(run, 1.0 / 60.0)
	Mats.set_lights([[Vector3(7.2, 1.1, 5.6), 4.2, Color("#ffe2b0"), 0.55]] + view.lights())
