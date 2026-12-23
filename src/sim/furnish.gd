extends RefCounted
## Fills the empty rooms of a new floor: layout, pedestals, shop, crumbs and traps.

const World := preload("res://src/sim/world.gd")
const Grid := preload("res://src/sim/grid.gd")
const Loot := preload("res://src/sim/loot.gd")
const Room := World.Room
const Config := World.Config
const Content := World.Content

const CALM := ["start", "treasure", "shop", "secret", "curse"]
const LANE := 2               # tiles kept free of traps on each side of a doorway


## Fills [param room].
static func fill(w: World, room: Room) -> void:
	var drawn: Array = Content.TEMPLATES[int(w.rnd() * Content.TEMPLATES.size())]
	room.lay_out(Content.SPECIAL.get(room.type, drawn))
	var goods: Array = (Content.SHOP_SWARM if w.gifted("swarm") else Content.SHOP).duplicate()
	for y in Room.ROWS:
		for x in Room.COLS:
			var at := Grid.tile_centre(x, y)
			match room.grid[y][x]:
				"T":
					_stand_item(w, room, at)
				"S":
					_stand_goods(w, room, goods.pop_front(), at)
				"K":
					room.merchant = at
	if room.type == "secret":
		_crumbs(w, room, Vector2(Room.CENTRE.x, Config.v(&"room_secret_crumbs_y")), Config.v(&"room_secret_crumbs_gap"))
	room.cleared = room.type in CALM
	if room.type == "normal" and not room.intro:
		_set_traps(w, room)


## A cursed room gives a rare item; the first treasure of a run is the split acid.
static func _stand_item(w: World, room: Room, at: Vector2) -> void:
	var item := ""
	if room.type == "treasure" and room.floor_n == 1 and Loot.reserve(w, "split"):
		item = "split"
	else:
		item = Loot.draw_item(w, Config.n(&"room_curse_rarity") if room.type == "curse" else 0)
	if item != "":
		Loot.offer(w, room, item, at)
	else:
		_crumbs(w, room, at, Config.v(&"room_crumbs_gap"))


static func _stand_goods(w: World, room: Room, what: String, at: Vector2) -> void:
	var item := Loot.draw_item(w) if what == "item" else ""
	if what != "item" or item != "":
		Loot.sell(w, room, what, item, at)


static func _crumbs(w: World, room: Room, at: Vector2, gap: float) -> void:
	var count := Config.n(&"room_crumbs")
	for i in count:
		Loot.lay(w, room, "bigfood", at + Vector2((i - (count - 1) * 0.5) * gap, 0))


static func _set_traps(w: World, room: Room) -> void:
	for i in int(w.rnd() * Config.v(&"trap_spread")) + room.floor_n - 1:
		var x := 1 + int(w.rnd() * (Room.COLS - 2))
		var y := 1 + int(w.rnd() * (Room.ROWS - 2))
		if room.grid[y][x] != "." or _in_doorway(x, y):
			continue
		room.traps.append({"id": w.new_id(), "pos": Grid.tile_centre(x, y), "kind": "spike" if w.rnd() < Config.v(&"trap_spike_chance") else "honey"})


static func _in_doorway(x: int, y: int) -> bool:
	@warning_ignore("integer_division")
	var column := absi(x - Room.COLS / 2) < LANE and (y < LANE or y >= Room.ROWS - LANE)
	@warning_ignore("integer_division")
	var row := absi(y - Room.ROWS / 2) < LANE and (x < LANE or x >= Room.COLS - LANE)
	return column or row
