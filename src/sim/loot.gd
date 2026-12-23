extends RefCounted
## What falls on the ground and what stands on pedestals: the pool of items, drops, and the
## rewards of a cleared room. Picking things up is in collect.gd.

const World := preload("res://src/sim/world.gd")
const Grid := preload("res://src/sim/grid.gd")
const Room := World.Room
const Config := World.Config
const Content := World.Content


## Fills the pool with the items this ant can find: unlocked, for everyone or for her way to fight.
static func fill_pool(w: World, unlocked: Dictionary) -> void:
	var own := "swarm" if w.gifted("swarm") else "acid"
	for id: String in Content.ITEMS:
		if unlocked.has(id) and Content.ITEMS[id].pool in ["all", own]:
			w.pool.append(id)


## Takes the item [param id] out of the pool. Returns false when it is not there any more.
static func reserve(w: World, id: String) -> bool:
	var i := w.pool.find(id)
	if i < 0:
		return false
	w.pool.remove_at(i)
	return true


## Draws an item of rarity [param rarest] or more, common ones more often, and takes it out of the
## pool. Falls back on any rarity; "" when the pool is empty.
static func draw_item(w: World, rarest := 0) -> String:
	var options: Array = []
	for id in w.pool:
		if Content.ITEMS[id].rarity >= rarest:
			options.append([id, _weight(id)])
	if options.is_empty():
		for id in w.pool:
			options.append([id, _weight(id)])
	if options.is_empty():
		return ""
	var id: String = w.pick(options)
	w.pool.erase(id)
	return id


static func _weight(id: String) -> float:
	return Config.v(StringName("item_weight_rarity%d" % Content.ITEMS[id].rarity))


## Throws a pickup out of [param at] in a random direction.
static func drop(w: World, kind: String, at: Vector2) -> void:
	var a := w.rnd() * TAU
	var speed := Config.v(&"drop_speed") + w.rnd() * Config.v(&"drop_speed_spread")
	w.room.pickups.append({"id": w.new_id(), "kind": kind, "pos": at, "vel": Vector2.from_angle(a) * speed, "t": 0.0})


## Lays a pickup at rest in [param room].
static func lay(w: World, room: Room, kind: String, at: Vector2) -> void:
	room.pickups.append({"id": w.new_id(), "kind": kind, "pos": at, "vel": Vector2.ZERO, "t": Config.v(&"drop_fly_time")})


## Stands [param item] on a free pedestal of [param room].
static func offer(w: World, room: Room, item: String, at: Vector2) -> void:
	room.pedestals.append({"id": w.new_id(), "kind": "item", "what": "item", "item": item, "price": 0, "pos": at, "sold": false, "denied": -INF})


## Puts goods on a shop stand of [param room]: [param what] is item, heart, egg or key.
static func sell(w: World, room: Room, what: String, item: String, at: Vector2) -> void:
	var price := roundi(Config.v(StringName("price_" + what)) * (Config.v(&"price_harvest_factor") if w.gifted("harvest") else 1.0))
	room.pedestals.append({"id": w.new_id(), "kind": "shop", "what": what, "item": item, "price": price, "pos": at, "sold": false, "denied": -INF})


## [param price] once the golden beetle has had a word with the merchant.
static func bargain(price: int) -> int:
	return maxi(1, roundi(price * Config.v(&"item_scarabee_price")))


## What a fallen enemy leaves behind.
static func drop_from_enemy(w: World, champ: bool, at: Vector2) -> void:
	if champ:
		drop(w, "bigfood", at)
		if w.rnd() < Config.v(&"drop_champion_heart"):
			drop(w, "heart", at)


## Chance that an enemy leaves a crumb.
static func crumb_chance(w: World) -> float:
	return Config.v(&"food_drop") * (Config.v(&"drop_harvest_factor") if w.gifted("harvest") else 1.0) * (Config.v(&"item_trefle_food") if w.mods.luck else 1.0)


## The rewards of a fight room that has just been cleared.
static func reward_room(w: World, room: Room) -> void:
	if w.mods.magnet:
		drop(w, "food", Room.CENTRE)
	if room.type == "normal":
		_reward_normal(w, room)
	elif room.type == "challenge":
		var item := draw_item(w)
		if item != "":
			offer(w, room, item, Room.CENTRE)
		else:
			drop(w, "bigfood", Room.CENTRE)
	_reward_swarm(w)


static func _reward_normal(w: World, room: Room) -> void:
	if w.rnd() < Config.v(&"chest_chance") * (Config.v(&"item_trefle_chest") if w.mods.luck else 1.0):
		var at := Vector2(Config.v(&"chest_left") + int(w.rnd() * Config.v(&"chest_width")), Config.v(&"chest_top") + int(w.rnd() * Config.v(&"chest_height")))
		room.chests.append({"id": w.new_id(), "pos": Grid.nearest_free(room, at, w.queen.r), "open": false})
	if w.rnd() < Config.v(&"key_drop"):
		drop(w, "key", Room.CENTRE)
	var egg := "egg" if w.gifted("swarm") else ""
	if room.intro and not w.hint_done.has(&"first_egg"):
		w.hint_done[&"first_egg"] = true
		drop(w, egg if egg != "" else "bigfood", Room.CENTRE)
		return
	var x := w.rnd()
	var eggs := Config.v(&"egg_drop")
	if x < eggs:
		drop(w, egg if egg != "" else "food", Room.CENTRE)
	elif x < eggs + Config.v(&"heart_drop") and w.queen.hp < w.queen.max_hp:
		drop(w, "heart", Room.CENTRE)
	elif x < Config.v(&"drop_room_food_until"):
		for i in 1 + int(w.rnd() * Config.v(&"drop_room_food_spread")):
			drop(w, "food", Room.CENTRE)


static func _reward_swarm(w: World) -> void:
	for ant in w.workers:
		if ant.kind == "carrier":
			for i in Config.n(&"carrier_forage"):
				drop(w, "food", ant.pos)
		elif ant.kind == "honeypot":
			drop(w, "food", ant.pos)
			if w.rnd() < Config.v(&"item_honeypot_heal_chance") and w.queen.hp < w.queen.max_hp:
				w.heal(1)
