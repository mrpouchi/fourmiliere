extends "res://src/sim/foes/foe.gd"
## Worm: crawls underground toward the nearest ant, comes up, spits glue four ways, goes back down.

var spat := false


func _init() -> void:
	state = &"under"
	under = true


func moves() -> Dictionary:
	return {&"under": [&"up"], &"up": [&"under"]}


func born(w: World) -> void:
	super(w)
	state_d = Config.v(&"worm_first_dive") + w.rnd() * Config.v(&"worm_dive_spread")


func act(w: World, dt: float) -> void:
	if state == &"under":
		run(w, (w.nearest_ant(pos).pos - pos).normalized() * Config.v(&"worm_speed") * pace(w), dt)
		if done():
			under = false
			spat = false
			go(&"up", Config.v(&"worm_up_time"))
			w.say(&"emerge", pos)
		return
	if not spat and state_t > Config.v(&"worm_spit_delay"):
		spat = true
		var first := PI / 4 if w.floor_n == 3 else 0.0
		Projectiles.throw_ring(w, pos, first, Config.n(&"worm_jets"), Config.v(&"glue_speed"), "glue")
	if done():
		under = true
		go(&"under", Config.v(&"worm_dive_time") + w.rnd() * Config.v(&"worm_dive_spread"))
		w.say(&"burrow", pos)


## Coming up hurts whoever stands there; then come the jets.
func warn() -> float:
	if state == &"under":
		return near(state_d - state_t, Config.v(&"worm_tell"))
	return 0.0 if spat else state_t / Config.v(&"worm_spit_delay")
