extends RefCounted
## What lies on the ground and acts on whoever stands there: silk, puddles, webs and traps.

const World := preload("res://src/sim/world.gd")
const Damage := preload("res://src/sim/damage.gd")
const Config := World.Config


## Silk slows and wears down enemies; puddles burn them; webs only slow the queen.
static func tick(w: World, dt: float) -> void:
	_wear(w, w.silk, Config.v(&"silk_dps") * w.mods.dmg_mul * dt, &"silk", Config.v(&"silk_slow_time"))
	_wear(w, w.puddles, Config.v(&"item_puddle_dps") * w.mods.dmg_mul * dt, &"puddle", 0.0)
	for list: Array[Dictionary] in [w.silk, w.puddles, w.webs]:
		_dry(list, dt)


## Hurts each enemy by [param amount] for every patch it stands on, and for every part of its body
## that does.
static func _wear(w: World, patches: Array[Dictionary], amount: float, src: StringName, slow: float) -> void:
	if patches.is_empty():
		return
	for e in w.enemies:
		if not e.exposed():
			continue
		var n := 0
		for patch in patches:
			n += e.parts_in(patch.pos, patch.r)
		if n > 0:
			e.slow_t = maxf(e.slow_t, slow)
			Damage.hurt_enemy(w, e, amount * n, src)


static func _dry(list: Array[Dictionary], dt: float) -> void:
	for i in range(list.size() - 1, -1, -1):
		list[i].life -= dt
		if list[i].life <= 0.0:
			list.remove_at(i)


## Spikes prick every ant; honey holds back enemies on foot.
static func tick_traps(w: World) -> void:
	for trap in w.room.traps:
		var at: Vector2 = trap.pos
		if trap.kind == "spike":
			if w.queen.pos.distance_to(at) < Config.v(&"trap_spike_radius"):
				Damage.hurt_queen(w, Config.n(&"trap_spike_damage"))
			for ant in w.workers:
				if ant.pos.distance_to(at) < Config.v(&"trap_spike_radius_workers"):
					Damage.hurt_worker(w, ant, 1.0)
		else:
			for e in w.enemies:
				if not e.fly and not e.boss and e.pos.distance_to(at) < Config.v(&"trap_honey_radius"):
					e.slow_t = maxf(e.slow_t, Config.v(&"trap_honey_time"))


## How much the ground under the queen slows her, as a factor of her speed.
static func grip(w: World) -> float:
	var k := 1.0
	for web in w.webs:
		if w.queen.pos.distance_to(web.pos) < web.r:
			k *= Config.v(&"web_slow")
			break
	for trap in w.room.traps:
		if trap.kind == "honey" and w.queen.pos.distance_to(trap.pos) < Config.v(&"trap_honey_radius"):
			k *= Config.v(&"trap_honey_slow")
			break
	return k
