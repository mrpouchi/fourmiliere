extends RefCounted
## Everything that flies: our acid, enemy glue and venom, and the rings of a slam.

const World := preload("res://src/sim/world.gd")
const Damage := preload("res://src/sim/damage.gd")
const Grid := preload("res://src/sim/grid.gd")
const Enemy := World.Enemy
const Config := World.Config


# ---- Our acid -----------------------------------------------------------------------------
## Sends one jet from [param at]. [param how] gives speed, dmg and life, and may give bounce,
## pierce, kind, big and amber.
static func spit(w: World, at: Vector2, angle: float, how: Dictionary) -> void:
	w.shots.append({
		"id": w.new_id(), "pos": at, "vel": Vector2.from_angle(angle) * how.speed, "dmg": how.dmg, "life": how.life,
		"bounce": how.get("bounce", 0), "pierce": how.get("pierce", 1), "kind": how.get("kind", ""), "big": how.get("big", false),
		"amber": how.get("amber", false), "venom": w.mods.venom or w.mods.corrode, "hit": [],
	})


## Moves our jets and resolves what they touch.
static func tick_shots(w: World, dt: float) -> void:
	var tgt := w.aimed()
	for i in range(w.shots.size() - 1, -1, -1):
		var s := w.shots[i]
		s.life -= dt
		if w.mods.homing and tgt != null:
			_steer(s, tgt.pos, dt)
		if s.life <= 0.0 or _meets_wall(w, s, dt) or _meets_enemy(w, s):
			w.say(&"acid", s.pos, {"kind": s.kind, "big": s.big})
			if w.mods.puddle:
				var life := Config.v(&"item_puddle_life")
				w.puddles.append({"id": w.new_id(), "pos": s.pos, "r": Config.v(&"item_puddle_radius"), "life": life, "dur": life})
			w.shots.remove_at(i)


static func _steer(s: Dictionary, goal: Vector2, dt: float) -> void:
	var vel: Vector2 = s.vel
	var turn := Config.v(&"item_homing_turn") * dt
	s.vel = vel.rotated(clampf(vel.angle_to(goal - s.pos), -turn, turn))


## Moves the jet; true when it ends on a wall. A bouncing jet turns back instead.
static func _meets_wall(w: World, s: Dictionary, dt: float) -> bool:
	var from: Vector2 = s.pos
	var to: Vector2 = from + s.vel * dt
	if w.wall_up() and w.wall.pos.distance_to(to) < Config.v(&"secret_wall_shot_reach"):
		Damage.hit_wall(w, s.dmg)
		return true
	for axis in 2:
		var side := from
		side[axis] = to[axis]
		if not Grid.solid_at(w.room, side):
			continue
		if s.bounce <= 0:
			return true
		s.bounce -= 1
		s.vel[axis] = -s.vel[axis]
		to[axis] = from[axis]
	s.pos = to
	return false


## Hurts the enemies under the jet; true when it has gone through all it could.
static func _meets_enemy(w: World, s: Dictionary) -> bool:
	var reach := Config.v(&"acid_reach")
	for e in w.enemies:
		if e.parts_in(s.pos, reach) == 0 or not e.exposed() or e in s.hit:
			continue
		s.hit.append(e)
		_burn(w, s, e)
		s.pierce -= 1
		if s.pierce <= 0:
			return true
	return false


static func _burn(w: World, s: Dictionary, e: Enemy) -> void:
	Damage.hurt_enemy(w, e, s.dmg, &"acid", s.pos)
	if w.mods.corrode:
		e.corrode_t = Config.v(&"item_corrode_time")
	if w.mods.sticky:
		e.slow_t = Config.v(&"item_sticky_time")
	if w.mods.heavy and not e.boss and not e.dead:
		Grid.slide(w.room, e, s.vel.normalized() * Config.v(&"item_heavy_push"), e.r)
	if w.mods.explosive:
		var reach := Config.v(&"item_explosive_radius")
		w.say(&"boom", s.pos, {"radius": reach})
		Damage.splash(w, s.pos, reach, s.dmg * Config.v(&"item_explosive_damage"), &"blast", e)


# ---- Enemy fire ---------------------------------------------------------------------------
## Throws one blob of [param kind] (glue or venom) from [param at].
static func throw(w: World, at: Vector2, angle: float, speed: float, kind: String) -> void:
	var way := Vector2.from_angle(angle)
	w.eshots.append({"id": w.new_id(), "pos": at + way * Config.v(&"eshot_muzzle"), "vel": way * speed, "kind": kind, "life": Config.v(&"eshot_life")})


## Throws [param count] blobs side by side, [param gap] radians apart, centred on [param angle].
static func throw_fan(w: World, at: Vector2, angle: float, count: int, gap: float, speed: float, kind: String) -> void:
	for i in count:
		throw(w, at, angle + (i - (count - 1) * 0.5) * gap, speed, kind)
	w.say(&"glue", at, {"dir": angle, "kind": kind})


## Throws [param count] blobs all around, the first one toward [param angle].
static func throw_ring(w: World, at: Vector2, angle: float, count: int, speed: float, kind: String) -> void:
	for i in count:
		throw(w, at, angle + i * TAU / count, speed, kind)
	w.say(&"glue", at, {"dir": angle, "kind": kind})


## Moves enemy blobs; each one ends on a wall or on the first ant it meets.
static func tick_eshots(w: World, dt: float) -> void:
	for i in range(w.eshots.size() - 1, -1, -1):
		var s := w.eshots[i]
		s.life -= dt
		s.pos += s.vel * dt
		if s.life <= 0.0 or Grid.solid_at(w.room, s.pos) or _guarded(w, s) or _meets_ant(w, s):
			w.eshots.remove_at(i)


## With the guard pheromone, workers that are not attacking stop blobs with their bodies unharmed.
static func _guarded(w: World, s: Dictionary) -> bool:
	if not w.mods.guard:
		return false
	for ant in w.workers:
		if not ant.atk and ant.present() and ant.pos.distance_to(s.pos) < Config.v(&"item_guard_reach"):
			ant.bite = Config.v(&"item_guard_bite_time")
			return true
	return false


static func _meets_ant(w: World, s: Dictionary) -> bool:
	var rad := Config.v(&"eshot_radius")
	for ant in w.workers:
		if ant.present() and ant.inv <= 0.0 and ant.pos.distance_to(s.pos) < rad + Config.v(&"eshot_worker_reach"):
			Damage.hurt_worker(w, ant, 1.0)
			return true
	if w.queen.pos.distance_to(s.pos) >= rad + w.queen.r - Config.v(&"foe_graze"):
		return false
	Damage.hurt_queen(w, Config.n(&"enemy_contact"))
	return w.queen.inv > 0.0 or w.queen.dash_t <= 0.0  # a dash goes through


# ---- Slams --------------------------------------------------------------------------------
## Starts a ring that grows from [param at] up to [param reach].
static func slam(w: World, at: Vector2, reach: float, shake: StringName) -> void:
	w.waves.append({"id": w.new_id(), "pos": at, "r": Config.v(&"wave_start"), "max": reach, "hit": false})
	w.say(&"slam", at)
	w.say(&"shake", at, {"power": Config.v(shake)})


## Spreads the rings; each one hurts the queen once at most, as it passes under her.
static func tick_waves(w: World, dt: float) -> void:
	for i in range(w.waves.size() - 1, -1, -1):
		var ring := w.waves[i]
		ring.r += Config.v(&"wave_speed") * dt
		if not ring.hit and absf(w.queen.pos.distance_to(ring.pos) - ring.r) < Config.v(&"wave_width"):
			ring.hit = true
			Damage.hurt_queen(w, Config.n(&"enemy_contact"))
		for ant in w.workers:
			if ant.present() and absf(ant.pos.distance_to(ring.pos) - ring.r) < Config.v(&"wave_width_workers"):
				Damage.hurt_worker(w, ant, 1.0)
		if ring.r > ring.max:
			w.waves.remove_at(i)
