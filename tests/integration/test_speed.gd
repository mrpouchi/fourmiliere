extends "res://tests/support/suite.gd"
## The rules must leave the frame to the picture: 0.6 ms per step at most, on average.

const LIMIT := 0.6
const STEPS := 300
const TURNS := 5              # the best of a few turns: other programs may slow some of them


## Milliseconds per step of a fight that never ends: ten workers against seven enemies.
func _cost_of(ant: String, items: Array, floor_n: int) -> float:
	var run := arena(ant, floor_n)
	run.room.lay_out(Content.TEMPLATES[3])
	for id: String in items:
		Run.Items.grant(run, id)
	while run.workers.size() < 10:
		Run.Swarm.join(run, ["soldier", "kamikaze", "nurse", "carrier"][run.workers.size() % 4], Room.CENTRE)
	for i in 7:
		var kinds: Array = Content.FOES[floor_n]
		foe(run, kinds[i % kinds.size()].kind, Run.Grid.tile_centre(2 + i * 2, 1)).hp = INF
	for ant_of in run.workers:
		ant_of.hp = INF
	aim_at(run, Vector2(60, 40))
	protect(run)
	var best := INF
	for turn in TURNS:
		var began := Time.get_ticks_usec()
		for i in STEPS:
			run.input.move = Vector2.from_angle(run.t)
			run.step(STEP)
		best = minf(best, (Time.get_ticks_usec() - began) / 1000.0 / STEPS)
	same(run.enemies.size(), 7, "enemies still there")
	return best


func test_a_full_room_is_cheap() -> void:
	for scene: Array in [["reine", [], 1], ["reine", ["guard", "firefly", "spitter"], 3], ["legionnaire", ["split", "double", "bounce", "pierce", "homing", "puddle", "explosive", "orbit"], 3]]:
		var cost := _cost_of(scene[0], scene[1], scene[2])
		print("  %s with %d items on floor %d: %.3f ms per step" % [scene[0], scene[1].size(), scene[2], cost])
		check(cost < LIMIT, "%s on floor %d: %.3f ms" % [scene[0], scene[2], cost])
