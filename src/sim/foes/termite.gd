extends "res://src/sim/foes/foe.gd"
## Termite soldier: zigzags toward the nearest ant, winds up, charges in a straight line.


func moves() -> Dictionary:
	return {&"walk": [&"wind"], &"wind": [&"charge"], &"charge": [&"walk"]}


func act(w: World, dt: float) -> void:
	match state:
		&"walk":
			_stalk(w, dt)
		&"wind":
			dir = heading
			if done():
				go(&"charge", Config.v(&"termite_charge_time"))
		&"charge":
			_charge(w, dt)


func _stalk(w: World, dt: float) -> void:
	var to := w.nearest_ant(pos).pos - pos
	var angle := to.angle() + sin(w.t * Config.v(&"termite_sway_speed") + quirk) * Config.v(&"termite_sway")
	run(w, Vector2.from_angle(angle) * Config.v(&"termite_speed") * pace(w), dt)
	if cd <= 0.0 and to.length() < Config.v(&"termite_range"):
		heading = to.angle()
		go(&"wind", Config.v(&"termite_wind_time"))


func _charge(w: World, dt: float) -> void:
	var hit := run(w, Vector2.from_angle(heading) * Config.v(&"termite_charge") * pace(w), dt)
	if hit:
		w.say(&"step_dust", pos)
		cd = Config.v(&"termite_stun") + w.rnd() * Config.v(&"termite_stun_spread")
		go(&"walk")
	elif done():
		cd = Config.v(&"termite_rest") + w.rnd() * Config.v(&"termite_rest_spread")
		go(&"walk")


func warn() -> float:
	return progress() if state == &"wind" else 0.0
