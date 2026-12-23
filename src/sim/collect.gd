extends RefCounted
## What the queen picks up: flying loot, pedestals, shop stands and chests.

const World := preload("res://src/sim/world.gd")
const Loot := preload("res://src/sim/loot.gd")
const Items := preload("res://src/sim/items.gd")
const Swarm := preload("res://src/sim/swarm.gd")
const Hints := preload("res://src/sim/hints.gd")
const Grid := preload("res://src/sim/grid.gd")
const Config := World.Config

const FRAME := 1.0 / 60.0     # drag is given per sixtieth of a second
const CHEST_KINDS := ["food", "bigfood", "heart", "key"]


## Loot flies out, falls, then rushes to the queen. Hearts wait until she needs one.
static func tick_pickups(w: World, dt: float) -> void:
	var list := w.room.pickups
	var fly := Config.v(&"drop_fly_time")
	var full := w.queen.hp >= w.queen.max_hp
	for i in range(list.size() - 1, -1, -1):
		var p := list[i]
		p.t += dt
		if p.t < fly:
			p.pos = Grid.inside(p.pos + p.vel * dt, Config.v(&"drop_edge"))
			p.vel *= pow(Config.v(&"drop_drag"), dt / FRAME)
			continue
		if p.kind == "heart" and full:
			continue
		var to: Vector2 = w.queen.pos - p.pos
		var fastest := Config.v(&"item_aimant_speed") if w.mods.magnet else Config.v(&"pickup_speed_max")
		p.vel = to.normalized() * minf(fastest, Config.v(&"pickup_speed") + (p.t - fly) * Config.v(&"pickup_acceleration"))
		p.pos += p.vel * dt
		if to.length() < Config.v(&"pickup_radius"):
			list.remove_at(i)
			_take(w, p.kind)
			full = w.queen.hp >= w.queen.max_hp


static func _take(w: World, kind: String) -> void:
	w.say(&"pickup", w.queen.pos, {"kind": kind})
	match kind:
		"food":
			w.food += Config.n(&"pickup_food")
		"bigfood":
			w.food += Config.n(&"pickup_bigfood")
		"heart":
			w.heal(Config.n(&"pickup_heart"))
		"egg":
			Swarm.add_egg(w, w.queen.pos)
		"key":
			w.keys += Config.n(&"pickup_key")


## Opens a chest the queen touches, if she has a key.
static func tick_chests(w: World) -> void:
	for chest in w.room.chests:
		if chest.open or w.queen.pos.distance_to(chest.pos) > Config.v(&"chest_reach"):
			continue
		if w.keys <= 0:
			Hints.show(w, &"key")
			continue
		w.keys -= 1
		chest.open = true
		w.say(&"chest", chest.pos)
		_open(w, chest.pos)


static func _open(w: World, at: Vector2) -> void:
	var item := Loot.draw_item(w) if w.rnd() < Config.v(&"chest_item_chance") else ""
	if item != "":
		var stand := Vector2(at.x, maxf(Config.v(&"chest_item_edge"), at.y - Config.v(&"chest_item_distance")))
		Loot.offer(w, w.room, item, Grid.nearest_free(w.room, stand, w.queen.r))
		return
	for i in Config.n(&"chest_drops") + int(w.rnd() * Config.v(&"chest_drops_spread")):
		Loot.drop(w, CHEST_KINDS[int(w.rnd() * CHEST_KINDS.size())], at)


## Takes the item of a pedestal the queen touches, or buys what is on a shop stand.
static func tick_pedestals(w: World) -> void:
	var list := w.room.pedestals
	for i in range(list.size() - 1, -1, -1):
		var p := list[i]
		if p.sold or w.queen.pos.distance_to(p.pos) > Config.v(&"offer_reach"):
			continue
		if p.kind == "item":
			list.remove_at(i)
			Items.grant(w, p.item)
		else:
			_buy(w, p)


static func _buy(w: World, p: Dictionary) -> void:
	if p.what == "heart" and w.queen.hp >= w.queen.max_hp:
		Hints.show(w, &"heart")
		return
	if w.food < p.price:
		if w.t - p.denied > Config.v(&"offer_denied_every"):
			p.denied = w.t
			w.say(&"denied", p.pos)
			Hints.show(w, &"poor")
		return
	w.food -= p.price
	p.sold = true
	w.say(&"buy", p.pos, {"what": p.what})
	match p.what:
		"item":
			Items.grant(w, p.item)
		"egg":
			Swarm.add_egg(w, w.queen.pos)
		"key":
			w.keys += Config.n(&"pickup_key")
		"heart":
			w.heal(Config.n(&"pickup_heart"))
	w.unlock("honeypot")


## The nearest pedestal or stand close enough to read, or null.
static func near_offer(w: World) -> Variant:
	var best: Variant = null
	var near := Config.v(&"offer_near")
	for p in w.room.pedestals:
		var d := w.queen.pos.distance_to(p.pos)
		if not p.sold and d <= near:
			near = d
			best = p
	return best
