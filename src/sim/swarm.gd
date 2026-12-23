extends RefCounted
## The colony: eggs, workers that follow the queen or go for her target, and companions.

const World := preload("res://src/sim/world.gd")
const Damage := preload("res://src/sim/damage.gd")
const Projectiles := preload("res://src/sim/projectiles.gd")
const Hints := preload("res://src/sim/hints.gd")
const Enemy := World.Enemy
const Worker := World.Worker
const Familiar := World.Familiar
const Config := World.Config

const RANK := 7               # followers per row behind the queen
const STILL := 1.0            # below this speed a companion keeps facing the same way


# ---- Numbers ------------------------------------------------------------------------------
## Adds a worker at [param at]. A full colony turns her into food, except one that is only
## [param temp]orary.
static func join(w: World, kind: String, at: Vector2, temp := false) -> void:
	if not temp and w.workers.size() >= w.worker_cap():
		w.food += Config.n(&"worker_surplus_food")
		return
	var ant := Worker.new()
	ant.id = w.new_id()
	ant.kind = kind
	ant.pos = at
	ant.temp = temp
	ant.hp = Config.v(&"soldier_hp") if kind in ["soldier", "honeypot"] else Config.v(&"worker_hp")
	w.workers.append(ant)
	w.stats.max_workers = maxi(w.stats.max_workers, w.workers.size())
	if w.workers.size() >= Config.n(&"unlock_jelly_workers"):
		w.unlock("jelly")


## Lays an egg, if there is room and food for it.
static func lay_egg(w: World) -> void:
	var q := w.queen
	if w.workers.size() + w.hatching.size() >= w.worker_cap():
		Hints.show(w, &"full")
		w.say(&"denied", q.pos)
		return
	if w.food < w.lay_cost():
		Hints.show(w, &"poor")
		w.say(&"denied", q.pos)
		return
	w.food -= w.lay_cost()
	w.hint_done[&"laid"] = true
	var at := q.pos - Vector2.from_angle(q.dir) * Config.v(&"swarm_egg_distance")
	add_egg(w, at)
	w.say(&"lay", at)


## Puts an egg down at [param at]; [param kind] is drawn when it hatches unless it is given.
static func add_egg(w: World, at: Vector2, kind := "") -> void:
	w.hatching.append({"id": w.new_id(), "pos": at, "t": 0.0, "dur": Config.v(&"hatch_time"), "twins": w.mods.jelly, "kind": kind})


## Lets eggs ripen and hatch.
static func tick_eggs(w: World, dt: float) -> void:
	for i in range(w.hatching.size() - 1, -1, -1):
		var egg := w.hatching[i]
		egg.t += dt
		if egg.t < egg.dur:
			continue
		w.hatching.remove_at(i)
		join(w, egg.kind if egg.kind != "" else _draw_kind(w), egg.pos)
		if egg.twins:
			join(w, _draw_kind(w), egg.pos + Vector2(Config.v(&"swarm_twin_gap"), 0))
		w.say(&"hatch", egg.pos)


static func _draw_kind(w: World) -> String:
	var options: Array = []
	for kind: String in ["soldier", "kamikaze", "nurse", "carrier"]:
		var weight := Config.v(StringName("swarm_weight_" + kind))
		if kind in ["nurse", "carrier"] and _count(w, kind) >= Config.n(&"swarm_helpers_max"):
			weight = 0.0
		options.append([kind, weight])
	return w.pick(options)


static func _count(w: World, kind: String) -> int:
	var n := 0
	for ant in w.workers:
		if ant.kind == kind:
			n += 1
	return n


## A queen who only fights through her swarm would be stuck in a room with nobody left to fight and
## no food to lay: after a while the colony sends her one soldier's egg.
static func rescue(w: World, dt: float) -> void:
	if not w.gifted("swarm") or w.enemies.is_empty() or _can_fight(w):
		w.helpless_t = 0.0
		return
	w.helpless_t += dt
	var delay := Config.v(&"swarm_rescue_delay")
	if delay > 0.0 and w.helpless_t >= delay:
		w.helpless_t = 0.0
		add_egg(w, w.queen.pos, "soldier")
		w.say(&"lay", w.queen.pos)


static func _can_fight(w: World) -> bool:
	return not w.hatching.is_empty() or w.food >= w.lay_cost() or _count(w, "soldier") + _count(w, "kamikaze") > 0


# ---- Workers ------------------------------------------------------------------------------
## Moves every worker, bites, explosions and care included. All of them act on the order given at
## the start of the step: a target felled by one still draws the blows of the others.
static func tick_workers(w: World, dt: float) -> void:
	var tgt := w.aimed()
	var place := 0
	for i in w.workers.size():
		var ant := w.workers[i]
		ant.cd -= dt
		ant.bite = maxf(0.0, ant.bite - dt)
		ant.inv = maxf(0.0, ant.inv - dt)
		if ant.regrow > 0.0:
			_regrow(w, ant, dt)
			continue
		ant.atk = tgt != null and (ant.kind == "soldier" or ant.kind == "kamikaze")
		if not ant.atk:
			_run_to(w, ant, _place_behind(w, place), 1.0, w.queen.dir, dt)
			place += 1
		elif ant.kind == "kamikaze":
			_dive(w, ant, tgt, dt)
		else:
			_harry(w, ant, tgt, i, dt)
		if ant.kind == "nurse" and not w.enemies.is_empty():
			_care(w, ant, dt)


static func _regrow(w: World, ant: Worker, dt: float) -> void:
	ant.regrow -= dt
	ant.atk = false
	var home := w.queen.pos - Vector2.from_angle(w.queen.dir) * Config.v(&"kamikaze_regrow_distance")
	ant.pos = ant.pos.lerp(home, minf(1.0, dt * Config.v(&"kamikaze_regrow_follow")))
	ant.speed = 0.0
	if ant.regrow <= 0.0:
		ant.regrow = 0.0
		w.say(&"hatch", ant.pos)


## Followers stand in rows of seven behind the queen, fanned out from the middle.
static func _place_behind(w: World, place: int) -> Vector2:
	var slot := place % RANK
	var off := 0.0
	if slot > 0:
		off = Config.v([&"swarm_fan_inner", &"swarm_fan_middle", &"swarm_fan_outer"][(slot - 1) >> 1]) * (-1.0 if slot % 2 == 1 else 1.0)
	@warning_ignore("integer_division")
	var far := Config.v(&"swarm_follow_distance") + (place / RANK) * Config.v(&"swarm_row_gap") + (place % 2) * Config.v(&"swarm_stagger")
	return w.queen.pos + Vector2.from_angle(w.queen.dir + PI + off) * far


static func _run_to(w: World, ant: Worker, goal: Vector2, haste: float, rest_dir: float, dt: float) -> void:
	var to := goal - ant.pos
	var far := to.length()
	if far <= Config.v(&"swarm_arrive"):
		ant.speed = 0.0
		ant.dir = rest_dir
		return
	ant.speed = minf(Config.v(&"worker_speed") * w.mods.worker_speed_mul * haste, far * Config.v(&"swarm_ease"))
	ant.pos += to / far * ant.speed * dt
	ant.dir = to.angle()
	ant.walk += ant.speed * dt / Config.v(&"worker_stride")


static func _dive(w: World, ant: Worker, tgt: Enemy, dt: float) -> void:
	if ant.pos.distance_to(tgt.pos) < tgt.r + Config.v(&"kamikaze_reach"):
		explode(w, ant)
		return
	_run_to(w, ant, tgt.pos, Config.v(&"kamikaze_haste"), (tgt.pos - ant.pos).angle(), dt)


## Soldiers circle their prey and bite as soon as they can.
static func _harry(w: World, ant: Worker, tgt: Enemy, index: int, dt: float) -> void:
	var around := w.t * Config.v(&"soldier_circle_speed") + index * Config.v(&"soldier_circle_gap")
	var goal := tgt.pos + Vector2.from_angle(around) * (tgt.r + Config.v(&"soldier_circle_distance"))
	if ant.cd <= 0.0 and ant.pos.distance_to(tgt.pos) < tgt.r + Config.v(&"soldier_reach"):
		ant.cd = Config.v(&"soldier_bite") * w.mods.worker_rate_mul
		ant.bite = Config.v(&"soldier_bite_time")
		var amount: float = Config.v(&"soldier_damage") * w.mods.worker_dmg_mul
		if tgt == w.wall:
			Damage.hit_wall(w, amount)
		else:
			Damage.hurt_enemy(w, tgt, amount, &"worker")
	_run_to(w, ant, goal, 1.0, (tgt.pos - ant.pos).angle(), dt)


## Blows [param ant] up. She comes back after a while.
static func explode(w: World, ant: Worker) -> void:
	var fire: bool = w.mods.fire_eggs
	var reach := Config.v(&"kamikaze_radius") * (Config.v(&"item_fireeggs_radius") if fire else 1.0)
	var amount: float = Config.v(&"kamikaze_damage") * (Config.v(&"item_fireeggs_damage") if fire else 1.0) * w.mods.worker_dmg_mul
	w.say(&"boom", ant.pos, {"radius": reach})
	w.say(&"shake", ant.pos, {"power": Config.v(&"shake_kamikaze")})
	for e in w.enemies:
		if e.exposed() and e.parts_in(ant.pos, reach) > 0:
			Damage.hurt_enemy(w, e, amount, &"worker")
	if w.wall_up() and w.wall.pos.distance_to(ant.pos) < reach + Config.v(&"kamikaze_wall_reach"):
		Damage.hit_wall(w, w.wall.hp)
	ant.regrow = Config.v(&"kamikaze_regrow") * (Config.v(&"item_fireeggs_regrow") if fire else 1.0)
	ant.atk = false
	ant.speed = 0.0
	ant.pos = w.queen.pos


static func _care(w: World, ant: Worker, dt: float) -> void:
	ant.heal += dt
	if ant.heal >= Config.v(&"nurse_heal_every"):
		ant.heal = 0.0
		w.heal(1)


# ---- Companions ---------------------------------------------------------------------------
## Moves the companions and lets them fight.
static func tick_familiars(w: World, dt: float) -> void:
	for i in w.familiars.size():
		var pet := w.familiars[i]
		pet.cd = maxf(0.0, pet.cd - dt)
		var from := pet.pos
		if pet.kind == "firefly":
			_circle(w, pet, i)
		else:
			_trail(w, pet, i, dt)
		var moved := pet.pos - from
		pet.speed = moved.length() / dt
		pet.walk += pet.speed * dt / Config.v(&"worker_stride")
		var tgt := w.aimed()
		if pet.kind == "spitter" and tgt != null:
			pet.dir = (tgt.pos - pet.pos).angle()
		elif pet.speed > STILL:
			pet.dir = moved.angle()


static func _circle(w: World, pet: Familiar, index: int) -> void:
	pet.pos = w.queen.pos + Vector2.from_angle(index - w.t * Config.v(&"familiar_firefly_speed")) * Config.v(&"familiar_firefly_distance")
	for e in w.enemies:
		if e.exposed() and e.firefly_ready <= w.t and e.parts_in(pet.pos, Config.v(&"familiar_firefly_reach")) > 0:
			e.firefly_ready = w.t + Config.v(&"familiar_firefly_every")
			Damage.hurt_enemy(w, e, Config.v(&"familiar_firefly_damage"), &"orbit")


static func _trail(w: World, pet: Familiar, index: int, dt: float) -> void:
	var side := Config.v(&"familiar_side") * (1.0 if index % 2 == 1 else -1.0)
	var far := Config.v(&"familiar_distance") + index * Config.v(&"familiar_gap")
	var home := w.queen.pos + Vector2.from_angle(w.queen.dir + PI + side) * far
	pet.pos = pet.pos.lerp(home, minf(1.0, dt * Config.v(&"familiar_follow")))
	var tgt := w.aimed()
	if pet.kind == "spitter" and tgt != null and pet.cd <= 0.0:
		pet.cd = Config.v(&"familiar_spit_every")
		var jet := {"speed": Config.v(&"familiar_spit_speed"), "dmg": Config.v(&"fam_damage"), "life": Config.v(&"familiar_spit_life")}
		Projectiles.spit(w, pet.pos, (tgt.pos - pet.pos).angle(), jet)
