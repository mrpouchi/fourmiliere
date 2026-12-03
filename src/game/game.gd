class_name Game
extends RefCounted
## One run of Fourmilière: floors, rooms, the queen, her swarm, enemies, items.
## Pure simulation: it reads input through [member input] and emits [signal sfx] and
## [signal event]; drawing lives in main.gd. Design: design/game-brief.md.

signal sfx(name: String)
## Emitted with the enemy when it dies, before it leaves the room (for death animations).
signal enemy_died(e)
signal event(name: String)

const ROOM_W := 272.0
const ROOM_H := 144.0
const DOORS := {"n": [136.0, -8.0, 9, 0], "s": [136.0, 152.0, 9, 10], "w": [-8.0, 72.0, 0, 5], "e": [280.0, 72.0, 18, 5]}
const DIRV := {"n": Vector2i(0, -1), "s": Vector2i(0, 1), "w": Vector2i(-1, 0), "e": Vector2i(1, 0)}
const OPP := {"n": "s", "s": "n", "w": "e", "e": "w"}
const ENTRY := {"n": Vector2(136, 10), "s": Vector2(136, 134), "w": Vector2(10, 72), "e": Vector2(262, 72)}


## A room on the floor grid.
class Room:
	var gx = 0
	var gy = 0
	var floor_n = 1
	var type = "normal"
	var doors = {}
	var cleared = false
	var visited = false
	var seen = false
	var pickups: Array = []
	var pedestals: Array = []
	var depth = 0
	var id = 0
	var grid: Array = []
	var mush: Array = []
	var merchant = null
	var hidden = false
	var revealed = false
	var secret_dir = ""
	var secret_room: Room = null
	var secret_open = false
	var intro = false
	var boss_kind = ""
	var trapdoor = false
	var chests: Array = []
	var traps: Array = []
	var paid = false
	var tex: ImageTexture = null


## Any enemy, boss, or the cracked wall the player can target.
class Enemy:
	var kind = ""
	var x = 0.0
	var y = 0.0
	var r = 5.0
	var hp = 1.0
	var max_hp = 1.0
	var dir = PI / 2
	var walk = 0.0
	var flash = 0.0
	var st = "walk"
	var t = 0.0
	var cd = 0.0
	var cd2 = 0.0
	var cd3 = 0.0
	var cdr = 4.0
	var slow_t = 0.0
	var corrode_t = 0.0
	var armor = false
	var fly = false
	var spawn_t = 0.0
	var seed = 0.0
	var hops = 0
	var ca = 0.0
	var hx = 0.0
	var hy = 0.0
	var dead = false
	var champ = false
	var boss = false
	var name = ""
	var under = false
	var fired = false
	var aim = false
	var shake = false
	var phase = 1
	var segs: Array = []
	var wx = 0.0
	var wy = 0.0
	var ring_cd = 3.0
	var cd_fan = 2.0
	var cd_spawn = 4.0
	var cd_spiral = 6.0
	var spiral_t = 0.0
	var spiral_a = 0.0
	var spiral_acc = 0.0
	var lx = 0.0
	var ly = 0.0
	var orbit_t = 0.0
	var ff_t = 0.0
	var is_wall = false
	var done = false
	var hit_t = 0.0


## One ant of the swarm.
class Worker:
	var kind = ""
	var x = 0.0
	var y = 0.0
	var dir = -PI / 2
	var walk = 0.0
	var cd = 0.0
	var regrow = 0.0
	var heal = 0.0
	var hp = 2.0
	var inv = 0.0
	var bite = 0.0
	var atk = false
	var dead = false
	var temp = false


## The playable ant.
class Queen:
	var x = 136.0
	var y = 72.0
	var r = 5.0
	var dir = -PI / 2
	var walk = 0.0
	var hp = 6
	var max_hp = 6
	var inv = 0.0
	var dash_t = 0.0
	var dash_cd = 0.0
	var dash_a = 0.0
	var dash_hit: Array = []
	var fire_cd = 0.0


## Input for one step, filled by main.gd.
var input := {"mx": 0.0, "my": 0.0, "aim": false, "ax": 0.0, "ay": 0.0, "clicked": false, "dash": false, "lay": false, "active": false}

var rng := RandomNumberGenerator.new()
var seed_value := 1
var char_id := "cracheuse"
var t := 0.0
var score := 0
var gained := ""
var floor_n := 1
var food := 0
var keys := 0
var items: Array = []
var pool: Array = []
var new_unlocks: Array = []
var target: Enemy = null
var queen := Queen.new()
var workers: Array = []
var enemies: Array = []
var shots: Array = []
var eshots: Array = []
var waves: Array = []
var webs: Array = []
var puddles: Array = []
var silk: Array = []
var puffs: Array = []
var flashes: Array = []
var hatching: Array = []
var familiars: Array = []
var transforms: Array = []
var banners: Array = []
var hint_flags := {}
var hint_t := {"dash": 0.0, "poor": 0.0, "full": 0.0, "heart": 0.0, "key": 0.0}
var stats := {"kills": 0, "rooms": 0, "max_workers": 0, "floor": 1}
var rooms: Array = []
var room: Room = null
var trans = null
var fade = null
var dying := 0.0
var win_t := 0.0
var won := false
var shake := 0.0
var boss: Enemy = null
var wall: Enemy = null
var chal = null
var click_fx = null
var room_lights: Array = []
var active = null
var rage_t := 0.0
var shield_t := 0.0
var volley := 0
var tempest_t := 0.0
var mue_used := 0
var mods := {}
var unlocked: Dictionary
var save: Callable


## Starts a run as [param char_name] with [param run_seed]; [param unlocks] is the set of
## unlocked item ids, and [param on_save] is called with it when something unlocks.
func _init(char_name: String, run_seed: int, unlocks: Dictionary, on_save: Callable) -> void:
	char_id = char_name
	seed_value = run_seed
	rng.seed = run_seed
	unlocked = unlocks
	save = on_save
	var C: Dictionary = Content.CHARS[char_id]
	for id in Content.ITEMS:
		var it: Dictionary = Content.ITEMS[id]
		if unlocked.has(id) and (it.pool == "all" or it.pool == ("swarm" if C.get("swarm", false) else "acid")):
			pool.append(id)
	queen.hp = C.hearts * 2
	queen.max_hp = C.hearts * 2
	recompute()
	if C.get("swarm", false):
		for i in int(Cfg.v("reine_soldiers")):
			add_worker("soldier", 136, 86)
		add_worker("kamikaze", 136, 86)
	rooms = gen_floor(1)
	enter_room(_start_room(), "")
	banner(Content.FLOOR_NAME[1], "Trouve et bats la reine guêpe", Art.COL.gold)


func C() -> Dictionary:
	return Content.CHARS[char_id]


func rnd() -> float:
	return rng.randf()


static func hyp(x: float, y: float) -> float:
	return sqrt(x * x + y * y)


static func ang_diff(a: float, b: float) -> float:
	return wrapf(b - a, -PI, PI)


func banner(title: String, sub: String, col: Color) -> void:
	banners.append({"title": title, "sub": sub, "col": col, "t": 0.0, "dur": 2.6})


func lay_cost() -> int:
	return 3 if mods.jelly else int(Cfg.v("lay_cost"))


func worker_cap() -> int:
	return int(Cfg.v("worker_cap")) + (3 if "colonie" in transforms else 0)


func recompute() -> void:
	var h = func(id): return id in items
	var tf = func(f): return f in transforms
	mods = {
		"split": h.call("split"), "dmg_mul": (1.6 if h.call("concentrated") else 1.0) * (1.25 if h.call("heavy") else 1.0) * (1.15 if h.call("pollen") else 1.0) * (1.4 if tf.call("venin") else 1.0),
		"rate_mul": (0.66 if h.call("gland") else 1.0) * (0.87 if h.call("pollen") else 1.0), "bounce": 2 if h.call("bounce") else 0,
		"pierce": 3 if h.call("pierce") else 1, "homing": h.call("homing"), "corrode": h.call("corrode"), "puddle": h.call("puddle"),
		"wings": h.call("wings") or tf.call("vol"), "speed_mul": (1.15 if h.call("wings") else 1.0) * (1.2 if h.call("sucre") else 1.0) * (1.2 if tf.call("vol") else 1.0),
		"dash_cd_mul": (0.5 if h.call("wings") else 1.0) * (0.5 if tf.call("vol") else 1.0), "dash_hurt": h.call("mandibles"),
		"map": h.call("antennae"), "plate": h.call("carapace"), "worker_dmg_mul": 1.5 if h.call("war") else 1.0, "worker_speed_mul": 1.4 if h.call("speedph") else 1.0,
		"worker_rate_mul": 0.7 if h.call("speedph") else 1.0, "encircle": h.call("encircle"), "guard": h.call("guard"), "jelly": h.call("jelly"), "fire_eggs": h.call("fireeggs"),
		"heavy": h.call("heavy"), "double": h.call("double"), "back": h.call("back"), "sticky": h.call("sticky"), "explosive": h.call("explosive"), "orbit": h.call("orbit"),
		"range_mul": (1.6 if h.call("range") else 1.0) * (1.15 if h.call("oeil") else 1.0), "range_speed": (1.25 if h.call("range") else 1.0) * (1.3 if h.call("oeil") else 1.0), "rage": h.call("rage"),
		"flat": 0.5 if h.call("aiguillon") else 0.0, "invul_bonus": 0.6 if h.call("ecorce") else 0.0, "amber": h.call("ambre"), "spores": h.call("spores"), "cocoon": h.call("cocon"),
		"mue": h.call("mue"), "magnet": h.call("aimant"), "luck": h.call("trefle"), "tempest": h.call("tempete"), "venom": tf.call("venin"),
	}


# ---- Floors ---------------------------------------------------------------------------------
func _start_room() -> Room:
	for r in rooms:
		if r.type == "start":
			return r
	return rooms[0]


func take_item(id := "", min_r := 0):
	if id != "":
		var i = pool.find(id)
		if i >= 0:
			pool.remove_at(i)
			return id
		return null
	var list = pool.filter(func(k): return Content.ITEMS[k].rarity >= min_r)
	if list.is_empty():
		list = pool.duplicate()
	if list.is_empty():
		return null
	var tot = 0.0
	for k in list:
		tot += 5 - Content.ITEMS[k].rarity
	var r = rnd() * tot
	var pick: String = list[list.size() - 1]
	for k in list:
		r -= 5 - Content.ITEMS[k].rarity
		if r <= 0.0:
			pick = k
			break
	pool.erase(pick)
	return pick


func _mush_of(tpl: Array) -> Array:
	var m = []
	for ty in tpl.size():
		for tx in 17:
			if tpl[ty][tx] == "M":
				m.append(Vector2(tx * 16 + 8, ty * 16 + 8))
	return m


func finish_room(r: Room) -> void:
	var tpl: Array = Content.SPECIAL.get(r.type, Content.TEMPLATES[int(rnd() * Content.TEMPLATES.size())])
	r.grid = tpl
	r.mush = _mush_of(tpl)
	var shop_what = ["heart", "item", "egg"] if C().get("swarm", false) else ["heart", "item", "key"]
	var si = 0
	for ty in tpl.size():
		for tx in 17:
			var ch: String = tpl[ty][tx]
			var x = tx * 16.0 + 8.0
			var y = ty * 16.0 + 8.0
			if ch == "T":
				var item = take_item("split") if (r.type == "treasure" and r.floor_n == 1 and "split" in pool) else take_item("", 2 if r.type == "curse" else 0)
				if item != null:
					r.pedestals.append({"kind": "item", "item": item, "x": x, "y": y, "sold": false, "what": "item", "price": 0, "denied": -9.0})
				else:
					for i in 3:
						r.pickups.append({"kind": "bigfood", "x": x + (i - 1) * 12, "y": y, "vx": 0.0, "vy": 0.0, "t": 1.0})
			elif ch == "S":
				var what: String = shop_what[si]
				si += 1
				var item = take_item() if what == "item" else null
				if what != "item" or item != null:
					var price = roundi(Cfg.v("price_" + what) * (0.7 if C().get("harvest", false) else 1.0))
					r.pedestals.append({"kind": "shop", "what": what, "item": item if item != null else "", "price": price, "x": x, "y": y, "sold": false, "denied": -9.0})
			elif ch == "K":
				r.merchant = Vector2(x, y)
	if r.type == "secret":
		for i in 3:
			r.pickups.append({"kind": "bigfood", "x": 120.0 + i * 16, "y": 110.0, "vx": 0.0, "vy": 0.0, "t": 1.0})
	r.cleared = r.type in ["start", "treasure", "shop", "secret", "curse"]
	if r.type == "normal" and not r.intro:
		var n = int(rnd() * 3) + r.floor_n - 1
		for i in n:
			var tx = 1 + int(rnd() * 15)
			var ty = 1 + int(rnd() * 7)
			if tpl[ty][tx] != "." or (absi(tx - 8) < 2 and (ty < 2 or ty > 6)) or (absi(ty - 4) < 2 and (tx < 2 or tx > 14)):
				continue
			r.traps.append({"x": tx * 16.0 + 8, "y": ty * 16.0 + 8, "kind": "spike" if rnd() < 0.6 else "honey"})


func gen_floor(fl: int) -> Array:
	var N = int([0, Cfg.v("rooms_floor1"), Cfg.v("rooms_floor2"), Cfg.v("rooms_floor3")][fl])
	for attempt in 600:
		var grid = {}
		var list: Array = []
		var add = func(x: int, y: int) -> Room:
			var r = Room.new()
			r.gx = x
			r.gy = y
			r.floor_n = fl
			r.id = fl * 100 + y * 9 + x
			grid[Vector2i(x, y)] = r
			list.append(r)
			return r
		var start: Room = add.call(4, 4)
		start.type = "start"
		var q: Array = [start]
		var guard = 0
		while list.size() < N and guard < 400:
			guard += 1
			var r: Room = q.pop_front() if not q.is_empty() else list[int(rnd() * list.size())]
			var ds = ["n", "s", "w", "e"]
			for i in range(ds.size() - 1, 0, -1):
				var j = int(rnd() * (i + 1))
				var tmp = ds[i]
				ds[i] = ds[j]
				ds[j] = tmp
			for d in ds:
				if list.size() >= N:
					break
				var np: Vector2i = Vector2i(r.gx, r.gy) + DIRV[d]
				if np.x < 0 or np.y < 0 or np.x > 8 or np.y > 8 or grid.has(np) or rnd() < 0.5:
					continue
				var nb = 0
				for dd in DIRV:
					if grid.has(np + DIRV[dd]):
						nb += 1
				if nb > 1:
					continue
				q.append(add.call(np.x, np.y))
		if list.size() < N:
			continue
		for r in list:
			for d in DIRV:
				var o = grid.get(Vector2i(r.gx, r.gy) + DIRV[d])
				if o != null:
					r.doors[d] = o
		var seen = {start: true}
		var bq: Array = [start]
		while not bq.is_empty():
			var r: Room = bq.pop_front()
			for d in r.doors:
				var o: Room = r.doors[d]
				if not seen.has(o):
					seen[o] = true
					o.depth = r.depth + 1
					bq.append(o)
		var dead = list.filter(func(r): return r != start and r.doors.size() == 1)
		dead.sort_custom(func(a, b): return a.depth > b.depth)
		if dead.size() < (5 if attempt < 300 else 4) or dead[0].depth < 3:
			continue
		var near: Array = dead.slice(1)
		near.sort_custom(func(a, b): return absi(a.depth - 2) < absi(b.depth - 2))
		if fl == 1 and near[0].depth > 3:
			continue
		dead[0].type = "boss"
		dead[0].boss_kind = ("centi" if rnd() < 0.5 else "rhino") if fl == 1 else (("tqueen" if rnd() < 0.5 else "mantis") if fl == 2 else "wqueen")
		near[0].type = "treasure"
		var rest: Array = near.slice(1)
		for i in range(rest.size() - 1, 0, -1):
			var j = int(rnd() * (i + 1))
			var tmp = rest[i]
			rest[i] = rest[j]
			rest[j] = tmp
		rest[0].type = "shop"
		rest[1].type = "challenge"
		if rest.size() > 2:
			rest[2].type = "curse"
		var cands = []
		for y in 9:
			for x in 9:
				if grid.has(Vector2i(x, y)):
					continue
				var hosts = []
				for d in DIRV:
					var o = grid.get(Vector2i(x, y) + DIRV[d])
					if o != null and o.type == "normal":
						hosts.append([d, o])
				if not hosts.is_empty():
					cands.append({"x": x, "y": y, "hosts": hosts})
		if cands.is_empty():
			continue
		cands.sort_custom(func(a, b): return a.hosts.size() > b.hosts.size())
		var best = cands.filter(func(c): return c.hosts.size() == cands[0].hosts.size())
		var c: Dictionary = best[int(rnd() * best.size())]
		var hp: Array = c.hosts[int(rnd() * c.hosts.size())]
		var host: Room = hp[1]
		var secret: Room = add.call(c.x, c.y)
		secret.type = "secret"
		secret.hidden = true
		secret.depth = host.depth + 1
		host.secret_dir = OPP[hp[0]]
		host.secret_room = secret
		secret.doors[hp[0]] = host
		if fl == 1:
			for r in list:
				if r.type == "normal" and r.depth == 1:
					r.intro = true
		for r in list:
			finish_room(r)
		return list
	push_error("floor generation failed")
	return []


# ---- Collision ---------------------------------------------------------------------------
func door_open(r: Room, d: String) -> bool:
	return r.doors.has(d) and r.cleared


func solid_tile(r: Room, tx: int, ty: int) -> bool:
	if tx < 0 or ty < 0 or tx > 18 or ty > 10:
		return true
	if tx == 0 or ty == 0 or tx == 18 or ty == 10:
		for d in DOORS:
			if DOORS[d][2] == tx and DOORS[d][3] == ty:
				return not door_open(r, d)
		return true
	return r.grid[ty - 1][tx - 1] == "R"


func solid_at(r: Room, x: float, y: float) -> bool:
	return solid_tile(r, floori(x / 16.0) + 1, floori(y / 16.0) + 1)


func blocked(r: Room, x: float, y: float, rad: float) -> bool:
	return solid_at(r, x - rad, y - rad) or solid_at(r, x + rad, y - rad) or solid_at(r, x - rad, y + rad) or solid_at(r, x + rad, y + rad)


## Moves a body by (dx, dy) against the room's tiles; returns true when it hit something.
func move_circle(o, dx: float, dy: float, rad: float) -> bool:
	var hit = false
	if dx != 0.0:
		if not blocked(room, o.x + dx, o.y, rad):
			o.x += dx
		else:
			hit = true
			var s = absf(dx)
			var sg = signf(dx)
			while s > 0.25:
				s /= 2.0
				if not blocked(room, o.x + sg * s, o.y, rad):
					o.x += sg * s
	if dy != 0.0:
		if not blocked(room, o.x, o.y + dy, rad):
			o.y += dy
		else:
			hit = true
			var s = absf(dy)
			var sg = signf(dy)
			while s > 0.25:
				s /= 2.0
				if not blocked(room, o.x, o.y + sg * s, rad):
					o.y += sg * s
	return hit


# ---- Rooms and spawning ------------------------------------------------------------------
func enter_room(r: Room, side: String) -> void:
	workers = workers.filter(func(w): return not w.temp)
	room = r
	r.visited = true
	r.seen = true
	for d in r.doors:
		r.doors[d].seen = true
	if side != "":
		queen.x = ENTRY[side].x
		queen.y = ENTRY[side].y
		puff(queen.x, queen.y, "dust", 0.8)  # the queen kicks up dust coming through the door
	for w in workers:
		w.x = queen.x
		w.y = queen.y
	for h in hatching:
		h.x = queen.x
		h.y = queen.y
	for f in familiars:
		f.x = queen.x
		f.y = queen.y
	enemies = []
	shots = []
	eshots = []
	waves = []
	webs = []
	puddles = []
	silk = []
	boss = null
	chal = null
	target = null
	room_lights = r.mush.duplicate()
	wall = null
	if r.secret_dir != "" and not r.secret_open:
		wall = Enemy.new()
		wall.is_wall = true
		wall.kind = "wall"
		wall.x = DOORS[r.secret_dir][0]
		wall.y = DOORS[r.secret_dir][1]
		wall.r = 8
		wall.hp = Cfg.v("secret_wall_hp")
	if not r.cleared:
		populate(r)
	if not enemies.is_empty() and mods.cocoon:
		queen.inv = maxf(queen.inv, 1.5)
	if r.type == "curse" and not r.paid:
		r.paid = true
		queen.hp = maxi(1, queen.hp - 2)
		sfx.emit("hurt")
		puff(queen.x, queen.y, "hurt")
		shake = 0.2
		banner("Salle maudite", "Elle t'a pris un coeur", Color("#c04a6a"))
	event.emit("room:" + r.type)


func populate(r: Room) -> void:
	if r.type == "normal":
		if r.intro:
			for i in 2:
				var p = free_spot(72)
				spawn_enemy("termite", p.x, p.y)
		else:
			spawn_budget(room_budget(r))
		if enemies.is_empty():
			r.cleared = true
	elif r.type == "boss":
		var k = r.boss_kind if r.boss_kind != "" else "centi"
		if k == "centi":
			spawn_centipede()
		elif k == "tqueen":
			spawn_tqueen()
		else:
			spawn_boss(k)
		banner(boss.name, Content.BOSS_SUB[k], Art.COL.red)
		sfx.emit("boss")
	elif r.type == "challenge":
		chal = {"wave": 0, "wait": 0.0}
		spawn_budget(chal_budget(0))
		banner("Salle de défi", "Survis à 3 vagues", Art.COL.purple)


func room_budget(r: Room) -> float:
	if floor_n == 3:
		return minf(Cfg.v("budget_max3"), Cfg.v("budget_floor3") + Cfg.v("budget_per_room") * r.depth)
	if floor_n == 2:
		return minf(Cfg.v("budget_max2"), Cfg.v("budget_floor2") + Cfg.v("budget_per_room") * r.depth)
	return minf(Cfg.v("budget_max1"), Cfg.v("budget_start") + Cfg.v("budget_per_room") * r.depth)


func chal_budget(w: int) -> float:
	return [6.0, 8.0, 10.0][w] + (floor_n - 1) * 4


func free_spot(min_dist: float) -> Vector2:
	for i in 80:
		var tx = 1 + int(rnd() * 15)
		var ty = 1 + int(rnd() * 7)
		if room.grid[ty][tx] == "R":
			continue
		var x = tx * 16.0 + 8
		var y = ty * 16.0 + 8
		if hyp(x - queen.x, y - queen.y) < min_dist:
			continue
		var crowded = false
		for e in enemies:
			if hyp(e.x - x, e.y - y) < 14:
				crowded = true
		if crowded:
			continue
		return Vector2(x, y)
	return Vector2(136, 40)


func spawn_budget(budget: float) -> void:
	var depth = room.depth
	var choices: Array
	if floor_n == 3:
		choices = [["wasp", 3, 3], ["gnat", 2, 2], ["worm", 3, 2], ["roller", 3, 2], ["spider", 3, 2], ["nasute", 2, 1]]
	elif floor_n == 2:
		choices = [["termite", 2, 2], ["nasute", 2, 2], ["beetle", 4, 2], ["spider", 3, 3], ["roller", 3, 2], ["worm", 3, 2]]
	else:
		choices = [["termite", 2, 3], ["nasute", 2, 2], ["gnat", 2, 2]]
		if depth >= 3:
			choices.append(["beetle", 4, 1])
	var n = 0
	while budget >= 2 and n < 7:
		var opts = choices.filter(func(p): return p[1] <= budget)
		if opts.is_empty():
			break
		var tot = 0.0
		for o in opts:
			tot += o[2]
		var r = rnd() * tot
		var pick: Array = opts[0]
		for o in opts:
			r -= o[2]
			if r <= 0.0:
				pick = o
				break
		var sp = free_spot(64)
		if pick[0] == "gnat":
			for g in 3:
				spawn_enemy("gnat", sp.x + g * 5 - 5, sp.y + (g % 2) * 5)
		else:
			spawn_enemy(pick[0], sp.x, sp.y)
		budget -= pick[1]
		n += 1


const EBASE := {
	"wasp": [5.0, "wasp_hp", false, true], "gnat": [3.0, "gnat_hp", false, true], "worm": [6.0, "worm_hp", false, false],
	"roller": [6.0, "roller_hp", false, false], "termite": [5.0, "termite_hp", false, false], "nasute": [5.0, "nasute_hp", false, false],
	"beetle": [7.0, "beetle_hp", true, false], "spider": [6.0, "spider_hp", false, false],
}


func spawn_enemy(kind: String, x: float, y: float) -> Enemy:
	var b: Array = EBASE[kind]
	var e = Enemy.new()
	e.kind = kind
	e.x = x
	e.y = y
	e.r = b[0]
	e.hp = Cfg.v(b[1]) * (Cfg.v("floor2_hp") if floor_n >= 2 else 1.0) * (1.15 if floor_n == 3 else 1.0)
	e.max_hp = e.hp
	e.armor = b[2]
	e.fly = b[3]
	e.cd = 0.8 + rnd() * 1.2
	e.spawn_t = 0.5
	e.seed = rnd() * 6.28
	if kind == "worm":
		e.under = true
		e.t = 1 + rnd()
	if rnd() < Cfg.v("champion_chance"):
		e.champ = true
		e.hp *= 2
		e.max_hp *= 2
	enemies.append(e)
	return e


func spawn_centipede() -> void:
	var b = Enemy.new()
	b.kind = "centi"
	b.boss = true
	b.name = "Scolopendre"
	b.x = 130
	b.y = 28
	b.r = 7
	b.hp = Cfg.v("centipede_hp")
	b.max_hp = b.hp
	b.dir = 0
	b.st = "roam"
	b.cd = 3
	b.wx = 220
	b.wy = 100
	b.spawn_t = 1.2
	for i in 9:
		b.segs.append({"x": 130.0 - (i + 1) * 9, "y": 28.0, "dir": 0.0})
	enemies.append(b)
	boss = b


func spawn_tqueen() -> void:
	var b = Enemy.new()
	b.kind = "tqueen"
	b.boss = true
	b.name = "Reine des termites"
	b.x = 136
	b.y = 34
	b.r = 18
	b.hp = Cfg.v("termite_queen_hp")
	b.max_hp = b.hp
	b.spawn_t = 1.2
	enemies.append(b)
	boss = b


func spawn_boss(kind: String) -> void:
	var info: Array = {"rhino": ["Scarabée rhinocéros", 12.0, "rhino_hp"], "mantis": ["Mante religieuse", 10.0, "mantis_hp"], "wqueen": ["Reine guêpe", 14.0, "wasp_queen_hp"]}[kind]
	var b = Enemy.new()
	b.kind = kind
	b.boss = true
	b.name = info[0]
	b.x = 136
	b.y = 40
	b.r = info[1]
	b.hp = Cfg.v(info[2])
	b.max_hp = b.hp
	b.spawn_t = 1.2
	b.st = "aim"
	b.cd = 1.4
	b.cd2 = 4
	b.cd3 = 5
	b.fly = kind == "wqueen"
	enemies.append(b)
	boss = b


func add_worker(kind: String, x: float, y: float, temp := false) -> void:
	if not temp and workers.size() >= worker_cap():
		food += 2
		return
	var w = Worker.new()
	w.kind = kind
	w.x = x
	w.y = y
	w.temp = temp
	w.hp = Cfg.v("soldier_hp") if kind in ["soldier", "honeypot"] else Cfg.v("worker_hp")
	workers.append(w)
	stats.max_workers = maxi(stats.max_workers, workers.size())
	if workers.size() >= 8:
		unlock("jelly")


func pick_worker_kind() -> String:
	var nurses = workers.filter(func(w): return w.kind == "nurse").size()
	var carriers = workers.filter(func(w): return w.kind == "carrier").size()
	var opts = [["soldier", 5.0], ["kamikaze", 2.0], ["nurse", 1.5 if nurses < 3 else 0.0], ["carrier", 1.5 if carriers < 3 else 0.0]]
	var tot = 0.0
	for o in opts:
		tot += o[1]
	var r = rnd() * tot
	for o in opts:
		r -= o[1]
		if r <= 0.0:
			return o[0]
	return "soldier"


## Everything acid can hit: [ref, x, y, r] for each enemy and each centipede segment.
func hittables() -> Array:
	var out = []
	for e in enemies:
		if e.dead or e.under:
			continue
		out.append([e, e.x, e.y, e.r])
		if e.kind == "centi":
			for s in e.segs:
				out.append([e, s.x, s.y, 6.0])
	return out


func valid_target() -> Enemy:
	if target == null:
		return null
	if target.is_wall:
		return null if target.done else target
	return target if (not target.dead and target in enemies) else null


func unlock(id: String) -> void:
	if unlocked.has(id):
		return
	unlocked[id] = true
	new_unlocks.append(id)
	save.call()
	banner("Objet débloqué", Content.ITEMS[id].name + " (prochaines parties)", Art.COL.teal)
	sfx.emit("unlock")
	event.emit("unlock:" + id)


func puff(x: float, y: float, kind: String, sc := 1.0) -> void:
	var n: int = {"acid": 4, "boom": 16, "kill": 8, "hurt": 6, "heal": 6, "hatch": 6, "dust": 5, "rubble": 10, "gold": 10}.get(kind, 6)
	var parts = []
	for i in n:
		parts.append([randf() * TAU, (18 + randf() * 42) * sc])
	puffs.append({"x": x, "y": y, "kind": kind, "t": 0.0, "max": 0.45 if kind == "boom" else 0.35, "parts": parts, "scale": sc})


func drop_pickup(kind: String, x: float, y: float) -> void:
	var a = rnd() * TAU
	var v = 40 + rnd() * 50
	room.pickups.append({"kind": kind, "x": x, "y": y, "vx": cos(a) * v, "vy": sin(a) * v, "t": 0.0})


func fire_shot(x: float, y: float, a: float, speed: float, kind: String) -> void:
	eshots.append({"x": x + cos(a) * 6, "y": y + sin(a) * 6, "vx": cos(a) * speed, "vy": sin(a) * speed, "r": 3.0, "life": 5.0, "kind": kind})


# ---- Damage ------------------------------------------------------------------------------
func hurt_queen(n: int) -> void:
	var q = queen
	if q.inv > 0 or q.dash_t > 0 or shield_t > 0 or dying > 0 or won:
		return
	q.hp -= n
	q.inv = Cfg.v("hurt_invuln") + mods.invul_bonus
	shake = 0.18
	sfx.emit("hurt")
	puff(q.x, q.y, "hurt")
	event.emit("hurt")
	if mods.rage:
		rage_t = Cfg.v("rage_time")
	if not hint_flags.has("dash"):
		hint_flags["dash"] = true
		hint_t.dash = 4.0
	if q.hp <= 0 and mods.mue and mue_used != floor_n:
		mue_used = floor_n
		q.hp = 1
		banner("Mue", "Tu survis de justesse", Art.COL.teal)
	if q.hp <= 0:
		q.hp = 0
		dying = 1.4
		sfx.emit("die")
		event.emit("death")


func hurt_worker(w: Worker, n: float) -> void:
	if w.dead or w.inv > 0 or w.regrow > 0:
		return
	w.hp -= n
	w.inv = Cfg.v("worker_invuln")
	puff(w.x, w.y, "hurt", 0.6)
	if w.hp <= 0:
		w.dead = true
		puff(w.x, w.y, "kill")
		sfx.emit("kill")
		event.emit("worker-died")


## The nearest ant to [param e]: the queen or a worker.
func prey_for(e: Enemy):
	var best = queen
	var bd = hyp(e.x - queen.x, e.y - queen.y)
	for w in workers:
		if not w.dead and w.regrow <= 0:
			var d = hyp(e.x - w.x, e.y - w.y)
			if d < bd:
				bd = d
				best = w
	return best


func ant_contact(x: float, y: float, rad: float) -> void:
	for w in workers:
		if not w.dead and w.regrow <= 0 and hyp(w.x - x, w.y - y) < rad + 1.5:
			hurt_worker(w, 1)


func hurt_enemy(e: Enemy, dmg: float, src: String) -> void:
	if e.dead:
		return
	var k = 1.0
	if e.corrode_t > 0:
		k *= 1.5
	elif e.armor and src == "acid":
		k *= Cfg.v("beetle_armor")
	e.hp -= dmg * k
	e.flash = 0.08
	if src == "worker" and mods.encircle:
		e.slow_t = 0.5
	if src == "acid":
		sfx.emit("hit")
	if e.hp <= 0:
		kill_enemy(e)


func kill_enemy(e: Enemy) -> void:
	if e.dead:
		return
	e.dead = true
	stats.kills += 1
	score += 500 if e.boss else 10
	sfx.emit("kill")
	puff(e.x, e.y, "kill", 2.0 if e.boss else 1.0)
	enemy_died.emit(e)
	event.emit("kill:" + e.kind)
	if not e.boss and rnd() < Cfg.v("food_drop") * (2.0 if C().get("harvest", false) else 1.0) * (1.6 if mods.luck else 1.0):
		drop_pickup("food", e.x, e.y)
	if mods.spores and not e.boss:
		puff(e.x, e.y, "heal", 0.8)
		for o in hittables():
			if o[0] != e and hyp(o[1] - e.x, o[2] - e.y) < 18 + o[3]:
				hurt_enemy(o[0], 2, "blast")
	if e.champ:
		drop_pickup("bigfood", e.x, e.y)
		if rnd() < 0.3:
			drop_pickup("heart", e.x, e.y)
	if stats.kills >= 40:
		unlock("corrode")
	if target == e:
		target = null
	if e.boss:
		boss_down(e)


func boss_down(b: Enemy) -> void:
	for e in enemies:
		if not e.dead and not e.boss:
			e.dead = true
			puff(e.x, e.y, "kill")
	target = null
	boss = null
	shake = 0.5
	sfx.emit("boom")
	for s in b.segs:
		puff(s.x, s.y, "boom", 0.6)
	flashes.append({"x": b.x, "y": b.y, "r": 120.0, "t": 0.0, "max": 0.6})
	if floor_n < 3:
		if floor_n == 1:
			unlock("pierce")
			unlock("guard")
		room.trapdoor = true
		var item = take_item()
		if item != null:
			room.pedestals.append({"kind": "item", "item": item, "x": 136.0, "y": 40.0, "sold": false, "what": "item", "price": 0, "denied": -9.0})
		banner("Victoire : " + b.name, "Une trappe mène plus bas", Art.COL.gold)
		clear_room(room)
	else:
		unlock("puddle")
		won = true
		win_t = 2.4
		sfx.emit("win")
		room.cleared = true
		banner(b.name + " est tombée", "La colonie peut renaître", Art.COL.gold)


func clear_room(r: Room) -> void:
	r.cleared = true
	stats.rooms += 1
	score += 25
	sfx.emit("door")
	event.emit("room-clear")
	var q = queen
	if active != null:
		active.charge = mini(Content.ITEMS[active.id].active, active.charge + 1)
	for f in familiars:
		if f.kind == "aphid":
			f.n += 1
			if f.n % 3 == 0 and q.hp < q.max_hp:
				q.hp += 1
				puff(q.x, q.y, "heal")
				sfx.emit("heal")
	if mods.magnet:
		drop_pickup("food", 136, 72)
	if r.type == "normal":
		if rnd() < Cfg.v("chest_chance") * (2.0 if mods.luck else 1.0):
			r.chests.append({"x": 72.0 + int(rnd() * 128), "y": 40.0 + int(rnd() * 64), "open": false})
		if rnd() < Cfg.v("key_drop"):
			drop_pickup("key", 136, 72)
		var swarm: bool = C().get("swarm", false)
		if r.intro and not hint_flags.has("first_egg"):
			hint_flags["first_egg"] = true
			drop_pickup("egg" if swarm else "bigfood", 136, 72)
		else:
			var x = rnd()
			if x < Cfg.v("egg_drop"):
				drop_pickup("egg" if swarm else "food", 136, 72)
			elif x < Cfg.v("egg_drop") + Cfg.v("heart_drop") and q.hp < q.max_hp:
				drop_pickup("heart", 136, 72)
			elif x < 0.85:
				for i in 1 + int(rnd() * 3):
					drop_pickup("food", 136, 72)
	if r.type == "challenge":
		var item = take_item()
		if item != null:
			r.pedestals.append({"kind": "item", "item": item, "x": 136.0, "y": 72.0, "sold": false, "what": "item", "price": 0, "denied": -9.0})
		else:
			drop_pickup("bigfood", 136, 72)
		banner("Défi réussi", "Ton trophée t'attend", Art.COL.purple)
		unlock("fireeggs")
	for w in workers:
		if w.kind == "carrier":
			for i in int(Cfg.v("carrier_forage")):
				drop_pickup("food", w.x, w.y)
		if w.kind == "honeypot":
			drop_pickup("food", w.x, w.y)
			if rnd() < 0.34 and q.hp < q.max_hp:
				q.hp += 1
				puff(q.x, q.y, "heal")
				sfx.emit("heal")


func use_active() -> void:
	if active == null:
		return
	var q = queen
	if active.charge < Content.ITEMS[active.id].active:
		sfx.emit("denied")
		return
	active.charge = 0
	event.emit("active:" + active.id)
	sfx.emit("item")
	match active.id:
		"bomb":
			for h in hittables():
				if hyp(h[1] - q.x, h[2] - q.y) < 44 + h[3]:
					hurt_enemy(h[0], 8, "blast")
			if wall != null and not wall.done and hyp(wall.x - q.x, wall.y - q.y) < 60:
				wall_hit(99)
			puff(q.x, q.y, "boom", 1.7)
			flashes.append({"x": q.x, "y": q.y, "r": 90.0, "t": 0.0, "max": 0.4})
			shake = 0.3
			sfx.emit("boom")
		"call":
			for i in 3:
				add_worker("soldier", q.x, q.y, true)
		"shield":
			shield_t = 4.0
		"honeyrain":
			for e in enemies:
				e.slow_t = 4.0
			if q.hp < q.max_hp:
				q.hp += 1
			puff(q.x, q.y, "gold")


func check_transforms() -> void:
	var owned: Array = items.duplicate()
	if active != null:
		owned.append(active.id)
	for f in Content.FAMILY:
		if f in transforms:
			continue
		if owned.filter(func(id): return id in Content.FAMILY[f]).size() < 3:
			continue
		transforms.append(f)
		recompute()
		banner("Transformation : " + Content.TRANSFORM[f][0], Content.TRANSFORM[f][1], Art.COL.purple)
		sfx.emit("unlock")
		event.emit("transform:" + f)
		if f == "colonie":
			for i in 2:
				add_worker("soldier", queen.x, queen.y)


func grant_item(id: String) -> void:
	var q = queen
	var it: Dictionary = Content.ITEMS[id]
	var rc = Color(Content.RARITY[it.rarity][1])
	score += 50
	if it.has("active"):
		active = {"id": id, "charge": it.active}
		banner(it.name, it.desc + " (F ou clic droit)", rc)
		sfx.emit("item")
		event.emit("item:" + id)
		check_transforms()
		return
	items.append(id)
	recompute()
	banner(it.name, it.desc, rc)
	sfx.emit("item")
	event.emit("item:" + id)
	puff(q.x, q.y, "gold")
	if it.has("fam"):
		familiars.append({"kind": it.fam, "x": q.x, "y": q.y, "cd": 0.0, "n": 0})
	match id:
		"carapace":
			q.max_hp += 2
			q.hp = q.max_hp
		"graine":
			q.max_hp += 2
			q.hp = mini(q.max_hp, q.hp + 2)
		"nest":
			for i in 3:
				add_worker("soldier", q.x, q.y)
		"fireeggs":
			add_worker("kamikaze", q.x, q.y)
		"honeypot":
			add_worker("honeypot", q.x, q.y)
		"antennae":
			for r in rooms:
				r.seen = true
				if r.hidden:
					r.revealed = true
		"scarabee_or":
			food += 5
			for r in rooms:
				for p in r.pedestals:
					if p.kind == "shop":
						p.price = maxi(1, roundi(p.price * 0.75))
		"cle_or":
			keys += 2
	check_transforms()


func wall_hit(dmg: float) -> void:
	var w = wall
	if w == null or w.done:
		return
	w.hp -= dmg
	w.hit_t = 0.1
	sfx.emit("wall")
	if w.hp > 0:
		return
	var sec = room.secret_room
	w.done = true
	room.secret_open = true
	room.doors[room.secret_dir] = sec
	sec.hidden = false
	sec.seen = true
	room.tex = null
	target = null
	shake = 0.3
	sfx.emit("boom")
	for i in 3:
		puff(w.x, w.y, "rubble")
	unlock("antennae")
	event.emit("secret")
	banner("Passage secret", "Une cachette derrière le mur", Art.COL.teal)


func explode(w: Worker) -> void:
	var R = Cfg.v("kamikaze_radius") * (1.5 if mods.fire_eggs else 1.0)
	var dmg = Cfg.v("kamikaze_damage") * (1.5 if mods.fire_eggs else 1.0) * mods.worker_dmg_mul
	var done = {}
	for h in hittables():
		if not done.has(h[0]) and hyp(h[1] - w.x, h[2] - w.y) < R + h[3]:
			done[h[0]] = true
			hurt_enemy(h[0], dmg, "worker")
	if wall != null and not wall.done and hyp(wall.x - w.x, wall.y - w.y) < R + 10:
		wall_hit(Cfg.v("secret_wall_hp"))
	puff(w.x, w.y, "boom", R / 26.0)
	flashes.append({"x": w.x, "y": w.y, "r": R + 24, "t": 0.0, "max": 0.3})
	shake = maxf(shake, 0.15)
	sfx.emit("boom")
	event.emit("boom")
	w.regrow = Cfg.v("kamikaze_regrow") * (0.5 if mods.fire_eggs else 1.0)
	w.x = queen.x
	w.y = queen.y


func lay_egg() -> void:
	var q = queen
	var cost = lay_cost()
	if workers.size() + hatching.size() >= worker_cap():
		hint_t.full = 1.6
		sfx.emit("denied")
		return
	if food < cost:
		hint_t.poor = 1.6
		sfx.emit("denied")
		return
	food -= cost
	hint_flags["laid"] = true
	hatching.append({"x": q.x - cos(q.dir) * 9, "y": q.y - sin(q.dir) * 9, "t": 0.0, "twins": mods.jelly})
	sfx.emit("lay")
	event.emit("lay")


## Aims while the button is held: at the enemy nearest the cursor (room coordinates).
func update_aim() -> void:
	if not input.aim:
		target = null
		return
	var x: float = input.ax
	var y: float = input.ay
	var best: Enemy = null
	var bd = 1e9
	for h in hittables():
		var d = hyp(h[1] - x, h[2] - y)
		if d < bd:
			bd = d
			best = h[0]
	if wall != null and not wall.done and hyp(wall.x - x, wall.y - y) < minf(bd, 40):
		best = wall
	if best != null and best != target:
		sfx.emit("target")
		event.emit("target")
	target = best
	if best != null:
		hint_flags["targeted"] = true
	if input.clicked:
		click_fx = {"x": x, "y": y, "t": 0.0, "ok": best != null}


# ---- The step ----------------------------------------------------------------------------
## Advances the run by [param dt] seconds.
func step(dt: float) -> void:
	t += dt
	tick_timers(dt)
	if fade != null:
		fade.t += dt
		if fade.t >= 0.6 and not fade.done:
			fade.done = true
			descend()
		if fade.t >= 1.2:
			fade = null
		return
	if trans != null:
		trans.t += dt / 0.35
		if trans.t >= 1.0:
			var tr = trans
			trans = null
			enter_room(tr.to, OPP[tr.d])
		return
	if dying > 0:
		dying -= dt
		update_puffs(dt)
		if dying <= 0:
			gained = "La reine est tombée"
			event.emit("over")
		return
	if win_t > 0:
		win_t -= dt
		update_puffs(dt)
		if win_t <= 0:
			gained = "Victoire ! La colonie renaît"
			event.emit("win")
		return
	update_aim()
	if input.lay and C().get("swarm", false):
		lay_egg()
	if input.active:
		use_active()
	update_queen(dt)
	if trans != null:
		return
	update_workers(dt)
	update_familiars(dt)
	update_traps()
	for e in enemies:
		if e.dead:
			continue
		if e.kind == "centi":
			update_centi(e, dt)
		elif e.kind == "tqueen":
			update_tqueen(e, dt)
		elif e.boss:
			update_boss(e, dt)
		else:
			update_enemy(e, dt)
	separate()
	update_shots(dt)
	update_eshots(dt)
	update_floor_fx(dt)
	update_pickups(dt)
	update_pedestals()
	update_hatching(dt)
	update_puffs(dt)
	enemies = enemies.filter(func(e): return not e.dead)
	workers = workers.filter(func(w): return not w.dead)
	if target != null and not target.is_wall and not target in enemies:
		target = null
	check_clear(dt)
	if room.trapdoor and hyp(queen.x - 136, queen.y - 96) < 8:
		fade = {"t": 0.0, "done": false}
		sfx.emit("fall")
		event.emit("descend")


func tick_timers(dt: float) -> void:
	if not banners.is_empty():
		var b: Dictionary = banners[0]
		b.t += dt
		if b.t > (1.4 if banners.size() > 1 else b.dur):
			banners.pop_front()
	shake = maxf(0.0, shake - dt)
	rage_t = maxf(0.0, rage_t - dt)
	shield_t = maxf(0.0, shield_t - dt)
	for k in hint_t:
		hint_t[k] = maxf(0.0, hint_t[k] - dt)
	if click_fx != null:
		click_fx.t += dt
		if click_fx.t > 0.3:
			click_fx = null
	for i in range(flashes.size() - 1, -1, -1):
		flashes[i].t += dt
		if flashes[i].t > flashes[i].max:
			flashes.remove_at(i)
	if wall != null:
		wall.hit_t = maxf(0.0, wall.hit_t - dt)


func update_puffs(dt: float) -> void:
	for i in range(puffs.size() - 1, -1, -1):
		puffs[i].t += dt
		if puffs[i].t > puffs[i].max:
			puffs.remove_at(i)


func descend() -> void:
	floor_n += 1
	stats.floor = floor_n
	rooms = gen_floor(floor_n)
	queen.x = 136
	queen.y = 72
	enter_room(_start_room(), "")
	banner(Content.FLOOR_NAME[floor_n], "La reine guêpe t'attend" if floor_n == 3 else "Les termites t'attendent", Art.COL.gold)


func update_queen(dt: float) -> void:
	var q = queen
	var m = mods
	var cdef = C()
	var sp = Cfg.v("queen_speed") * m.speed_mul * cdef.get("speed_mul", 1.0)
	for w in webs:
		if hyp(w.x - q.x, w.y - q.y) < w.r:
			sp *= Cfg.v("web_slow")
			break
	for tr in room.traps:
		if tr.kind == "honey" and hyp(tr.x - q.x, tr.y - q.y) < 9:
			sp *= 0.6
			break
	var vx = 0.0
	var vy = 0.0
	var mx: float = input.mx
	var my: float = input.my
	var ml = hyp(mx, my)
	if ml > 0.01:
		vx = mx / maxf(1.0, ml) * sp
		vy = my / maxf(1.0, ml) * sp
	if input.dash and q.dash_cd <= 0:
		q.dash_t = Cfg.v("dash_time")
		q.dash_cd = Cfg.v("dash_cooldown") * m.dash_cd_mul
		q.dash_a = atan2(vy, vx) if ml > 0.01 else q.dir
		q.dash_hit = []
		sfx.emit("dash")
		puff(q.x, q.y, "dust")
		event.emit("dash")
	if q.dash_t > 0:
		q.dash_t -= dt
		vx = cos(q.dash_a) * Cfg.v("dash_speed")
		vy = sin(q.dash_a) * Cfg.v("dash_speed")
		if m.dash_hurt:
			for h in hittables():
				if not h[0] in q.dash_hit and hyp(h[1] - q.x, h[2] - q.y) < h[3] + 7:
					q.dash_hit.append(h[0])
					hurt_enemy(h[0], 3 * Cfg.v("acid_damage") * m.dmg_mul, "worker")
					puff(h[1], h[2], "kill")
	q.dash_cd -= dt
	q.inv -= dt
	if vy < 0 and q.y < 14 and absf(q.x - 136) < 12 and door_open(room, "n"):
		q.x += clampf(136 - q.x, -70 * dt, 70 * dt)
	if vy > 0 and q.y > 130 and absf(q.x - 136) < 12 and door_open(room, "s"):
		q.x += clampf(136 - q.x, -70 * dt, 70 * dt)
	if vx < 0 and q.x < 14 and absf(q.y - 72) < 12 and door_open(room, "w"):
		q.y += clampf(72 - q.y, -70 * dt, 70 * dt)
	if vx > 0 and q.x > 258 and absf(q.y - 72) < 12 and door_open(room, "e"):
		q.y += clampf(72 - q.y, -70 * dt, 70 * dt)
	move_circle(q, vx * dt, vy * dt, q.r)
	var speed = hyp(vx, vy)
	if speed > 1:
		q.dir = atan2(vy, vx)
		q.walk += speed * dt / 6
	var exits = {"n": q.y < -5, "s": q.y > 149, "w": q.x < -5, "e": q.x > 277}
	for d in exits:
		if exits[d] and door_open(room, d):
			trans = {"from": room, "to": room.doors[d], "d": d, "t": 0.0}
			event.emit("door:" + d)
			return
	q.fire_cd -= dt
	var tgt = valid_target()
	var rage = rage_t > 0
	if tgt != null and not cdef.get("acid", false) and speed <= 1:
		q.dir = atan2(tgt.y - q.y, tgt.x - q.x)
	if tgt != null and cdef.get("acid", false) and q.fire_cd <= 0:
		var G = cdef.get("gun")
		q.fire_cd = (Cfg.v(G.interval) if G != null else (Cfg.v("legion_interval") if cdef.get("spray", false) else Cfg.v("acid_interval"))) * m.rate_mul * (0.7 if rage else 1.0)
		var a = atan2(tgt.y - q.y, tgt.x - q.x)
		if speed <= 1:
			q.dir = a
		var fan = [0.0]
		if G != null and G.has("pellets"):
			fan = _fan(int(Cfg.v(G.pellets)), Cfg.v(G.spread))
		if cdef.get("spray", false):
			fan = _fan(int(Cfg.v("legion_pellets")), Cfg.v("legion_spread"))
		if m.split:
			if cdef.get("spray", false):
				fan += [-Cfg.v("legion_spread") - 0.2, Cfg.v("legion_spread") + 0.2]
			else:
				fan += [-0.21, 0.21]
		var dirs = []
		for f in fan:
			dirs.append(a + f)
		if m.back:
			dirs.append(a + PI)
		volley += 1
		var amber_shot: bool = m.amber and volley % 4 == 0
		var base = Cfg.v(G.dmg) if G != null else (Cfg.v("legion_damage") if cdef.get("spray", false) else Cfg.v("acid_damage"))
		var dmg: float = (base + m.flat) * m.dmg_mul * (1.6 if rage else 1.0) * (3.0 if amber_shot else 1.0)
		var life: float = (Cfg.v(G.life) if (G != null and G.has("life")) else (Cfg.v("legion_life") if cdef.get("spray", false) else Cfg.v("acid_life"))) * m.range_mul
		var sp2: float = Cfg.v("acid_speed") * m.range_speed * (G.get("speed_mul", 1.0) if G != null else 1.0)
		for d in dirs:
			for off in ([-3.0, 3.0] if m.double else [0.0]):
				var px = -sin(d) * off
				var py = cos(d) * off
				shots.append({"x": q.x + cos(d) * 7 + px, "y": q.y + sin(d) * 7 + py, "vx": cos(d) * sp2, "vy": sin(d) * sp2, "dmg": dmg, "life": life, "bounce": m.bounce, "pierce": m.pierce + (G.get("pierce", 0) if G != null else 0), "hit": [], "kind": G.get("kind", "") if G != null else "", "big": (G != null and G.get("big", false)) or amber_shot})
		sfx.emit("spit")
	if tgt != null and cdef.get("weaver", false) and q.fire_cd <= 0:
		q.fire_cd = Cfg.v("silk_interval") * m.rate_mul
		silk.append({"x": clampf(input.ax, 6, 266), "y": clampf(input.ay, 6, 138), "r": 12.0, "life": Cfg.v("silk_life")})
		if silk.size() > 4:
			silk.pop_front()
		sfx.emit("lay")
	if m.tempest and cdef.get("acid", false) and not enemies.is_empty():
		tempest_t += dt
		if tempest_t > 3:
			tempest_t = 0
			for k in 8:
				var d = k * PI / 4
				shots.append({"x": q.x, "y": q.y, "vx": cos(d) * 150, "vy": sin(d) * 150, "dmg": Cfg.v("acid_damage") * m.dmg_mul, "life": 0.9, "bounce": 0, "pierce": 1, "hit": [], "kind": "", "big": false})
			sfx.emit("spit")
	if m.orbit:
		var ox = q.x + cos(t * 3.2) * 17
		var oy = q.y + sin(t * 3.2) * 17
		for h in hittables():
			if hyp(h[1] - ox, h[2] - oy) < h[3] + 4 and h[0].orbit_t <= t:
				h[0].orbit_t = t + 0.35
				hurt_enemy(h[0], Cfg.v("orbit_damage"), "orbit")
				puff(ox, oy, "acid")
		for i in range(eshots.size() - 1, -1, -1):
			if hyp(eshots[i].x - ox, eshots[i].y - oy) < 5:
				puff(ox, oy, "acid")
				eshots.remove_at(i)


func _fan(n: int, spread: float) -> Array:
	var out = []
	for i in n:
		out.append(-spread + 2 * spread * i / (n - 1) if n > 1 else 0.0)
	return out


func update_workers(dt: float) -> void:
	var q = queen
	var m = mods
	var tgt = valid_target()
	var fighting = not enemies.is_empty()
	var n = 0
	for idx in workers.size():
		var w: Worker = workers[idx]
		w.cd -= dt
		w.bite = maxf(0.0, w.bite - dt)
		w.inv = maxf(0.0, w.inv - dt)
		var gx: float
		var gy: float
		var sp = Cfg.v("worker_speed") * m.worker_speed_mul
		if w.regrow > 0:
			w.regrow -= dt
			gx = q.x - cos(q.dir) * 6
			gy = q.y - sin(q.dir) * 6
			w.x += (gx - w.x) * minf(1.0, dt * 10)
			w.y += (gy - w.y) * minf(1.0, dt * 10)
			if w.regrow <= 0:
				puff(w.x, w.y, "hatch")
				sfx.emit("hatch")
			continue
		var attacker = w.kind == "soldier" or w.kind == "kamikaze"
		w.atk = attacker and tgt != null
		if w.atk:
			var dT = hyp(tgt.x - w.x, tgt.y - w.y)
			if w.kind == "kamikaze":
				gx = tgt.x
				gy = tgt.y
				sp *= 1.3
				if dT < tgt.r + 3:
					explode(w)
					continue
			else:
				var a = t * 2.2 + idx * 1.7
				var rr = tgt.r + 4
				gx = tgt.x + cos(a) * rr
				gy = tgt.y + sin(a) * rr
				if dT < tgt.r + 8 and w.cd <= 0:
					w.cd = Cfg.v("soldier_bite") * m.worker_rate_mul
					w.bite = 0.12
					var dmg = Cfg.v("soldier_damage") * m.worker_dmg_mul
					if tgt.is_wall:
						wall_hit(dmg)
					else:
						hurt_enemy(tgt, dmg, "worker")
		else:
			var off: float = [0.0, -0.6, 0.6, -1.1, 1.1, -1.5, 1.5][n % 7]
			var a = q.dir + PI + off
			@warning_ignore("integer_division")
			var r = 13.0 + (n / 7) * 8 + (n % 2) * 2
			gx = q.x + cos(a) * r
			gy = q.y + sin(a) * r
			n += 1
		var dx = gx - w.x
		var dy = gy - w.y
		var d = hyp(dx, dy)
		if d > 0.6:
			var v = minf(sp, d * 6)
			w.x += dx / d * v * dt
			w.y += dy / d * v * dt
			w.dir = atan2(dy, dx)
			w.walk += v * dt / 4
		elif w.atk:
			w.dir = atan2(tgt.y - w.y, tgt.x - w.x)
		else:
			w.dir = q.dir
		if w.kind == "nurse" and fighting:
			w.heal += dt
			if w.heal >= Cfg.v("nurse_heal_every"):
				w.heal = 0
				if q.hp < q.max_hp:
					q.hp += 1
					puff(q.x, q.y, "heal")
					sfx.emit("heal")


func update_familiars(dt: float) -> void:
	var q = queen
	var tgt = valid_target()
	for i in familiars.size():
		var f: Dictionary = familiars[i]
		f.cd -= dt
		if f.kind == "firefly":
			var a = -t * 2.2 + i
			f.x = q.x + cos(a) * 26
			f.y = q.y + sin(a) * 26
			for h in hittables():
				if hyp(h[1] - f.x, h[2] - f.y) < h[3] + 4 and h[0].ff_t <= t:
					h[0].ff_t = t + 0.4
					hurt_enemy(h[0], 0.8, "orbit")
			continue
		var a = q.dir + PI + (0.5 if i % 2 else -0.5)
		var gx = q.x + cos(a) * (12 + i * 5)
		var gy = q.y + sin(a) * (12 + i * 5)
		f.x += (gx - f.x) * minf(1.0, dt * 6)
		f.y += (gy - f.y) * minf(1.0, dt * 6)
		if f.kind == "spitter" and tgt != null and f.cd <= 0:
			f.cd = 0.8
			var d = atan2(tgt.y - f.y, tgt.x - f.x)
			shots.append({"x": f.x, "y": f.y, "vx": cos(d) * 160, "vy": sin(d) * 160, "dmg": Cfg.v("fam_damage"), "life": 1.2, "bounce": 0, "pierce": 1, "hit": [], "kind": "", "big": false})


func update_traps() -> void:
	var q = queen
	for tr in room.traps:
		if tr.kind == "spike":
			if hyp(tr.x - q.x, tr.y - q.y) < 7:
				hurt_queen(1)
			for w in workers:
				if hyp(tr.x - w.x, tr.y - w.y) < 6:
					hurt_worker(w, 1)
		else:
			for e in enemies:
				if not e.fly and not e.boss and hyp(tr.x - e.x, tr.y - e.y) < 9:
					e.slow_t = maxf(e.slow_t, 0.2)


func update_enemy(e: Enemy, dt: float) -> void:
	var q = queen
	e.flash = maxf(0.0, e.flash - dt)
	e.corrode_t -= dt
	e.slow_t -= dt
	if e.spawn_t > 0:
		e.spawn_t -= dt
		return
	var slow = (0.6 if e.slow_t > 0 else 1.0) * (Cfg.v("floor2_speed") if floor_n >= 2 else 1.0) * (1.1 if floor_n == 3 else 1.0)
	var pr = prey_for(e)
	var dx: float = pr.x - e.x
	var dy: float = pr.y - e.y
	var dq = maxf(0.001, hyp(dx, dy))
	var aq = atan2(dy, dx)
	var dQ = hyp(q.x - e.x, q.y - e.y)
	e.cd -= dt
	e.shake = false
	var vx = 0.0
	var vy = 0.0
	match e.kind:
		"termite":
			if e.st == "walk":
				var a = aq + sin(t * 2.3 + e.seed) * 0.7
				vx = cos(a) * Cfg.v("termite_speed") * slow
				vy = sin(a) * Cfg.v("termite_speed") * slow
				if dq < 110 and e.cd <= 0:
					e.st = "wind"
					e.t = 0.45
					e.ca = aq
			elif e.st == "wind":
				e.t -= dt
				e.dir = e.ca
				e.shake = true
				if e.t <= 0:
					e.st = "charge"
					e.t = 0.55
			else:
				e.t -= dt
				vx = cos(e.ca) * Cfg.v("termite_charge") * slow
				vy = sin(e.ca) * Cfg.v("termite_charge") * slow
				if e.t <= 0:
					e.st = "walk"
					e.cd = 1.6 + rnd() * 0.8
		"nasute":
			var want = -1 if dq < 75 else (1 if dq > 115 else 0)
			var side = 1.0 if sin(t * 0.9 + e.seed) > 0 else -1.0
			var a = aq + side * PI / 2 if want == 0 else (aq if want > 0 else aq + PI)
			vx = cos(a) * 30 * slow
			vy = sin(a) * 30 * slow
			e.aim = e.cd < 0.4
			if e.cd <= 0:
				for da in ([-0.28, 0.0, 0.28] if floor_n >= 2 else [0.0]):
					fire_shot(e.x, e.y, aq + da, Cfg.v("glue_speed"), "glue")
				sfx.emit("glue")
				e.cd = Cfg.v("nasute_fire") * (0.8 + rnd() * 0.4)
		"beetle":
			if e.st == "walk":
				vx = cos(aq) * 18 * slow
				vy = sin(aq) * 18 * slow
				if e.cd <= 0:
					e.st = "rear"
					e.t = 0.55
			else:
				e.t -= dt
				e.shake = true
				if e.t <= 0:
					waves.append({"x": e.x, "y": e.y, "r": 4.0, "max": 56.0, "hit": false})
					sfx.emit("slam")
					shake = maxf(shake, 0.12)
					e.st = "walk"
					e.cd = Cfg.v("beetle_slam") * (0.85 + rnd() * 0.3)
		"spider":
			if e.st != "hop":
				e.t -= dt
				if e.t <= 0:
					var a = rnd() * TAU
					var rr = 22 + rnd() * 40
					e.hx = clampf(pr.x + cos(a) * rr, 10, 262)
					e.hy = clampf(pr.y + sin(a) * rr, 10, 134)
					e.st = "hop"
					e.t = 0.8
			else:
				e.t -= dt
				var hx = e.hx - e.x
				var hy = e.hy - e.y
				var hd = hyp(hx, hy)
				if hd < 4 or e.t <= 0:
					e.st = "pause"
					e.t = 0.45 + rnd() * 0.4
					e.hops += 1
					if e.hops % 2 == 0:
						webs.append({"x": e.x, "y": e.y, "r": 11.0, "life": Cfg.v("web_life")})
				else:
					vx = hx / hd * Cfg.v("spider_hop") * slow
					vy = hy / hd * Cfg.v("spider_hop") * slow
		"wasp":
			if e.st == "walk":
				var want = 1.0 if dq > 55 else -0.4
				var a = aq + (1.0 if e.seed > 3 else -1.0) * 1.3
				vx = (cos(aq) * want * 50 + cos(a) * 40) * slow
				vy = (sin(aq) * want * 50 + sin(a) * 40) * slow
				if e.cd <= 0 and dq < 120:
					e.st = "wind"
					e.t = 0.4
					e.ca = aq
			elif e.st == "wind":
				e.t -= dt
				e.shake = true
				e.dir = e.ca
				if e.t <= 0:
					e.st = "charge"
					e.t = 0.45
			else:
				e.t -= dt
				vx = cos(e.ca) * 185 * slow
				vy = sin(e.ca) * 185 * slow
				if e.t <= 0:
					e.st = "walk"
					e.cd = 1.4 + rnd()
		"gnat":
			var a = aq + sin(t * 6 + e.seed * 3) * 1.2
			vx = cos(a) * 55 * slow
			vy = sin(a) * 55 * slow
		"worm":
			e.t -= dt
			if e.under:
				vx = cos(aq) * 40 * slow
				vy = sin(aq) * 40 * slow
				if e.t <= 0:
					e.under = false
					e.t = 1.6
					e.fired = false
					puff(e.x, e.y, "dust")
			else:
				if not e.fired and e.t < 1.1:
					e.fired = true
					for k in 4:
						fire_shot(e.x, e.y, k * PI / 2 + (PI / 4 if floor_n == 3 else 0.0), Cfg.v("glue_speed"), "glue")
					sfx.emit("glue")
				if e.t <= 0:
					e.under = true
					e.t = 2 + rnd()
					puff(e.x, e.y, "dust")
		"roller":
			if e.st == "walk":
				e.st = "roll"
				e.t = 2.5
				e.ca = aq
			if e.st == "roll":
				e.t -= dt
				e.armor = true
				var rs = 115 * slow
				if move_circle(e, cos(e.ca) * rs * dt, 0, e.r):
					e.ca = PI - e.ca
				if move_circle(e, 0, sin(e.ca) * rs * dt, e.r):
					e.ca = -e.ca
				e.dir += dt * 12
				if e.t <= 0:
					e.st = "rest"
					e.t = 1.2
					e.armor = false
			else:
				e.t -= dt
				e.dir = aq
				if e.t <= 0:
					e.st = "walk"
	if vx != 0.0 or vy != 0.0:
		var hit = false
		if e.fly:
			e.x = clampf(e.x + vx * dt, 6, 266)
			e.y = clampf(e.y + vy * dt, 6, 138)
		else:
			hit = move_circle(e, vx * dt, vy * dt, e.r)
		e.dir = aq if e.kind == "nasute" else atan2(vy, vx)
		e.walk += hyp(vx, vy) * dt / 5
		if hit and e.st == "charge":
			e.st = "walk"
			e.cd = 1.4 + rnd() * 0.6
			puff(e.x, e.y, "dust")
		if hit and e.st == "hop":
			e.t = 0
	elif e.kind == "nasute" or e.kind == "beetle":
		e.dir = aq
	if not e.under and dQ < e.r + q.r - 1:
		hurt_queen(int(Cfg.v("enemy_contact")))
	if not e.under:
		ant_contact(e.x, e.y, e.r)


func update_centi(b: Enemy, dt: float) -> void:
	var q = queen
	b.flash = maxf(0.0, b.flash - dt)
	b.corrode_t -= dt
	b.slow_t -= dt
	if b.spawn_t > 0:
		b.spawn_t -= dt
		return
	b.phase = 2 if b.hp < b.max_hp * 0.5 else 1
	var aq = atan2(q.y - b.y, q.x - b.x)
	var sp = 55.0
	if b.st == "roam":
		b.t += dt
		if b.t > 2.4 or hyp(b.wx - b.x, b.wy - b.y) < 16:
			b.wx = 24 + rnd() * 224
			b.wy = 20 + rnd() * 104
			b.t = 0
		b.dir += clampf(ang_diff(b.dir, atan2(b.wy - b.y, b.wx - b.x)), -2.6 * dt, 2.6 * dt)
		sp = 72.0 if b.phase == 2 else 55.0
		b.cd -= dt
		if b.cd <= 0:
			b.st = "wind"
			b.t = 0.55
	elif b.st == "wind":
		b.t -= dt
		b.dir += clampf(ang_diff(b.dir, aq), -6 * dt, 6 * dt)
		sp = 14
		if b.t <= 0:
			b.st = "lunge"
			b.t = 0.85
			b.dir = aq
	else:
		b.t -= dt
		sp = 140
		if b.t <= 0:
			b.st = "roam"
			b.t = 0
			b.cd = 2.8 if b.phase == 2 else 4.0
	sp *= 0.7 if b.slow_t > 0 else 1.0
	var nx = b.x + cos(b.dir) * sp * dt
	var ny = b.y + sin(b.dir) * sp * dt
	if nx < 8 or nx > 264:
		b.dir = PI - b.dir
		nx = clampf(nx, 8, 264)
	if ny < 8 or ny > 136:
		b.dir = -b.dir
		ny = clampf(ny, 8, 136)
	b.x = nx
	b.y = ny
	b.walk += sp * dt / 5
	var px = b.x
	var py = b.y
	for s in b.segs:
		var dx: float = px - s.x
		var dy: float = py - s.y
		var d = maxf(0.001, hyp(dx, dy))
		if d > 9:
			s.x = px - dx / d * 9
			s.y = py - dy / d * 9
		s.dir = atan2(dy, dx)
		px = s.x
		py = s.y
	if b.phase == 2:
		b.ring_cd -= dt
		if b.ring_cd <= 0:
			b.ring_cd = 3.2
			for i in 8:
				fire_shot(b.x, b.y, i * PI / 4 + b.dir, 60, "venom")
			sfx.emit("glue")
	if hyp(q.x - b.x, q.y - b.y) < b.r + q.r:
		hurt_queen(1)
	for s in b.segs:
		if hyp(q.x - s.x, q.y - s.y) < 5 + q.r:
			hurt_queen(1)
	ant_contact(b.x, b.y, b.r)
	for s in b.segs:
		ant_contact(s.x, s.y, 5)


func update_tqueen(b: Enemy, dt: float) -> void:
	var q = queen
	b.flash = maxf(0.0, b.flash - dt)
	b.corrode_t -= dt
	b.slow_t -= dt
	if b.spawn_t > 0:
		b.spawn_t -= dt
		return
	b.t += dt
	b.walk += dt * 2
	b.phase = 3 if b.hp < b.max_hp * 0.25 else (2 if b.hp < b.max_hp * 0.6 else 1)
	if b.phase < 3:
		var tx = 136 + sin(b.t * 0.45) * 72
		b.x += clampf(tx - b.x, -30 * dt, 30 * dt)
		b.y += clampf(34 - b.y, -20 * dt, 20 * dt)
	else:
		var a = atan2(q.y - b.y, q.x - b.x)
		b.x = clampf(b.x + cos(a) * 14 * dt, 24, 248)
		b.y = clampf(b.y + sin(a) * 14 * dt, 24, 110)
	var aq = atan2(q.y - b.y, q.x - b.x)
	b.cd_fan -= dt
	if b.cd_fan <= 0:
		for i in range(-2, 3):
			fire_shot(b.x, b.y + 10, aq + i * 0.24, Cfg.v("glue_speed"), "glue")
		b.cd_fan = 1.6 if b.phase == 3 else 2.4
		sfx.emit("glue")
	b.cd_spawn -= dt
	if b.cd_spawn <= 0:
		b.cd_spawn = 7
		if enemies.filter(func(e): return not e.boss and not e.dead).size() < 4:
			spawn_enemy("termite", clampf(b.x - 26, 12, 260), b.y + 22).spawn_t = 0.6
			if b.phase >= 2:
				spawn_enemy("nasute", clampf(b.x + 26, 12, 260), b.y + 22).spawn_t = 0.6
	if b.phase >= 2:
		b.cd_spiral -= dt
		if b.cd_spiral <= 0 and b.spiral_t <= 0:
			b.spiral_t = 3
			b.cd_spiral = 9
	if b.spiral_t > 0:
		b.spiral_t -= dt
		b.spiral_acc += dt
		while b.spiral_acc >= 0.14:
			b.spiral_acc -= 0.14
			b.spiral_a += 0.45
			fire_shot(b.x, b.y, b.spiral_a, 55, "glue")
			fire_shot(b.x, b.y, b.spiral_a + PI, 55, "glue")
	if hyp(q.x - b.x, q.y - b.y) < b.r + q.r:
		hurt_queen(1)
	ant_contact(b.x, b.y, b.r)


func update_boss(b: Enemy, dt: float) -> void:
	var q = queen
	b.flash = maxf(0.0, b.flash - dt)
	b.corrode_t -= dt
	b.slow_t -= dt
	b.shake = false
	if b.spawn_t > 0:
		b.spawn_t -= dt
		return
	b.phase = 2 if b.hp < b.max_hp * 0.5 else 1
	var aq = atan2(q.y - b.y, q.x - b.x)
	var dq = hyp(q.x - b.x, q.y - b.y)
	var slow = 0.7 if b.slow_t > 0 else 1.0
	b.t -= dt
	b.cd -= dt
	b.cd2 -= dt
	b.cd3 -= dt
	if b.kind == "rhino":
		if b.st == "aim":
			b.dir += clampf(ang_diff(b.dir, aq), -3 * dt, 3 * dt)
			b.shake = b.cd < 0.5
			if b.cd <= 0:
				b.st = "charge"
		elif b.st == "charge":
			var sp = (250.0 if b.phase == 2 else 210.0) * slow
			b.walk += sp * dt / 5
			if move_circle(b, cos(b.dir) * sp * dt, sin(b.dir) * sp * dt, b.r):
				b.st = "stun"
				b.t = 1
				shake = 0.3
				sfx.emit("slam")
				waves.append({"x": b.x, "y": b.y, "r": 4.0, "max": 70.0, "hit": false})
				if b.phase == 2:
					for k in 8:
						fire_shot(b.x, b.y, k * PI / 4, 70, "glue")
		elif b.t <= 0:
			b.st = "aim"
			b.cd = 0.8 if b.phase == 2 else 1.2
	elif b.kind == "mantis":
		var want = 1.0 if dq > 80 else (-1.0 if dq < 50 else 0.0)
		var sp = (60.0 if b.phase == 2 else 45.0) * slow
		if b.st != "leap":
			move_circle(b, cos(aq) * want * sp * dt, sin(aq) * want * sp * dt, b.r)
			b.dir = aq
			b.walk += absf(want) * sp * dt / 5
		if b.cd <= 0:
			b.cd = 1.6 if b.phase == 2 else 2.2
			for k in range(-3, 4):
				fire_shot(b.x, b.y, aq + k * 0.18, 85, "venom")
			sfx.emit("glue")
		if b.cd3 <= 0 and b.st != "leap":
			b.st = "leap"
			b.t = 0.5
			b.lx = clampf(q.x + (rnd() - 0.5) * 120, 20, 252)
			b.ly = clampf(q.y + (rnd() - 0.5) * 80, 20, 124)
			b.cd3 = 5
		if b.st == "leap":
			b.x += (b.lx - b.x) * minf(1.0, dt * 8)
			b.y += (b.ly - b.y) * minf(1.0, dt * 8)
			if b.t <= 0:
				b.st = "walk"
				waves.append({"x": b.x, "y": b.y, "r": 4.0, "max": 50.0, "hit": false})
				sfx.emit("slam")
	else:
		var hx = 136 + sin(t * 0.7) * 90
		var hy = 34 + sin(t * 1.3) * 14
		if b.st == "dive":
			b.x = clampf(b.x + cos(b.ca) * 200 * dt, 14, 258)
			b.y = clampf(b.y + sin(b.ca) * 200 * dt, 14, 130)
			b.dir = b.ca
			if b.t <= 0:
				b.st = "hover"
		else:
			b.x += (hx - b.x) * minf(1.0, dt * 1.5)
			b.y += (hy - b.y) * minf(1.0, dt * 1.5)
			b.dir = aq
			if b.cd3 <= 0:
				b.st = "dive"
				b.ca = aq
				b.t = 0.6
				b.cd3 = 6
		b.walk += dt * 6
		if b.cd <= 0:
			b.cd = 1.0 if b.phase == 2 else 1.4
			for k in [-0.15, 0.0, 0.15]:
				fire_shot(b.x, b.y, aq + k, 95, "venom")
			sfx.emit("glue")
		if b.cd2 <= 0:
			b.cd2 = 8
			if enemies.filter(func(e): return not e.boss and not e.dead).size() < 4:
				for k in 2:
					spawn_enemy("wasp", clampf(b.x + (20 if k else -20), 10, 262), b.y + 10).spawn_t = 0.5
		if b.phase == 2:
			b.cdr -= dt
			if b.cdr <= 0:
				b.cdr = 4
				for k in 10:
					fire_shot(b.x, b.y, k * PI / 5 + t, 60, "venom")
	if dq < b.r + q.r:
		hurt_queen(1)
	ant_contact(b.x, b.y, b.r)


func separate() -> void:
	for i in enemies.size():
		for j in range(i + 1, enemies.size()):
			var a: Enemy = enemies[i]
			var b: Enemy = enemies[j]
			if a.boss or b.boss:
				continue
			var dx = b.x - a.x
			var dy = b.y - a.y
			var d = hyp(dx, dy)
			var mm = a.r + b.r
			if d > 0.01 and d < mm:
				var p = (mm - d) / 2
				move_circle(a, -dx / d * p, -dy / d * p, a.r)
				move_circle(b, dx / d * p, dy / d * p, b.r)


func update_shots(dt: float) -> void:
	var m = mods
	var tgt = valid_target()
	for i in range(shots.size() - 1, -1, -1):
		var s: Dictionary = shots[i]
		s.life -= dt
		if m.homing and tgt != null:
			var want = atan2(tgt.y - s.y, tgt.x - s.x)
			var cur = atan2(s.vy, s.vx)
			var spd = hyp(s.vx, s.vy)
			var a = cur + clampf(ang_diff(cur, want), -4 * dt, 4 * dt)
			s.vx = cos(a) * spd
			s.vy = sin(a) * spd
		var nx: float = s.x + s.vx * dt
		var ny: float = s.y + s.vy * dt
		var dead: bool = s.life <= 0
		if not dead and wall != null and not wall.done and hyp(nx - wall.x, ny - wall.y) < 10:
			wall_hit(s.dmg)
			dead = true
		if not dead and solid_at(room, nx, s.y):
			if s.bounce > 0:
				s.vx = -s.vx
				s.bounce -= 1
				nx = s.x
			else:
				dead = true
		if not dead and solid_at(room, s.x, ny):
			if s.bounce > 0:
				s.vy = -s.vy
				s.bounce -= 1
				ny = s.y
			else:
				dead = true
		if not dead:
			s.x = nx
			s.y = ny
			for h in hittables():
				if h[0] in s.hit or hyp(h[1] - s.x, h[2] - s.y) > h[3] + 2:
					continue
				var e: Enemy = h[0]
				s.hit.append(e)
				hurt_enemy(e, s.dmg, "acid")
				if m.corrode:
					e.corrode_t = 3
				if m.sticky:
					e.slow_t = 2
				if m.heavy and not e.boss and not e.dead:
					var sl = maxf(0.001, hyp(s.vx, s.vy))
					move_circle(e, s.vx / sl * 5, s.vy / sl * 5, e.r)
				if m.explosive:
					for o in hittables():
						if o[0] != e and hyp(o[1] - s.x, o[2] - s.y) < 16 + o[3]:
							hurt_enemy(o[0], s.dmg * 0.5, "blast")
					puff(s.x, s.y, "boom", 0.45)
					flashes.append({"x": s.x, "y": s.y, "r": 26.0, "t": 0.0, "max": 0.2})
				s.pierce -= 1
				if s.pierce <= 0:
					dead = true
					break
		if dead:
			puff(s.x, s.y, "acid")
			if m.puddle:
				puddles.append({"x": s.x, "y": s.y, "r": 8.0, "life": 2.0})
			shots.remove_at(i)


func update_eshots(dt: float) -> void:
	var q = queen
	for i in range(eshots.size() - 1, -1, -1):
		var s: Dictionary = eshots[i]
		s.life -= dt
		s.x += s.vx * dt
		s.y += s.vy * dt
		var dead: bool = s.life <= 0 or solid_at(room, s.x, s.y)
		if not dead and mods.guard:
			for w in workers:
				if not w.atk and w.regrow <= 0 and hyp(w.x - s.x, w.y - s.y) < 6:
					dead = true
					w.bite = 0.15
					puff(s.x, s.y, "heal")
					break
		if not dead:
			for w in workers:
				if not w.dead and w.regrow <= 0 and w.inv <= 0 and hyp(w.x - s.x, w.y - s.y) < s.r + 2:
					hurt_worker(w, 1)
					dead = true
					break
		if not dead and hyp(q.x - s.x, q.y - s.y) < s.r + q.r - 1:
			hurt_queen(int(Cfg.v("enemy_contact")))
			dead = q.inv > 0 or q.dash_t <= 0
		if dead:
			if s.life > 0:
				puff(s.x, s.y, "dust")
			eshots.remove_at(i)
	for i in range(waves.size() - 1, -1, -1):
		var w: Dictionary = waves[i]
		w.r += 95 * dt
		var dq = hyp(q.x - w.x, q.y - w.y)
		if not w.hit and absf(dq - w.r) < 4:
			w.hit = true
			hurt_queen(int(Cfg.v("enemy_contact")))
		for k in workers:
			if not k.dead and k.regrow <= 0 and absf(hyp(k.x - w.x, k.y - w.y) - w.r) < 3:
				hurt_worker(k, 1)
		if w.r > w.max:
			waves.remove_at(i)


func update_floor_fx(dt: float) -> void:
	for i in range(silk.size() - 1, -1, -1):
		var k: Dictionary = silk[i]
		k.life -= dt
		for h in hittables():
			if hyp(h[1] - k.x, h[2] - k.y) < k.r + h[3]:
				h[0].slow_t = maxf(h[0].slow_t, 0.3)
				hurt_enemy(h[0], Cfg.v("silk_dps") * mods.dmg_mul * dt, "silk")
		if k.life <= 0:
			silk.remove_at(i)
	for i in range(webs.size() - 1, -1, -1):
		webs[i].life -= dt
		if webs[i].life <= 0:
			webs.remove_at(i)
	for i in range(puddles.size() - 1, -1, -1):
		var p: Dictionary = puddles[i]
		p.life -= dt
		for h in hittables():
			if hyp(h[1] - p.x, h[2] - p.y) < p.r + h[3]:
				hurt_enemy(h[0], 1.5 * mods.dmg_mul * dt, "puddle")
		if p.life <= 0:
			puddles.remove_at(i)


func update_pickups(dt: float) -> void:
	var q = queen
	for i in range(room.pickups.size() - 1, -1, -1):
		var p: Dictionary = room.pickups[i]
		p.t += dt
		if p.t < 0.45:
			p.x = clampf(p.x + p.vx * dt, 4, 268)
			p.y = clampf(p.y + p.vy * dt, 4, 140)
			p.vx *= 0.9
			p.vy *= 0.9
			continue
		if p.kind == "heart" and q.hp >= q.max_hp:
			continue
		var dx: float = q.x - p.x
		var dy: float = q.y - p.y
		var d = maxf(0.001, hyp(dx, dy))
		var v = minf(260.0 if mods.magnet else 170.0, 60 + (p.t - 0.45) * 260)
		p.x += dx / d * v * dt
		p.y += dy / d * v * dt
		if d < 7:
			room.pickups.remove_at(i)
			sfx.emit("pickup")
			event.emit("pickup:" + p.kind)
			match p.kind:
				"food":
					food += 1
				"bigfood":
					food += 3
				"heart":
					q.hp = mini(q.max_hp, q.hp + 2)
					puff(q.x, q.y, "heal")
				"egg":
					hatching.append({"x": q.x, "y": q.y, "t": 0.0, "twins": mods.jelly})
				"key":
					keys += 1


func update_pedestals() -> void:
	var q = queen
	for c in room.chests:
		if c.open or hyp(q.x - c.x, q.y - c.y) > 10:
			continue
		if keys <= 0:
			hint_t.key = 1.2
			continue
		keys -= 1
		c.open = true
		sfx.emit("buy")
		event.emit("chest")
		var item = take_item() if rnd() < 0.2 else null
		if item != null:
			room.pedestals.append({"kind": "item", "item": item, "x": c.x, "y": maxf(14, c.y - 18), "sold": false, "what": "item", "price": 0, "denied": -9.0})
			continue
		for i in 2 + int(rnd() * 3):
			drop_pickup(["food", "bigfood", "heart", "key"][int(rnd() * 4)], c.x, c.y)
	for i in range(room.pedestals.size() - 1, -1, -1):
		var p: Dictionary = room.pedestals[i]
		if hyp(q.x - p.x, q.y - p.y) > 9:
			continue
		if p.kind == "item":
			room.pedestals.remove_at(i)
			grant_item(p.item)
			continue
		if p.sold:
			continue
		if p.what == "heart" and q.hp >= q.max_hp:
			hint_t.heart = 1.2
			continue
		if food < p.price:
			if t - p.denied > 1.5:
				p.denied = t
				sfx.emit("denied")
				hint_t.poor = 1.6
			continue
		food -= p.price
		p.sold = true
		sfx.emit("buy")
		event.emit("buy:" + p.what)
		match p.what:
			"item":
				grant_item(p.item)
			"egg":
				hatching.append({"x": q.x, "y": q.y, "t": 0.0, "twins": mods.jelly})
			"key":
				keys += 1
			_:
				q.hp = mini(q.max_hp, q.hp + 2)
				puff(q.x, q.y, "heal")
		unlock("honeypot")


func update_hatching(dt: float) -> void:
	for i in range(hatching.size() - 1, -1, -1):
		var h: Dictionary = hatching[i]
		h.t += dt
		if h.t < Cfg.v("hatch_time"):
			continue
		hatching.remove_at(i)
		add_worker(pick_worker_kind(), h.x, h.y)
		if h.twins:
			add_worker(pick_worker_kind(), h.x + 4, h.y)
		puff(h.x, h.y, "hatch")
		sfx.emit("hatch")
		event.emit("hatch")


func check_clear(dt: float) -> void:
	if room.cleared or dying > 0 or not enemies.is_empty() or room.type == "boss":
		return
	if room.type == "challenge" and chal != null and chal.wave < 2:
		chal.wait += dt
		if chal.wait > 0.9:
			chal.wave += 1
			chal.wait = 0.0
			spawn_budget(chal_budget(chal.wave))
			banner("Vague %d / 3" % (chal.wave + 1), "", Art.COL.purple)
		return
	clear_room(room)


## The hint line under the room, or "" when none applies.
func hint_text() -> String:
	if not hint_flags.has("targeted") and not enemies.is_empty() and room.type != "boss":
		return "Maintiens le clic : l'essaim attaque près de ta souris" if C().get("swarm", false) else "Maintiens le clic : tu vises l'ennemi près de ta souris"
	if hint_t.dash > 0:
		return "Espace : dash pour esquiver"
	if hint_t.key > 0:
		return "Il faut une clé pour ouvrir ce coffre"
	if hint_t.full > 0:
		return "Ton essaim est au complet"
	if hint_t.poor > 0:
		return "Pas assez de nourriture"
	if hint_t.heart > 0:
		return "Tu es déjà en pleine forme"
	if C().get("swarm", false) and not hint_flags.has("laid") and food >= lay_cost() and workers.size() < worker_cap():
		return "E : pondre un oeuf (%d nourriture)" % lay_cost()
	if wall != null and not wall.done and hyp(queen.x - wall.x, queen.y - wall.y) < 60:
		return "Ce mur sonne creux... vise-le"
	return ""
