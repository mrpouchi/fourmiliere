extends "res://src/sim/foes/foe.gd"
## Armoured beetle: walks slowly at the nearest ant, rears up and slams the ground.


func moves() -> Dictionary:
	return {&"walk": [&"rear"], &"rear": [&"walk"]}


func born(w: World) -> void:
	super(w)
	armor = true


func act(w: World, dt: float) -> void:
	var angle := (w.nearest_ant(pos).pos - pos).angle()
	if state == &"walk":
		run(w, Vector2.from_angle(angle) * Config.v(&"beetle_speed") * pace(w), dt)
		if cd <= 0.0:
			go(&"rear", Config.v(&"beetle_rear_time"))
		return
	dir = angle
	if done():
		Projectiles.slam(w, pos, Config.v(&"beetle_wave"), &"shake_beetle")
		cd = Config.v(&"beetle_slam") * (Config.v(&"beetle_slam_low") + w.rnd() * Config.v(&"beetle_slam_spread"))
		go(&"walk")


func warn() -> float:
	return progress() if state == &"rear" else 0.0
