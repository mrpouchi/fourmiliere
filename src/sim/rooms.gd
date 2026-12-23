extends RefCounted
## The life of a room: coming in, waves, silence.

const World := preload("res://src/sim/world.gd")
const Encounters := preload("res://src/sim/encounters.gd")
const Clearing := preload("res://src/sim/clearing.gd")
const Room := World.Room
const Worker := World.Worker
const CrackedWall := World.CrackedWall
const Config := World.Config
const Content := World.Content


## Brings the queen and her swarm into [param room] by its side [param side] ("" when she falls or
## starts there), and wakes what waits for her.
static func enter(w: World, room: Room, side: String) -> void:
	_leave(w)
	w.room = room
	room.visited = true
	room.seen = true
	for next: Room in room.doors.values():
		next.seen = true
	if side != "":
		w.queen.pos = Room.ENTRY[side]
		w.say(&"step_dust", w.queen.pos)
	_gather(w)
	if room.secret_dir != "" and not room.secret_open:
		_raise_wall(w, room)
	w.say(&"room", Room.CENTRE, {"type": room.type})
	if not room.cleared:
		if side != "":
			w.say(&"door_close", Room.DOOR_AT[side])
		_wake(w, room)
	if not w.enemies.is_empty() and w.mods.cocoon:
		w.queen.inv = maxf(w.queen.inv, Config.v(&"item_cocon_time"))
	if room.type == "curse" and not room.paid:
		_curse(w, room)


## Forgets everything that belonged to the room being left.
static func _leave(w: World) -> void:
	for i in range(w.workers.size() - 1, -1, -1):
		if w.workers[i].temp:
			w.workers.remove_at(i)
	w.enemies.clear()
	for list: Array[Dictionary] in [w.shots, w.eshots, w.waves, w.webs, w.puddles, w.silk]:
		list.clear()
	w.boss = null
	w.challenge = null
	w.target = null
	w.wall = null


static func _gather(w: World) -> void:
	for ant in w.workers:
		ant.pos = w.queen.pos
	for pet in w.familiars:
		pet.pos = w.queen.pos
	for egg in w.hatching:
		egg.pos = w.queen.pos


static func _raise_wall(w: World, room: Room) -> void:
	var wall := CrackedWall.new()
	wall.id = w.new_id()
	wall.pos = Room.DOOR_AT[room.secret_dir]
	wall.r = Config.v(&"secret_wall_radius")
	wall.hp = Config.v(&"secret_wall_hp")
	wall.max_hp = wall.hp
	w.wall = wall


static func _wake(w: World, room: Room) -> void:
	match room.type:
		"boss":
			var kind := room.boss_kind
			Encounters.spawn_boss(w, kind)
			w.announce(Content.BOSSES[kind].name, Content.BOSSES[kind].sub, "red")
			w.say(&"boss", w.boss.pos, {"kind": kind})
		"challenge":
			w.challenge = {"wave": 0, "wait": 0.0}
			w.banner("challenge", "purple")
			_start_wave(w)
		_:
			if room.intro:
				for i in Config.n(&"spawn_intro_termites"):
					Encounters.spawn(w, "termite", Encounters.free_spot(w, Config.v(&"spawn_intro_distance")))
			else:
				Encounters.spend(w, Encounters.room_budget(w.floor_n, room.depth))


static func _start_wave(w: World) -> void:
	Encounters.spend(w, Encounters.wave_budget(w.floor_n, w.challenge.wave))
	w.say(&"wave", Room.CENTRE, {"n": w.challenge.wave + 1})


static func _curse(w: World, room: Room) -> void:
	room.paid = true
	w.queen.hp = maxi(1, w.queen.hp - Config.n(&"room_curse_cost"))
	w.say(&"hurt", w.queen.pos)
	w.banner("curse", "red")


## Ends the fight when nobody is left, or calls the next wave of a challenge.
static func check_clear(w: World, dt: float) -> void:
	if w.room.cleared or w.dying > 0.0 or not w.enemies.is_empty():
		return
	if w.challenge != null and w.challenge.wave < Config.n(&"challenge_waves") - 1:
		w.challenge.wait += dt
		if w.challenge.wait > Config.v(&"challenge_pause"):
			w.challenge.wave += 1
			w.challenge.wait = 0.0
			w.banner("wave", "purple", w.challenge.wave + 1)
			_start_wave(w)
		return
	Clearing.clear_room(w, w.room)
