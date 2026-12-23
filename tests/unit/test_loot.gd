extends "res://tests/support/suite.gd"
## Prices, chances and the pool of items. Chances are counted over a seeded source.

const Loot := preload("res://src/sim/loot.gd")
const Items := preload("res://src/sim/items.gd")
const Damage := preload("res://src/sim/damage.gd")
const DRAWS := 4000


func _price(run: Run, what: String) -> int:
	var room := Room.new()
	Loot.sell(run, room, what, "split" if what == "item" else "", Vector2.ZERO)
	return room.pedestals[0].price


func test_prices() -> void:
	var want := {"item": 15, "heart": 4, "egg": 5, "key": 4}
	for what: String in want:
		same(_price(arena(), what), want[what], what)


func test_the_harvester_pays_less() -> void:
	var want := {"item": 11, "heart": 3, "egg": 4, "key": 3}
	for what: String in want:
		same(_price(arena("moissonneuse"), what), want[what], what)


func test_the_golden_beetle_haggles() -> void:
	same(Loot.bargain(15), 11, "15")
	same(Loot.bargain(4), 3, "4")
	same(Loot.bargain(1), 1, "never free")


func test_the_pool_matches_the_ant() -> void:
	for ant: String in Content.CHAR_IDS:
		var own := "swarm" if ant == "reine" else "acid"
		for id in arena(ant).pool:
			check(Content.ITEMS[id].pool in ["all", own], "%s may find %s" % [ant, id])


func test_locked_items_stay_out_of_the_pool() -> void:
	var unlocked := everything()
	for id: String in Content.LOCKED:
		unlocked.erase(id)
	var run := Run.new("cracheuse", 1, unlocked, Callable())
	for id: String in Content.LOCKED:
		check(not id in run.pool, id)


func test_an_item_is_offered_once() -> void:
	var run := arena()
	var seen := {}
	while not run.pool.is_empty():
		var id := Loot.draw_item(run)
		check(not seen.has(id), "%s twice" % id)
		seen[id] = true
	same(Loot.draw_item(run), "", "nothing left")


func test_common_items_come_more_often() -> void:
	var run := arena()
	var all := run.pool.duplicate()
	var total := 0.0
	var want := [0.0, 0.0, 0.0, 0.0, 0.0]
	for id: String in all:
		var weight: float = 5.0 - Content.ITEMS[id].rarity
		want[Content.ITEMS[id].rarity] += weight
		total += weight
	var got := [0, 0, 0, 0, 0]
	for i in DRAWS:
		got[Content.ITEMS[Loot.draw_item(run)].rarity] += 1
		run.pool.assign(all)
	for rarity in 5:
		near(got[rarity] / float(DRAWS), want[rarity] / total, "share of rarity %d" % rarity, 0.025)


func test_a_floor_on_rarity_gives_way_when_nothing_is_left() -> void:
	var run := arena()
	for i in 60:
		var id := Loot.draw_item(run, 2)
		run.pool.append(id)
		check(Content.ITEMS[id].rarity >= 2, "%s is rare enough" % id)
	run.pool.assign(["sucre"])
	same(Loot.draw_item(run, 2), "sucre", "what is left")


func test_crumb_chances() -> void:
	var run := new_run()
	near(Loot.crumb_chance(run), 0.25, "plain")
	Items.grant(run, "trefle")
	near(Loot.crumb_chance(run), 0.4, "with the clover")
	var harvester := new_run("moissonneuse")
	near(Loot.crumb_chance(harvester), 0.5, "the harvester")


func test_crumbs_fall_as_often_as_told() -> void:
	var run := new_run()
	Config.override(&"champion_chance", 0.0)
	run.rng.seed = 3
	for i in DRAWS:
		Damage.kill(run, Encounters.spawn(run, "termite", Vector2(40, 40)))
	near(run.room.pickups.size() / float(DRAWS), 0.25, "crumbs per enemy", 0.02)


func test_a_champion_leaves_more() -> void:
	var run := arena()
	run.rng.seed = 3
	for i in 1000:
		Loot.drop_from_enemy(run, true, Vector2(40, 40))
	var kinds := run.room.pickups.map(func(p: Dictionary) -> String: return p.kind)
	same(kinds.count("bigfood"), 1000, "big crumbs")
	near(kinds.count("heart") / 1000.0, 0.3, "hearts", 0.04)


## What clearing a normal room gives, over many rooms.
func _rewards(run: Run) -> Dictionary:
	run.rng.seed = 11
	var got := {"chest": 0}
	for i in DRAWS:
		var room := Room.new()
		room.lay_out(Content.TEMPLATES[0])
		run.room = room
		Loot.reward_room(run, room)
		got.chest += room.chests.size()
		for p in room.pickups:
			got[p.kind] = got.get(p.kind, 0) + 1
	return got


func test_rewards_of_a_cleared_room() -> void:
	var run := arena()
	run.queen.hp = 1
	var got := _rewards(run)
	near(got.chest / float(DRAWS), 0.12, "chests", 0.02)
	near(got.key / float(DRAWS), 0.1, "keys", 0.02)
	near(got.heart / float(DRAWS), 0.15, "hearts", 0.02)
	# one crumb instead of an egg 18 % of the time, one to three (two on average) 52 % of the time
	near(got.food / float(DRAWS), 0.18 + 0.52 * 2.0, "crumbs", 0.06)
	check(not got.has("egg"), "no egg for an ant without a swarm")


func test_rewards_of_a_cleared_room_for_the_queen_of_a_swarm() -> void:
	var run := arena("reine")
	run.workers.clear()
	near(_rewards(run).egg / float(DRAWS), 0.18, "eggs", 0.02)


func test_a_healthy_queen_gets_crumbs_instead_of_hearts() -> void:
	check(not _rewards(arena()).has("heart"), "no heart")


func test_a_chest_never_lands_in_a_rock() -> void:
	var run := arena()
	run.rng.seed = 2
	Config.override(&"chest_chance", 1.0)
	for i in 400:
		var room := Room.new()
		room.lay_out(Content.TEMPLATES[i % Content.TEMPLATES.size()])
		Loot.reward_room(run, room)
		check(not Run.Grid.blocked(room, room.chests[0].pos, run.queen.r), "layout %d" % (i % Content.TEMPLATES.size()))


func test_the_first_fight_pays_with_a_big_crumb_or_an_egg() -> void:
	for ant: String in ["cracheuse", "reine"]:
		var run := arena(ant)
		run.workers.clear()
		var room := Room.new()
		room.lay_out(Content.TEMPLATES[0])
		room.intro = true
		run.room = room
		Config.override(&"key_drop", 0.0)
		Loot.reward_room(run, room)
		same(room.pickups[0].kind, "egg" if ant == "reine" else "bigfood", ant)
