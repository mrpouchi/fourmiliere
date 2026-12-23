extends RefCounted
## One action, every kind: a column per kind, a row per moment, seen from the game's angle. Arguments:
##   --model=ant|worker|familiar  --act=idle|walk|turn|spit|bite|dash|hurt|death|win|spawn|regrow
##   --at=0,6,12 (frames after the action starts)  --kinds=a,b  --yaw=N  --gap=N (tiles between cells)
const Sample := preload("res://tools/shots/sample.gd")
const Stage := preload("res://tools/shots/ours_set.gd")
const CAST := {
	"ant": "cracheuse,reine,legionnaire,balle,feu,moissonneuse,tisserande",
	"worker": "soldier,kamikaze,nurse,carrier,honeypot",
	"familiar": "spitter,aphid,firefly",
}
const HEAD_START := 30
const DT := 1.0 / 60.0


func build(root: Node3D, st) -> void:
	Stage.ground(root)
	var model := Stage.arg("model", "ant")
	var kinds := Stage.arg("kinds", CAST[model]).split(",")
	var moments := Stage.arg("at", "0,8,16").split(",")
	var gap := float(Stage.arg("gap", "1.9" if model == "ant" else "0.95"))
	var script: GDScript = load("res://src/view/models/%s.gd" % model)
	for i in kinds.size():
		for j in moments.size():
			var rig: Node3D = script.new(kinds[i])
			Stage.place(root, rig, Vector3.ZERO, deg_to_rad(float(Stage.arg("yaw", "215"))))
			_play(rig, Stage.arg("act", "walk"), int(moments[j]))
			rig.position = Vector3((i - (kinds.size() - 1) * 0.5) * gap, rig.position.y, (j - (moments.size() - 1) * 0.5) * gap)
	var wide := maxf(kinds.size() * gap, moments.size() * gap * 1.4) * 1.12 + 0.3
	st.look(Vector3(0, 0.73, 0.68) * wide * 2.1, Vector3(0, 0.1, 0), 15)


## Lives through [param until] frames of the action, so springs and planted feet are the real ones.
func _play(rig: Node3D, act: String, until: int) -> void:
	var walk := 0.0
	for n in HEAD_START + until + 1:
		var s := _state(act, n - HEAD_START, rig)
		walk += s.speed * 16.0 / 6.0 * DT
		s.walk = walk
		rig.rotation.y += s.turn * DT
		rig.position -= Vector3(sin(rig.rotation.y), 0, cos(rig.rotation.y)) * s.speed * DT
		rig.pose(Sample.pose(s), DT)
		if act == "death":   # what actors.gd adds on top: the hit flash, then the dissolve
			rig.flash(maxf(0.0, 0.9 - s.dead * 5.0) if s.dead > 0.0 else 0.0)
			rig.dissolve(smoothstep(0.66, 1.0, s.dead))


func _state(act: String, f: int, rig: Node3D) -> Dictionary:
	var d := {"speed": 0.0, "turn": 0.0, "crumb": true}
	var on := f >= 0
	match act:
		"walk", "turn":
			d.speed = 5.0
			d.turn = 4.0 if act == "turn" else 0.0
		"spit":
			d.act = maxf(0.0, 1.0 - f * DT * 5.0) if on else 0.0
		"bite":
			d.atk = true
			d.act = maxf(0.0, 1.0 - f * DT / 0.12) if on else 0.0
		"dash":
			d.dash = on and f < 10
			d.speed = 16.9 if d.dash else 5.0
		"hurt":
			d.hurt = maxf(0.0, 1.0 - f * DT * 3.0) if on else 0.0
		"death":
			d.dead = clampf(f * DT / rig.death_time, 0.0, 1.0)
		"win":
			d.win = on
		"regrow":
			d.regrow = f < 24
		"spawn":
			d.spawn = clampf(1.0 - f * DT / 0.35, 0.0, 1.0)
	return d
