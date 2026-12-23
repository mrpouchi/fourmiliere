extends "res://src/sim/foes/foe.gd"
## Nasute: keeps its distance, circles, and spits glue at the nearest ant; three jets from floor 2.


func moves() -> Dictionary:
	return {&"walk": [&"aim"], &"aim": [&"walk"]}


func act(w: World, dt: float) -> void:
	var to := w.nearest_ant(pos).pos - pos
	run(w, _drift(w, to) * Config.v(&"nasute_speed") * pace(w), dt)
	dir = to.angle()
	if state == &"walk" and cd < Config.v(&"nasute_aim_time"):
		go(&"aim", cd)
	elif state == &"aim" and done():
		_fire(w, to.angle())
		cd = Config.v(&"nasute_fire") * (Config.v(&"nasute_fire_low") + w.rnd() * Config.v(&"nasute_fire_spread"))
		go(&"walk")


## Backs off when an ant is close, comes nearer when it is far, circles in between.
func _drift(w: World, to: Vector2) -> Vector2:
	var far := to.length()
	if far < Config.v(&"nasute_near"):
		return -to.normalized()
	if far > Config.v(&"nasute_far"):
		return to.normalized()
	var side := 1.0 if sin(w.t * Config.v(&"nasute_circle_speed") + quirk) > 0.0 else -1.0
	return to.normalized().rotated(side * PI / 2)


func _fire(w: World, angle: float) -> void:
	var count := 1 if w.floor_n == 1 else Config.n(&"nasute_jets")
	Projectiles.throw_fan(w, pos, angle, count, Config.v(&"nasute_jet_gap"), Config.v(&"glue_speed"), "glue")


func warn() -> float:
	return progress() if state == &"aim" else 0.0
