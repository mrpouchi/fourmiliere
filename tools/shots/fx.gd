extends RefCounted
## One effect over time, at the size the player sees it. Arguments:
##   --fx=name (a scene below)  --floor=1..3  --near=1 (2 = twice closer)  --room (the whole room)
## Use with --size=288x216 --frames=12 --every=3 --count=16; the effect starts at frame 10.
const Stage := preload("res://tools/shots/fx_stage.gd")
const Pal := preload("res://src/kit/pal.gd")
var s: Stage
var o: Dictionary
var at := Vector2(136, 72)
var play := false


func build(root: Node3D, st) -> void:
	o = Stage.options({"fx": "boom", "floor": "1", "near": "1", "size": "288x216"})
	s = Stage.new(root, int(o.floor))
	s.run.queen.pos = at + Vector2(-26, 0)
	Stage.look(st, at / 16.0, 648.0 if o.has("room") else float(o.size.split("x")[1]), float(o.near))
	s.fx.update(s.run, 0.0, 1.0)


func cue(name: StringName, data := {}) -> void:
	s.fx.cue(name, at, data)


func frame(i: int, _t: float) -> void:
	if i == 1:
		prepare()
	if i == 10:
		start()
	during(i)
	s.frame(play)


func foe(kind: String, off := Vector2.ZERO) -> Object:
	var e: Object = s.spawn(kind, at + off)
	return e


func prepare() -> void:
	var q: Object = s.run.queen
	match o.fx:
		"heal", "gold", "item", "transform_venin", "transform_vol", "transform_colonie", "shield", "rage", "hurt", "orbit", "dash", "honeyrain", "death":
			q.pos = at
		"termite", "wasp", "beetle", "mantis", "centi", "rhino", "wqueen":
			var e: Object = foe(o.fx, Vector2(-70, -14) if o.fx != "mantis" else Vector2(-50, -20))
			q.pos = at + Vector2(40, 10)
			if o.fx in ["termite", "wasp"]:
				e.cd = 0.0
			if o.fx == "rhino" or o.fx == "centi":
				e.state_d = 0.6
			if o.fx == "beetle":
				e.cd = 0.1
				e.pos = at + Vector2(-14, 0)
			if o.fx == "mantis":
				e._leap_cd = 0.5
				e._fan_cd = 9.0
			if o.fx == "wqueen":
				e._dive_cd = 0.6
				e._spit_cd = 9.0
			play = true
		"target":
			foe("termite", Vector2(10, 0))
		"hit", "kill":
			foe(o.get("kind", "termite"))


func start() -> void:
	var r: Object = s.run
	match o.fx:
		"boom": cue(&"boom", {"radius": float(o.get("r", "26"))})
		"hit": cue(&"hit", {"kind": r.enemies[0].kind})
		"kill":
			var e: Object = r.enemies[0]
			s.say(&"kill", e.pos, {"kind": e.kind, "boss": false, "champ": o.has("champ"), "enemy": e})
			r.enemies.clear()
		"transform_venin", "transform_vol", "transform_colonie": cue(&"transform", {"family": o.fx.substr(10)})
		"item": cue(&"item", {"rarity": int(o.get("r", "2")), "id": "x"})
		"spit":
			cue(&"spit", {"dir": 0.0, "kind": "", "big": false})
		"acid": cue(&"acid", {"kind": "", "big": o.has("big")})
		"glue": cue(&"glue", {"dir": 0.0, "kind": "glue"})
		"dash": cue(&"dash", {"dir": 0.0})
		"secret": s.fx.cue(&"secret", at, {"dir": "n"})
		"slam", "wave": r.waves.append({"id": 3, "pos": at, "r": 4.0, "max": 56.0, "hit": false}); cue(&"slam")
		"shield": r.shield_t = 1.5; cue(&"shield")
		"rage": r.rage_t = 5.0; cue(&"rage")
		"orbit": r.mods.orbit = true
		"egg": r.hatching.append({"id": 5, "pos": at, "t": 0.0, "dur": 1.2, "twins": o.has("twins"), "kind": ""})
		"web": r.webs.append({"id": 4, "pos": at, "r": 11.0, "life": 2.2}); cue(&"web")
		"silk": r.silk.append({"id": 4, "pos": at, "r": 12.0, "life": 2.2, "dur": 2.2}); cue(&"lay")
		"puddle":
			r.puddles.append({"id": 4, "pos": at, "r": 8.0, "life": 2.0, "dur": 2.0})
			r.puddles.append({"id": 9, "pos": at + Vector2(20, 6), "r": 8.0, "life": 1.6, "dur": 2.0})
		"target": r.target = r.enemies[0]
		"challenge": cue(&"wave")
		"boss": cue(&"boss", {"kind": "centi"})
		"boss_down": cue(&"boss_down", {"kind": o.get("kind", "rhino")})
		"termite", "wasp", "beetle", "mantis", "centi", "rhino", "wqueen": pass
		_: cue(StringName(o.fx), {"ok": true, "kind": "", "radius": 26.0})


func during(i: int) -> void:
	if play or i < 10:
		return
	var r: Object = s.run
	if o.fx == "dash" and i < 20:
		r.queen.dash_t = 0.1
		r.queen.pos += Vector2(5.0, 0)
	elif o.fx == "dash":
		r.queen.dash_t = 0.0
	if r.shield_t > 0.0:
		r.shield_t -= Stage.STEP
		if r.shield_t <= 0.0:
			cue(&"shield_end")
	for w in r.waves:
		w.r += 95.0 * Stage.STEP
	r.waves = r.waves.filter(func(w: Dictionary) -> bool: return w.r < w.max)
	for list: Array in [r.webs, r.silk, r.puddles]:
		for w: Dictionary in list:
			w.life = maxf(0.001, w.life - Stage.STEP)
	for e: Dictionary in r.hatching:
		e.t += Stage.STEP
		if e.t >= e.dur:
			cue(&"hatch")
	r.hatching = r.hatching.filter(func(e: Dictionary) -> bool: return e.t < e.dur)
