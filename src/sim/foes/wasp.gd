extends "res://src/sim/foes/foe.gd"
## Wasp: circles the nearest ant, winds up, then stings in a straight line.


func _init() -> void:
	state = &"fly"
	fly = true


func moves() -> Dictionary:
	return {&"fly": [&"wind"], &"wind": [&"charge"], &"charge": [&"fly"]}


func act(w: World, dt: float) -> void:
	match state:
		&"fly":
			_circle(w, dt)
		&"wind":
			dir = heading
			if done():
				go(&"charge", Config.v(&"wasp_charge_time"))
		&"charge":
			run(w, Vector2.from_angle(heading) * Config.v(&"wasp_charge") * pace(w), dt)
			if done():
				cd = Config.v(&"wasp_rest") + w.rnd() * Config.v(&"wasp_rest_spread")
				go(&"fly")


func _circle(w: World, dt: float) -> void:
	var to := w.nearest_ant(pos).pos - pos
	var far := to.length()
	var toward := 1.0 if far > Config.v(&"wasp_distance") else -Config.v(&"wasp_back_off")
	var side := Config.v(&"wasp_circle_angle") * (1.0 if quirk > PI else -1.0)
	var vel := Vector2.from_angle(to.angle()) * toward * Config.v(&"wasp_approach") + Vector2.from_angle(to.angle() + side) * Config.v(&"wasp_circle")
	run(w, vel * pace(w), dt)
	if cd <= 0.0 and far < Config.v(&"wasp_range"):
		heading = to.angle()
		go(&"wind", Config.v(&"wasp_wind_time"))


func warn() -> float:
	return progress() if state == &"wind" else 0.0
