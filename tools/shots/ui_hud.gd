extends "res://tools/shots/ui_base.gd"
## The HUD over the reference room, in one state: --state=calm hurt swarm offer shop poor active
## boss boss2 item floor transform unlock hint full touch. A real run, put by hand in the state wanted.

const Run := preload("res://src/sim/run.gd")
const Hud := preload("res://src/ui/hud.gd")
const Touch := preload("res://src/ui/touch.gd")
const LOOT := ["split", "gland", "concentrated", "wings", "carapace", "bounce", "sticky", "heavy", "orbit", "firefly", "spores", "sucre", "homing", "ambre", "trefle", "double", "pollen", "ecorce"]

var run: Run
var hud: Hud
var touch: Touch
var state := ""


func fill() -> void:
	state = arg("state", "calm")
	run = Run.new("reine" if state in ["swarm", "touch", "poor"] else "cracheuse", int(arg("seed", "7")), {}, Callable())
	for id: String in run.Content.ITEMS:
		run.pool.append(id)
	hud = Hud.new()
	touch = Touch.new()
	for c: Control in [hud, touch]:
		c.size = layer.size
		layer.add_child(c)
	hud.setup(icons)
	touch.setup(icons)
	touch.watch(run)
	run.cue.connect(hud.cue)
	run.step(1.0 / 60.0)
	run.banners.clear()
	run.food = 23
	run.keys = 1
	for r in run.rooms:
		if r.depth <= 2:
			r.visited = r.depth <= 1
			r.seen = true
	_set_state()
	hud.begin(run)
	for f in 30:
		hud.update(run, 1.0 / 60.0)
	_act()


func _items(n: int) -> void:
	run.items.assign(LOOT.slice(0, n))


func _room(type: String) -> void:
	for r in run.rooms:
		if r.type == type:
			run.Rooms.enter(run, r, "")
			run.banners.clear()


func _pedestal(item: String, price := 0, what := "item") -> void:
	run.room.pedestals.append({"id": 9999, "kind": "shop" if price > 0 else "item", "what": what, "item": item, "price": price, "pos": run.queen.pos + Vector2(8, 0), "sold": false, "denied": -9.0})


func _set_state() -> void:
	_items(5)
	match state:
		"hurt":
			run.queen.hp = 4
		"swarm":
			run.active = {"id": "call", "charge": 3, "max": 3}
		"active":
			run.active = {"id": "bomb", "charge": 1, "max": 2}
			run.queen.dash_cd = 0.4
			_items(3)
		"boss", "boss2":
			for r in run.rooms:
				if r.type == "boss":
					r.boss_kind = "tqueen"
			_items(9)
			_room("boss")
		"full":
			_items(18)
			run.queen.max_hp = 18
			run.queen.hp = 13
			run.active = {"id": "honeyrain", "charge": 3, "max": 3}
			for r in run.rooms:
				r.visited = true
				r.revealed = true
		"touch":
			run.active = {"id": "shield", "charge": 1, "max": 2}
			run.queen.dash_cd = 0.5
			_items(9)


func _act() -> void:
	match state:
		"hurt":
			run.queen.hp = 1
			run.say(&"hurt", run.queen.pos)
		"offer":
			_items(6)
			run.items.append("spores")
			_pedestal("explosive")
		"shop":
			_pedestal("heart", 4, "heart")
			run.queen.hp = 3
		"poor":
			_items(2)
			run.food = 9
			_pedestal("fireeggs", 15)
			run.say(&"denied", run.queen.pos)
		"boss":
			run.announce("Reine des termites", "Elle garde les galeries", "red")
		"boss2":
			run.boss.hp = run.boss.max_hp * 0.52
			run.boss.phase = 2
		"item":
			run.announce("Acide divisé", "Ton acide part en trois jets.", "r2")
			hud.cue(&"item", Vector2.ZERO, {"id": "bounce"})
		"active":
			run.announce("Bombe d'acide", "Objet actif : une explosion autour de toi, casse aussi les murs fissurés. (F ou clic droit)", "r2")
		"floor":
			run.announce(run.Content.FLOOR_NAME[2], run.Content.FLOOR_SUB[2], "gold")
		"transform":
			run.announce("Transformation : Venimeuse", "+40% de dégâts, acide violet", "purple")
		"unlock":
			run.announce("Objet débloqué", "Acide qui ronge (prochaines parties)", "teal")
		"hint":
			run.Hints.show(run, &"dash")
		"touch":
			for e: Array in [[0, Vector2(230, 470)], [1, Vector2(layer.size.x * 0.66, 260)]]:
				touch._touch(e[0], e[1])
			touch._drag(0, Vector2(275, 440))
			Touch._used = true


func frame(_i: int, _t: float) -> void:
	if hud == null or hud._pieces.is_empty():
		return
	hud.update(run, 1.0 / 60.0)
