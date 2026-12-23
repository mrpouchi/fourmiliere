extends RefCounted
## Who waits in a room: budgets, the draw of enemies, and where they stand.

const World := preload("res://src/sim/world.gd")
const Grid := preload("res://src/sim/grid.gd")
const Room := World.Room
const Foe := preload("res://src/sim/foes/foe.gd")
const Config := World.Config
const Content := World.Content

const FOE := "res://src/sim/foes/%s.gd"  # loaded by name: some enemies call others
const SPOT_TRIES := 80


# ---- Budgets ------------------------------------------------------------------------------
## Points to spend on the enemies of a normal room: more on lower floors and far from the start.
static func room_budget(floor_n: int, depth: int) -> float:
	var base := Config.v([&"budget_start", &"budget_floor2", &"budget_floor3"][floor_n - 1])
	return minf(Config.v(StringName("budget_max%d" % floor_n)), base + Config.v(&"budget_per_room") * depth)


## Points for the wave [param wave] (0 to 2) of a challenge room.
static func wave_budget(floor_n: int, wave: int) -> float:
	return Config.v(StringName("challenge_budget%d" % (wave + 1))) + (floor_n - 1) * Config.v(&"challenge_budget_per_floor")


## Fills the room with enemies worth [param budget] points.
static func spend(w: World, budget: float) -> void:
	for i in Config.n(&"spawn_groups_max"):
		var options: Array = []
		for foe: Dictionary in Content.FOES[w.floor_n]:
			if foe.has("late") and w.room.depth < Config.n(foe.late):
				continue
			if cost(foe.kind) <= budget:
				options.append([foe.kind, Config.v(StringName("weight%d_%s" % [w.floor_n, foe.kind]))])
		if options.is_empty():
			return
		var kind: String = w.pick(options)
		var at := free_spot(w, Config.v(&"spawn_distance"))
		if kind == "gnat":
			_swarm_of_gnats(w, at)
		else:
			spawn(w, kind, at)
		budget -= cost(kind)


## Budget points of one [param kind] (for gnats, of one group).
static func cost(kind: String) -> float:
	return Config.v(StringName("cost_" + kind))


static func _swarm_of_gnats(w: World, at: Vector2) -> void:
	var gap := Config.v(&"gnat_group_gap")
	for i in Config.n(&"gnat_group"):
		spawn(w, "gnat", at + Vector2((i - 1) * gap, (i % 2) * gap))


## A tile centre at least [param far] from the queen, away from rocks and other enemies.
static func free_spot(w: World, far: float) -> Vector2:
	for i in SPOT_TRIES:
		var x := 1 + int(w.rnd() * (Room.COLS - 2))
		var y := 1 + int(w.rnd() * (Room.ROWS - 2))
		if w.room.grid[y][x] == "R":
			continue
		var at := Grid.tile_centre(x, y)
		if at.distance_to(w.queen.pos) >= far and not _crowded(w, at):
			return at
	return Grid.nearest_free(w.room, Vector2(Room.CENTRE.x, Config.v(&"spawn_fallback_y")), Grid.TILE * 0.5)


static func _crowded(w: World, at: Vector2) -> bool:
	for e in w.enemies:
		if e.pos.distance_to(at) < Config.v(&"spawn_gap"):
			return true
	return false


# ---- Births -------------------------------------------------------------------------------
## Adds one [param kind] at [param at]. It wakes up after [param wake] seconds.
static func spawn(w: World, kind: String, at: Vector2, wake := Config.v(&"spawn_time")) -> Foe:
	var e: Foe = load(FOE % kind).new()
	e.id = w.new_id()
	e.kind = kind
	e.pos = at
	e.spawn_t = wake
	e.spawn_d = wake
	e.born(w)
	if w.rnd() < Config.v(&"champion_chance"):
		e.champ = true
		e.hp *= Config.v(&"foe_champion_hp")
		e.max_hp = e.hp
	w.enemies.append(e)
	return e


## Adds the boss [param kind] at its place.
static func spawn_boss(w: World, kind: String) -> void:
	var e: Foe = load(FOE % kind).new()
	e.id = w.new_id()
	e.kind = kind
	e.name = Content.BOSSES[kind].name
	e.boss = true
	e.pos = Content.BOSSES[kind].at
	e.spawn_t = Config.v(&"boss_spawn_time")
	e.spawn_d = e.spawn_t
	e.born(w)
	w.enemies.append(e)
	w.boss = e
