extends "res://src/ui/hud/piece.gd"
## Bottom right: the items of the run, newest in the corner, two rows of seven, then a count.
## On a touch screen they move to the left, away from the buttons.

const SIZE := 36.0
const PITCH := 35.0
const COLS := 7
const MOST := 14
const POP := 0.35

var _pop := 0.0


func begin(new_run) -> void:
	super(new_run)
	_pop = 0.0


func cue(what: StringName, data: Dictionary) -> void:
	if what == &"item" and data.id in run.items:
		_pop = POP


func _mark() -> Array:
	return [run.items.size(), Touch.in_use()]


func _stir(dt: float) -> bool:
	_pop = maxf(0.0, _pop - dt)
	return _pop > 0.0


func _draw() -> void:
	var n: int = run.items.size()
	var over := n > MOST
	var shown := MOST - 1 if over else n
	var side := 1.0 if Touch.in_use() else -1.0
	var corner := Vector2(safe.position.x + SIZE * 0.5 if side > 0.0 else safe.end.x - SIZE * 0.5, safe.end.y - SIZE * 0.5)
	for i in shown:
		var grow := 1.0
		if i == 0 and _pop > 0.0:
			grow = 1.0 + 0.9 * pow(_pop / POP, 2.0)
		Paint.icon(self, icons.icon(run.items[n - 1 - i]), corner + _cell(i, side), SIZE * grow)
	if over:
		var at := corner + _cell(MOST - 1, side)
		Paint.text(self, "+%d" % (n - shown), at + Vector2(0, Paint.drop(Paint.S)), Paint.S, Pal.UI, 0.5, true)


func _cell(i: int, side: float) -> Vector2:
	@warning_ignore("integer_division")
	return Vector2(i % COLS * PITCH * side, -(i / COLS) * PITCH)
