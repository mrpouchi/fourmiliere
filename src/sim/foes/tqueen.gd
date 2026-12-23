extends "res://src/sim/foes/boss.gd"
## Termite queen: sways at the back of the room, fans out glue and lays soldiers. In phase 2 she
## also throws nasutes and a spiral of glue; in phase 3 she drags herself after the queen.

var _age := 0.0
var _fan_cd := 0.0
var _brood_cd := 0.0
var _spiral_cd := 0.0
var _spiral_t := 0.0
var _spiral_angle := 0.0
var _spiral_wait := 0.0


func life_key() -> StringName:
	return &"termite_queen_hp"


func phases() -> Array[float]:
	return [Config.v(&"tqueen_phase2"), Config.v(&"tqueen_phase3")]


func moves() -> Dictionary:
	return {&"idle": [&"cast"], &"cast": [&"idle", &"cast"]}


func born(w: World) -> void:
	super(w)
	state = &"idle"
	dir = PI / 2
	_fan_cd = Config.v(&"tqueen_fan_first")
	_brood_cd = Config.v(&"tqueen_brood_first")
	_spiral_cd = Config.v(&"tqueen_spiral_first")


func act(w: World, dt: float) -> void:
	_age += dt
	walk += dt * Config.v(&"tqueen_stride")
	_move(w, dt)
	_fan(w, dt)
	_brood(w, dt)
	_spiral(w, dt)
	if state == &"idle" and warn() > 0.0:
		go(&"cast", Config.v(&"tqueen_tell"))
	elif state == &"cast" and warn() == 0.0 and _spiral_t <= 0.0:
		go(&"idle")


func _move(w: World, dt: float) -> void:
	if phase < 3:
		var home := Vector2(Grid.SIZE.x * 0.5 + sin(_age * Config.v(&"tqueen_sway_speed")) * Config.v(&"tqueen_sway"), Config.v(&"tqueen_home_y"))
		var most := Vector2(Config.v(&"tqueen_speed_x"), Config.v(&"tqueen_speed_y")) * dt
		pos += (home - pos).clamp(-most, most)
		return
	var edge := Config.v(&"tqueen_edge")
	var to := pos + Vector2.from_angle(aim_at_queen(w)) * Config.v(&"tqueen_crawl") * dt
	pos = to.clamp(Vector2(edge, edge), Vector2(Grid.SIZE.x - edge, Grid.SIZE.y - Config.v(&"tqueen_edge_bottom")))


func _fan(w: World, dt: float) -> void:
	_fan_cd -= dt
	if _fan_cd > 0.0:
		return
	_fan_cd = Config.v(&"tqueen_fan_every3" if phase == 3 else &"tqueen_fan_every")
	var mouth := pos + Vector2(0, Config.v(&"tqueen_mouth"))
	Projectiles.throw_fan(w, mouth, aim_at_queen(w), Config.n(&"tqueen_fan_jets"), Config.v(&"tqueen_fan_gap"), Config.v(&"glue_speed"), "glue")


func _brood(w: World, dt: float) -> void:
	_brood_cd -= dt
	if _brood_cd > 0.0:
		return
	_brood_cd = Config.v(&"tqueen_brood_every")
	if may_summon(w):
		_lay(w, "termite", -1.0)
		if phase > 1:
			_lay(w, "nasute", 1.0)


func _lay(w: World, child: String, side: float) -> void:
	var at := pos + Vector2(side * Config.v(&"tqueen_brood_x"), Config.v(&"tqueen_brood_y"))
	Encounters.spawn(w, child, Grid.inside(at, Config.v(&"tqueen_brood_edge")), Config.v(&"tqueen_brood_time"))


func _spiral(w: World, dt: float) -> void:
	if phase > 1:
		_spiral_cd -= dt
		if _spiral_cd <= 0.0 and _spiral_t <= 0.0:
			_spiral_t = Config.v(&"tqueen_spiral_time")
			_spiral_cd = Config.v(&"tqueen_spiral_every")
			go(&"cast", _spiral_t)
			w.say(&"glue", pos, {"dir": _spiral_angle, "kind": "glue"})
	if _spiral_t <= 0.0:
		return
	_spiral_t -= dt
	_spiral_wait += dt
	while _spiral_wait >= Config.v(&"tqueen_spiral_step"):
		_spiral_wait -= Config.v(&"tqueen_spiral_step")
		_spiral_angle += Config.v(&"tqueen_spiral_turn")
		for back: float in [0.0, PI]:
			Projectiles.throw(w, pos, _spiral_angle + back, Config.v(&"tqueen_spiral_speed"), "glue")


func warn() -> float:
	var window := Config.v(&"tqueen_tell")
	var best := maxf(near(_fan_cd, window), near(_brood_cd, window))
	if phase > 1 and _spiral_t <= 0.0:
		best = maxf(best, near(_spiral_cd, window))
	return best


## She is too slow for the head start of the other bosses to matter.
func touches(at: Vector2, rad: float) -> bool:
	return pos.distance_to(at) < r + rad
