extends "res://tests/support/suite.gd"
## Coming into a room, waves, curse, clearing, bosses, trapdoor and the ends of a run.

const Damage := preload("res://src/sim/damage.gd")


func _kill_all(run: Run) -> void:
	for e: Run.Foe in run.enemies.duplicate():
		Damage.kill(run, e)


## The queen in the boss's room of the floor [param floor_n], boss awake.
func _at_the_boss(floor_n: int, run_seed := 1) -> Run:
	var run := new_run("cracheuse", run_seed)
	if floor_n > 1:
		run._dig_floor(floor_n)
	go_in(run, room_of(run, "boss"))
	run.boss.spawn_t = 0.0
	run.queen.pos = Vector2(20, 130)
	return run


func test_a_run_starts_in_a_calm_room_and_tells_the_floor() -> void:
	var run := new_run()
	same(run.room.type, "start", "room")
	same(run.queen.pos, Room.CENTRE, "place")
	same(run.banners[0].title, Content.FLOOR_NAME[1], "message")
	steps(run, 1)
	heard_times(&"floor", 1)
	heard_times(&"room", 1)


func test_a_room_is_cleared_by_the_last_death() -> void:
	var run := new_run()
	go_in(run, room_of(run, "normal"))
	check(not run.enemies.is_empty() and not run.room.cleared, "a fight")
	run.enemies[0].dead = true
	steps(run, 1)
	check(not run.room.cleared or run.enemies.is_empty(), "not while someone is left")
	hush()
	_kill_all(run)
	steps(run, 1)
	check(run.room.cleared, "cleared")
	same(run.stats.rooms, 1, "count")
	heard_times(&"room_clear", 1)
	heard_times(&"door_open", 1)
	steps(run, 60)
	heard_times(&"room_clear", 1, "once")


func test_a_cleared_room_stays_empty() -> void:
	var run := new_run()
	var fight := room_of(run, "normal")
	go_in(run, fight)
	_kill_all(run)
	steps(run, 1)
	go_in(run, run.rooms[0])
	go_in(run, fight)
	same(run.enemies.size(), 0, "enemies")


func test_leaving_forgets_what_flew_and_crept() -> void:
	var run := new_run("reine")
	go_in(run, room_of(run, "normal"))
	Run.Projectiles.throw(run, Vector2(60, 60), 0.0, 50.0, "glue")
	Run.Projectiles.slam(run, Vector2(60, 60), 50.0, &"shake_beetle")
	run.webs.append({"id": 1, "pos": Vector2(60, 60), "r": 11.0, "life": 6.0})
	Run.Swarm.join(run, "soldier", Vector2.ZERO, true)
	var swarm := run.workers.size()
	go_in(run, run.rooms[0])
	same([run.eshots.size(), run.waves.size(), run.webs.size(), run.enemies.size()], [0, 0, 0, 0], "left behind")
	same(run.workers.size(), swarm - 1, "the passing helper leaves")
	for ant in run.workers:
		same(ant.pos, run.queen.pos, "the swarm follows")


func test_a_challenge_is_three_waves_and_a_prize() -> void:
	var unlocked := {"sucre": true}
	var run := Run.new("cracheuse", 1, unlocked, Callable())
	listen(run)
	var room := room_of(run, "challenge")
	go_in(run, room)
	for wave in 3:
		check(not run.enemies.is_empty(), "wave %d is here" % (wave + 1))
		_kill_all(run)
		steps(run, 1)
		same(room.cleared, wave == 2, "cleared after wave %d" % (wave + 1))
		seconds(run, 1.0)
	same(heard(&"wave").map(func(c: Dictionary) -> int: return c.data.n), [1, 2, 3], "waves told")
	same(room.pedestals.size() + room.pickups.filter(func(p: Dictionary) -> bool: return p.kind == "bigfood").size() + run.items.size() + mini(1, run.food), 1, "one prize")
	check(unlocked.has("fireeggs"), "it unlocks the fire eggs")


func test_the_curse_takes_a_heart_but_never_the_last_half() -> void:
	for life: Array in [[6, 4], [2, 1], [1, 1]]:
		var run := new_run()
		run.queen.hp = life[0]
		var room := room_of(run, "curse")
		go_in(run, room)
		same(run.queen.hp, life[1], "from %d" % life[0])
		go_in(run, run.rooms[0])
		go_in(run, room)
		same(run.queen.hp, life[1], "only once")


func test_a_dead_boss_opens_the_way_down() -> void:
	var run := _at_the_boss(1)
	var helper := foe(run, "termite", Vector2(200, 100))
	hush()
	Damage.kill(run, run.boss)
	check(helper.dead, "its helpers fall")
	same(run.boss, null, "no boss")
	steps(run, 1)
	check(run.room.trapdoor and run.room.cleared, "a trapdoor, open doors")
	same(run.room.pedestals.size(), 1, "an item")
	same(run.enemies.size(), 0, "nobody left")
	heard_times(&"boss_down", 1)
	heard_times(&"kill", 1)
	near(heard_once_at_least(&"shake").power, 1.0, "shake")
	check(not run.won, "the run goes on")


func test_the_trapdoor_leads_to_the_next_floor() -> void:
	var run := _at_the_boss(1)
	Damage.kill(run, run.boss)
	seconds(run, 0.5)
	hush()
	run.queen.pos = Room.TRAPDOOR_AT
	steps(run, 1)
	check(run.fade != null, "she falls")
	heard_times(&"fall", 1)
	seconds(run, 0.55)
	same(run.floor_n, 1, "still falling")
	seconds(run, 0.1)
	same(run.floor_n, 2, "second floor")
	same(run.room.type, "start", "in its first room")
	same(run.queen.pos, Room.CENTRE, "in the middle")
	heard_times(&"floor", 1)
	seconds(run, 0.7)
	same(run.fade, null, "landed")
	same(run.stats.floor, 2, "record")


func test_a_trapdoor_that_opens_under_her_waits_until_she_steps_off() -> void:
	var run := _at_the_boss(1)
	run.queen.pos = Room.TRAPDOOR_AT
	protect(run)
	Damage.kill(run, run.boss)
	seconds(run, 1.0)
	same(run.fade, null, "she keeps her footing")
	run.queen.pos = Room.TRAPDOOR_AT + Vector2(20, 0)
	steps(run, 1)
	run.queen.pos = Room.TRAPDOOR_AT
	steps(run, 1)
	check(run.fade != null, "then she falls")


func test_the_last_boss_ends_the_run() -> void:
	var run := _at_the_boss(3)
	same(run.boss.kind, "wqueen", "boss")
	protect(run)
	Damage.kill(run, run.boss)
	check(run.won and not run.over, "won, with time to enjoy it")
	near(run.win_t, 2.4, "time left")
	seconds(run, 2.5)
	check(run.over and run.won, "over")
	heard_times(&"win", 1)
	heard_times(&"over", 0)
	var t := run.t
	steps(run, 10)
	same(run.t, t, "nothing moves any more")


func test_a_tie_with_the_last_boss_is_a_defeat() -> void:
	var run := _at_the_boss(3)
	run.queen.hp = 1
	Damage.hurt_queen(run, 1)
	Damage.kill(run, run.boss)
	check(not run.won, "not won")
	seconds(run, 2.0)
	check(run.over and not run.won, "lost")
	heard_times(&"over", 1)
	heard_times(&"win", 0)


func test_messages_wait_for_each_other() -> void:
	var run := arena()
	run.announce("a", "", "gold")
	seconds(run, 1.0)
	run.announce("b", "", "red")
	seconds(run, 0.5)
	same(run.banners[0].title, "b", "the first one leaves sooner when another waits")
	seconds(run, 2.7)
	same(run.banners.size(), 0, "then all is quiet")


func test_boss_unlocks() -> void:
	var unlocked := {}
	var run := Run.new("cracheuse", 1, unlocked, Callable())
	go_in(run, room_of(run, "boss"))
	Damage.kill(run, run.boss)
	check(unlocked.has("pierce") and unlocked.has("guard"), "first floor")
	run._dig_floor(3)
	go_in(run, room_of(run, "boss"))
	Damage.kill(run, run.boss)
	check(unlocked.has("puddle"), "third floor")
