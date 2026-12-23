extends "res://tests/support/suite.gd"
## What items add up to.

const Mods := preload("res://src/sim/mods.gd")


func _of(items: Array[String], transforms: Array[String] = []) -> Dictionary:
	return Mods.compute(items, transforms)


func test_no_item_changes_nothing() -> void:
	var m := _of([])
	for key: String in m:
		if key.ends_with("_mul") or key == "range_speed":
			same(m[key], 1.0, key)
	same(m.bounce, 0, "bounce")
	same(m.pierce, 1, "pierce")
	same(m.flat, 0.0, "flat damage")
	same(m.invul_bonus, 0.0, "invulnerability")
	for key: String in Mods.SWITCHES:
		same(m[key], false, key)


func test_damage_items_multiply() -> void:
	near(_of(["concentrated"]).dmg_mul, 1.6, "concentrated")
	near(_of(["concentrated", "heavy", "pollen"]).dmg_mul, 1.6 * 1.25 * 1.15, "three items")
	near(_of(["concentrated"], ["venin"]).dmg_mul, 1.6 * 1.4, "with the venom transformation")


func test_fire_rate_items_multiply() -> void:
	near(_of(["gland", "pollen"]).rate_mul, 0.66 * 0.87, "interval")


func test_range_items_lengthen_and_speed_up_the_jet() -> void:
	var m := _of(["range", "oeil"])
	near(m.range_mul, 1.6 * 1.15, "life")
	near(m.range_speed, 1.25 * 1.3, "speed")


func test_speed_and_dash_items_multiply() -> void:
	var m := _of(["wings", "sucre"], ["vol"])
	near(m.speed_mul, 1.15 * 1.2 * 1.2, "speed")
	near(m.dash_cd_mul, 0.25, "dash cooldown")
	check(m.wings, "she has wings")


func test_swarm_items_change_the_workers_only() -> void:
	var m := _of(["war", "speedph"])
	near(m.worker_dmg_mul, 1.5, "bite")
	near(m.worker_speed_mul, 1.4, "speed")
	near(m.worker_rate_mul, 0.7, "interval")
	same(m.dmg_mul, 1.0, "acid")


func test_counts() -> void:
	var m := _of(["bounce", "pierce", "aiguillon", "ecorce"])
	same(m.bounce, 2, "bounces")
	same(m.pierce, 3, "enemies pierced")
	same(m.flat, 0.5, "flat damage")
	same(m.invul_bonus, 0.6, "invulnerability")


func test_every_switch_follows_its_item() -> void:
	for key: String in Mods.SWITCHES:
		var item: String = Mods.SWITCHES[key]
		check(Content.ITEMS.has(item), "%s is an item" % item)
		same(_of([item])[key], true, key)


func test_transformations_alone() -> void:
	check(_of([], ["venin"]).venom, "venom")
	check(_of([], ["vol"]).wings, "wings")
	same(_of([], ["colonie"]).dmg_mul, 1.0, "colony")
