extends "res://tests/support/suite.gd"
## The colony: eggs, workers and their work.

const Swarm := preload("res://src/sim/swarm.gd")

const PREY := Vector2(136, 30)


func _kinds(run: Run) -> Array:
	return run.workers.map(func(a: Run.Worker) -> String: return a.kind)


## A run of the swarm queen with only the workers asked for, and one target that never moves.
func _colony(kinds: Array) -> Run:
	var run := arena("reine")
	run.workers.clear()
	for kind: String in kinds:
		Swarm.join(run, kind, run.queen.pos)
	dummy(run, PREY)
	aim_at(run, PREY)
	return run


func test_she_starts_with_three_soldiers_and_a_kamikaze() -> void:
	same(_kinds(new_run("reine")), ["soldier", "soldier", "soldier", "kamikaze"], "swarm")
	same(new_run("cracheuse").workers.size(), 0, "the others start alone")


func test_an_egg_costs_five_and_hatches_after_a_while() -> void:
	var run := arena("reine")
	run.food = 6
	run.input.lay = true
	steps(run, 1)
	same(run.food, 1, "food left")
	same(run.hatching.size(), 1, "eggs")
	near(run.hatching[0].dur, 1.2, "time to hatch")
	seconds(run, 1.1)
	same(run.workers.size(), 4, "not yet")
	seconds(run, 0.2)
	same(run.workers.size(), 5, "hatched")
	heard_times(&"lay", 1)
	heard_times(&"hatch", 1)


func test_no_egg_without_food_or_room_or_a_swarm() -> void:
	var poor := arena("reine")
	poor.food = 4
	poor.input.lay = true
	steps(poor, 1)
	same(poor.hatching.size(), 0, "too poor")
	heard_times(&"denied", 1)
	same(poor.hint_text(), Content.HINTS.poor, "advice")
	var full := arena("reine")
	full.food = 50
	while full.workers.size() < full.worker_cap():
		Swarm.join(full, "soldier", Vector2.ZERO)
	full.input.lay = true
	steps(full, 1)
	same(full.food, 50, "full")
	same(full.hint_text(), Content.HINTS.full, "advice")
	var alone := arena("cracheuse")
	alone.food = 50
	alone.input.lay = true
	steps(alone, 1)
	same(alone.hatching.size(), 0, "she has no swarm")


func test_a_worker_too_many_becomes_food() -> void:
	var run := arena("reine")
	while run.workers.size() < 10:
		Swarm.join(run, "soldier", Vector2.ZERO)
	Swarm.join(run, "soldier", Vector2.ZERO)
	same(run.workers.size(), 10, "swarm")
	same(run.food, 2, "food")
	Swarm.join(run, "soldier", Vector2.ZERO, true)
	same(run.workers.size(), 11, "a passing helper is always welcome")


func test_kinds_hatch_as_often_as_told() -> void:
	var run := arena("reine")
	run.rng.seed = 9
	var got := {}
	for i in 4000:
		run.workers.clear()
		var kind := Swarm._draw_kind(run)
		got[kind] = got.get(kind, 0) + 1
	for pair: Array in [["soldier", 0.5], ["kamikaze", 0.2], ["nurse", 0.15], ["carrier", 0.15]]:
		near(got[pair[0]] / 4000.0, pair[1], pair[0], 0.03)


func test_three_helpers_of_a_kind_are_enough() -> void:
	var run := _colony(["nurse", "nurse", "nurse", "carrier", "carrier", "carrier"])
	for i in 200:
		check(Swarm._draw_kind(run) in ["soldier", "kamikaze"], "only fighters now")


func test_soldiers_bite_their_target() -> void:
	var run := _colony(["soldier"])
	var prey := run.enemies[0]
	check(wait_until(run, func() -> bool: return prey.hp < 1000.0, 3.0), "a bite")
	near(prey.hp, 999.6, "damage")
	check(run.workers[0].bite > 0.0 and run.workers[0].atk, "it shows")
	seconds(run, 6.0)
	between(1000.0 - prey.hp, 4.0, 4.81, "damage in six seconds, one bite each 0.6 s")


func test_without_a_target_they_follow_the_queen() -> void:
	var run := _colony(["soldier", "soldier", "nurse"])
	run.input.aim = false
	run.queen.pos = Vector2(40, 40)
	seconds(run, 3.0)
	for ant in run.workers:
		between(ant.pos.distance_to(run.queen.pos), 5.0, 26.0, "distance from the queen")
		check(not ant.atk, "at peace")


func test_nurses_and_carriers_never_attack() -> void:
	var run := _colony(["nurse", "carrier", "honeypot"])
	seconds(run, 3.0)
	near(run.enemies[0].hp, 1000.0, "life of the prey")


func test_a_kamikaze_blows_up_and_comes_back() -> void:
	var run := _colony(["kamikaze"])
	var other := dummy(run, PREY + Vector2(18, 0))
	check(wait_until(run, func() -> bool: return not heard(&"boom").is_empty(), 3.0), "it blows up")
	near(run.enemies[0].hp, 995.5, "damage")
	near(other.hp, 995.5, "damage around")
	var ant := run.workers[0]
	near(ant.regrow, 9.0, "time away", 0.05)
	check(not ant.present(), "it is away")
	hush()
	run.input.aim = false
	seconds(run, 9.1)
	check(ant.present(), "it is back")
	heard_times(&"hatch", 1)


func test_a_kamikaze_breaks_the_cracked_wall_at_once() -> void:
	var run := new_run("reine")
	run.workers.clear()
	Swarm.join(run, "kamikaze", Vector2.ZERO)
	var host: Room = run.rooms[-1].doors.values()[0]
	go_in(run, host)
	run.enemies.clear()
	protect(run)
	aim_at(run, run.wall.pos)
	check(wait_until(run, func() -> bool: return run.wall.done, 6.0), "it breaks")


func test_a_nurse_heals_half_a_heart_every_thirty_seconds_of_fight() -> void:
	var run := _colony(["nurse"])
	run.queen.hp = 1
	seconds(run, 29.0)
	same(run.queen.hp, 1, "after 29 s")
	seconds(run, 1.2)
	same(run.queen.hp, 2, "after 30 s")
	run.enemies.clear()
	seconds(run, 31.0)
	same(run.queen.hp, 2, "not in peace")


func test_a_carrier_brings_a_crumb_from_each_room() -> void:
	var run := _colony(["carrier", "carrier"])
	run.room.type = "start"  # no other reward
	Run.Loot.reward_room(run, run.room)
	same(run.room.pickups.size(), 2, "crumbs")


func test_eight_workers_unlock_the_royal_jelly() -> void:
	var unlocked := {}
	var run := Run.new("reine", 1, unlocked, Callable())
	for i in 3:
		Swarm.join(run, "soldier", Vector2.ZERO)
	check(not unlocked.has("jelly"), "seven")
	Swarm.join(run, "soldier", Vector2.ZERO)
	check(unlocked.has("jelly"), "eight")
	same(run.stats.max_workers, 8, "record")


func test_a_helpless_swarm_queen_gets_a_soldier() -> void:
	var run := _colony([])
	protect(run)
	seconds(run, 9.5)
	same(run.hatching.size(), 0, "not at once")
	seconds(run, 1.0)
	same(run.hatching.size(), 1, "an egg")
	seconds(run, 1.3)
	same(_kinds(run), ["soldier"], "swarm")
	seconds(run, 15.0)
	same(run.workers.size(), 1, "only one: she can fight again")


func test_a_swarm_queen_who_can_still_fight_gets_nothing() -> void:
	for state: String in ["a soldier", "food", "peace"]:
		var run := _colony(["soldier"] if state == "a soldier" else [])
		protect(run)
		if state == "food":
			run.food = 5
		if state == "peace":
			run.enemies.clear()
		run.input.aim = false
		seconds(run, 15.0)
		same(run.hatching.size() + run.workers.size(), 1 if state == "a soldier" else 0, state)


func test_companions_follow_and_the_larva_spits() -> void:
	var run := arena()
	Run.Items.grant(run, "spitter")
	run.queen.pos = Vector2(60, 72)
	seconds(run, 2.0)
	between(run.familiars[0].pos.distance_to(run.queen.pos), 5.0, 25.0, "distance")
	var prey := dummy(run, Vector2(120, 72))
	run.traits = {}  # the queen herself stops spitting
	aim_at(run, prey.pos)
	seconds(run, 2.0)
	between(1000.0 - prey.hp, 0.6, 1.81, "damage of the larva in two seconds")


func test_a_target_felled_by_one_worker_still_draws_the_blows_of_the_others() -> void:
	var run := _colony(["soldier", "soldier"])
	var prey := dummy(run, Vector2(120, 72))
	run.target = prey
	for ant in run.workers:
		ant.pos = prey.pos
		ant.cd = 0.0
	prey.hp = 0.1
	Swarm.tick_workers(run, STEP)
	check(prey.dead, "the first bite kills")
	check(run.workers[1].bite > 0.0, "the second one bites all the same")
