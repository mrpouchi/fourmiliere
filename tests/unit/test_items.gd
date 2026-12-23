extends "res://tests/support/suite.gd"
## One test per item: what the player sees change when she owns it. The name is test_item_<id>.

const Clearing := preload("res://src/sim/clearing.gd")
const Damage := preload("res://src/sim/damage.gd")
const Items := preload("res://src/sim/items.gd")
const Loot := preload("res://src/sim/loot.gd")
const Swarm := preload("res://src/sim/swarm.gd")

const PREY := Vector2(136, 20)  # straight above the queen


func test_every_item_has_its_test_and_its_words() -> void:
	same(Content.ITEMS.size(), 50, "items")
	for id: String in Content.ITEMS:
		var it: Dictionary = Content.ITEMS[id]
		check(has_method("test_item_" + id), "%s is tested" % id)
		check(it.name != "" and it.desc != "" and it.pool in ["all", "acid", "swarm"], "%s is described" % id)
		between(it.rarity, 0, Content.RARITY.size() - 1, id + " rarity")
	for id: String in Content.LOCKED:
		check(Content.UNLOCK_HINT.has(id), "%s says how to unlock it" % id)


func test_taking_an_item_is_told() -> void:
	var run := arena()
	Items.grant(run, "sucre")
	same(heard_once_at_least(&"item"), {"id": "sucre", "rarity": 0}, "cue")
	same(run.banners[0].title, "Sucre de canne", "title")
	same(run.banners[0].tone, "r0", "tone")
	Items.grant(run, "bomb")
	same(run.banners[1].sub, Content.ITEMS.bomb.desc + " (F ou clic droit)", "an active item says how to use it")


# ---- Helpers ------------------------------------------------------------------------------
## A run where the queen owns [param id].
func _with(id: String, ant := "cracheuse") -> Run:
	var run := arena(ant)
	Items.grant(run, id)
	hush()
	return run


## Damage dealt to a target in [param duration] seconds of spitting.
func _harm(run: Run, duration := 4.0) -> float:
	var prey := dummy(run, PREY)
	aim_at(run, PREY)
	seconds(run, duration)
	return 1000.0 - prey.hp


## The jets of one spit.
func _spit(run: Run) -> Array[Dictionary]:
	dummy(run, PREY)
	aim_at(run, PREY)
	steps(run, 1)
	return run.shots


func _walk_speed(run: Run) -> float:
	run.input.move = Vector2.RIGHT
	steps(run, 1)
	return run.queen.speed


# ---- Acid ---------------------------------------------------------------------------------
func test_item_split() -> void:
	same(_spit(_with("split")).size(), 3, "jets")


func test_item_concentrated() -> void:
	near(_spit(_with("concentrated"))[0].dmg, 1.6, "damage")


func test_item_gland() -> void:
	near(_harm(_with("gland")) / _harm(arena()), 1.5, "pace", 0.15)


func test_item_bounce() -> void:
	var run := _with("bounce")
	Run.Projectiles.spit(run, Vector2(20, 72), PI, {"speed": 170.0, "dmg": 1.0, "life": 1.4, "bounce": run.mods.bounce})
	seconds(run, 0.3)
	check(run.shots.size() == 1 and run.shots[0].vel.x > 0.0, "it comes back from the wall")
	same(run.shots[0].bounce, 1, "bounces left")
	Run.Projectiles.spit(run, Vector2(20, 72), PI, {"speed": 170.0, "dmg": 1.0, "life": 1.4})
	seconds(run, 0.3)
	same(run.shots.size(), 1, "a plain jet ends there")


func test_item_pierce() -> void:
	var run := _with("pierce")
	for i in 4:
		dummy(run, Vector2(136, 60 - i * 14))
	run.queen.pos = Vector2(136, 80)
	aim_at(run, Vector2(136, 60))
	steps(run, 1)
	run.input.aim = false
	seconds(run, 1.0)
	same(run.enemies.map(func(e: Run.Enemy) -> float: return e.hp), [999.0, 999.0, 999.0, 1000.0], "three enemies in a row")


func test_item_homing() -> void:
	for item: String in ["homing", "sucre"]:
		var run := _with(item)
		var prey := dummy(run, Vector2(200, 20))
		aim_at(run, prey.pos)
		run.queen.fire_cd = INF
		Run.Projectiles.spit(run, run.queen.pos, -PI / 2, {"speed": 170.0, "dmg": 1.0, "life": 1.4})
		seconds(run, 0.8)
		same(prey.hp < 1000.0, item == "homing", "a jet sent aside finds its way with " + item)


func test_item_corrode() -> void:
	var run := _with("corrode")
	var prey := dummy(run, PREY)
	aim_at(run, PREY)
	check(wait_until(run, func() -> bool: return prey.hp < 1000.0, 2.0), "a hit")
	near(prey.corrode_t, 3.0, "time", 0.05)
	Damage.hurt_enemy(run, prey, 2.0, &"worker")
	near(prey.hp, 996.0, "everything hurts it more")


func test_item_puddle() -> void:
	var run := _with("puddle")
	var prey := dummy(run, PREY)
	aim_at(run, PREY)
	check(wait_until(run, func() -> bool: return not run.puddles.is_empty(), 2.0), "a puddle")
	run.input.aim = false
	run.shots.clear()
	var before := prey.hp
	seconds(run, 1.0)
	near(before - prey.hp, 1.5, "burn in a second", 0.06)
	seconds(run, 1.1)
	same(run.puddles.size(), 0, "it dries")


func test_item_heavy() -> void:
	var run := _with("heavy")
	near(_spit(run)[0].dmg, 1.25, "damage")
	var prey := run.enemies[0]
	seconds(run, 1.0)
	check(prey.pos.y < PREY.y - 4.0, "it is pushed away")


func test_item_double() -> void:
	var jets := _spit(_with("double"))
	same(jets.size(), 2, "jets")
	near(jets[0].pos.distance_to(jets[1].pos), 6.0, "side by side", 0.01)
	near(jets[0].vel.angle_to(jets[1].vel), 0.0, "parallel")


func test_item_back() -> void:
	var jets := _spit(_with("back"))
	same(jets.size(), 2, "jets")
	near(jets[1].vel.y, 170.0, "one goes down", 0.01)


func test_item_sticky() -> void:
	var run := _with("sticky")
	_harm(run, 1.0)
	between(run.enemies[0].slow_t, 1.5, 2.0, "slowed")


func test_item_explosive() -> void:
	var run := _with("explosive")
	var prey := dummy(run, PREY)
	var neighbour := dummy(run, PREY + Vector2(14, 0))
	aim_at(run, PREY)
	check(wait_until(run, func() -> bool: return prey.hp < 1000.0, 2.0), "a hit")
	near(prey.hp, 999.0, "the target is hurt once")
	near(neighbour.hp, 999.5, "its neighbour too")
	same(heard_once_at_least(&"boom").radius, 16.0, "a blast")


func test_item_orbit() -> void:
	var run := _with("orbit")
	var prey := dummy(run, run.queen.pos + Vector2(17, 0))
	seconds(run, 2.0)
	check(prey.hp < 1000.0, "it hurts")
	near(run.orbit_at().distance_to(run.queen.pos), 17.0, "distance", 0.01)
	run.eshots.append({"id": 1, "pos": run.orbit_at(), "vel": Vector2.ZERO, "kind": "glue", "life": 5.0})
	hush()
	steps(run, 1)
	same(run.eshots.size(), 0, "it stops a blob")
	heard_times(&"acid", 1)


func test_item_range() -> void:
	var jet := _spit(_with("range"))[0]
	near(jet.life, 1.4 * 1.6, "life", 0.02)
	near(jet.vel.length(), 170.0 * 1.25, "speed", 0.01)


func test_item_rage() -> void:
	var run := _with("rage")
	Damage.hurt_queen(run, 1)
	near(run.rage_t, 5.0, "time")
	heard_times(&"rage", 1)
	near(_spit(run)[0].dmg, 1.6, "damage")
	near(run.queen.fire_cd, 0.36 * 0.7, "interval")


func test_item_oeil() -> void:
	var jet := _spit(_with("oeil"))[0]
	near(jet.life, 1.4 * 1.15, "life", 0.02)
	near(jet.vel.length(), 170.0 * 1.3, "speed", 0.01)


func test_item_aiguillon() -> void:
	near(_spit(_with("aiguillon"))[0].dmg, 1.5, "damage")
	near(_spit(_with("aiguillon", "feu"))[0].dmg, 0.8, "each jet of a fan")


func test_item_ambre() -> void:
	var run := _with("ambre")
	dummy(run, PREY)
	aim_at(run, PREY)
	var sizes: Array[bool] = []
	var damage: Array[float] = []
	run.cue.connect(func(name: StringName, _at: Vector2, data: Dictionary) -> void:
		if name == &"spit":
			sizes.append(data.big))
	for i in 100:
		var known := run.volley
		steps(run, 1)
		if run.volley != known:
			damage.append(run.shots[-1].dmg)
	same(sizes.slice(0, 4), [false, false, false, true], "every fourth one is big")
	same(damage.slice(0, 4), [1.0, 1.0, 1.0, 3.0], "and three times stronger")


func test_item_pollen() -> void:
	var run := _with("pollen")
	near(_spit(run)[0].dmg, 1.15, "damage")
	near(run.queen.fire_cd, 0.36 * 0.87, "interval")


func test_item_tempete() -> void:
	var run := _with("tempete")
	seconds(run, 4.0)
	same(run.shots.size(), 0, "not in peace")
	dummy(run, Vector2(20, 20))
	check(wait_until(run, func() -> bool: return run.shots.size() == 8, 3.1), "eight drops within three seconds")
	near(run.shots[0].vel.length(), 150.0, "speed", 0.01)


# ---- For everyone -------------------------------------------------------------------------
func test_item_wings() -> void:
	var run := _with("wings")
	near(_walk_speed(run), 92.0, "speed", 0.01)
	near(run.queen.dash_max, 0.45, "dash")
	check(run.mods.wings, "they show")


func test_item_sucre() -> void:
	near(_walk_speed(_with("sucre")), 96.0, "speed", 0.01)


func test_item_carapace() -> void:
	var run := arena()
	run.queen.hp = 1
	Items.grant(run, "carapace")
	same([run.queen.hp, run.queen.max_hp], [8, 8], "life")


func test_item_graine() -> void:
	var run := arena()
	run.queen.hp = 1
	Items.grant(run, "graine")
	same([run.queen.hp, run.queen.max_hp], [3, 8], "life")


func test_item_mandibles() -> void:
	var run := _with("mandibles")
	var prey := dummy(run, run.queen.pos + Vector2(30, 0))
	run.input.move = Vector2.RIGHT
	run.input.dash = true
	seconds(run, 0.3)
	near(prey.hp, 997.0, "torn once")


func test_item_antennae() -> void:
	var run := new_run()
	check(run.rooms.any(func(r: Room) -> bool: return not r.seen), "unknown rooms")
	Items.grant(run, "antennae")
	check(run.rooms.all(func(r: Room) -> bool: return r.seen), "all on the map")
	check(run.rooms[-1].revealed, "the secret one too")
	run._dig_floor(2)
	check(run.rooms.all(func(r: Room) -> bool: return r.seen), "on the next floor as well")
	check(not run.rooms.any(func(r: Room) -> bool: return r.revealed), "but not its secret room, as before")


func test_item_ecorce() -> void:
	var run := _with("ecorce")
	Damage.hurt_queen(run, 1)
	near(run.queen.inv, 1.6, "invulnerability")


func test_item_spores() -> void:
	var run := _with("spores")
	var close := dummy(run, PREY + Vector2(15, 0))
	var far := dummy(run, PREY + Vector2(60, 0))
	Damage.kill(run, dummy(run, PREY))
	near(close.hp, 998.0, "a neighbour")
	near(far.hp, 1000.0, "too far")
	heard_times(&"spores", 1)


func test_item_cocon() -> void:
	var run := new_run()
	Items.grant(run, "cocon")
	go_in(run, room_of(run, "normal"))
	near(run.queen.inv, 1.5, "invulnerability in a full room")
	run.queen.inv = 0.0
	go_in(run, run.rooms[0])
	near(run.queen.inv, 0.0, "none in an empty one")


func test_item_mue() -> void:
	var run := _with("mue")
	run.queen.hp = 1
	Damage.hurt_queen(run, 1)
	same(run.queen.hp, 1, "she survives")
	same(run.dying, 0.0, "she is not dying")
	run.queen.inv = 0.0
	Damage.hurt_queen(run, 1)
	check(run.dying > 0.0, "once per floor")


func test_item_mue_again_on_the_next_floor() -> void:
	var run := _with("mue")
	run.mue_floor = 1
	run.floor_n = 2
	run.queen.hp = 1
	Damage.hurt_queen(run, 1)
	same(run.queen.hp, 1, "she survives")


func test_item_aimant() -> void:
	var run := _with("aimant")
	run.room.type = "challenge"
	run.pool.clear()
	Loot.reward_room(run, run.room)
	same(run.room.pickups.map(func(p: Dictionary) -> String: return p.kind).count("food"), 1, "a crumb per room")
	var fastest := [0.0, 0.0]
	for i in 2:
		var other := _with(["aimant", "sucre"][i])
		other.queen.pos = Vector2(10, 72)
		Loot.lay(other, other.room, "food", Vector2(260, 72))
		while not other.room.pickups.is_empty():
			fastest[i] = maxf(fastest[i], other.room.pickups[0].vel.length())
			steps(other, 1)
	near(fastest[0], 260.0, "loot rushes", 0.01)
	near(fastest[1], 170.0, "instead of flying", 0.01)


func test_item_scarabee_or() -> void:
	var run := new_run()
	var shop := room_of(run, "shop")
	Items.grant(run, "scarabee_or")
	same(run.food, 5, "food")
	same(shop.pedestals.map(func(p: Dictionary) -> int: return p.price), [3, 11, 3], "prices")
	run._dig_floor(2)
	same(room_of(run, "shop").pedestals.map(func(p: Dictionary) -> int: return p.price), [4, 15, 4], "full price on the next floor, as before")


func test_item_trefle() -> void:
	var counts := [0, 0]
	for i in 2:
		var run := new_run()
		if i == 1:
			Items.grant(run, "trefle")
		near(Loot.crumb_chance(run), [0.25, 0.4][i], "chance of a crumb")
		run.rng.seed = 8
		for k in 3000:
			Loot.reward_room(run, run.room)
			run.room.type = "normal"
		counts[i] = run.room.chests.size()
	near(counts[1] / float(counts[0]), 2.0, "chests", 0.25)


func test_item_cle_or() -> void:
	same(_with("cle_or").keys, 2, "keys")


# ---- For the swarm ------------------------------------------------------------------------
## The first bite of a soldier: its damage and the time to the next one.
func _bite(run: Run) -> Array[float]:
	run.workers.clear()
	Swarm.join(run, "soldier", run.queen.pos)
	var prey := dummy(run, PREY)
	aim_at(run, PREY)
	wait_until(run, func() -> bool: return prey.hp < 1000.0, 3.0)
	return [1000.0 - prey.hp, run.workers[0].cd]


func test_item_war() -> void:
	near(_bite(_with("war", "reine"))[0], 0.6, "bite")


func test_item_speedph() -> void:
	var run := _with("speedph", "reine")
	near(_bite(run)[1], 0.42, "time between bites")
	run.input.aim = false
	run.queen.pos = Vector2(136, 130)
	run.workers[0].pos = Vector2(20, 20)
	steps(run, 1)
	near(run.workers[0].speed, 154.0, "speed", 0.01)


func test_item_encircle() -> void:
	var run := _with("encircle", "reine")
	_bite(run)
	near(run.enemies[0].slow_t, 0.5, "slowed", 0.02)


func test_item_guard() -> void:
	for item: String in ["guard", "nest"]:
		var run := _with(item, "reine")
		var ant := run.workers[0]
		seconds(run, 1.0)
		var life := ant.hp
		run.eshots.append({"id": 1, "pos": ant.pos, "vel": Vector2.ZERO, "kind": "glue", "life": 5.0})
		steps(run, 1)
		same(run.eshots.size(), 0, "the blob stops on her")
		same(ant.hp, life if item == "guard" else life - 1.0, "her life with " + item)


func test_item_jelly() -> void:
	var run := _with("jelly", "reine")
	same(run.lay_cost(), 3, "price")
	run.food = 3
	run.input.lay = true
	var before := run.workers.size()
	seconds(run, 1.3)
	same(run.workers.size(), before + 2, "twins")


func test_item_nest() -> void:
	same(_with("nest", "reine").workers.size(), 7, "swarm")


func test_item_fireeggs() -> void:
	var run := _with("fireeggs", "reine")
	same(run.workers.size(), 5, "one more")
	var bomber := run.workers[-1]
	same(bomber.kind, "kamikaze", "kind")
	var prey := dummy(run, PREY)
	bomber.pos = PREY
	Swarm.explode(run, bomber)
	near(heard_once_at_least(&"boom").radius, 39.0, "radius")
	near(prey.hp, 1000.0 - 6.75, "damage")
	near(bomber.regrow, 4.5, "time away")


func test_item_honeypot() -> void:
	var run := _with("honeypot", "reine")
	same(run.workers[-1].kind, "honeypot", "she joins")
	run.room.type = "start"
	run.queen.hp = 1
	for i in 100:
		run.queen.hp = mini(run.queen.hp, 3)
		Loot.reward_room(run, run.room)
	same(run.room.pickups.size(), 100, "a crumb per room")
	between(heard(&"heal").size(), 20, 50, "she heals one time in three")


# ---- Used by hand -------------------------------------------------------------------------
func _use(run: Run) -> void:
	run.input.active = true
	steps(run, 1)


func test_active_items_need_a_charge() -> void:
	for id: String in Content.ITEMS:
		if not Content.ITEMS[id].has("active"):
			continue
		var run := _with(id)
		var rooms: int = Content.ITEMS[id].active
		same(run.active, {"id": id, "charge": rooms, "max": rooms}, id + " comes charged")
		_use(run)
		same(run.active.charge, 0, id + " is spent")
		same(heard_once_at_least(&"active").id, id, "told")
		_use(run)
		heard_times(&"active", 1)
		check(not heard(&"denied").is_empty(), id + " must recharge")
		for i in rooms + 2:
			Clearing.clear_room(run, run.room)
		same(run.active.charge, rooms, id + " is full again, no more")
		hush()


func test_item_bomb() -> void:
	var run := _with("bomb")
	var close := dummy(run, run.queen.pos + Vector2(40, 0))
	var far := dummy(run, run.queen.pos + Vector2(80, 0))
	_use(run)
	near(close.hp, 992.0, "close")
	near(far.hp, 1000.0, "far")
	same(heard_once_at_least(&"boom").radius, 44.0, "blast")


func test_item_bomb_breaks_the_cracked_wall() -> void:
	var run := new_run()
	Items.grant(run, "bomb")
	go_in(run, run.rooms[-1].doors.values()[0])
	run.enemies.clear()
	run.queen.pos = run.wall.pos.clamp(Vector2(10, 10), Vector2(262, 134))
	_use(run)
	check(run.wall.done, "it breaks")


func test_item_call() -> void:
	var run := _with("call")
	_use(run)
	same(run.workers.size(), 3, "soldiers")
	check(run.workers.all(func(a: Run.Worker) -> bool: return a.temp and a.kind == "soldier"), "passing ones")
	Run.Rooms.enter(run, run.room, "")
	same(run.workers.size(), 0, "they leave with the room")


func test_item_shield() -> void:
	var run := _with("shield")
	_use(run)
	near(run.shield_t, 4.0, "time", 0.02)
	heard_times(&"shield", 1)
	Damage.hurt_queen(run, 1)
	same(run.queen.hp, 6, "life")
	seconds(run, 4.1)
	heard_times(&"shield_end", 1)
	Damage.hurt_queen(run, 1)
	same(run.queen.hp, 5, "life afterwards")


func test_item_honeyrain() -> void:
	var run := _with("honeyrain")
	run.queen.hp = 2
	var e := dummy(run, PREY)
	_use(run)
	near(e.slow_t, 4.0, "slowed", 0.02)
	same(run.queen.hp, 3, "life")
	heard_times(&"honeyrain", 1)


# ---- Companions ---------------------------------------------------------------------------
func test_item_spitter() -> void:
	var run := _with("spitter", "tisserande")
	same(run.familiars[0].kind, "spitter", "she comes along")
	var prey := dummy(run, PREY)
	aim_at(run, PREY)
	run.queen.fire_cd = INF
	seconds(run, 2.0)
	check(prey.hp < 1000.0, "she spits")


func test_item_aphid() -> void:
	var run := _with("aphid")
	run.queen.hp = 1
	for i in 6:
		Clearing.clear_room(run, run.room)
		same(run.queen.hp, 1 + int((i + 1) / 3.0), "life after room %d" % (i + 1))
		run.room.pickups.clear()


func test_item_firefly() -> void:
	var run := _with("firefly")
	var prey := dummy(run, run.queen.pos + Vector2(26, 0))
	seconds(run, 3.0)
	near(run.familiars[0].pos.distance_to(run.queen.pos), 26.0, "she turns around", 0.01)
	check(prey.hp < 1000.0, "she burns")


# ---- Transformations ----------------------------------------------------------------------
func test_three_items_of_a_family_transform_the_ant() -> void:
	for family: String in Content.FAMILY:
		var run := arena("reine" if family == "colonie" else "cracheuse")
		var own: Array = Content.FAMILY[family]
		for i in 3:
			same(run.transforms.size(), 0, "%s with %d items" % [family, i])
			Items.grant(run, own[i])
		same(run.transforms, [family] as Array[String], family)
		same(heard_once_at_least(&"transform").family, family, "told")
		Items.grant(run, own[3])
		heard_times(&"transform", 1, family + ": once")
		hush()


func test_an_active_item_counts_in_its_family() -> void:
	var run := arena("reine")
	for id: String in ["war", "nest", "call"]:
		Items.grant(run, id)
	same(run.transforms, ["colonie"] as Array[String], "transformed")
	same(run.worker_cap(), 13, "room for three more")
	same(run.workers.size(), 4 + 3 + 2, "two soldiers join")


func test_venom_turns_the_jets() -> void:
	var run := arena()
	for id: String in ["corrode", "sticky", "heavy"]:
		Items.grant(run, id)
	check(_spit(run)[0].venom, "venomous")


func test_strong_or_gnawing_acid_can_be_seen() -> void:
	check(not _spit(arena())[0].big, "a plain jet is small")
	check(_spit(_with("concentrated"))[0].big, "concentrated acid is big")
	check(_spit(_with("corrode"))[0].venom, "gnawing acid is violet")


func test_families_name_known_items() -> void:
	for family: String in Content.FAMILY:
		check(Content.TRANSFORM.has(family), family)
		for id: String in Content.FAMILY[family]:
			check(Content.ITEMS.has(id), id)
			same(Content.family_of(id), family, id)
	same(Content.family_of("mue"), "", "no family")
