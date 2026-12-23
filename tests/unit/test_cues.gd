extends "res://tests/support/suite.gd"
## Every cue of the contract (design/rebuild64.md, "Cues") is heard at the right moment, with its
## data. The name of a test is test_cue_<cue>.

const Damage := preload("res://src/sim/damage.gd")
const Items := preload("res://src/sim/items.gd")
const Loot := preload("res://src/sim/loot.gd")
const Swarm := preload("res://src/sim/swarm.gd")

const PREY := Vector2(136, 20)

## The whole list, with the data each cue carries.
const CUES := {
	"spit": ["dir", "kind", "big"], "acid": ["kind", "big"], "hit": ["kind"], "kill": ["kind", "boss", "champ", "enemy"], "worker_died": ["kind"],
	"hurt": [], "worker_hurt": [], "rage": [], "dash": ["dir"], "step_dust": [], "glue": ["dir", "kind"], "slam": [], "boom": ["radius"], "spores": [],
	"heal": [], "gold": [], "hatch": [], "lay": [], "pickup": ["kind"], "item": ["id", "rarity"], "transform": ["family"], "unlock": ["id"],
	"buy": ["what"], "denied": [], "chest": [], "wall": [], "secret": ["dir"], "target": [], "click": ["ok"], "door_open": [], "door_close": [],
	"room": ["type"], "room_clear": [], "wave": ["n"], "boss": ["kind"], "boss_down": ["kind"], "burrow": [], "emerge": [], "web": [],
	"leap": ["kind"], "land": ["kind"], "roll_bounce": [], "shield": [], "shield_end": [], "honeyrain": [], "active": ["id"], "shake": ["power"],
	"fall": [], "floor": ["n"], "death": [], "over": [], "win": [],
}


func test_every_cue_has_its_test_and_no_other_is_ever_said() -> void:
	for name: String in CUES:
		check(has_method("test_cue_" + name), "%s is tested" % name)
	var said := RegEx.create_from_string("say\\(&\"([a-z_]+)\"")
	var found := {}
	for folder: String in ["res://src/sim", "res://src/sim/foes"]:
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".gd"):
				for m in said.search_all(FileAccess.get_file_as_string(folder.path_join(file))):
					found[m.get_string(1)] = file
	for name: String in found:
		check(CUES.has(name), "%s, said by %s, is in the contract" % [name, found[name]])
	for name: String in CUES:
		check(found.has(name), "%s is said somewhere" % name)


# ---- Helpers ------------------------------------------------------------------------------
## Fails unless the cue [param name] was heard exactly once since the last hush, at [param at],
## with the data of the contract. Returns its data.
func _once(name: String, at: Vector2, slack := 0.5) -> Dictionary:
	var all := heard(StringName(name))
	same(all.size(), 1, name + ": times")
	if all.is_empty():
		return {}
	var c := all[0]
	check(c.at.distance_to(at) <= slack, "%s: at %s, expected %s" % [name, c.at, at])
	same(c.data.keys(), CUES[name], name + ": data")
	return c.data


func _prey(run: Run) -> Run.Foe:
	var e := dummy(run, PREY)
	aim_at(run, PREY)
	return e


func _in(type: String) -> Run:
	var run := new_run()
	var room := room_of(run, type)
	steps(run, 1)
	hush()
	go_in(run, room)
	return run


# ---- Fighting -----------------------------------------------------------------------------
func test_cue_spit() -> void:
	var run := arena("feu")
	_prey(run)
	steps(run, 1)
	var data := _once("spit", Vector2(136, 65))
	near(data.dir, -PI / 2, "direction")
	same([data.kind, data.big], ["fire", false], "looks")


func test_cue_acid() -> void:
	var run := arena("balle")
	_prey(run)
	steps(run, 1)
	run.input.aim = false
	check(wait_until(run, func() -> bool: return run.shots.is_empty(), 3.0), "the jet ends")
	same(_once("acid", Vector2(136, 2), 3.0), {"kind": "", "big": true}, "data")


func test_cue_hit() -> void:
	var run := arena()
	var e := _prey(run)
	check(wait_until(run, func() -> bool: return e.hp < 1000.0, 2.0), "a hit")
	same(_once("hit", PREY, 9.0).kind, "termite", "kind")


func test_cue_kill() -> void:
	var run := arena()
	var e := _prey(run)
	e.hp = 0.5
	check(wait_until(run, func() -> bool: return e.dead, 2.0), "a death")
	same(_once("kill", PREY), {"kind": "termite", "boss": false, "champ": false, "enemy": e}, "data")


func test_cue_worker_died() -> void:
	var run := arena("reine")
	Damage.hurt_worker(run, run.workers[3], 9.0)
	same(_once("worker_died", run.workers[3].pos).kind, "kamikaze", "kind")


func test_cue_worker_hurt() -> void:
	var run := arena("reine")
	Damage.hurt_worker(run, run.workers[0], 1.0)
	_once("worker_hurt", run.workers[0].pos)


func test_cue_hurt() -> void:
	var run := arena()
	foe(run, "gnat", run.queen.pos)
	steps(run, 1)
	_once("hurt", run.queen.pos)


func test_cue_rage() -> void:
	var run := arena()
	Items.grant(run, "rage")
	Damage.hurt_queen(run, 1)
	_once("rage", run.queen.pos)


func test_cue_dash() -> void:
	var run := arena()
	run.input.dash = true
	run.input.move = Vector2.RIGHT
	steps(run, 1)
	same(_once("dash", Room.CENTRE).dir, 0.0, "direction")


func test_cue_step_dust() -> void:
	var run := arena()
	protect(run)
	run.queen.pos = Vector2(10, 72)
	foe(run, "termite", Vector2(60, 72))
	check(wait_until(run, func() -> bool: return not heard(&"step_dust").is_empty()), "a termite runs into the wall")
	hush()
	Run.Rooms.enter(run, run.room, "w")
	_once("step_dust", Room.ENTRY.w)


func test_cue_glue() -> void:
	var run := arena()
	protect(run)
	var e := foe(run, "nasute", Vector2(60, 40))
	check(wait_until(run, func() -> bool: return not heard(&"glue").is_empty()), "it spits")
	var data := _once("glue", e.pos, 1.0)
	near(data.dir, (run.queen.pos - e.pos).angle(), "direction", 0.05)
	same(data.kind, "glue", "kind")


func test_cue_slam() -> void:
	var run := arena()
	protect(run)
	var e := foe(run, "beetle", Vector2(100, 40))
	check(wait_until(run, func() -> bool: return not heard(&"slam").is_empty()), "it slams")
	_once("slam", e.pos, 1.0)


func test_cue_boom() -> void:
	var run := arena("reine")
	var at := run.workers[3].pos
	Swarm.explode(run, run.workers[3])
	same(_once("boom", at).radius, 26.0, "radius")


func test_cue_spores() -> void:
	var run := arena()
	Items.grant(run, "spores")
	Damage.kill(run, dummy(run, PREY))
	_once("spores", PREY)


func test_cue_shake() -> void:
	var run := arena("reine")
	var at := run.workers[3].pos
	Swarm.explode(run, run.workers[3])
	near(_once("shake", at).power, 0.38, "power")
	for key: String in ["kamikaze", "beetle", "mantis", "rhino", "bomb", "secret", "boss_down"]:
		between(Config.v(StringName("shake_" + key)), 0.05, 1.0, "power of " + key)


func test_cue_burrow() -> void:
	_worm("burrow", 1)


func test_cue_emerge() -> void:
	_worm("emerge", 0)


func _worm(cue: String, changes: int) -> void:
	var run := arena("cracheuse", 2)
	protect(run)
	var e := foe(run, "worm", Vector2(100, 40))
	check(wait_until(run, func() -> bool: return not heard(StringName(cue)).is_empty()), cue)
	_once(cue, e.pos, 1.0)
	same(e.under, changes == 1, "it is below ground")


func test_cue_web() -> void:
	_spider("web")


func test_cue_leap() -> void:
	_spider("leap")


func test_cue_land() -> void:
	_spider("land")


func _spider(cue: String) -> void:
	var run := arena("cracheuse", 2)
	protect(run)
	var e := foe(run, "spider", Vector2(60, 40))
	check(wait_until(run, func() -> bool: return not heard(StringName(cue)).is_empty()), cue)
	_once(cue, e.pos, 3.0)


func test_cue_roll_bounce() -> void:
	var run := arena("cracheuse", 2)
	protect(run)
	var e := foe(run, "roller", Vector2(60, 40))
	check(wait_until(run, func() -> bool: return not heard(&"roll_bounce").is_empty()), "it bounces")
	_once("roll_bounce", e.pos, 1.0)


func test_cue_target() -> void:
	var run := arena()
	_prey(run)
	steps(run, 3)
	_once("target", PREY)


func test_cue_click() -> void:
	var run := arena()
	_prey(run)
	run.input.clicked = true
	steps(run, 3)
	same(_once("click", PREY).ok, true, "it found someone")


# ---- Life, loot and shops -----------------------------------------------------------------
func test_cue_heal() -> void:
	var run := arena()
	run.heal(1)
	heard_times(&"heal", 0, "in full health")
	run.queen.hp = 1
	run.heal(1)
	_once("heal", run.queen.pos)


func test_cue_gold() -> void:
	var run := arena()
	Items.grant(run, "sucre")
	_once("gold", run.queen.pos)


func test_cue_item() -> void:
	var run := arena()
	Loot.offer(run, run.room, "pierce", run.queen.pos)
	steps(run, 1)
	same(_once("item", run.queen.pos), {"id": "pierce", "rarity": 3}, "data")


func test_cue_transform() -> void:
	var run := arena()
	for id: String in ["sucre", "wings", "range"]:
		Items.grant(run, id)
	same(_once("transform", run.queen.pos).family, "vol", "family")


func test_cue_unlock() -> void:
	var run := Run.new("cracheuse", 1, {}, Callable())
	listen(run)
	run.unlock("jelly")
	run.unlock("jelly")
	same(_once("unlock", run.queen.pos).id, "jelly", "item")


func test_cue_hatch() -> void:
	var run := arena("reine")
	Swarm.add_egg(run, Vector2(50, 50))
	run.input.move = Vector2.ZERO
	seconds(run, 1.3)
	_once("hatch", Vector2(50, 50))


func test_cue_lay() -> void:
	var run := arena("reine")
	run.food = 5
	run.input.lay = true
	steps(run, 1)
	_once("lay", run.queen.pos, 9.1)


func test_cue_pickup() -> void:
	var run := arena()
	Loot.lay(run, run.room, "key", run.queen.pos)
	steps(run, 1)
	same(_once("pickup", run.queen.pos).kind, "key", "kind")


func test_cue_buy() -> void:
	var run := arena()
	run.food = 4
	Loot.sell(run, run.room, "key", "", run.queen.pos)
	steps(run, 1)
	same(_once("buy", run.queen.pos).what, "key", "what")


func test_cue_denied() -> void:
	var run := arena("reine")
	run.input.lay = true
	steps(run, 1)
	_once("denied", run.queen.pos)


func test_cue_chest() -> void:
	var run := arena()
	run.keys = 1
	run.room.chests.append({"id": 9, "pos": run.queen.pos + Vector2(4, 0), "open": false})
	steps(run, 1)
	_once("chest", run.queen.pos + Vector2(4, 0))


func test_cue_active() -> void:
	_by_hand("active", "call")


func test_cue_honeyrain() -> void:
	_by_hand("honeyrain", "honeyrain")


func test_cue_shield() -> void:
	_by_hand("shield", "shield")


func _by_hand(cue: String, item: String) -> void:
	var run := arena()
	Items.grant(run, item)
	hush()
	run.input.active = true
	steps(run, 1)
	_once(cue, run.queen.pos)


func test_cue_shield_end() -> void:
	var run := arena()
	run.shield_t = 0.1
	seconds(run, 0.05)
	heard_times(&"shield_end", 0)
	seconds(run, 0.2)
	_once("shield_end", run.queen.pos)


# ---- Rooms --------------------------------------------------------------------------------
func test_cue_wall() -> void:
	var run := new_run()
	go_in(run, run.rooms[-1].doors.values()[0])
	Damage.hit_wall(run, 1.0)
	_once("wall", run.wall.pos)


func test_cue_secret() -> void:
	var run := new_run()
	var host: Room = run.rooms[-1].doors.values()[0]
	go_in(run, host)
	Damage.hit_wall(run, 99.0)
	same(_once("secret", Room.DOOR_AT[host.secret_dir]).dir, host.secret_dir, "side")


func test_cue_door_close() -> void:
	var run := _in("normal")
	var dir: String = run.room.doors.keys()[0]
	_once("door_close", Room.DOOR_AT[dir])
	hush()
	go_in(run, run.rooms[0])
	heard_times(&"door_close", 0, "a calm room stays open")


func test_cue_door_open() -> void:
	var run := _in("normal")
	run.enemies.clear()
	var dir: String = run.room.doors.keys()[0]
	run.queen.pos = Room.ENTRY[dir]
	steps(run, 1)
	_once("door_open", Room.DOOR_AT[dir])


func test_cue_room() -> void:
	same(_in("shop").room.type, "shop", "she is in the shop")
	same(_once("room", Room.CENTRE).type, "shop", "type")


func test_cue_room_clear() -> void:
	var run := _in("normal")
	run.enemies.clear()
	steps(run, 1)
	_once("room_clear", Room.CENTRE)


func test_cue_wave() -> void:
	_in("challenge")
	same(_once("wave", Room.CENTRE).n, 1, "number")


func test_cue_boss() -> void:
	var run := _in("boss")
	same(_once("boss", run.boss.pos).kind, run.room.boss_kind, "kind")


func test_cue_boss_down() -> void:
	var run := _in("boss")
	var at := run.boss.pos
	Damage.kill(run, run.boss)
	same(_once("boss_down", at).kind, run.room.boss_kind, "kind")


func test_cue_fall() -> void:
	var run := arena()
	run.room.trapdoor = true
	steps(run, 1)
	run.queen.pos = Room.TRAPDOOR_AT
	steps(run, 1)
	_once("fall", Room.TRAPDOOR_AT)


func test_cue_floor() -> void:
	var run := new_run()
	steps(run, 1)
	same(_once("floor", Room.CENTRE).n, 1, "first")
	hush()
	run.fade = {"t": 0.59}
	steps(run, 1)
	same(_once("floor", Room.CENTRE).n, 2, "second")


func test_cue_death() -> void:
	var run := arena()
	Damage.hurt_queen(run, 9)
	_once("death", run.queen.pos)


func test_cue_over() -> void:
	var run := arena()
	Damage.hurt_queen(run, 9)
	seconds(run, 1.3)
	heard_times(&"over", 0)
	seconds(run, 0.3)
	_once("over", run.queen.pos)


func test_cue_win() -> void:
	var run := new_run()
	run._dig_floor(3)
	go_in(run, room_of(run, "boss"))
	Damage.kill(run, run.boss)
	seconds(run, 2.3)
	heard_times(&"win", 0)
	seconds(run, 0.3)
	_once("win", run.queen.pos)
