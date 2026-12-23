extends "res://src/sim/foes/boss.gd"
## Mantis: keeps a blade's length from the queen, slashes seven jets of venom in an arc, and leaps
## near her; the landing shakes the ground.

var _fan_cd := 0.0
var _leap_cd := 0.0
var _goal := Vector2.ZERO


func moves() -> Dictionary:
	return {&"walk": [&"leap"], &"leap": [&"walk"]}


func born(w: World) -> void:
	super(w)
	_fan_cd = Config.v(&"mantis_fan_first")
	_leap_cd = Config.v(&"mantis_leap_every")


func act(w: World, dt: float) -> void:
	_fan_cd -= dt
	_leap_cd -= dt
	if state == &"walk":
		_step(w, dt)
	if _fan_cd <= 0.0:
		_fan_cd = by_phase(&"mantis_fan_every", &"mantis_fan_every2")
		Projectiles.throw_fan(w, pos, aim_at_queen(w), Config.n(&"mantis_fan_jets"), Config.v(&"mantis_fan_gap"), Config.v(&"mantis_fan_speed"), "venom")
	if state == &"walk" and _leap_cd <= 0.0:
		_leap(w)
	elif state == &"leap":
		pos = pos.lerp(_goal, minf(1.0, dt * Config.v(&"mantis_leap_pull")))
		if done():
			go(&"walk")
			w.say(&"land", pos, {"kind": kind})
			Projectiles.slam(w, pos, Config.v(&"mantis_wave"), &"shake_mantis")


func _step(w: World, dt: float) -> void:
	var angle := aim_at_queen(w)
	var far := pos.distance_to(w.queen.pos)
	var toward := 1.0 if far > Config.v(&"mantis_far") else -1.0 if far < Config.v(&"mantis_near") else 0.0
	var fast := by_phase(&"mantis_speed", &"mantis_speed2") * pace(w)
	Grid.slide(w.room, self, Vector2.from_angle(angle) * toward * fast * dt, r)
	walk += absf(toward) * fast * dt / Config.v(&"foe_stride")
	dir = angle


func _leap(w: World) -> void:
	_leap_cd = Config.v(&"mantis_leap_every")
	var off := Vector2((w.rnd() - 0.5) * Config.v(&"mantis_leap_spread_x"), (w.rnd() - 0.5) * Config.v(&"mantis_leap_spread_y"))
	_goal = Grid.inside(w.queen.pos + off, Config.v(&"mantis_edge"))
	go(&"leap", Config.v(&"mantis_leap_time"))
	w.say(&"leap", pos, {"kind": kind})


func warn() -> float:
	var window := Config.v(&"mantis_tell")
	var strike := progress() if state == &"leap" else near(_leap_cd, window)
	return maxf(near(_fan_cd, window), strike)
