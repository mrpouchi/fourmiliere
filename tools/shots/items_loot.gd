extends RefCounted
## The loot of a real room at game scale: --room=treasure|shop|curse|boss|normal, --floor=1..3.
## --act=take|sell|chest|pop|arrive|poor plays an event at frame 20; --zoom=1.. moves the camera in.
## --food=N fills the purse (prices light up when she can pay), --item=id forces the first offer.
const Mats := preload("res://src/kit/mats.gd")
const Pal := preload("res://src/kit/pal.gd")
const Sample := preload("res://tools/shots/sample.gd")
const LootView := preload("res://src/view/loot_view.gd")
const RoomView := preload("res://src/view/room_view.gd")
const Ant := preload("res://src/view/models/ant.gd")
const Run := preload("res://src/sim/run.gd")
const Loot := preload("res://src/sim/loot.gd")
const Collect := preload("res://src/sim/collect.gd")
const Content := preload("res://src/sim/content.gd")
const CHEST_AT := Vector2(168, 84)

var run
var loot: LootView
var room_view: RoomView
var ant: Node3D
var opt := {"room": "treasure", "floor": "1", "act": "", "zoom": "1", "item": "", "seed": "7", "food": "0", "x": "8.5", "z": "4.72"}
var _id := 90000


func build(root: Node3D, st) -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if opt.has(kv[0]):
			opt[kv[0]] = kv[1]
	var all := {}
	for id: String in Content.ITEMS:
		all[id] = true
	run = Run.new("cracheuse", int(opt.seed), all, func(_u = null) -> void: pass)
	var look: Dictionary = Pal.FLOORS[int(opt.floor)]
	for r in run.rooms:
		if r.type == opt.room:
			run.room = r
			break
	run.room.floor_n = int(opt.floor)
	run.room.cleared = true
	run.food = int(opt.food)
	run.queen.pos = Vector2(136, 112)
	if opt.item != "":
		run.room.pedestals[0].item = opt.item
	if opt.act == "show":  # a boss trophy, a shut chest, an open one and one of each pickup
		run.room.pedestals.clear()
		_offer(opt.item if opt.item != "" else "jelly", Vector2(136, 56))
		run.room.chests.append({"id": _next(), "pos": Vector2(72, 64), "open": false})
		run.room.chests.append({"id": _next(), "pos": Vector2(200, 64), "open": true})
		for i in 5:
			run.room.pickups.append({"id": _next(), "kind": ["food", "bigfood", "heart", "egg", "key"][i], "pos": Vector2(88 + i * 24, 92), "vel": Vector2.ZERO, "t": 2.0})
	if opt.act == "chest":
		run.room.chests.append({"id": _next(), "pos": CHEST_AT, "open": false})
	Mats.set_mood(int(opt.floor), look)
	Mats.set_fog(24.0, 38.0)
	room_view = RoomView.new()
	root.add_child(room_view)
	room_view.build(run.room, run)
	loot = LootView.new()
	root.add_child(loot)
	loot.build(run.room, run)
	ant = Ant.new()
	root.add_child(ant)
	ant.scale = Vector3.ONE * ant.size
	var z := float(opt.zoom)
	var at := Vector3(float(opt.x), 0, float(opt.z))
	st.look(at + Vector3(0, 15.6, 13.28) / z, at, 29.0)


func _next() -> int:
	_id += 1
	return _id


func _offer(item: String, at: Vector2) -> void:
	run.room.pedestals.append({"id": _next(), "kind": "item", "what": "item", "item": item, "price": 0, "pos": at, "sold": false, "denied": -INF})


func frame(i: int, t: float) -> void:
	if i == 20:
		_act()
	if opt.act in ["pop", "chest"]:
		run.queen.pos = Vector2(110, 110)
		run.queen.hp = 2
		Collect.tick_pickups(run, 1.0 / 60.0)  # the rules' own flight
	ant.position = Vector3(run.queen.pos.x / 16.0, 0, run.queen.pos.y / 16.0)
	ant.pose(Sample.pose({}), 1.0 / 60.0)
	room_view.update(run, 1.0 / 60.0)
	loot.update(run, 1.0 / 60.0)
	var lights: Array = [[ant.position + Vector3(0, 1.1, 0.2), 4.2, Color("#ffe2b0"), 0.55]]
	lights.append_array(loot.lights())
	lights.append_array(room_view.lights())
	Mats.set_lights(lights)


func _act() -> void:
	match opt.act:
		"take":
			run.room.pedestals.remove_at(0)
		"sell":
			run.room.pedestals[1].sold = true
		"poor":
			loot.cue(&"denied", run.room.pedestals[1].pos, {})
		"arrive":
			_offer("jelly", Vector2(136, 40))
			run.room.chests.append({"id": _next(), "pos": Vector2(80, 60), "open": false})
		"chest", "pop":
			for c: Dictionary in run.room.chests:
				c.open = true
			for kind: String in ["food", "bigfood", "heart", "key"]:
				Loot.drop(run, kind, CHEST_AT)
