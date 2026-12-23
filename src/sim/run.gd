extends "res://src/sim/world.gd"
## One run of Fourmilière. Fill [member World.input], call [method step] sixty times a second, read
## the state, listen to the signal [signal World.cue]. No node, no colour and no sound in here: the
## same ant, seed and inputs always give the same run. Contract: design/rebuild64.md.

const Collect := preload("res://src/sim/collect.gd")
const Pilot := preload("res://src/sim/pilot.gd")
const FloorPlan := preload("res://src/sim/floor_plan.gd")
const Foe := preload("res://src/sim/foes/foe.gd")
const Furnish := preload("res://src/sim/furnish.gd")
const Grid := preload("res://src/sim/grid.gd")
const Ground := preload("res://src/sim/ground.gd")
const Hints := preload("res://src/sim/hints.gd")
const Items := preload("res://src/sim/items.gd")
const Loot := preload("res://src/sim/loot.gd")
const Projectiles := preload("res://src/sim/projectiles.gd")
const Rooms := preload("res://src/sim/rooms.gd")
const Swarm := preload("res://src/sim/swarm.gd")
const Weapon := preload("res://src/sim/weapon.gd")

## Loaded with the run, so that the first enemy of a kind never costs a frame. They are born by
## name in encounters.gd.
const KINDS := [
	preload("res://src/sim/foes/termite.gd"), preload("res://src/sim/foes/nasute.gd"), preload("res://src/sim/foes/beetle.gd"),
	preload("res://src/sim/foes/spider.gd"), preload("res://src/sim/foes/wasp.gd"), preload("res://src/sim/foes/gnat.gd"),
	preload("res://src/sim/foes/worm.gd"), preload("res://src/sim/foes/roller.gd"), preload("res://src/sim/foes/centi.gd"),
	preload("res://src/sim/foes/rhino.gd"), preload("res://src/sim/foes/tqueen.gd"), preload("res://src/sim/foes/mantis.gd"),
	preload("res://src/sim/foes/wqueen.gd"),
]

var _opening := true          # the first step tells what happened before anyone could listen


## Starts a run with the ant [param ant_id] and the seed [param run_seed]. [param unlocked] is the
## set of item ids the run may offer; new unlocks are added to it and [param on_save] is called.
func _init(ant_id: String, run_seed: int, unlocked: Dictionary, on_save: Callable) -> void:
	char_id = ant_id
	seed_value = run_seed
	rng.seed = run_seed
	traits = Content.CHARS[ant_id]
	_unlocked = unlocked
	_on_save = on_save
	Loot.fill_pool(self, unlocked)
	queen.id = new_id()
	queen.r = Config.v(&"queen_radius")
	queen.max_hp = traits.hearts * 2
	queen.hp = queen.max_hp
	recompute()
	if gifted("swarm"):
		for i in Config.n(&"reine_soldiers"):
			Swarm.join(self, "soldier", Room.CENTRE)
		Swarm.join(self, "kamikaze", Room.CENTRE)
	_dig_floor(1)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for r in rooms:
			r.release()


# ---- The step -----------------------------------------------------------------------------
## Moves the run on by [param dt] seconds. The presses in [member World.input] are used up.
func step(dt: float) -> void:
	if over:
		return
	if _opening:
		_opening = false
		say(&"floor", queen.pos, {"n": floor_n})
		say(&"room", Room.CENTRE, {"type": room.type})
	t += dt
	_tick_timers(dt)
	if fade != null:
		_fall(dt)
	elif trans != null:
		_change_room(dt)
	elif dying > 0.0:
		_die(dt)
	elif win_t > 0.0:
		_win(dt)
	else:
		_play(dt)
	input.clear_presses()


func _play(dt: float) -> void:
	Pilot.aim(self)
	if input.lay and gifted("swarm"):
		Swarm.lay_egg(self)
	if input.active:
		Items.use_active(self)
	var vel := Pilot.walk(self, dt)
	var side := Pilot.exit_side(self)
	if side != "":
		trans = {"from": room, "to": room.doors[side], "dir": side, "t": 0.0}
		return
	Weapon.tick(self, vel.length() <= Pilot.STILL, dt)
	Swarm.tick_workers(self, dt)
	Swarm.tick_familiars(self, dt)
	Ground.tick_traps(self)
	for e: Foe in enemies:
		if not e.dead:
			e.tick(self, dt)
	_push_apart()
	Projectiles.tick_shots(self, dt)
	Projectiles.tick_eshots(self, dt)
	Projectiles.tick_waves(self, dt)
	Ground.tick(self, dt)
	Collect.tick_pickups(self, dt)
	Collect.tick_chests(self)
	Collect.tick_pedestals(self)
	Swarm.tick_eggs(self, dt)
	_bury_dead()
	Swarm.rescue(self, dt)
	Rooms.check_clear(self, dt)
	_check_trapdoor()


func _tick_timers(dt: float) -> void:
	_tick_banner(dt)
	Hints.tick(self, dt)
	rage_t = maxf(0.0, rage_t - dt)
	if wall != null:
		wall.hit_t = maxf(0.0, wall.hit_t - dt)
	if shield_t > 0.0:
		shield_t = maxf(0.0, shield_t - dt)
		if shield_t == 0.0:
			say(&"shield_end", queen.pos)


func _tick_banner(dt: float) -> void:
	if banners.is_empty():
		return
	var b := banners[0]
	if banners.size() > 1:
		b.dur = minf(b.dur, Config.v(&"time_banner_queued"))
	b.t += dt
	if b.t > b.dur:
		banners.pop_front()


## Enemies do not stand on each other.
func _push_apart() -> void:
	for i in enemies.size():
		var a := enemies[i]
		if a.boss:
			continue
		for j in range(i + 1, enemies.size()):
			var b := enemies[j]
			var gap := b.pos - a.pos
			var overlap := a.r + b.r - gap.length()
			if b.boss or overlap <= 0.0 or gap == Vector2.ZERO:
				continue
			var push := gap.normalized() * overlap * 0.5
			Grid.slide(room, a, -push, a.r)
			Grid.slide(room, b, push, b.r)


func _bury_dead() -> void:
	for i in range(enemies.size() - 1, -1, -1):
		if enemies[i].dead:
			enemies.remove_at(i)
	for i in range(workers.size() - 1, -1, -1):
		if workers[i].dead:
			workers.remove_at(i)
	if target != null and target.dead:
		target = null


# ---- Changing place -----------------------------------------------------------------------
func _change_room(dt: float) -> void:
	trans.t = minf(1.0, trans.t + dt / Config.v(&"time_door"))
	if trans.t >= 1.0:
		var to: Room = trans.to
		var side: String = Room.OPPOSITE[trans.dir]
		trans = null
		Rooms.enter(self, to, side)


## The trapdoor takes the queen as soon as she stands on it; if it opened under her feet she has
## to step off first, so that she never loses the boss's item by accident.
func _check_trapdoor() -> void:
	if not room.trapdoor or dying > 0.0:
		return
	var on_it := queen.pos.distance_to(Room.TRAPDOOR_AT) < Config.v(&"room_trapdoor_radius")
	if on_it and trapdoor_armed:
		fade = {"t": 0.0}
		say(&"fall", Room.TRAPDOOR_AT)
	trapdoor_armed = not on_it


func _fall(dt: float) -> void:
	var before: float = fade.t
	fade.t += dt
	var landing := Config.v(&"time_fade_floor")
	if before < landing and fade.t >= landing:
		_descend()
	if fade.t >= Config.v(&"time_fade"):
		fade = null


func _descend() -> void:
	stats.floor = floor_n + 1
	_dig_floor(floor_n + 1)
	say(&"floor", queen.pos, {"n": floor_n})


func _dig_floor(n: int) -> void:
	floor_n = n
	queen.pos = Room.CENTRE
	for r in rooms:
		r.release()
	rooms = FloorPlan.generate(rng, n)
	for r in rooms:
		Furnish.fill(self, r)
	if mods.map:   # the map of every floor, but only the first secret room
		for r in rooms:
			r.seen = true
	Rooms.enter(self, rooms[0], "")
	announce(Content.FLOOR_NAME[n], Content.FLOOR_SUB[n], "gold")


# ---- The end ------------------------------------------------------------------------------
func _die(dt: float) -> void:
	dying = maxf(0.0, dying - dt)
	if dying == 0.0:
		over = true
		say(&"over", queen.pos)


func _win(dt: float) -> void:
	win_t = maxf(0.0, win_t - dt)
	if win_t == 0.0:
		over = true
		say(&"win", queen.pos)


# ---- For the interface --------------------------------------------------------------------
## The line of advice to show, or "".
func hint_text() -> String:
	return Hints.text(self)


## The pedestal or shop stand close enough to read, or null.
func near_offer() -> Variant:
	return Collect.near_offer(self)


## Where the orbiting drop is, when the queen has it (mods.orbit).
func orbit_at() -> Vector2:
	return Weapon.orbit_at(self)
