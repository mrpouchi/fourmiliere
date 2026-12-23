extends "res://tests/support/suite.gd"
## Budgets, and who comes for them.


## Points of all the enemies in the room.
func _worth(run: Run) -> float:
	var total := 0.0
	for e in run.enemies:
		total += Encounters.cost(e.kind) / (Config.v(&"gnat_group") if e.kind == "gnat" else 1.0)
	return total


func test_room_budget_grows_with_depth_up_to_a_ceiling() -> void:
	near(Encounters.room_budget(1, 1), 5.6, "first floor, first room")
	near(Encounters.room_budget(1, 3), 8.8, "first floor, third room")
	near(Encounters.room_budget(1, 9), 9.0, "first floor, ceiling")
	near(Encounters.room_budget(2, 2), 10.2, "second floor")
	near(Encounters.room_budget(2, 9), 15.0, "second floor, ceiling")
	near(Encounters.room_budget(3, 2), 13.2, "third floor")
	near(Encounters.room_budget(3, 9), 18.0, "third floor, ceiling")


func test_wave_budgets() -> void:
	for wave in 3:
		near(Encounters.wave_budget(1, wave), [6.0, 8.0, 10.0][wave], "first floor, wave %d" % wave)
		near(Encounters.wave_budget(3, wave), [14.0, 16.0, 18.0][wave], "third floor, wave %d" % wave)


func test_enemies_never_cost_more_than_the_budget() -> void:
	for floor_n in [1, 2, 3]:
		for run_seed in 60:
			var run := arena("cracheuse", floor_n)
			run.rng.seed = run_seed
			run.room.depth = 5
			var budget := Encounters.room_budget(floor_n, 5)
			Encounters.spend(run, budget)
			var spent := _worth(run)
			check(spent <= budget + 0.001 and not run.enemies.is_empty(), "floor %d seed %d: %s of %s" % [floor_n, run_seed, spent, budget])
			check(budget - spent < 2.0 or run.enemies.size() >= Config.n(&"spawn_groups_max"), "floor %d seed %d leaves %s" % [floor_n, run_seed, budget - spent])


func test_each_floor_has_its_own_enemies() -> void:
	for floor_n in [1, 2, 3]:
		var allowed: Array = Content.FOES[floor_n].map(func(f: Dictionary) -> String: return f.kind)
		var met := {}
		for run_seed in 80:
			var run := arena("cracheuse", floor_n)
			run.rng.seed = run_seed
			run.room.depth = 5
			Encounters.spend(run, 12.0)
			for e in run.enemies:
				met[e.kind] = true
		same(met.size(), allowed.size(), "kinds met on floor %d" % floor_n)
		for kind: String in met:
			check(kind in allowed, "%s belongs on floor %d" % [kind, floor_n])


func test_beetles_stay_away_from_the_start() -> void:
	for run_seed in 80:
		var run := arena()
		run.rng.seed = run_seed
		run.room.depth = 2
		Encounters.spend(run, 9.0)
		for e in run.enemies:
			check(e.kind != "beetle", "no beetle two rooms from the start (seed %d)" % run_seed)


func test_enemies_appear_far_from_the_queen_and_apart() -> void:
	for run_seed in 60:
		var run := arena("cracheuse", 2)
		run.room.lay_out(Content.TEMPLATES[run_seed % Content.TEMPLATES.size()])
		run.rng.seed = run_seed
		run.queen.pos = Room.ENTRY.s
		Encounters.spend(run, 15.0)
		for i in run.enemies.size():
			var e := run.enemies[i]
			check(e.pos.distance_to(run.queen.pos) >= 64.0, "seed %d: distance %s" % [run_seed, e.pos.distance_to(run.queen.pos)])
			check(not Run.Grid.solid_at(run.room, e.pos), "seed %d: not in a rock" % run_seed)
			for j in i:
				check(e.pos.distance_to(run.enemies[j].pos) >= 14.0, "seed %d: two on the same spot" % run_seed)


func test_life_grows_on_lower_floors() -> void:
	near(foe(arena(), "termite", Vector2(40, 40)).hp, 4.0, "first floor")
	near(foe(arena("cracheuse", 2), "termite", Vector2(40, 40)).hp, 5.0, "second floor")
	near(foe(arena("cracheuse", 3), "termite", Vector2(40, 40)).hp, 5.75, "third floor")


func test_boss_life_does_not() -> void:
	var life := {"centi": 140.0, "rhino": 160.0, "tqueen": 320.0, "mantis": 280.0, "wqueen": 420.0}
	for kind: String in life:
		var run := arena("cracheuse", 3)
		Encounters.spawn_boss(run, kind)
		near(run.boss.hp, life[kind], kind)
		check(run.boss.boss and run.boss.name != "" and run.boss.spawn_t > 0.0, "%s has a name and an entrance" % kind)


func test_one_enemy_in_eight_is_a_champion_with_twice_the_life() -> void:
	var run := new_run()
	run.rng.seed = 5
	var champions := 0
	for i in 2000:
		var e := Encounters.spawn(run, "termite", Vector2(40, 40))
		if e.champ:
			champions += 1
			near(e.hp, 8.0, "life of a champion")
	between(champions / 2000.0, 0.1, 0.14, "share of champions")


func test_an_enemy_sleeps_while_it_appears() -> void:
	var run := arena()
	var e := Encounters.spawn(run, "termite", Vector2(40, 40))
	seconds(run, 0.4)
	same(e.pos, Vector2(40, 40), "place")
	check(e.spawn_t > 0.0 and e.spawn_d == 0.5, "it tells how far it is")
	seconds(run, 0.5)
	check(e.pos != Vector2(40, 40), "it moves")
