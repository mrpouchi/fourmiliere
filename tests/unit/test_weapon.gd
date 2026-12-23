extends "res://tests/support/suite.gd"
## How each ant fights.

const Weapon := preload("res://src/sim/weapon.gd")
const Items := preload("res://src/sim/items.gd")

const PREY := Vector2(136, 20)  # straight above the queen


## Holds the aim on a target until the queen has spat once.
func _spat(run: Run) -> void:
	dummy(run, PREY)
	aim_at(run, PREY)
	steps(run, 1)


func test_each_ant_spits_her_own_way() -> void:
	# ant: jets, damage of one, seconds between spits, speed, life
	var guns := {
		"cracheuse": [1, 1.0, 0.36, 170.0, 1.4], "legionnaire": [5, 0.7, 0.5, 170.0, 0.42], "balle": [1, 3.5, 1.0, 221.0, 1.4],
		"feu": [3, 0.3, 0.12, 170.0, 0.3], "moissonneuse": [1, 1.0, 0.36, 170.0, 1.4],
	}
	for ant: String in guns:
		var run := arena(ant)
		_spat(run)
		var want: Array = guns[ant]
		same(run.shots.size(), want[0], ant + " jets")
		near(run.shots[0].dmg, want[1], ant + " damage")
		near(run.queen.fire_cd, want[2], ant + " interval")
		near(run.shots[0].vel.length(), want[3], ant + " speed")
		near(run.shots[0].life, want[4] - STEP, ant + " life")


func test_looks_of_the_jets() -> void:
	var bullet := arena("balle")
	_spat(bullet)
	check(bullet.shots[0].big and bullet.shots[0].pierce == 4, "a bullet is big and goes through four enemies")
	var fire := arena("feu")
	_spat(fire)
	same(fire.shots[0].kind, "fire", "kind")


func test_queens_without_acid_never_spit() -> void:
	for ant: String in ["reine", "tisserande"]:
		var run := arena(ant)
		_spat(run)
		same(run.shots.size(), 0, ant)


func test_she_waits_for_a_target() -> void:
	var run := arena()
	steps(run, 60)
	same(run.shots.size(), 0, "no enemy")
	dummy(run, PREY)
	steps(run, 60)
	same(run.shots.size(), 0, "not aiming")


func test_fire_rate() -> void:
	var run := arena()
	dummy(run, PREY)
	aim_at(run, PREY)
	seconds(run, 3.6)
	between(run.volley, 10, 11, "spits in 3.6 s")


func test_a_fan_is_even() -> void:
	same(Weapon.fan(1, 0.4), [0.0] as Array[float], "one jet")
	var five := Weapon.fan(5, 0.42)
	for i in 5:
		near(five[i], -0.42 + 0.21 * i, "jet %d" % i)


func test_extra_jets_add_up() -> void:
	var run := arena()
	for item: String in ["split", "back", "double"]:
		Items.grant(run, item)
	_spat(run)
	same(run.shots.size(), 8, "three ahead and one behind, all doubled")
	var wide := arena("legionnaire")
	Items.grant(wide, "split")
	var angles := Weapon.jet_angles(wide, Weapon.gun_of("legionnaire"))
	same(angles.size(), 7, "jets of the legionary")
	near(angles.max(), 0.62, "outside her fan")


func test_damage_stacks() -> void:
	var run := arena()
	for item: String in ["concentrated", "aiguillon"]:
		Items.grant(run, item)
	run.rage_t = 1.0
	var gun := Weapon.gun_of("cracheuse")
	near(Weapon.jet_damage(run, gun, false), (1.0 + 0.5) * 1.6 * 1.6, "flat, then factors")
	near(Weapon.jet_damage(run, gun, true), (1.0 + 0.5) * 1.6 * 1.6 * 3.0, "amber")


func test_standing_still_she_faces_her_target() -> void:
	var run := arena()
	run.queen.dir = 0.0
	_spat(run)
	near(run.queen.dir, -PI / 2, "facing", 0.01)
	run.input.move = Vector2.RIGHT
	steps(run, 1)
	near(run.queen.dir, 0.0, "walking", 0.01)


func test_a_jet_ends_on_the_enemy_it_meets() -> void:
	var run := arena()
	var prey := dummy(run, PREY)
	dummy(run, Vector2(136, 10))
	aim_at(run, PREY)
	steps(run, 1)
	run.input.aim = false
	check(wait_until(run, func() -> bool: return run.shots.is_empty(), 2.0), "the jet lands")
	near(prey.hp, 999.0, "life of the first")
	near(run.enemies[1].hp, 1000.0, "life of the one behind")


func test_silk_is_laid_under_the_cursor_four_patches_at_most() -> void:
	var run := arena("tisserande")
	var e := dummy(run, PREY)
	aim_at(run, Vector2(130, 24))
	steps(run, 1)
	same(run.silk[0].pos, Vector2(130, 24), "place")
	near(run.queen.fire_cd, 0.7, "interval")
	seconds(run, 1.0)
	check(e.hp < 1000.0 and e.slow_t > 0.0, "it wears and slows the enemy")
	seconds(run, 5.0)
	same(run.silk.size(), 4, "patches")


func test_silk_damage_per_second() -> void:
	var run := arena("tisserande")
	var e := dummy(run, PREY)
	run.silk.append({"id": 1, "pos": PREY, "r": 12.0, "life": 6.0, "dur": 6.0})
	seconds(run, 1.0)
	near(e.hp, 1000.0 - 2.2, "life after a second", 0.04)
