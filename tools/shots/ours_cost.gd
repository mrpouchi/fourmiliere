extends SceneTree
## Prints triangles, parts and pose cost of every model of our side:
##   godot --headless --path . -s res://tools/shots/ours_cost.gd
const Sample := preload("res://tools/shots/sample.gd")
const CAST := {
	"ant": ["cracheuse", "reine", "legionnaire", "balle", "feu", "moissonneuse", "tisserande"],
	"worker": ["soldier", "kamikaze", "nurse", "carrier", "honeypot"],
	"familiar": ["spitter", "aphid", "firefly"],
	"merchant": [""],
}
const ROUNDS := 300


func _initialize() -> void:
	await process_frame
	for file: String in CAST:
		for kind: String in CAST[file]:
			var script: GDScript = load("res://src/view/models/%s.gd" % file)
			var t0 := Time.get_ticks_usec()
			var rig: Node3D = script.new() if kind == "" else script.new(kind)
			root.add_child(rig)
			var built := (Time.get_ticks_usec() - t0) / 1000.0
			var s: Dictionary = Sample.pose({"speed": 4.0})
			t0 = Time.get_ticks_usec()
			for i in ROUNDS:
				rig.position.z -= 4.0 / 60.0
				rig.pose(s, 1.0 / 60.0)
			var cost := (Time.get_ticks_usec() - t0) / float(ROUNDS)
			var n := _count(rig)
			print("%-9s %-13s %6d triangles %3d parts  build %6.1f ms  pose %5.0f us" % [file, kind, n.x, n.y, built, cost])
			rig.free()
	quit()


func _count(node: Node) -> Vector2i:
	var n := Vector2i.ZERO
	for m: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		n += Vector2i(roundi(m.mesh.get_faces().size() / 3.0), 1)
	return n
