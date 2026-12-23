extends "res://src/sim/actors/enemy.gd"
## Base of every enemy and boss: the clock of its states, the timers all share, its steps, its
## fire and the harm it does by touch. A foe lists the states each of its states may lead to in
## [method moves], acts in [method act], and says in [method warn] how close its next attack is.

const World := preload("res://src/sim/world.gd")
const Damage := preload("res://src/sim/damage.gd")
const Grid := preload("res://src/sim/grid.gd")
const Projectiles := preload("res://src/sim/projectiles.gd")
const Actor := World.Actor
const Config := World.Config

var cd := 0.0                 # seconds before the next attack may start
var heading := 0.0            # direction an attack has committed to
var stood := Vector2.ZERO     # where it was when the step began
var quirk := 0.0              # 0..TAU, so that two of a kind do not move alike


# ---- To override --------------------------------------------------------------------------
## The states each state may lead to.
func moves() -> Dictionary:
	return {}


## Body and life. Called once, before the first step.
func born(w: World) -> void:
	r = Config.v(StringName(kind + "_radius"))
	hp = Config.v(StringName(kind + "_hp"))
	if w.floor_n >= 2:
		hp *= Config.v(&"floor2_hp")
	if w.floor_n == 3:
		hp *= Config.v(&"floor3_hp")
	max_hp = hp
	cd = Config.v(&"foe_first_attack") + w.rnd() * Config.v(&"foe_first_attack_spread")
	quirk = w.rnd() * TAU


## One step of behaviour.
@warning_ignore("unused_parameter")
func act(w: World, dt: float) -> void:
	pass


## How close the next attack is, 0..1. Read after [method act].
func warn() -> float:
	return 0.0


# ---- The clock ----------------------------------------------------------------------------
## One step of life.
func tick(w: World, dt: float) -> void:
	flash = maxf(0.0, flash - dt)
	corrode_t = maxf(0.0, corrode_t - dt)
	slow_t = maxf(0.0, slow_t - dt)
	if spawn_t > 0.0:
		spawn_t = maxf(0.0, spawn_t - dt)
		return
	state_t += dt
	cd -= dt
	stood = pos
	act(w, dt)
	speed = pos.distance_to(stood) / dt
	tell = clampf(warn(), 0.0, 1.0)
	if not under and not dead:
		touch(w)


## Changes state, for [param seconds] (0 when it has no set end).
func go(next: StringName, seconds := 0.0) -> void:
	if not next in moves().get(state, []):
		push_error("%s cannot go from %s to %s" % [kind, state, next])
	state = next
	state_t = 0.0
	state_d = maxf(0.0, seconds)


## True when the time planned for the state is spent.
func done() -> bool:
	return state_t >= state_d


## 0..1 progress through a state that has a set end.
func progress() -> float:
	return clampf(state_t / state_d, 0.0, 1.0) if state_d > 0.0 else 1.0


## 0 until [param left] seconds is shorter than [param window], then up to 1 when it runs out.
static func near(left: float, window: float) -> float:
	return clampf(1.0 - left / window, 0.0, 1.0)


# ---- Body ---------------------------------------------------------------------------------
## Factor on its speed: slowed by glue, silk and honey, faster on lower floors.
func pace(w: World) -> float:
	var k := Config.v(&"foe_slow") if slow_t > 0.0 else 1.0
	if w.floor_n >= 2:
		k *= Config.v(&"floor2_speed")
	if w.floor_n == 3:
		k *= Config.v(&"floor3_speed")
	return k


## Moves by [param vel] and faces that way. Returns true when a wall or a rock stopped it.
func run(w: World, vel: Vector2, dt: float) -> bool:
	if vel == Vector2.ZERO:
		return false
	var hit := false
	if fly:
		pos = Grid.inside(pos + vel * dt, Config.v(&"foe_flyer_edge"))
	else:
		hit = Grid.slide(w.room, self, vel * dt, r)
	dir = vel.angle()
	walk += vel.length() * dt / Config.v(&"foe_stride")
	return hit


## Turns toward [param angle] by [param most] radians at most.
func turn_to(angle: float, most: float) -> void:
	dir += clampf(angle_difference(dir, angle), -most, most)


## Hurts the queen and the workers it touches. The queen is spared until the step after a foe has
## reached her: the player sees it arrive first, which matters against fast chargers.
func touch(w: World) -> void:
	if stood.distance_to(w.queen.pos) < r + w.queen.r - Config.v(&"foe_graze"):
		Damage.hurt_queen(w, Config.n(&"enemy_contact"))
	Damage.touch_workers(w, pos, r)
