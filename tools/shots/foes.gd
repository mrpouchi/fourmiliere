extends RefCounted
## Enemies seen close: any list of them, any list of states, any angle. Options after the scene:
##   --kinds=termite,beetle   --play=walk:0.5,wind:0.45,dead:0.7 (default: the usual loop)
##   --cam=game|front|side|top|back   --near=1.0 (zoom)   --floor=1   --yaw=degrees   --still
const Mats := preload("res://src/kit/mats.gd")
const Pal := preload("res://src/kit/pal.gd")
const Room := preload("res://src/view/room_mesh.gd")
const Puppet := preload("res://tools/shots/foes_puppet.gd")
const ALL := "termite,nasute,beetle,spider,wasp,gnat,worm,roller"
const CAMS := {"game": Vector3(0, 0.76, 0.65), "front": Vector3(0, 0.34, 0.94), "side": Vector3(1, 0.3, 0.05), "top": Vector3(0, 1, 0.02), "back": Vector3(0.2, 0.5, -0.8)}
var puppets: Array = []
var st
var opt := {"kinds": ALL, "play": "", "cam": "game", "near": "1.0", "floor": "1", "yaw": "55", "still": ""}


func build(root: Node3D, s) -> void:
	st = s
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if opt.has(kv[0]):
			opt[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var fl := int(opt.floor)
	var look: Dictionary = Pal.FLOORS[fl]
	Mats.set_mood(fl, look)
	Mats.set_fog(40, 80)
	Mats.set_lights([[Vector3(6.5, 1.6, 5.5), 5.5, look.lamp, 0.5], [Vector3(9.0, 2.2, 5.6), 7.0, Color("#ffe2b0"), 0.45]])
	var f := MeshInstance3D.new()
	f.mesh = Room.floor_mesh(look, 5, [])
	f.material_override = Mats.ground()
	root.add_child(f)
	var plan: Array = []
	for p in opt.play.split(",", false):
		plan.append([p.split(":")[0], float(p.split(":")[1])])
	var kinds: PackedStringArray = opt.kinds.split(",")
	for i in kinds.size():
		var cols := mini(4, kinds.size())
		@warning_ignore("integer_division")
		var at := Vector3(8.5 + (i % cols - (cols - 1) * 0.5) * 1.9, 0, 4.2 + (i / cols) * 2.1)
		var p := Puppet.new(kinds[i], root, at, deg_to_rad(float(opt.yaw)), plan)
		p.still = kinds.size() > 1 or opt.still != ""
		puppets.append(p)


func frame(_i: int, _t: float) -> void:
	for p in puppets:
		p.step()
	var many := puppets.size() > 1
	var at: Vector3 = Vector3(8.5, 0.2, 5.3 if puppets.size() > 4 else 4.5) if many else puppets[0].pos + Vector3(0, 0.25, 0)
	st.look(at + (CAMS[opt.cam] as Vector3).normalized() * (12.0 if many else 4.6) / float(opt.near), at, 30.0)
