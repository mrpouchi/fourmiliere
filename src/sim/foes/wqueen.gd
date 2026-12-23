extends "res://src/sim/foes/boss.gd"
## Wasp queen, the last boss: hovers at the back of the room, spits venom three by three, calls
## wasps, dives at the queen, and below half her life throws rings of venom.

var _spit_cd := 0.0
var _call_cd := 0.0
var _dive_cd := 0.0
var _ring_cd := 0.0


func _init() -> void:
	state = &"hover"
	fly = true


func life_key() -> StringName:
	return &"wasp_queen_hp"


func moves() -> Dictionary:
	return {&"hover": [&"dive"], &"dive": [&"hover"]}


func born(w: World) -> void:
	super(w)
	_spit_cd = Config.v(&"wqueen_spit_first")
	_call_cd = Config.v(&"wqueen_call_first")
	_dive_cd = Config.v(&"wqueen_dive_first")
	_ring_cd = Config.v(&"wqueen_ring_every")


func act(w: World, dt: float) -> void:
	_spit_cd -= dt
	_call_cd -= dt
	_dive_cd -= dt
	walk += dt * Config.v(&"wqueen_stride")
	if state == &"dive":
		_dive(dt)
	else:
		_hover(w, dt)
	if _spit_cd <= 0.0:
		_spit_cd = by_phase(&"wqueen_spit_every", &"wqueen_spit_every2")
		Projectiles.throw_fan(w, pos, aim_at_queen(w), Config.n(&"wqueen_spit_jets"), Config.v(&"wqueen_spit_gap"), Config.v(&"wqueen_spit_speed"), "venom")
	if _call_cd <= 0.0:
		_call_cd = Config.v(&"wqueen_call_every")
		_call(w)
	if phase > 1:
		_ring_cd -= dt
		if _ring_cd <= 0.0:
			_ring_cd = Config.v(&"wqueen_ring_every")
			Projectiles.throw_ring(w, pos, w.t, Config.n(&"wqueen_ring_jets"), Config.v(&"wqueen_ring_speed"), "venom")


func _hover(w: World, dt: float) -> void:
	var home := Vector2(Grid.SIZE.x * 0.5 + sin(w.t * Config.v(&"wqueen_sway_speed_x")) * Config.v(&"wqueen_sway_x"),
			Config.v(&"wqueen_home_y") + sin(w.t * Config.v(&"wqueen_sway_speed_y")) * Config.v(&"wqueen_sway_y"))
	pos = pos.lerp(home, minf(1.0, dt * Config.v(&"wqueen_hover_pull")))
	dir = aim_at_queen(w)
	if _dive_cd <= 0.0:
		_dive_cd = Config.v(&"wqueen_dive_every")
		heading = dir
		go(&"dive", Config.v(&"wqueen_dive_time"))


func _dive(dt: float) -> void:
	pos = Grid.inside(pos + Vector2.from_angle(heading) * Config.v(&"wqueen_dive_speed") * dt, Config.v(&"wqueen_edge"))
	dir = heading
	if done():
		go(&"hover")


func _call(w: World) -> void:
	if not may_summon(w):
		return
	for side: float in [-1.0, 1.0]:
		var at := pos + Vector2(side * Config.v(&"wqueen_call_x"), Config.v(&"wqueen_call_y"))
		Encounters.spawn(w, "wasp", Grid.inside(at, Config.v(&"wqueen_call_edge")))


func warn() -> float:
	var window := Config.v(&"wqueen_tell")
	var best := near(_spit_cd, window)
	if state == &"hover":
		best = maxf(best, near(_dive_cd, window))
	if phase > 1:
		best = maxf(best, near(_ring_cd, window))
	return best
