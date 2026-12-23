extends "res://tests/support/suite.gd"
## Each boss is fought by the bot and beaten, and nothing that can happen around its death leaves
## the player stuck.

const Bot := preload("res://tests/support/bot.gd")
const Damage := preload("res://src/sim/damage.gd")
const Items := preload("res://src/sim/items.gd")

const FLOOR_OF := {"centi": 1, "rhino": 1, "tqueen": 2, "mantis": 2, "wqueen": 3}


## A run in front of the boss [param kind], in the boss's room of its floor.
func _facing(kind: String, ant := "cracheuse") -> Run:
	var run := new_run(ant)
	if FLOOR_OF[kind] > 1:
		run._dig_floor(FLOOR_OF[kind])
	var lair := room_of(run, "boss")
	lair.boss_kind = kind
	go_in(run, lair)
	hush()
	return run


func test_every_boss_is_beaten_by_play() -> void:
	for kind: String in FLOOR_OF:
		for ant: String in ["cracheuse", "tisserande", "reine"]:
			var run := _facing(kind, ant)
			var build: Array = ["nest", "war", "speedph", "fireeggs", "jelly"] if ant == "reine" else ["split", "concentrated", "gland"]
			for id: String in build + ["carapace", "graine", "wings"]:
				Items.grant(run, id)
			run.queen.max_hp = 40  # the bot is no champion
			run.queen.hp = 40
			run.food = 60
			var bot := Bot.new()
			var phases := {}
			while run.boss != null and run.t < 400.0 and not run.over:
				phases[run.boss.phase] = true
				bot.play(run, run.input)
				run.step(STEP)
			check(run.boss == null and run.dying <= 0.0, "%s against %s: life %d after %d s" % [ant, kind, run.queen.hp, run.t])
			check(phases.size() >= 2, "%s showed its phases to %s" % [kind, ant])
			heard_times(&"boss_down", 1, "%s against %s" % [ant, kind])
			if kind == "wqueen":
				check(run.won, "the last one wins the run")
			else:
				check(run.room.trapdoor and run.room.cleared, "%s: the way down" % kind)


func test_a_boss_may_die_at_any_moment() -> void:
	for kind: String in FLOOR_OF:
		for moment: float in [0.0, 0.5, 1.3, 2.0, 3.1, 4.2, 5.05, 6.4, 7.0, 9.3, 12.5]:
			var run := _facing(kind)
			protect(run)
			seconds(run, moment)
			run.boss.hp = 0.1
			Damage.hurt_enemy(run, run.boss, 1.0, &"blast")
			seconds(run, 0.1)
			check(run.boss == null and run.enemies.all(func(e: Run.Enemy) -> bool: return e.dead), "%s killed at %s s" % [kind, moment])
			check(run.won if kind == "wqueen" else run.room.trapdoor and run.room.cleared, "%s at %s s: the game goes on" % [kind, moment])
			hush()


func test_a_boss_killed_by_each_kind_of_harm_resolves() -> void:
	for how: String in ["acid", "worker", "dash", "blast", "orbit", "silk", "puddle"]:
		var run := _facing("rhino")
		run.boss.hp = 0.1
		Damage.hurt_enemy(run, run.boss, 5.0, StringName(how))
		steps(run, 2)
		check(run.room.trapdoor and run.room.cleared and run.boss == null, how)


func test_the_queen_and_the_boss_fall_together() -> void:
	var run := _facing("rhino")
	run.queen.hp = 1
	Damage.hurt_queen(run, 1)
	Damage.kill(run, run.boss)
	seconds(run, 2.0)
	check(run.over and not run.won, "the run is over")


func test_spores_that_kill_the_boss_while_a_helper_dies() -> void:
	var run := _facing("tqueen")
	Items.grant(run, "spores")
	run.boss.hp = 1.0
	var helper := foe(run, "termite", run.boss.pos + Vector2(10, 0))
	Damage.kill(run, helper)
	steps(run, 2)
	check(run.boss == null and run.room.trapdoor, "both are dead, the way is open")
	heard_times(&"boss_down", 1)
