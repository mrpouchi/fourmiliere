extends RefCounted
## Who gets hurt, by how much, and what a death sets off.

const World := preload("res://src/sim/world.gd")
const Loot := preload("res://src/sim/loot.gd")
const Clearing := preload("res://src/sim/clearing.gd")
const Hints := preload("res://src/sim/hints.gd")
const Room := World.Room
const Enemy := World.Enemy
const Worker := World.Worker
const Config := World.Config


# ---- Our side -----------------------------------------------------------------------------
## Takes [param n] half hearts from the queen, unless she is dashing or protected.
static func hurt_queen(w: World, n: int) -> void:
	var q := w.queen
	if q.inv > 0.0 or q.dash_t > 0.0 or w.shield_t > 0.0 or w.dying > 0.0 or w.won:
		return
	q.hp = maxi(0, q.hp - n)
	q.inv = Config.v(&"hurt_invuln") + w.mods.invul_bonus
	w.say(&"hurt", q.pos)
	if w.mods.rage:
		w.rage_t = Config.v(&"rage_time")
		w.say(&"rage", q.pos)
	Hints.show_once(w, &"dash")
	if q.hp == 0 and w.mods.mue and w.mue_floor != w.floor_n:
		w.mue_floor = w.floor_n
		q.hp = 1
		w.banner("mue", "teal")
	if q.hp == 0:
		w.dying = Config.v(&"time_dying")
		w.say(&"death", q.pos)


## Hurts one worker, unless a recent blow still protects her.
static func hurt_worker(w: World, ant: Worker, n: float) -> void:
	if ant.dead or ant.inv > 0.0 or ant.regrow > 0.0:
		return
	ant.hp -= n
	ant.inv = Config.v(&"worker_invuln")
	if ant.hp <= 0.0:
		ant.dead = true
		w.say(&"worker_died", ant.pos, {"kind": ant.kind})
	else:
		w.say(&"worker_hurt", ant.pos)


## Hurts every worker touching a body of radius [param rad] at [param at].
static func touch_workers(w: World, at: Vector2, rad: float) -> void:
	var reach := rad + Config.v(&"worker_contact")
	for ant in w.workers:
		if not ant.dead and ant.regrow <= 0.0 and ant.inv <= 0.0 and ant.pos.distance_to(at) < reach:
			hurt_worker(w, ant, 1.0)


# ---- Enemies ------------------------------------------------------------------------------
## What [param amount] of damage of the kind [param src] does to [param e]: acid slides off
## armour, and a corroded body takes more of everything.
static func dealt(e: Enemy, amount: float, src: StringName) -> float:
	if e.corrode_t > 0.0:
		return amount * Config.v(&"item_corrode_damage")
	if e.armor and src == &"acid":
		return amount * Config.v(&"beetle_armor")
	return amount


## Hurts [param e]. [param src] is acid, worker, dash, blast, orbit, silk or puddle.
static func hurt_enemy(w: World, e: Enemy, amount: float, src: StringName, at := e.pos) -> void:
	if e.dead:
		return
	e.hp -= dealt(e, amount, src)
	e.flash = Config.v(&"foe_flash")
	if w.mods.encircle and (src == &"worker" or src == &"dash"):
		e.slow_t = Config.v(&"item_encircle_time")
	if src == &"acid" or src == &"dash":
		w.say(&"hit", at, {"kind": e.kind})
	if e.hp <= 0.0:
		kill(w, e)


## Hurts everything within [param reach] of [param at], once for each part of a body it catches.
static func splash(w: World, at: Vector2, reach: float, amount: float, src: StringName, spared: Enemy = null) -> void:
	for e in w.enemies:
		if e == spared or not e.exposed():
			continue
		var n := e.parts_in(at, reach)
		if n > 0:
			hurt_enemy(w, e, amount * n, src)


## Kills [param e] and pays for it: score, crumbs, spores, and the end of the fight for a boss.
static func kill(w: World, e: Enemy) -> void:
	if e.dead:
		return
	e.dead = true
	w.stats.kills += 1
	w.score += Config.n(&"score_boss") if e.boss else Config.n(&"score_kill")
	w.say(&"kill", e.pos, {"kind": e.kind, "boss": e.boss, "champ": e.champ, "enemy": e})
	if not e.boss:
		if w.rnd() < Loot.crumb_chance(w):
			Loot.drop(w, "food", e.pos)
		if w.mods.spores:
			w.say(&"spores", e.pos)
			splash(w, e.pos, Config.v(&"item_spores_radius"), Config.v(&"item_spores_damage"), &"blast", e)
		Loot.drop_from_enemy(w, e.champ, e.pos)
	if w.stats.kills >= Config.n(&"unlock_corrode_kills"):
		w.unlock("corrode")
	if w.target == e:
		w.target = null
	if e.boss:
		Clearing.boss_down(w, e)


# ---- The cracked wall ---------------------------------------------------------------------
## Hits the cracked wall; when it gives way the passage to the secret room opens.
static func hit_wall(w: World, amount: float) -> void:
	if not w.wall_up():
		return
	w.wall.hp -= amount
	w.wall.hit_t = Config.v(&"secret_wall_flash")
	w.say(&"wall", w.wall.pos)
	if w.wall.hp <= 0.0:
		_open_secret(w)


static func _open_secret(w: World) -> void:
	var room := w.room
	var secret: Room = room.secret_room
	w.wall.done = true
	room.secret_open = true
	room.doors[room.secret_dir] = secret
	secret.hidden = false
	secret.seen = true
	if w.target == w.wall:
		w.target = null
	w.say(&"secret", w.wall.pos, {"dir": room.secret_dir})
	w.say(&"shake", w.wall.pos, {"power": Config.v(&"shake_secret")})
	w.unlock("antennae")
	w.banner("secret", "teal")
