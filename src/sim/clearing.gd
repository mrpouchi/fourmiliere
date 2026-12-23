extends RefCounted
## The end of a fight: a room falls silent, a boss falls.

const World := preload("res://src/sim/world.gd")
const Loot := preload("res://src/sim/loot.gd")
const Room := World.Room
const Enemy := World.Enemy
const Config := World.Config
const Content := World.Content


## Opens the doors of [param room], charges the active item and gives the rewards.
static func clear_room(w: World, room: Room) -> void:
	room.cleared = true
	w.stats.rooms += 1
	w.score += Config.n(&"score_room")
	w.say(&"room_clear", Room.CENTRE)
	w.say(&"door_open", _nearest_door(room, w.queen.pos))
	if w.active != null:
		w.active.charge = mini(w.active.max, w.active.charge + 1)
	for pet in w.familiars:
		pet.rooms += 1
		if pet.kind == "aphid" and pet.rooms % Config.n(&"familiar_aphid_rooms") == 0:
			w.heal(1)
	Loot.reward_room(w, room)
	if room.type == "challenge":
		w.banner("challenge_won", "purple")
		w.unlock("fireeggs")


static func _nearest_door(room: Room, at: Vector2) -> Vector2:
	var best := at
	var near := INF
	for dir: String in room.doors:
		var door: Vector2 = Room.DOOR_AT[dir]
		if door.distance_squared_to(at) < near:
			near = door.distance_squared_to(at)
			best = door
	return best


## The boss [param b] is dead: its helpers fall with it, and the way on opens or the run is won.
static func boss_down(w: World, b: Enemy) -> void:
	for e in w.enemies:
		if not e.boss:
			e.dead = true
	w.target = null
	w.boss = null
	w.say(&"boss_down", b.pos, {"kind": b.kind})
	w.say(&"shake", b.pos, {"power": Config.v(&"shake_boss_down")})
	if w.floor_n < Content.FLOOR_NAME.size():
		_open_way_down(w, b)
	else:
		_win(w, b)


static func _open_way_down(w: World, b: Enemy) -> void:
	if w.floor_n == 1:
		w.unlock("pierce")
		w.unlock("guard")
	w.room.trapdoor = true
	w.trapdoor_armed = false
	var item := Loot.draw_item(w)
	if item != "":
		Loot.offer(w, w.room, item, Vector2(Room.CENTRE.x, Config.v(&"boss_item_y")))
	w.banner("boss_down", "gold", b.name)
	clear_room(w, w.room)


static func _win(w: World, b: Enemy) -> void:
	w.unlock("puddle")
	w.room.cleared = true
	if w.dying > 0.0:  # she fell first: a tie is a defeat
		return
	w.won = true
	w.win_t = Config.v(&"time_win")
	w.banner("victory", "gold", b.name)
