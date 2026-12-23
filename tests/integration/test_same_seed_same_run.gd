extends "res://tests/support/suite.gd"
## The same ant, seed and inputs always give the same run.

const Bot := preload("res://tests/support/bot.gd")
const LENGTH := 90.0


## Every cue of a run played by the bot, and its last state, as one text.
func _story(ant: String, run_seed: int) -> String:
	var run := Run.new(ant, run_seed, everything(), Callable())
	var lines: PackedStringArray = []
	run.cue.connect(func(name: StringName, at: Vector2, data: Dictionary) -> void:
		var told := data.duplicate()
		told.erase("enemy")
		lines.append("%s %s %s" % [name, at, told]))
	var bot := Bot.new()
	for i in ceili(LENGTH / STEP):
		bot.play(run, run.input)
		run.step(STEP)
	lines.append("%s %s %d %d %d" % [run.queen.pos, run.t, run.score, run.food, run.rng.state])
	for e in run.enemies:
		lines.append("%s %s %s" % [e.kind, e.pos, e.hp])
	return "\n".join(lines)


func test_same_seed_same_run() -> void:
	for ant: String in Content.CHAR_IDS:
		var first := _story(ant, 21)
		check(first.length() > 2000, ant + " did something")
		check(first == _story(ant, 21), ant + ": the second run is identical")


func test_another_seed_is_another_run() -> void:
	check(_story("cracheuse", 21) != _story("cracheuse", 22), "different")


func test_the_view_may_draw_random_numbers_without_changing_the_run() -> void:
	seed(1)
	var first := _story("feu", 4)
	seed(2)
	randf()
	check(first == _story("feu", 4), "the global random source is not used")
