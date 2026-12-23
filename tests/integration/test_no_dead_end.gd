extends "res://tests/support/suite.gd"
## A run can always go on: every room can be cleared and left, in every layout, by every door.

const Damage := preload("res://src/sim/damage.gd")
const Bot := preload("res://tests/support/bot.gd")


func test_every_door_of_every_layout_can_be_taken() -> void:
	for layout in Content.TEMPLATES.size():
		for dir: String in Room.STEP:
			var run := new_run()
			var here := Room.new()
			var there := Room.new()
			here.lay_out(Content.TEMPLATES[layout])
			there.lay_out(Content.SPECIAL.start)
			here.id = 1
			there.id = 2
			there.type = "shop"
			there.cleared = true
			here.cleared = true
			here.visited = true
			here.doors[dir] = there
			there.doors[Room.OPPOSITE[dir]] = here
			run.rooms.append_array([here, there])
			for start: String in Room.ENTRY:
				Run.Rooms.enter(run, here, "")
				there.visited = false
				run.queen.pos = Room.ENTRY[start]
				var bot := Bot.new()
				var began := run.t
				while run.room == here and run.t - began < 12.0:
					bot.play(run, run.input)
					run.step(STEP)
				same(run.room, there, "layout %d, from %s to %s" % [layout, start, dir])


func test_every_room_of_a_floor_can_be_cleared_and_left() -> void:
	for floor_n in [1, 2, 3]:
		for run_seed in 15:
			var run := new_run("cracheuse", run_seed)
			if floor_n > 1:
				run._dig_floor(floor_n)
			for room in run.rooms:
				if room.type in ["secret", "boss"]:
					continue
				go_in(run, room) if not room.doors.is_empty() else null
				for wave in 4:
					for e: Run.Foe in run.enemies.duplicate():
						Damage.kill(run, e)
					seconds(run, 1.0)
				check(room.cleared, "floor %d seed %d: %s" % [floor_n, run_seed, room.type])
				for dir: String in room.doors:
					check(room.door_open(dir), "floor %d seed %d: door %s of %s" % [floor_n, run_seed, dir, room.type])


func test_enemies_that_kill_each_other_in_a_chain_clear_the_room() -> void:
	var run := new_run()
	Run.Items.grant(run, "spores")
	go_in(run, room_of(run, "normal"))
	run.enemies.clear()
	for i in 6:
		foe(run, "termite", Vector2(60 + i * 12, 60)).hp = 1.0
	Damage.kill(run, run.enemies[0])
	steps(run, 2)
	check(run.enemies.is_empty() and run.room.cleared, "all of them")
	same(run.stats.kills, 6, "kills")


func test_a_queen_who_dies_as_the_room_falls_silent_still_ends_her_run() -> void:
	var run := new_run()
	go_in(run, room_of(run, "normal"))
	run.queen.hp = 1
	Damage.hurt_queen(run, 1)
	run.enemies.clear()
	seconds(run, 2.0)
	check(run.over and not run.won, "over")


func test_a_swarm_queen_left_with_nothing_still_clears_a_room() -> void:
	var run := new_run("reine", 5)
	go_in(run, room_of(run, "normal"))
	run.workers.clear()
	run.food = 0
	run.queen.max_hp = 200
	run.queen.hp = 200
	var bot := Bot.new()
	while not run.room.cleared and run.t < 300.0:
		bot.play(run, run.input)
		run.step(STEP)
	check(run.room.cleared, "after %d s" % run.t)


func test_a_soldier_reaches_every_enemy_in_every_layout() -> void:
	for layout in Content.TEMPLATES.size():
		var run := arena("reine", 2)
		protect(run)
		run.room.lay_out(Content.TEMPLATES[layout])
		run.queen.pos = Room.ENTRY.w
		foe(run, "nasute", Vector2(250, 20))
		for i in ceili(60.0 / STEP):
			if run.enemies.is_empty():
				break
			aim_at(run, run.enemies[0].pos)
			run.step(STEP)
		check(run.enemies.is_empty(), "layout %d" % layout)
