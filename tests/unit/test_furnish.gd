extends "res://tests/support/suite.gd"
## What the rooms of a new floor hold, and that everything in them can be reached.

const Grid := preload("res://src/sim/grid.gd")
const SEEDS := 60


func _layouts() -> Dictionary:
	var all: Dictionary = Content.SPECIAL.duplicate()
	for i in Content.TEMPLATES.size():
		all["layout %d" % i] = Content.TEMPLATES[i]
	return all


func test_layouts_have_the_right_size_and_known_tiles() -> void:
	var layouts := _layouts()
	for name: String in layouts:
		same(layouts[name].size(), Room.ROWS, name + ": rows")
		for row: String in layouts[name]:
			same(row.length(), Room.COLS, name + ": columns")
			for tile in row:
				check(tile in "RM.TSK", "%s: tile %s" % [name, tile])


## Spots a queen can stand on, walking tile by tile from the west door.
func _walkable(room: Room) -> Dictionary:
	var start := Vector2i(0, 4)
	var seen := {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for step: Vector2i in Room.STEP.values():
			var next := cell + step
			if seen.has(next) or not Rect2i(0, 0, Room.COLS, Room.ROWS).has_point(next) or Grid.blocked(room, Grid.tile_centre(next.x, next.y), Config.v(&"queen_radius")):
				continue
			seen[next] = true
			queue.append(next)
	return seen


func test_every_tile_that_is_not_a_rock_can_be_reached() -> void:
	var layouts := _layouts()
	for name: String in layouts:
		var room := Room.new()
		room.lay_out(layouts[name])
		var seen := _walkable(room)
		for y in Room.ROWS:
			for x in Room.COLS:
				if room.grid[y][x] != "R":
					check(seen.has(Vector2i(x, y)), "%s: tile %d, %d" % [name, x, y])


func test_the_queen_fits_where_she_comes_in_and_where_the_floor_opens() -> void:
	var layouts := _layouts()
	for name: String in layouts:
		var room := Room.new()
		room.lay_out(layouts[name])
		for dir: String in Room.ENTRY:
			check(not Grid.blocked(room, Room.ENTRY[dir], Config.v(&"queen_radius")), "%s: entry %s" % [name, dir])
	var lair := Room.new()
	lair.lay_out(Content.SPECIAL.boss)
	check(not Grid.blocked(lair, Room.TRAPDOOR_AT, 5.0), "the trapdoor")


func test_rooms_hold_what_their_type_promises() -> void:
	for run_seed in SEEDS:
		var run := new_run("cracheuse", run_seed)
		for r in run.rooms:
			var where := "seed %d, %s" % [run_seed, r.type]
			var stands := r.pedestals.map(func(p: Dictionary) -> String: return p.what)
			match r.type:
				"treasure", "curse", "secret":
					same(stands, ["item"], where)
				"shop":
					same(stands, ["heart", "item", "key"], where)
					check(r.merchant != null, where + ": a merchant")
				_:
					same(stands, [], where)
			same(r.cleared, r.type in ["start", "treasure", "shop", "secret", "curse"], where + ": cleared")
			same(r.pickups.size(), 3 if r.type == "secret" else 0, where + ": crumbs")
			same(r.intro, r.type == "normal" and r.depth == 1, where + ": first fight")


func test_the_queen_of_a_swarm_buys_eggs() -> void:
	var shop := room_of(new_run("reine"), "shop")
	same(shop.pedestals.map(func(p: Dictionary) -> String: return p.what), ["heart", "item", "egg"], "goods")


func test_the_first_treasure_is_the_split_acid() -> void:
	for run_seed in 20:
		same(room_of(new_run("cracheuse", run_seed), "treasure").pedestals[0].item, "split", "seed %d" % run_seed)
	check(room_of(new_run("reine"), "treasure").pedestals[0].item != "split", "never for a queen who cannot spit")


func test_a_cursed_room_gives_a_rare_item() -> void:
	for run_seed in SEEDS:
		var item: String = room_of(new_run("cracheuse", run_seed), "curse").pedestals[0].item
		check(Content.ITEMS[item].rarity >= 2, "seed %d: %s" % [run_seed, item])


func test_no_item_is_offered_twice_on_a_floor() -> void:
	for run_seed in SEEDS:
		var seen := {}
		for r in new_run("cracheuse", run_seed).rooms:
			for p in r.pedestals:
				if p.item != "":
					check(not seen.has(p.item), "seed %d: %s" % [run_seed, p.item])
					seen[p.item] = true


func test_when_every_item_is_gone_crumbs_take_their_place() -> void:
	var run := new_run()
	run.pool.clear()
	run._dig_floor(2)
	same(room_of(run, "treasure").pickups.size(), 3, "crumbs in the treasure room")
	same(room_of(run, "shop").pedestals.size(), 2, "stands in the shop")


func test_traps_leave_the_doorways_free() -> void:
	var kinds := {}
	for run_seed in SEEDS:
		var run := new_run("cracheuse", run_seed)
		run._dig_floor(3)
		for r in run.rooms:
			check(r.type == "normal" or r.traps.is_empty(), "traps only in fights")
			for trap in r.traps:
				kinds[trap.kind] = kinds.get(trap.kind, 0) + 1
				check(not Grid.solid_at(r, trap.pos), "seed %d: a trap in a rock" % run_seed)
				var off: Vector2 = (trap.pos - Room.CENTRE).abs()
				check(not (off.x < 24.0 and off.y > 40.0 or off.y < 24.0 and off.x > 104.0), "seed %d: a trap at %s, in a doorway" % [run_seed, trap.pos])
				for dir: String in Room.ENTRY:
					check(trap.pos.distance_to(Room.ENTRY[dir]) > Config.v(&"trap_spike_radius"), "seed %d: a trap under the queen" % run_seed)
	check(kinds.get("spike", 0) > kinds.get("honey", 0) and kinds.get("honey", 0) > 0, "both kinds, spikes more often")
