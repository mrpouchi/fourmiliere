extends "res://tests/support/suite.gd"
## Enemies and bosses: their states, their warnings, their attacks and their marks.

const KINDS := ["termite", "nasute", "beetle", "spider", "wasp", "gnat", "worm", "roller", "centi", "rhino", "tqueen", "mantis", "wqueen"]
const WATCHED := 80.0         # seconds each one is observed


## An enemy or a boss, awake, in an empty room.
func _live(run: Run, kind: String) -> Run.Foe:
	if not Content.BOSSES.has(kind):
		return foe(run, kind, Vector2(60, 40))
	Encounters.spawn_boss(run, kind)
	run.boss.spawn_t = 0.0
	return run.boss


## The queen walks in a circle and cannot be hurt, so that every distance comes up.
func _wander(run: Run) -> void:
	protect(run)
	run.input.move = Vector2.from_angle(run.t * 0.9)


func test_every_state_change_is_in_the_table_and_every_one_happens() -> void:
	for kind: String in KINDS:
		var run := arena("cracheuse", 2)
		var e := _live(run, kind)
		var seen := {}
		var last := e.state
		for i in ceili(WATCHED / STEP):
			_wander(run)
			if i == ceili(WATCHED / STEP) >> 1:
				e.hp = e.max_hp * 0.2  # the last phase of a boss
			run.step(STEP)
			if e.state != last:
				check(e.state in e.moves().get(last, []), "%s went from %s to %s" % [kind, last, e.state])
				seen["%s > %s" % [last, e.state]] = true
				last = e.state
		for from: StringName in e.moves():
			for to: StringName in e.moves()[from]:
				if from != to:
					check(seen.has("%s > %s" % [from, to]), "%s never went from %s to %s" % [kind, from, to])


func test_a_forbidden_state_change_reports_an_error() -> void:
	var run := arena()
	var e := foe(run, "termite", Vector2(40, 40))
	e.go(&"charge")
	same(errors().size(), 1, "errors")


func test_enemies_stay_in_the_room_and_out_of_the_rocks() -> void:
	for kind: String in KINDS:
		var run := arena("cracheuse", 3)
		var boss := Content.BOSSES.has(kind)
		run.room.lay_out(Content.SPECIAL.boss if boss else Content.TEMPLATES[2])
		var e := _live(run, kind)
		for i in ceili(30.0 / STEP):
			_wander(run)
			run.step(STEP)
			check(Rect2(Vector2.ZERO, Run.Grid.SIZE).has_point(e.pos), "%s at %s" % [kind, e.pos])
			check(e.fly or boss or not Run.Grid.solid_at(run.room, e.pos), "%s in a rock at %s" % [kind, e.pos])
			if not problems.is_empty():
				return


# ---- Warnings -----------------------------------------------------------------------------
## What counts as the attack of each kind: a cue, or a state.
const STRIKES := {
	"termite": [&"charge"], "nasute": [&"glue"], "beetle": [&"slam"], "spider": [&"leap"], "wasp": [&"charge"], "worm": [&"emerge", &"glue"],
	"roller": [&"roll"], "centi": [&"lunge", &"glue"], "rhino": [&"charge"], "tqueen": [&"glue"], "mantis": [&"glue", &"leap", &"slam"], "wqueen": [&"glue", &"dive"],
}


func test_every_attack_is_told_in_advance() -> void:
	for kind: String in STRIKES:
		var run := arena("cracheuse", 2)
		var e := _live(run, kind)
		if e.boss:
			e.hp = e.max_hp * 0.45
			Config.override(&"boss_minions_max", 0)  # only the boss may throw glue
		var warned := 0.0             # seconds the warning has been up
		var strikes := 0
		var last := e.state
		for i in ceili(40.0 / STEP):
			_wander(run)
			hush()
			run.step(STEP)
			var struck: bool = cues.any(func(c: Dictionary) -> bool: return c.name in STRIKES[kind] and (c.name != &"glue" or c.data.dir != null))
			struck = struck or (e.state != last and e.state in STRIKES[kind])
			last = e.state
			if struck and not (kind == "rhino" and e.state == &"stun"):
				strikes += 1
				check(strikes == 1 or warned >= 0.3, "%s at %.2f s: warned for %.2f s only" % [kind, run.t, warned])
			warned = warned + STEP if e.tell > 0.0 else 0.0
			between(e.tell, 0.0, 1.0, kind + " tell")
		check(strikes >= 4, "%s struck %d times" % [kind, strikes])
		Config.reload()


func test_a_warning_grows_until_the_attack() -> void:
	var run := arena()
	protect(run)
	var e := foe(run, "termite", Vector2(80, 72))
	check(wait_until(run, func() -> bool: return e.state == &"wind"), "it winds up")
	var before := -1.0
	while e.state == &"wind":
		check(e.tell > before, "from %s to %s" % [before, e.tell])
		before = e.tell
		steps(run, 1)
	between(before, 0.9, 1.0, "last warning")
	same(e.state, &"charge", "then it charges")
	same(e.tell, 0.0, "the warning is over")


func test_a_gnat_only_touches() -> void:
	var run := arena()
	var e := foe(run, "gnat", Vector2(60, 40))
	check(wait_until(run, func() -> bool: return run.queen.hp < 6), "it stings by touch")
	same(e.tell, 0.0, "no warning")


func test_a_fast_foe_hurts_the_queen_one_step_after_it_reached_her() -> void:
	for kind in ["rhino", "mantis", "wqueen", "termite"]:
		var run := arena()
		var e := _live(run, kind) if kind != "termite" else foe(run, kind, Vector2(60, 40))
		e.stood = Vector2(60, 40)
		e.pos = run.queen.pos  # the step ends on her
		var life: int = run.queen.hp
		e.touch(run)
		same(run.queen.hp, life, "%s has just arrived" % kind)
		e.stood = e.pos
		e.touch(run)
		check(run.queen.hp < life, "%s hurts at the next step" % kind)


# ---- Attacks ------------------------------------------------------------------------------
func test_a_nasute_spits_one_jet_then_three_on_lower_floors() -> void:
	for floor_n in [1, 2]:
		var run := arena("cracheuse", floor_n)
		protect(run)
		foe(run, "nasute", Vector2(60, 40))
		check(wait_until(run, func() -> bool: return not run.eshots.is_empty()), "it spits")
		same(run.eshots.size(), 1 if floor_n == 1 else 3, "jets on floor %d" % floor_n)
		same(run.eshots[0].kind, "glue", "glue")


func test_a_beetle_shakes_the_ground() -> void:
	var run := arena()
	protect(run)
	foe(run, "beetle", Vector2(120, 40))
	check(wait_until(run, func() -> bool: return not run.waves.is_empty()), "it slams")
	same(run.waves[0].max, 56.0, "reach")
	heard_times(&"slam", 1)
	near(heard_once_at_least(&"shake").power, 0.3, "shake")


func test_a_wave_hurts_once_as_it_passes() -> void:
	var run := arena()
	Run.Projectiles.slam(run, Vector2(136, 40), 56.0, &"shake_beetle")
	seconds(run, 0.2)
	same(run.queen.hp, 6, "before it reaches her")
	seconds(run, 0.3)
	same(run.queen.hp, 5, "after")
	run.queen.inv = 0.0
	seconds(run, 1.0)
	same(run.queen.hp, 5, "once only")
	same(run.waves.size(), 0, "the ring is gone")


func test_a_spider_weaves_every_other_landing() -> void:
	var run := arena("cracheuse", 2)
	protect(run)
	foe(run, "spider", Vector2(60, 40))
	check(wait_until(run, func() -> bool: return heard(&"land").size() >= 4), "it lands")
	heard_times(&"web", 2)
	check(heard(&"leap").size() >= 4, "it leaps")


func test_a_web_slows_the_queen() -> void:
	var run := arena()
	run.input.move = Vector2.RIGHT
	steps(run, 1)
	var free := run.queen.speed
	run.webs.append({"id": 1, "pos": run.queen.pos, "r": 11.0, "life": 6.0})
	steps(run, 1)
	near(run.queen.speed, free * 0.55, "speed", 0.05)


func test_a_worm_is_out_of_reach_below_ground() -> void:
	var run := arena("cracheuse", 2)
	protect(run)
	var e := foe(run, "worm", Vector2(100, 40))
	aim_at(run, e.pos)
	steps(run, 1)
	same(run.target, null, "nothing to aim at")
	check(wait_until(run, func() -> bool: return not e.under), "it comes up")
	heard_times(&"emerge", 1)
	steps(run, 1)
	same(run.target, e, "now there is")
	run.input.aim = false
	check(wait_until(run, func() -> bool: return e.under), "it goes down")
	heard_times(&"burrow", 1)
	same(heard(&"glue").size(), 1, "it spat once")


func test_a_roller_is_armoured_while_it_rolls() -> void:
	var run := arena("cracheuse", 2)
	protect(run)
	var e := foe(run, "roller", Vector2(60, 40))
	for i in 1200:
		steps(run, 1)
		same(e.armor, e.state == &"roll", "armour in %s" % e.state)
	check(not heard(&"roll_bounce").is_empty(), "it bounces")


func test_slowed_enemies_walk_slower() -> void:
	var run := arena()
	var free := foe(run, "beetle", Vector2(20, 72))
	var slowed := foe(run, "beetle", Vector2(252, 72))
	free.cd = 100.0
	slowed.cd = 100.0
	slowed.slow_t = 100.0
	steps(run, 1)
	near(slowed.speed / free.speed, 0.6, "factor", 0.01)


func test_enemies_push_each_other_apart() -> void:
	var run := arena()
	var a := dummy(run, Vector2(60, 60))
	var b := dummy(run, Vector2(62, 60))
	seconds(run, 0.5)
	check(a.pos.distance_to(b.pos) >= a.r + b.r - 0.5, "distance %s" % a.pos.distance_to(b.pos))


# ---- Bosses -------------------------------------------------------------------------------
func test_bosses_change_phase_as_they_weaken() -> void:
	var limits := {"centi": [0.5], "rhino": [0.5], "mantis": [0.5], "wqueen": [0.5], "tqueen": [0.6, 0.25]}
	for kind: String in limits:
		var run := arena()
		var e := _live(run, kind)
		protect(run)
		steps(run, 1)
		same(e.phase, 1, kind + " at full life")
		for i in limits[kind].size():
			e.hp = e.max_hp * limits[kind][i] - 0.1
			steps(run, 1)
			same(e.phase, i + 2, "%s at %s of its life" % [kind, limits[kind][i]])


func test_bosses_call_four_helpers_at_most() -> void:
	for kind: String in ["tqueen", "wqueen"]:
		var run := arena()
		var e := _live(run, kind)
		e.hp = e.max_hp * 0.45
		var most := 0
		for i in ceili(60.0 / STEP):
			_wander(run)
			run.step(STEP)
			most = maxi(most, run.minions())
		between(most, 4, 5, kind + " helpers")  # she calls two at a time


func test_the_rings_of_a_centipede_follow_its_head() -> void:
	var run := arena()
	var e := _live(run, "centi")
	same(e.segs.size(), 9, "rings")
	for i in 600:
		_wander(run)
		run.step(STEP)
	var ahead := e.pos
	for s: Dictionary in e.segs:
		between(ahead.distance_to(s.pos), 0.0, 9.01, "gap")
		ahead = s.pos


func test_a_ring_can_be_aimed_at_shot_and_hurts() -> void:
	var run := arena()
	var e := _live(run, "centi")
	e.spawn_t = INF
	var tail: Vector2 = e.segs[-1].pos
	near(e.gap(tail), 0.0, "distance from the tail")
	run.queen.pos = tail + Vector2(0, 30)
	aim_at(run, tail)
	var before := e.hp
	seconds(run, 1.0)
	check(e.hp < before, "a jet lands on it")
	check(e.touches(tail, 5.0), "it touches")


func test_a_rhino_charges_until_a_wall_stuns_it() -> void:
	var run := arena()
	protect(run)
	var e := _live(run, "rhino")
	check(wait_until(run, func() -> bool: return e.state == &"charge", 3.0), "it charges")
	check(wait_until(run, func() -> bool: return e.state == &"stun", 3.0), "it is stunned")
	heard_times(&"slam", 1)
	near(e.state_d, 1.0, "time stunned")
	near(heard_once_at_least(&"shake").power, 0.75, "shake")
	same(run.eshots.size(), 0, "no glue at first")
	e.hp = e.max_hp * 0.4
	check(wait_until(run, func() -> bool: return heard(&"slam").size() == 2, 5.0), "again")
	same(run.eshots.size(), 8, "glue all around when it is weak")


func test_a_mantis_leaps_near_the_queen() -> void:
	var run := arena()
	protect(run)
	_live(run, "mantis")
	check(wait_until(run, func() -> bool: return not heard(&"land").is_empty(), 8.0), "it lands")
	check(run.boss.pos.distance_to(run.queen.pos) < 80.0, "near her")
	same(run.waves.size(), 1, "the ground shakes")
	same(run.eshots.filter(func(s: Dictionary) -> bool: return s.kind != "venom").size(), 0, "it throws venom only")


func test_a_ring_crossed_in_a_dash_does_not_hurt_once_the_dash_is_over() -> void:
	var run := arena()
	Run.Projectiles.slam(run, run.queen.pos + Vector2(30, 0), 60.0, &"shake_beetle")
	var ring := run.waves[0]
	check(wait_until(run, func() -> bool: return ring.r > 25.5, 2.0), "the ring comes")
	var life: int = run.queen.hp
	run.queen.dash_t = STEP * 0.5  # protected for the very step in which it reaches her
	check(wait_until(run, func() -> bool: return ring.hit, 1.0), "it passes under her")
	run.queen.dash_t = 0.0
	run.queen.inv = 0.0
	ring.r = run.queen.pos.distance_to(ring.pos)
	steps(run, 1)
	same(run.queen.hp, life, "life")
