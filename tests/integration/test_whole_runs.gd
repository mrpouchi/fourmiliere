extends "res://tests/support/suite.gd"
## A player who only touches the controls plays the game from the first room to the end.

const Bot := preload("res://tests/support/bot.gd")
const Items := preload("res://src/sim/items.gd")

const SEEDS := 3              # whole runs per ant
const LONGEST := 45.0 * 60.0  # seconds after which a run counts as stuck
## Items a lucky player may well have: enough for the bot to reach the end.
const KIT := {"acid": ["split", "concentrated", "gland", "carapace", "graine", "pierce", "homing", "wings"], "swarm": ["nest", "war", "speedph", "carapace", "graine", "jelly", "fireeggs", "wings"]}


## Plays [param run] until [param stop] says so or the run is over. Checks its state on the way.
func _play(run: Run, stop: Callable, longest := LONGEST) -> void:
	var bot := Bot.new()
	var count := 0
	while not run.over and not stop.call() and run.t < longest and problems.is_empty():
		bot.play(run, run.input)
		run.step(STEP)
		count += 1
		if count % 30 == 0:
			_sane(run)


## Things that must be true at any moment.
func _sane(run: Run) -> void:
	var q := run.queen
	var where := "%s seed %d at %.1f s, floor %d, %s" % [run.char_id, run.seed_value, run.t, run.floor_n, run.room.type]
	check(q.pos.is_finite() and Rect2(Vector2.ZERO, Run.Grid.SIZE).grow(16.0).has_point(q.pos), "%s: queen at %s" % [where, q.pos])
	check(q.hp >= 0 and q.hp <= q.max_hp and run.food >= 0 and run.keys >= 0, "%s: life %d of %d, food %d, keys %d" % [where, q.hp, q.max_hp, run.food, run.keys])
	check(run.enemies.size() < 40 and run.shots.size() < 300 and run.eshots.size() < 200 and run.banners.size() < 12, where + ": lists stay short")
	for e in run.enemies:
		check(e.pos.is_finite() and not is_nan(e.dir) and e.hp <= e.max_hp, "%s: %s at %s" % [where, e.kind, e.pos])
	if run.boss == null and run.trans == null and run.room.type == "boss" and run.dying <= 0.0 and not run.won:
		check(run.room.cleared and (run.room.trapdoor or run.floor_n == 3), where + ": a dead boss opens the way")


func test_every_ant_plays_whole_runs_to_an_end() -> void:
	for ant: String in Content.CHAR_IDS:
		for run_seed in range(1, SEEDS + 1):
			var run := Run.new(ant, run_seed, everything(), Callable())
			_play(run, func() -> bool: return false)
			check(run.over, "%s seed %d still plays after %d s: floor %d, %s room, %s" % [ant, run_seed, run.t, run.floor_n, run.room.type, run.enemies.map(func(e: Run.Enemy) -> String: return e.kind)])
			check(run.stats.rooms > 0, "%s seed %d cleared rooms" % [ant, run_seed])
			if not problems.is_empty():
				return


func test_every_ant_goes_down_three_floors_and_wins() -> void:
	for ant: String in Content.CHAR_IDS:
		var run := new_run(ant, 7)
		for id: String in KIT["swarm" if ant == "reine" else "acid"]:
			Items.grant(run, id)
		run.queen.max_hp = 40  # the bot plays every room of the game, it needs some margin
		run.queen.hp = 40
		_play(run, func() -> bool: return false)
		check(run.over and run.won, "%s: floor %d, %d s, life %d" % [ant, run.floor_n, run.t, run.queen.hp])
		same(heard(&"floor").map(func(c: Dictionary) -> int: return c.data.n), [1, 2, 3], ant + ": floors")
		same(heard(&"boss_down").size(), 3, ant + ": bosses")
		heard_times(&"fall", 2, ant)
		heard_times(&"win", 1, ant)
		heard_times(&"over", 0, ant)
		hush()


func test_every_ant_clears_the_first_rooms() -> void:
	for ant: String in Content.CHAR_IDS:
		var run := new_run(ant, 3)
		_play(run, func() -> bool: return run.stats.rooms >= 3, 400.0)
		check(run.stats.rooms >= 3, "%s cleared %d rooms in %d s" % [ant, run.stats.rooms, run.t])
		hush()
