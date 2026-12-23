extends "res://tests/support/suite.gd"
## Picking up, opening, buying.

const Loot := preload("res://src/sim/loot.gd")
const Hints := preload("res://src/sim/hints.gd")
const Damage := preload("res://src/sim/damage.gd")


func _put(run: Run, kind: String) -> void:
	Loot.lay(run, run.room, kind, run.queen.pos)


func test_loot_flies_out_then_comes_to_the_queen() -> void:
	var run := arena()
	Loot.drop(run, "food", Vector2(40, 40))
	seconds(run, 0.4)
	between(run.room.pickups[0].pos.distance_to(Vector2(40, 40)), 1.0, 30.0, "thrown")
	check(wait_until(run, func() -> bool: return run.food == 1, 5.0), "picked up from afar")
	same(run.room.pickups.size(), 0, "gone")
	same(heard_once_at_least(&"pickup").kind, "food", "told")


func test_what_each_pickup_gives() -> void:
	var run := arena("reine")
	run.queen.hp = 2
	for kind: String in ["food", "bigfood", "heart", "egg", "key"]:
		_put(run, kind)
	steps(run, 1)
	same(run.food, 4, "food")
	same(run.queen.hp, 4, "life")
	same(run.keys, 1, "keys")
	same(run.hatching.size(), 1, "eggs")
	heard_times(&"heal", 1)


func test_a_heart_waits_until_she_needs_it() -> void:
	var run := arena()
	_put(run, "heart")
	seconds(run, 1.0)
	same(run.room.pickups.size(), 1, "still there")
	run.queen.hp = 5
	steps(run, 1)
	same(run.queen.hp, 6, "never more than full")
	same(run.room.pickups.size(), 0, "taken")


func test_a_chest_needs_a_key() -> void:
	var run := arena()
	run.room.chests.append({"id": 9, "pos": run.queen.pos + Vector2(5, 0), "open": false})
	steps(run, 1)
	check(not run.room.chests[0].open, "shut")
	same(run.hint_text(), Content.HINTS.key, "advice")
	run.keys = 1
	steps(run, 1)
	check(run.room.chests[0].open, "open")
	same(run.keys, 0, "the key is spent")
	heard_times(&"chest", 1)
	seconds(run, 0.5)
	check(run.room.pickups.size() + run.room.pedestals.size() + run.food + run.keys + run.items.size() > 0, "something inside")


func test_what_chests_hold() -> void:
	var items := 0
	for i in 400:
		var run := arena()
		run.rng.seed = i
		run.keys = 1
		run.room.chests.append({"id": 9, "pos": run.queen.pos, "open": false})
		Run.Collect.tick_chests(run)
		items += run.room.pedestals.size()
		if run.room.pedestals.is_empty():
			between(run.room.pickups.size(), 2, 4, "pieces of loot")
	near(items / 400.0, 0.2, "chance of an item", 0.05)


func test_an_item_on_a_pedestal_is_free() -> void:
	var run := arena()
	Loot.offer(run, run.room, "sucre", run.queen.pos)
	steps(run, 1)
	same(run.items, ["sucre"] as Array[String], "hers")
	same(run.room.pedestals.size(), 0, "the pedestal is empty")
	same(run.score, 50, "score")


func test_buying() -> void:
	var run := arena("reine")
	run.queen.hp = 1
	run.food = 30
	for what: String in ["item", "heart", "egg", "key"]:
		Loot.sell(run, run.room, what, "sucre" if what == "item" else "", run.queen.pos)
	steps(run, 1)
	same(run.food, 30 - 15 - 4 - 5 - 4, "food left")
	same(run.items, ["sucre"] as Array[String], "item")
	same(run.queen.hp, 3, "life")
	same(run.hatching.size(), 1, "egg")
	same(run.keys, 1, "key")
	heard_times(&"buy", 4)
	steps(run, 30)
	heard_times(&"buy", 4, "once each")


func test_too_poor_to_buy() -> void:
	var run := arena()
	run.food = 14
	Loot.sell(run, run.room, "item", "sucre", run.queen.pos)
	seconds(run, 1.0)
	same(run.food, 14, "food")
	heard_times(&"denied", 1, "told once")
	same(run.hint_text(), Content.HINTS.poor, "advice")
	seconds(run, 1.0)
	heard_times(&"denied", 2, "and again if she insists")


func test_a_healthy_queen_buys_no_heart() -> void:
	var run := arena()
	run.food = 20
	Loot.sell(run, run.room, "heart", "", run.queen.pos)
	steps(run, 1)
	same(run.food, 20, "food")
	same(run.hint_text(), Content.HINTS.heart, "advice")


func test_the_first_purchase_unlocks_the_honeypot() -> void:
	var unlocked := {}
	var run := Run.new("cracheuse", 1, unlocked, Callable())
	run.food = 10
	Loot.sell(run, run.room, "key", "", run.queen.pos)
	steps(run, 1)
	check(unlocked.has("honeypot"), "unlocked")


func test_near_offer_finds_the_closest_one_left() -> void:
	var run := arena()
	same(run.near_offer(), null, "nothing around")
	Loot.offer(run, run.room, "sucre", run.queen.pos + Vector2(27, 0))
	same(run.near_offer(), null, "too far to read")
	Loot.offer(run, run.room, "graine", run.queen.pos + Vector2(24, 0))
	Loot.sell(run, run.room, "key", "", run.queen.pos + Vector2(-15, 0))
	same(run.near_offer().what, "key", "the closest")
	run.near_offer().sold = true
	same(run.near_offer().item, "graine", "what is sold does not count")


# ---- Advice -------------------------------------------------------------------------------
func test_the_first_advice_is_how_to_aim() -> void:
	for ant: String in ["cracheuse", "reine"]:
		var run := arena(ant)
		same(run.hint_text(), "", "nothing to say in peace")
		dummy(run, Vector2(40, 40))
		same(run.hint_text(), Content.HINTS.aim_swarm if ant == "reine" else Content.HINTS.aim, ant)
		aim_at(run, Vector2(40, 40))
		steps(run, 1)
		same(run.hint_text(), "", "she knows")


func test_the_advice_to_dash_comes_with_the_first_wound() -> void:
	var run := arena()
	Damage.hurt_queen(run, 1)
	same(run.hint_text(), Content.HINTS.dash, "advice")
	seconds(run, 4.1)
	same(run.hint_text(), "", "it fades")
	Damage.hurt_queen(run, 1)
	same(run.hint_text(), "", "once per run")


func test_the_advice_to_lay_and_the_hollow_wall() -> void:
	var run := arena("reine")
	run.food = 5
	same(run.hint_text(), Content.HINTS.lay % 5, "she can lay")
	var other := new_run()
	go_in(other, other.rooms[-1].doors.values()[0])
	other.enemies.clear()
	other.queen.pos = other.wall.pos
	same(other.hint_text(), Content.HINTS.wall, "near the wall")


func test_no_advice_during_a_boss() -> void:
	var run := arena()
	Encounters.spawn_boss(run, "rhino")
	Hints.show(run, &"poor")
	same(run.hint_text(), "", "silence")
