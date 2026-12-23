extends RefCounted
## Taking items: what each one gives at once, transformations, and the items used by hand.
## Lasting effects are in mods.gd and in the rules that read them.

const World := preload("res://src/sim/world.gd")
const Damage := preload("res://src/sim/damage.gd")
const Loot := preload("res://src/sim/loot.gd")
const Swarm := preload("res://src/sim/swarm.gd")
const Familiar := World.Familiar
const Config := World.Config
const Content := World.Content


## Gives [param id] to the queen.
static func grant(w: World, id: String) -> void:
	var it: Dictionary = Content.ITEMS[id]
	var tone := "r%d" % it.rarity
	w.score += Config.n(&"score_item")
	w.say(&"item", w.queen.pos, {"id": id, "rarity": it.rarity})
	if it.has("active"):
		w.active = {"id": id, "charge": it.active, "max": it.active}
		w.banner("active", tone, it.name, it.desc)
	else:
		w.items.append(id)
		w.recompute()
		w.announce(it.name, it.desc, tone)
		w.say(&"gold", w.queen.pos)
		_gift(w, id)
	_transform(w)


static func _gift(w: World, id: String) -> void:
	var q := w.queen
	match id:
		"carapace":
			q.max_hp += Config.n(&"item_carapace_life")
			q.hp = q.max_hp
		"graine":
			q.max_hp += Config.n(&"item_graine_life")
			q.hp = mini(q.max_hp, q.hp + Config.n(&"item_graine_heal"))
		"nest":
			for i in Config.n(&"item_nest_soldiers"):
				Swarm.join(w, "soldier", q.pos)
		"fireeggs":
			Swarm.join(w, "kamikaze", q.pos)
		"honeypot":
			Swarm.join(w, "honeypot", q.pos)
		"antennae":
			reveal(w)
		"scarabee_or":
			w.food += Config.n(&"item_scarabee_food")
			for r in w.rooms:
				for p in r.pedestals:
					if p.kind == "shop":
						p.price = Loot.bargain(p.price)
		"cle_or":
			w.keys += Config.n(&"item_cle_keys")
	if Content.ITEMS[id].has("fam"):
		var pet := Familiar.new()
		pet.id = w.new_id()
		pet.kind = Content.ITEMS[id].fam
		pet.pos = q.pos
		w.familiars.append(pet)


## Shows the whole floor on the map, its secret room included.
static func reveal(w: World) -> void:
	for r in w.rooms:
		r.seen = true
		if r.hidden:
			r.revealed = true


## Items owned in the family [param f], the active one included.
static func owned_in(w: World, f: String) -> int:
	var n := 0
	for id: String in Content.FAMILY[f]:
		if w.owns(id):
			n += w.items.count(id) if id in w.items else 1
	return n


static func _transform(w: World) -> void:
	for f: String in Content.FAMILY:
		if f in w.transforms or owned_in(w, f) < Config.n(&"item_transform_count"):
			continue
		w.transforms.append(f)
		w.recompute()
		w.banner("transform", "purple", Content.TRANSFORM[f][0], Content.TRANSFORM[f][1])
		w.say(&"transform", w.queen.pos, {"family": f})
		if f == "colonie":
			for i in Config.n(&"item_colonie_soldiers"):
				Swarm.join(w, "soldier", w.queen.pos)


# ---- Active items -------------------------------------------------------------------------
## Uses the active item if it is charged.
static func use_active(w: World) -> void:
	if w.active == null:
		return
	if w.active.charge < w.active.max:
		w.say(&"denied", w.queen.pos)
		return
	w.active.charge = 0
	w.say(&"active", w.queen.pos, {"id": w.active.id})
	match w.active.id:
		"bomb":
			_bomb(w)
		"call":
			for i in Config.n(&"item_call_soldiers"):
				Swarm.join(w, "soldier", w.queen.pos, true)
		"shield":
			w.shield_t = Config.v(&"item_shield_time")
			w.say(&"shield", w.queen.pos)
		"honeyrain":
			w.say(&"honeyrain", w.queen.pos)
			for e in w.enemies:
				e.slow_t = Config.v(&"item_honeyrain_time")
			w.heal(Config.n(&"item_honeyrain_heal"))


static func _bomb(w: World) -> void:
	var at := w.queen.pos
	var reach := Config.v(&"item_bomb_radius")
	w.say(&"boom", at, {"radius": reach})
	w.say(&"shake", at, {"power": Config.v(&"shake_bomb")})
	Damage.splash(w, at, reach, Config.v(&"item_bomb_damage"), &"blast")
	if w.wall_up() and w.wall.pos.distance_to(at) < Config.v(&"item_bomb_wall_radius"):
		Damage.hit_wall(w, w.wall.hp)
