extends "res://src/sim/foes/foe.gd"
## Base of the bosses: they hunt the queen herself, change phase as they weaken, shrug off part of
## what slows others and hurt at full reach.

const Encounters := preload("res://src/sim/encounters.gd")


func born(_w: World) -> void:
	r = Config.v(StringName(kind + "_radius"))
	hp = Config.v(life_key())
	max_hp = hp


## Tuning key of its life.
func life_key() -> StringName:
	return StringName(kind + "_hp")


## Life left, 0..1, under which each new phase starts.
func phases() -> Array[float]:
	return [Config.v(&"boss_phase2")]


func tick(w: World, dt: float) -> void:
	if spawn_t <= 0.0:
		phase = 1
		for limit in phases():
			if hp < max_hp * limit:
				phase += 1
	super(w, dt)


func pace(_w: World) -> float:
	return Config.v(&"boss_slow") if slow_t > 0.0 else 1.0


## Direction of the queen.
func aim_at_queen(w: World) -> float:
	return (w.queen.pos - pos).angle()


## [param first] in phase 1, [param later] after that: many timers and speeds go by pairs.
func by_phase(first: StringName, later: StringName) -> float:
	return Config.v(first if phase == 1 else later)


## True while there are few enough enemies around for the boss to call more.
func may_summon(w: World) -> bool:
	return w.minions() < Config.n(&"boss_minions_max")


func touch(w: World) -> void:
	if touches(w.queen.pos, w.queen.r):
		Damage.hurt_queen(w, Config.n(&"boss_contact"))
	Damage.touch_workers(w, pos, r)


## True when its body, where the step began, meets a circle of radius [param rad] at [param at].
func touches(at: Vector2, rad: float) -> bool:
	return stood.distance_to(at) < r + rad
