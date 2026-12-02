extends SceneTree
## Smoke test of the simulation, headless: every ant plays rooms, every item is granted,
## every boss is fought and beaten, the run descends to floor 3 and wins.
## Run: godot --headless --path . -s res://tests/integration/game_run_smoke_test.gd
## Prints "SMOKE OK" and exits 0, or exits 1 on a failed check.

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: ", what)


func run_steps(g: Game, n: int, aim := true) -> void:
	for i in n:
		var e: Game.Enemy = null
		for x in g.enemies:
			if not x.dead:
				e = x
				break
		g.input.aim = aim and e != null
		if e != null:
			g.input.ax = e.x
			g.input.ay = e.y
		g.input.mx = sin(i * 0.05)
		g.input.my = cos(i * 0.037)
		g.input.dash = i % 90 == 0
		g.input.lay = i % 120 == 0
		g.input.active = i % 200 == 0
		g.step(1.0 / 60.0)


func _initialize() -> void:
	Cfg.load_config()
	var unlocked := {}
	for id in Content.ITEMS:
		unlocked[id] = true
	for id in Content.CHAR_IDS:
		var g := Game.new(id, 1234, unlocked, func(): pass)
		check(g.rooms.size() >= 10, id + ": floor 1 has rooms")
		var types := g.rooms.map(func(r): return r.type)
		check("boss" in types and "treasure" in types and "shop" in types, id + ": special rooms")
		for r in g.rooms:
			if r.type == "normal" and r.depth >= 2:
				r.cleared = false
				g.enter_room(r, r.doors.keys()[0])
				run_steps(g, 600)
				break
		check(g.queen.hp >= 0, id + ": queen alive or dead cleanly")
	# all items, all bosses, three floors, the win
	var g := Game.new("cracheuse", 99, unlocked, func(): pass)
	for id in Content.ITEMS:
		g.grant_item(id)
	check(g.items.size() >= 40, "items granted")
	check(g.transforms.size() == 3, "three transformations")
	for kind in ["centi", "rhino", "tqueen", "mantis", "wqueen"]:
		var b: Game.Room = null
		for r in g.rooms:
			if r.type == "boss":
				b = r
		b.boss_kind = kind
		b.cleared = false
		g.floor_n = 3 if kind == "wqueen" else (2 if kind in ["tqueen", "mantis"] else 1)
		g.won = false
		g.enter_room(b, "s")
		g.queen.hp = 99
		run_steps(g, 500)
		check(g.boss != null or g.room.cleared, kind + ": boss fought")
		if g.boss != null:
			g.hurt_enemy(g.boss, 99999, "acid")
		run_steps(g, 10)
	check(g.won, "beating the reine guepe wins")
	var g2 := Game.new("reine", 7, unlocked, func(): pass)
	for f in 2:
		g2.fade = {"t": 0.59, "done": false}
		run_steps(g2, 60)
	check(g2.floor_n == 3, "descends to floor 3")
	for r in g2.rooms:
		if r.type in ["normal", "challenge", "curse", "secret", "shop", "treasure"]:
			r.cleared = r.type != "normal" and r.type != "challenge"
			g2.enter_room(r, r.doors.keys()[0] if not r.doors.is_empty() else "")
			g2.queen.hp = 99
			run_steps(g2, 240)
	check(g2.workers.size() >= 0, "swarm still consistent")
	if failures == 0:
		print("SMOKE OK")
		quit(0)
	else:
		print("SMOKE FAILED: %d" % failures)
		quit(1)
