extends RefCounted
## Base of the test scripts: checks, and shortcuts to set a run in a known state.

const Run := preload("res://src/sim/run.gd")
const Config := Run.Config
const Content := Run.Content
const Room := Run.Room
const Encounters := preload("res://src/sim/encounters.gd")
const ErrorTrap := preload("res://tests/support/error_trap.gd")

const STEP := 1.0 / 60.0
const EMPTY := "................."

var trap: ErrorTrap
var problems: Array[String] = []
var checks := 0
var cues: Array[Dictionary] = []  # {name, at, data, t} heard since the last hush()

var _playing: Run


# ---- Checks -------------------------------------------------------------------------------
## Fails with [param message] unless [param ok].
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		problems.append(message)


## Fails unless [param got] equals [param want].
func same(got: Variant, want: Variant, what: String) -> void:
	check(got == want, "%s: got %s, expected %s" % [what, got, want])


## Fails unless [param got] is [param want], give or take [param slack].
func near(got: float, want: float, what: String, slack := 0.001) -> void:
	check(absf(got - want) <= slack, "%s: got %s, expected %s +- %s" % [what, got, want, slack])


## Fails unless [param got] lies between [param low] and [param high].
func between(got: float, low: float, high: float, what: String) -> void:
	check(got >= low and got <= high, "%s: got %s, expected %s to %s" % [what, got, low, high])


## The errors reported since the last call, which then no longer fail the test.
func errors() -> Array[String]:
	return trap.take()


## Undoes what a test may have changed for the others. Called by the runner after each test.
func tidy() -> void:
	Config.reload()


# ---- Runs ---------------------------------------------------------------------------------
## Every item, as if all had been unlocked.
func everything() -> Dictionary:
	var all := {}
	for id: String in Content.ITEMS:
		all[id] = true
	return all


## A run whose cues are recorded in [member cues].
func new_run(ant := "cracheuse", run_seed := 1) -> Run:
	var run := Run.new(ant, run_seed, everything(), Callable())
	listen(run)
	return run


## Records the cues of [param run] from now on.
func listen(run: Run) -> void:
	_playing = run
	run.cue.connect(_hear)


func _hear(name: StringName, at: Vector2, data: Dictionary) -> void:
	cues.append({"name": name, "at": at, "data": data, "t": _playing.t})


## A run waiting in the middle of an empty room without doors, where nothing happens by itself:
## no champions, no crumbs, no first cues.
func arena(ant := "cracheuse", floor_n := 1) -> Run:
	Config.override(&"champion_chance", 0.0)
	Config.override(&"food_drop", 0.0)
	var run := new_run(ant)
	run.step(STEP)
	run.floor_n = floor_n
	run.room.lay_out([EMPTY, EMPTY, EMPTY, EMPTY, EMPTY, EMPTY, EMPTY, EMPTY, EMPTY])
	run.room.doors.clear()
	run.banners.clear()
	hush()
	return run


## An enemy already awake at [param at].
func foe(run: Run, kind: String, at: Vector2) -> Run.Foe:
	return Encounters.spawn(run, kind, at, 0.0)


## An enemy that cannot act: a target that only takes damage. It has [param hp] life.
func dummy(run: Run, at: Vector2, hp := 1000.0) -> Run.Foe:
	var e := Encounters.spawn(run, "termite", at, INF)
	e.hp = hp
	e.max_hp = hp
	return e


## Keeps the aim button down on [param at].
func aim_at(run: Run, at: Vector2) -> void:
	run.input.aim = true
	run.input.cursor = at


## Moves the run on by [param n] steps.
func steps(run: Run, n: int) -> void:
	for i in n:
		run.step(STEP)


## Moves the run on by [param duration] seconds.
func seconds(run: Run, duration: float) -> void:
	steps(run, ceili(duration / STEP))


## Steps until [param stop] returns true, [param limit] seconds at most. Returns whether it did.
func wait_until(run: Run, stop: Callable, limit := 30.0) -> bool:
	for i in ceili(limit / STEP):
		if stop.call():
			return true
		run.step(STEP)
	return stop.call()


## Makes the queen impossible to hurt, without touching the rest.
func protect(run: Run) -> void:
	run.queen.inv = INF


# ---- Cues ---------------------------------------------------------------------------------
## Forgets the cues heard so far.
func hush() -> void:
	cues.clear()


## The cues called [param name] heard so far.
func heard(name: StringName) -> Array[Dictionary]:
	return cues.filter(func(c: Dictionary) -> bool: return c.name == name)


## Fails unless the cue [param name] was heard [param times] times.
func heard_times(name: StringName, times: int, what := "") -> void:
	same(heard(name).size(), times, "%scue %s" % [what + ": " if what != "" else "", name])


## Fails unless the cue [param name] was heard; returns the data of the last one.
func heard_once_at_least(name: StringName) -> Dictionary:
	var all := heard(name)
	check(not all.is_empty(), "cue %s was not heard" % name)
	return {} if all.is_empty() else all[-1].data


## A room of [param run] of the type [param type] that is not a first, gentle fight.
func room_of(run: Run, type: String) -> Room:
	for r in run.rooms:
		if r.type == type and not r.intro:
			return r
	return null


## Brings the queen into [param room] by its first door.
func go_in(run: Run, room: Room) -> void:
	Run.Rooms.enter(run, room, room.doors.keys()[0])
