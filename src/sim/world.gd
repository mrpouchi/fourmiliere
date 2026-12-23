extends RefCounted
## The state of one run, shared by every rule, and the few services all of them need: cues,
## messages, unlocks, ids, random draws, healing and aiming. The rules are in the modules beside
## this file, which receive the world as their first argument; src/sim/run.gd extends this one and
## says in which order they happen. Design: design/rebuild64.md, design/game-brief.md.

const Config := preload("res://src/sim/config.gd")
const Content := preload("res://src/sim/content.gd")
const Mods := preload("res://src/sim/mods.gd")
const RunInput := preload("res://src/sim/run_input.gd")
const Room := preload("res://src/sim/room.gd")
const Actor := preload("res://src/sim/actors/actor.gd")
const Queen := preload("res://src/sim/actors/queen.gd")
const Worker := preload("res://src/sim/actors/worker.gd")
const Familiar := preload("res://src/sim/actors/familiar.gd")
const Enemy := preload("res://src/sim/actors/enemy.gd")
const CrackedWall := preload("res://src/sim/actors/cracked_wall.gd")

## Every moment worth seeing or hearing. The list is in design/rebuild64.md, "Cues".
signal cue(name: StringName, at: Vector2, data: Dictionary)

var input := RunInput.new()
var rng := RandomNumberGenerator.new()
var t := 0.0
var seed_value := 1
var char_id := "cracheuse"
var traits: Dictionary                      # the ant's entry in Content.CHARS
var floor_n := 1
var score := 0
var food := 0
var keys := 0
var items: Array[String] = []
var transforms: Array[String] = []
var mods: Dictionary                        # what the items add up to, see mods.gd
var active: Variant = null                  # null or {id, charge, max}
var pool: Array[String] = []                # items this run can still offer

var queen := Queen.new()
var workers: Array[Worker] = []
var familiars: Array[Familiar] = []
var enemies: Array[Enemy] = []
var boss: Enemy = null
var wall: CrackedWall = null
var target: Enemy = null

var shots: Array[Dictionary] = []           # {id, pos, vel, dmg, life, kind, big, amber, venom, ...}
var eshots: Array[Dictionary] = []          # {id, pos, vel, kind, life}
var waves: Array[Dictionary] = []           # {id, pos, r, max, hit}
var webs: Array[Dictionary] = []            # {id, pos, r, life}
var puddles: Array[Dictionary] = []         # {id, pos, r, life, dur}
var silk: Array[Dictionary] = []            # {id, pos, r, life, dur}
var hatching: Array[Dictionary] = []        # {id, pos, t, dur, twins, kind}

var room: Room = null
var rooms: Array[Room] = []
var trans: Variant = null                   # null or {from, to, dir, t}
var fade: Variant = null                    # null or {t}
var challenge: Variant = null               # null or {wave, wait}
var dying := 0.0
var win_t := 0.0
var won := false
var over := false                           # the run has ended, won or lost
var banners: Array[Dictionary] = []         # {title, sub, tone, t, dur}
var stats := {"kills": 0, "rooms": 0, "max_workers": 0, "floor": 1}
var new_unlocks: Array[String] = []
var rage_t := 0.0
var shield_t := 0.0

var hint_left: Dictionary[StringName, float] = {}
var hint_done: Dictionary[StringName, bool] = {}
var volley := 0                             # spits so far, for the amber tear
var tempest_t := 0.0
var mue_floor := 0                          # floor on which the moult was last used
var trapdoor_armed := false                 # it takes the queen once she has stood clear of it
var helpless_t := 0.0                       # how long a swarm queen has had nothing to fight with

var _unlocked: Dictionary
var _on_save: Callable
var _last_id := 0


# ---- Small services -----------------------------------------------------------------------
## Tells the view and the sound that something happened at [param at].
func say(what: StringName, at: Vector2, data := {}) -> void:
	cue.emit(what, at, data)


## Queues the message [param key] of Content.SAY. [param title_arg] and [param sub_arg] fill its gaps.
func banner(key: String, tone: String, title_arg: Variant = null, sub_arg: Variant = null) -> void:
	var words: Array = Content.SAY[key]
	announce(words[0] if title_arg == null else words[0] % title_arg, words[1] if sub_arg == null else words[1] % sub_arg, tone)


## Queues a message. When others wait behind it, the first one leaves sooner.
func announce(title: String, sub: String, tone: String) -> void:
	banners.append({"title": title, "sub": sub, "tone": tone, "t": 0.0, "dur": Config.v(&"time_banner")})


## A new id, unique in the run.
func new_id() -> int:
	_last_id += 1
	return _last_id


## A random number from 0 to 1. Every draw of the rules comes from [member rng].
func rnd() -> float:
	return rng.randf()


## One of [param options], each an array [value, weight]; the last one when weights are all 0.
func pick(options: Array) -> Variant:
	var total := 0.0
	for o: Array in options:
		total += o[1]
	var r := rnd() * total
	for o: Array in options:
		r -= o[1]
		if r <= 0.0:
			return o[0]
	return options[-1][0]


## True when the ant has the gift [param what]: acid, swarm, weaver or harvest.
func gifted(what: String) -> bool:
	return traits.get(what, false)


## True when the player owns [param item], as a passive or as the active item.
func owns(item: String) -> bool:
	return item in items or (active != null and active.id == item)


## Gives back [param n] half hearts, if any is missing.
func heal(n: int) -> void:
	if queen.hp >= queen.max_hp:
		return
	queen.hp = mini(queen.max_hp, queen.hp + n)
	say(&"heal", queen.pos)


## Makes [param id] available for the next runs, once.
func unlock(id: String) -> void:
	if _unlocked.has(id):
		return
	_unlocked[id] = true
	new_unlocks.append(id)
	if _on_save.is_valid():
		_on_save.call()
	banner("unlock", "teal", null, Content.ITEMS[id].name)
	say(&"unlock", queen.pos, {"id": id})


## Works out again what the items add up to. Call it after any change to them.
func recompute() -> void:
	mods = Mods.compute(items, transforms)
	queen.dash_max = Config.v(&"dash_cooldown") * mods.dash_cd_mul


## Food needed to lay one egg.
func lay_cost() -> int:
	return Config.n(&"item_jelly_cost") if mods.jelly else Config.n(&"lay_cost")


## How many workers the colony can hold.
func worker_cap() -> int:
	return Config.n(&"worker_cap") + (Config.n(&"item_colonie_cap") if "colonie" in transforms else 0)


# ---- Who is where -------------------------------------------------------------------------
## What the player is aiming at, or null when it is gone.
func aimed() -> Enemy:
	if target == null or target.dead:
		return null
	return target


## True while the cracked wall of this room still stands.
func wall_up() -> bool:
	return wall != null and not wall.done


## The ant nearest to [param at]: the queen or one of her workers.
func nearest_ant(at: Vector2) -> Actor:
	var best: Actor = queen
	var near := at.distance_squared_to(queen.pos)
	for ant in workers:
		if ant.dead or ant.regrow > 0.0:
			continue
		var d := at.distance_squared_to(ant.pos)
		if d < near:
			near = d
			best = ant
	return best


## Enemies alive in the room, bosses not counted.
func minions() -> int:
	var n := 0
	for e in enemies:
		if not e.dead and not e.boss:
			n += 1
	return n
