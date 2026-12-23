extends "res://tests/support/suite.gd"
## Who loses how much life.

const Damage := preload("res://src/sim/damage.gd")


func _hurt(e: Run.Foe, amount: float, src: StringName) -> float:
	return Damage.dealt(e, amount, src)


func test_armour_stops_acid_only() -> void:
	var run := arena()
	var beetle := foe(run, "beetle", Vector2(40, 40))
	near(_hurt(beetle, 2.0, &"acid"), 0.8, "acid")
	near(_hurt(beetle, 2.0, &"worker"), 2.0, "bite")
	near(_hurt(beetle, 2.0, &"blast"), 2.0, "blast")


func test_corrosion_melts_armour_and_opens_any_body() -> void:
	var run := arena()
	var beetle := foe(run, "beetle", Vector2(40, 40))
	var termite := foe(run, "termite", Vector2(80, 40))
	beetle.corrode_t = 1.0
	termite.corrode_t = 1.0
	near(_hurt(beetle, 2.0, &"acid"), 3.0, "armoured")
	near(_hurt(termite, 2.0, &"worker"), 3.0, "bare")


func test_a_hit_flashes_and_takes_life() -> void:
	var run := arena()
	var e := dummy(run, Vector2(40, 40), 10.0)
	Damage.hurt_enemy(run, e, 4.0, &"acid", Vector2(38, 40))
	near(e.hp, 6.0, "life")
	check(e.flash > 0.0, "flash")
	same(heard(&"hit")[0].at, Vector2(38, 40), "the cue tells where")
	Damage.hurt_enemy(run, e, 1.0, &"worker")
	heard_times(&"hit", 1, "a bite is silent")


func test_a_dead_enemy_dies_once() -> void:
	var run := arena()
	var e := dummy(run, Vector2(40, 40), 1.0)
	Damage.hurt_enemy(run, e, 5.0, &"acid")
	Damage.hurt_enemy(run, e, 5.0, &"acid")
	Damage.kill(run, e)
	same(run.stats.kills, 1, "kills")
	same(run.score, 10, "score")
	heard_times(&"kill", 1)


func test_the_queen_is_safe_for_a_second_after_a_hit() -> void:
	var run := arena()
	Damage.hurt_queen(run, 1)
	Damage.hurt_queen(run, 1)
	same(run.queen.hp, 5, "life")
	near(run.queen.inv, 1.0, "invulnerability")
	seconds(run, 1.05)
	Damage.hurt_queen(run, 1)
	same(run.queen.hp, 4, "life a second later")
	heard_times(&"hurt", 2)


func test_a_dash_or_a_shield_protects() -> void:
	var run := arena()
	run.queen.dash_t = 0.1
	Damage.hurt_queen(run, 1)
	run.queen.dash_t = 0.0
	run.shield_t = 1.0
	Damage.hurt_queen(run, 1)
	same(run.queen.hp, 6, "life")
	heard_times(&"hurt", 0)


func test_the_last_half_heart_starts_the_death() -> void:
	var run := arena()
	run.queen.hp = 1
	Damage.hurt_queen(run, 1)
	same(run.queen.hp, 0, "life")
	near(run.dying, 1.4, "time left")
	heard_times(&"death", 1)
	check(not run.over, "the run is not over yet")
	seconds(run, 1.5)
	check(run.over and not run.won, "it is now")
	heard_times(&"over", 1)


func test_life_never_goes_below_zero() -> void:
	var run := arena()
	run.queen.hp = 1
	Damage.hurt_queen(run, 5)
	same(run.queen.hp, 0, "life")


func test_a_worker_shrugs_off_blows_that_follow_too_fast() -> void:
	var run := arena("reine")
	var ant := run.workers[0]
	Damage.hurt_worker(run, ant, 1.0)
	Damage.hurt_worker(run, ant, 1.0)
	near(ant.hp, 2.0, "life of a soldier hit twice at once")
	ant.inv = 0.0
	Damage.hurt_worker(run, ant, 2.0)
	check(ant.dead, "dead")
	heard_times(&"worker_hurt", 1)
	heard_times(&"worker_died", 1)
	var before := run.workers.size()
	steps(run, 1)
	same(run.workers.size(), before - 1, "the dead leave the swarm")


func test_a_blast_hurts_each_body_once_and_spares_one() -> void:
	var run := arena()
	var close := dummy(run, Vector2(60, 60))
	var spared := dummy(run, Vector2(60, 70))
	var far := dummy(run, Vector2(120, 60))
	var below := dummy(run, Vector2(64, 60))
	below.under = true
	Damage.splash(run, Vector2(60, 60), 16.0, 3.0, &"blast", spared)
	near(close.hp, 997.0, "in the blast")
	near(spared.hp, 1000.0, "spared")
	near(far.hp, 1000.0, "too far")
	near(below.hp, 1000.0, "underground")


func test_a_blast_hurts_a_centipede_once_per_part() -> void:
	var run := arena()
	var centi := foe(run, "centi", Vector2(200, 72))
	var before := centi.hp
	var parts := centi.parts_in(Vector2(190, 72), 16.0)
	check(parts > 1, "several parts are caught (%d)" % parts)
	Damage.splash(run, Vector2(190, 72), 16.0, 2.0, &"blast")
	near(centi.hp, before - 2.0 * parts, "life")


func test_forty_kills_unlock_the_corrosive_acid() -> void:
	var saved: Array[int] = [0]
	var unlocked := {}
	var run := Run.new("cracheuse", 1, unlocked, func() -> void: saved[0] += 1)
	run.stats.kills = 38
	Damage.kill(run, dummy(run, Vector2(40, 40)))
	check(not unlocked.has("corrode"), "not at 39")
	Damage.kill(run, dummy(run, Vector2(40, 40)))
	Damage.kill(run, dummy(run, Vector2(40, 40)))
	check(unlocked.has("corrode"), "at 40")
	same(run.new_unlocks, ["corrode"] as Array[String], "told once")
	same(saved[0], 1, "saved once")


func test_the_cracked_wall_gives_way() -> void:
	var run := new_run()
	var host := _host(run)
	go_in(run, host)
	run.enemies.clear()
	check(run.wall_up(), "the wall is there")
	check(not host.doors.has(host.secret_dir), "no door yet")
	Damage.hit_wall(run, 7.0)
	check(run.wall_up() and run.wall.hit_t > 0.0, "it holds")
	Damage.hit_wall(run, 1.0)
	check(run.wall.done and host.secret_open, "it is open")
	same(host.doors[host.secret_dir], host.secret_room, "a door to the secret room")
	check(host.secret_room.seen and not host.secret_room.hidden, "it is on the map")
	Damage.hit_wall(run, 1.0)
	heard_times(&"wall", 2)
	heard_times(&"secret", 1)


func _host(run: Run) -> Room:
	for r in run.rooms:
		if r.secret_dir != "":
			return r
	return null
