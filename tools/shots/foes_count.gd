extends RefCounted
## Prints the weight of every enemy: triangles, parts, the time one pose takes and the first build. The picture is only a proof of the count.
const Mats := preload("res://src/kit/mats.gd")
const Pal := preload("res://src/kit/pal.gd")
const Puppet := preload("res://tools/shots/foes_puppet.gd")


func build(root: Node3D, _st) -> void:
	Mats.set_mood(1, Pal.FLOORS[1])   # the room's textures come first in the game too: keep them out of the timing
	Mats.stain()
	Mats.glow()
	Mats.glow("star")
	for kind in Puppet.LOOP:
		var born := Time.get_ticks_usec()
		var p := Puppet.new(kind, root, Vector3.ZERO, 0.0)
		born = Time.get_ticks_usec() - born
		var tris := 0
		var parts := 0
		for m: MeshInstance3D in p.rig.find_children("*", "MeshInstance3D", true, false):
			if m.mesh is ArrayMesh:
				tris += (m.mesh as ArrayMesh).surface_get_array_index_len(0) / 3
			parts += 1
		var from := Time.get_ticks_usec()
		for i in 600:
			p.step()
		@warning_ignore("integer_division")
		print("saved ", kind, " ", tris, " triangles, ", parts, " parts, ", (Time.get_ticks_usec() - from) / 600, " us a pose, first one built in ", born / 1000.0, " ms")
