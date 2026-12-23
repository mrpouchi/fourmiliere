extends "res://src/sim/foes/boss.gd"
## Centipede: roams from point to point, coils up, lunges at the queen. Below half its life it is
## faster and throws a ring of venom. Every ring of its body can be hit and hurts by touch.

var segs: Array[Dictionary] = []  # {pos, dir}, from the head back

var _goal := Vector2.ZERO
var _goal_t := 0.0
var _venom_cd := 0.0


func life_key() -> StringName:
	return &"centipede_hp"


func moves() -> Dictionary:
	return {&"roam": [&"wind"], &"wind": [&"lunge"], &"lunge": [&"roam"]}


func born(w: World) -> void:
	super(w)
	state = &"roam"
	state_d = Config.v(&"centi_first_lunge")
	dir = 0.0
	_goal = Vector2(Config.v(&"centi_first_goal_x"), Config.v(&"centi_first_goal_y"))
	_venom_cd = Config.v(&"centi_venom_first")
	for i in Config.n(&"centi_segments"):
		segs.append({"pos": pos - Vector2((i + 1) * Config.v(&"centi_segment_gap"), 0), "dir": 0.0})


func act(w: World, dt: float) -> void:
	var fast := 0.0
	match state:
		&"roam":
			fast = _roam(w, dt)
		&"wind":
			fast = Config.v(&"centi_wind_speed")
			turn_to(aim_at_queen(w), Config.v(&"centi_wind_turn") * dt)
			if done():
				dir = aim_at_queen(w)
				go(&"lunge", Config.v(&"centi_lunge_time"))
		&"lunge":
			fast = Config.v(&"centi_lunge_speed")
			if done():
				_goal_t = 0.0
				go(&"roam", by_phase(&"centi_lunge_every", &"centi_lunge_every2"))
	_crawl(fast * pace(w), dt)
	_drag_body()
	if phase > 1:
		_venom_cd -= dt
		if _venom_cd <= 0.0:
			_venom_cd = Config.v(&"centi_venom_every")
			Projectiles.throw_ring(w, pos, dir, Config.n(&"centi_venom_jets"), Config.v(&"centi_venom_speed"), "venom")


func _roam(w: World, dt: float) -> float:
	_goal_t += dt
	if _goal_t > Config.v(&"centi_goal_time") or pos.distance_to(_goal) < Config.v(&"centi_goal_reach"):
		var edge := Vector2(Config.v(&"centi_goal_edge_x"), Config.v(&"centi_goal_edge_y"))
		_goal = edge + Vector2(w.rnd(), w.rnd()) * (Grid.SIZE - 2.0 * edge)
		_goal_t = 0.0
	turn_to((_goal - pos).angle(), Config.v(&"centi_turn") * dt)
	if done():
		go(&"wind", Config.v(&"centi_wind_time"))
	return by_phase(&"centi_speed", &"centi_speed2")


## Goes straight ahead and turns back from the walls like a ball.
func _crawl(fast: float, dt: float) -> void:
	var to := pos + Vector2.from_angle(dir) * fast * dt
	pos = Grid.inside(to, Config.v(&"centi_edge"))
	if pos.x != to.x:
		dir = PI - dir
	if pos.y != to.y:
		dir = -dir
	walk += fast * dt / Config.v(&"foe_stride")


## Each ring follows the one before it at a fixed distance.
func _drag_body() -> void:
	var gap := Config.v(&"centi_segment_gap")
	var ahead := pos
	for s in segs:
		var to: Vector2 = ahead - s.pos
		if to.length() > gap:
			s.pos = ahead - to.normalized() * gap
		s.dir = to.angle()
		ahead = s.pos


func warn() -> float:
	var ring := near(_venom_cd, Config.v(&"centi_tell")) if phase > 1 else 0.0
	return maxf(ring, progress() if state == &"wind" else 0.0)


# ---- A body in several parts --------------------------------------------------------------
func parts_in(at: Vector2, reach: float) -> int:
	var n := super(at, reach)
	var far := reach + Config.v(&"centi_segment_radius")
	for s in segs:
		if at.distance_to(s.pos) < far:
			n += 1
	return n


func gap(at: Vector2) -> float:
	var best := super(at)
	for s in segs:
		best = minf(best, at.distance_to(s.pos))
	return best


func touch(w: World) -> void:
	super(w)
	for s in segs:
		Damage.touch_workers(w, s.pos, Config.v(&"centi_segment_touch"))


func touches(at: Vector2, rad: float) -> bool:
	if pos.distance_to(at) < r + rad:
		return true
	var far := rad + Config.v(&"centi_segment_touch")
	for s in segs:
		if at.distance_to(s.pos) < far:
			return true
	return false
