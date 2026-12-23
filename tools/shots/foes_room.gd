extends RefCounted
## Every enemy at the size the player sees it: a real room, the game camera, the heroine for scale.
## Options: --floor=1..3   --set=all|tell (tell = all of them frozen at the height of their warning)
const Mats := preload("res://src/kit/mats.gd")
const Pal := preload("res://src/kit/pal.gd")
const Base := preload("res://tools/shots/room.gd")
const Puppet := preload("res://tools/shots/foes_puppet.gd")
const PLACES := {
	"termite": [Vector2(5.6, 6.6), 20.0], "nasute": [Vector2(12.0, 2.2), 150.0], "beetle": [Vector2(9.6, 6.9), 205.0], "spider": [Vector2(10.0, 3.6), 130.0],
	"wasp": [Vector2(7.2, 2.0), 60.0], "worm": [Vector2(14.6, 6.0), 180.0], "roller": [Vector2(2.4, 4.2), 0.0],
	"gnat": [Vector2(13.6, 4.2), 170.0], "gnat2": [Vector2(14.2, 3.7), 190.0], "gnat3": [Vector2(14.4, 4.6), 160.0],
}
const TELL := {"termite": ["wind", 0.4], "nasute": ["aim", 0.38], "beetle": ["rear", 0.5], "spider": ["pause", 0.55], "wasp": ["wind", 0.36], "worm": ["up", 0.52], "roller": ["rest", 0.6], "gnat": ["fly", 1.0]}
var puppets: Array = []
var base: Object


func build(root: Node3D, st) -> void:
	base = Base.new()
	base.build(root, st)
	for f in base.foes:
		f.visible = false
	var tell := false
	for a in OS.get_cmdline_user_args():
		tell = tell or a == "--set=tell"
	for key: String in PLACES:
		var kind := key.rstrip("23")
		var at: Vector2 = PLACES[key][0]
		var plan: Array = []
		if tell:
			plan = [[Puppet.LOOP[kind][0][0], 0.3 + 0.9 - TELL[kind][1]], [TELL[kind][0], TELL[kind][1] / 0.96]]
		var p := Puppet.new(kind, root, Vector3(at.x, 0, at.y), deg_to_rad(PLACES[key][1]), plan)
		p.still = true
		puppets.append(p)


func frame(i: int, t: float) -> void:
	base.frame(i, 0.0)
	for b in base.balls:
		b.visible = false
	Mats.set_lights(base.lights + [[Vector3(6.5, 1.1, 5.4), 4.2, Color("#ffe2b0"), 0.55]])
	for p in puppets:
		p.step()
