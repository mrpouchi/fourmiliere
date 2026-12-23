extends RefCounted
## Motion strips of our side. Arguments: --kind=<ant or worker kind>  --act=walk|turn|spit|dash|hurt|death|win
## --model=ant|worker|familiar  --yaw=N  --zoom=N (camera distance)  --eye=N (height looked at). Use with --count and --every.
const Mats := preload("res://src/kit/mats.gd")
const Sample := preload("res://tools/shots/sample.gd")
const Stage := preload("res://tools/shots/ours_set.gd")
const HEAD_START := 12   # frames of standing before the action begins
var a: Node3D
var st
var act := "walk"
var yaw := 0.0
var zoom := 1.0
var walk := 0.0


func build(root: Node3D, s) -> void:
	st = s
	Stage.ground(root)
	act = Stage.arg("act", "walk")
	yaw = deg_to_rad(float(Stage.arg("yaw", "250")))
	zoom = float(Stage.arg("zoom", "1.0"))
	a = load("res://src/view/models/%s.gd" % Stage.arg("model", "ant")).new(Stage.arg("kind", "cracheuse"))
	Stage.place(root, a, Vector3.ZERO, yaw)


func frame(i: int, _t: float) -> void:
	var dt := 1.0 / 60.0
	var f := i - HEAD_START
	var d := {}
	var speed := 0.0
	match act:
		"walk":
			speed = 5.0
		"turn":
			speed = 5.0
			d.turn = 4.0
			a.rotation.y += 4.0 * dt
		"spit":
			d.act = maxf(0.0, 1.0 - fposmod(f, 26) * dt * 5.0) if f >= 0 else 0.0
			d.look = 0.0
		"bite":
			d.atk = true
			d.act = maxf(0.0, 1.0 - fposmod(f, 24) * dt / 0.12) if f >= 0 else 0.0
		"dash":
			var on := f >= 0 and f < 10
			d.dash = on
			speed = 16.9 if on else 5.0
		"hurt":
			d.hurt = maxf(0.0, 1.0 - f * dt * 3.0) if f >= 0 else 0.0
		"death":
			d.dead = clampf(f * dt / a.death_time, 0.0, 1.0)
		"win":
			d.win = f >= 0
		"regrow":   # a cocoon for a while, then the ant again
			d.regrow = f < 24
		"spawn":
			d.spawn = clampf(1.0 - f * dt / 0.35, 0.0, 1.0)
	walk += speed * 16.0 / 6.0 * dt
	d.speed = speed
	d.walk = walk
	d.crumb = true
	a.position -= Vector3(sin(a.rotation.y), 0, cos(a.rotation.y)) * speed * dt
	a.pose(Sample.pose(d), dt)
	var at := Vector3(a.position.x, 0, a.position.z)
	st.look(at + Vector3(0, 3.5, 3.4) * zoom, at + Vector3(0, float(Stage.arg("eye", "0.25")), 0), 30)
