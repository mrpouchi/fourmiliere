extends "res://src/sim/foes/foe.gd"
## Spider: waits, hops somewhere around the nearest ant, and leaves a web every other landing.

var goal := Vector2.ZERO
var hops := 0


func _init() -> void:
	state = &"pause"


func moves() -> Dictionary:
	return {&"pause": [&"hop"], &"hop": [&"pause"]}


func act(w: World, dt: float) -> void:
	if state == &"pause":
		if done():
			_leap(w)
		return
	var to := goal - pos
	if to.length() < Config.v(&"spider_arrive") or done():
		_land(w)
	elif run(w, to.normalized() * Config.v(&"spider_hop") * pace(w), dt):
		state_t = state_d  # caught on a rock: the hop ends there


func _leap(w: World) -> void:
	var angle := w.rnd() * TAU
	var far := Config.v(&"spider_hop_distance") + w.rnd() * Config.v(&"spider_hop_distance_spread")
	goal = Grid.inside(w.nearest_ant(pos).pos + Vector2.from_angle(angle) * far, Config.v(&"spider_edge"))
	go(&"hop", Config.v(&"spider_hop_time"))
	w.say(&"leap", pos, {"kind": kind})


func _land(w: World) -> void:
	go(&"pause", Config.v(&"spider_pause") + w.rnd() * Config.v(&"spider_pause_spread"))
	w.say(&"land", pos, {"kind": kind})
	hops += 1
	if hops % Config.n(&"spider_web_every") == 0:
		w.webs.append({"id": w.new_id(), "pos": pos, "r": Config.v(&"spider_web_radius"), "life": Config.v(&"web_life")})
		w.say(&"web", pos)


func warn() -> float:
	return near(state_d - state_t, Config.v(&"spider_tell")) if state == &"pause" else 0.0
