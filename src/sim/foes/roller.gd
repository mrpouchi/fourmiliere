extends "res://src/sim/foes/foe.gd"
## Pill bug: rolls in a ball that acid hardly hurts, bounces off walls, then rests unrolled.


func _init() -> void:
	state = &"rest"


func moves() -> Dictionary:
	return {&"rest": [&"roll"], &"roll": [&"rest"]}


func act(w: World, dt: float) -> void:
	if state == &"rest":
		heading = (w.nearest_ant(pos).pos - pos).angle()
		dir = heading
		if done():
			armor = true
			go(&"roll", Config.v(&"roller_roll_time"))
		return
	_roll(w, dt)
	if done():
		armor = false
		go(&"rest", Config.v(&"roller_rest_time"))


func _roll(w: World, dt: float) -> void:
	var fast := Config.v(&"roller_speed") * pace(w)
	var bounced := false
	if Grid.slide(w.room, self, Vector2(cos(heading) * fast * dt, 0), r):
		heading = PI - heading
		bounced = true
	if Grid.slide(w.room, self, Vector2(0, sin(heading) * fast * dt), r):
		heading = -heading
		bounced = true
	dir = heading
	walk += fast * dt / Config.v(&"foe_stride")
	if bounced:
		w.say(&"roll_bounce", pos)


func warn() -> float:
	return near(state_d - state_t, Config.v(&"roller_tell")) if state == &"rest" else 0.0
