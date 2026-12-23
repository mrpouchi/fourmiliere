extends RefCounted
## Everything that flies, one kind to a row, crossing a real room: our acid (plain, big, amber,
## venom), our fire, then enemy glue and venom. Argument: --floor=1..3. Use with --frames=70.
const Stage := preload("res://tools/shots/fx_stage.gd")
const ROWS := [
	["", false, false, false], ["", true, false, false], ["", false, true, false],
	["", false, false, true], ["fire", false, false, false], ["glue"], ["venom"],
]
var s: Stage
var _next := 100


func build(root: Node3D, st) -> void:
	var o := Stage.options({"floor": "1"})
	s = Stage.new(root, int(o.floor))
	s.run.queen.pos = Vector2(22, 72)
	Stage.look(st, Vector2(8.5, 4.5), 648.0)


func frame(i: int, _t: float) -> void:
	if i % 11 == 1:
		for k in ROWS.size():
			_throw(ROWS[k], Vector2(40, 18 + k * 18))
	for list: Array in [s.run.shots, s.run.eshots]:
		for f: Dictionary in list:
			f.pos += f.vel * Stage.STEP
			f.life -= Stage.STEP
	s.run.shots = s.run.shots.filter(func(f: Dictionary) -> bool: return f.life > 0.0)
	s.run.eshots = s.run.eshots.filter(func(f: Dictionary) -> bool: return f.life > 0.0)
	s.frame(false)


func _throw(row: Array, at: Vector2) -> void:
	_next += 1
	if row.size() == 1:
		s.run.eshots.append({"id": _next, "pos": at, "vel": Vector2(95, 0), "kind": row[0], "life": 2.2})
		s.fx.cue(&"glue", at, {"dir": 0.0, "kind": row[0]})
		return
	s.run.shots.append({
		"id": _next, "pos": at, "vel": Vector2(200 if row[0] == "" else 120, 0), "kind": row[0], "big": row[1],
		"amber": row[2], "venom": row[3], "life": 1.0 if row[0] == "" else 0.5,
	})
	s.fx.cue(&"spit", at, {"dir": 0.0, "kind": row[0], "big": row[1]})
