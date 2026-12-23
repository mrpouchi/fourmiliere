extends "res://src/ui/hud/piece.gd"
## Bottom left: what the queen can do. The item used by hand with its charge, laying an egg, and
## the dash, a wing that fills with resin. On a touch screen the buttons take over (touch.gd).

const SLOT := 64.0
const SMALL := 48.0
const WING := 25.0            # height of the dash wing
const FLASH := 0.3
const LEARNT := 4             # dashes after which its key is no longer shown

var _ready_t := 0.0           # flash of the wing when the dash is back
var _full_t := 0.0            # flash of the slot when the item is charged
var _shake := 0.0
var _was := {"dash": true, "full": true}
var _dashes := 0


func begin(new_run) -> void:
	super(new_run)
	_ready_t = 0.0
	_full_t = 0.0
	_shake = 0.0
	_was = {"dash": true, "full": true}
	_dashes = 0


func cue(what: StringName, _data: Dictionary) -> void:
	if what == &"dash":
		_dashes += 1
	elif what == &"denied" and run.active != null and run.active.charge < run.active.max and run.near_offer() == null:
		_shake = FLASH


func _mark() -> Array:
	var a = run.active
	return [a.id if a != null else "", a.charge if a != null else 0, run.lay_cost(), _can_lay(), _dash_left(), Touch.in_use(), _dashes < LEARNT]


func _can_lay() -> bool:
	return run.food >= run.lay_cost() and run.workers.size() + run.hatching.size() < run.worker_cap()


func _dash_left() -> float:
	return clampf(run.queen.dash_cd / maxf(0.01, run.queen.dash_max), 0.0, 1.0)


func _stir(dt: float) -> bool:
	_ready_t = maxf(0.0, _ready_t - dt)
	_full_t = maxf(0.0, _full_t - dt)
	_shake = maxf(0.0, _shake - dt)
	var now := {"dash": _dash_left() <= 0.0, "full": run.active != null and run.active.charge >= run.active.max}
	if now.dash and not _was.dash:
		_ready_t = FLASH
	if now.full and not _was.full:
		_full_t = FLASH
	_was = now
	return _ready_t > 0.0 or _full_t > 0.0 or _shake > 0.0


func _draw() -> void:
	if Touch.in_use():
		return
	var floor_y := safe.end.y - 4.0
	var x := safe.position.x
	if run.active != null:
		_active(Vector2(x + sin(_shake * 60.0) * 4.0 * _shake / FLASH, floor_y - SLOT))
		x += SLOT + 28.0
	if run.gifted("swarm"):
		_lay(Vector2(x, floor_y - SMALL))
		x += SMALL + 20.0
	_dash(Vector2(x + 34.0, floor_y - 22.0))


func _active(at: Vector2) -> void:
	var a = run.active
	var full: bool = a.charge >= a.max
	Paint.plate(self, Rect2(at, Vector2(SLOT, SLOT)), 21, Pal.GOLD if full else Paint.RIM_DIM)
	Paint.icon(self, icons.icon(a.id), at + Vector2.ONE * SLOT * 0.5, 54.0 * (1.0 + 0.3 * _full_t / FLASH), Color.WHITE if full else Color(0.5, 0.45, 0.5))
	var step := minf(17.0, (SLOT - 8.0) / a.max)
	for i: int in a.max:
		var p := at + Vector2(SLOT + 9.0, SLOT * 0.5 + (a.max - 1) * step * 0.5 - i * step)
		Paint.socket(self, p, 5.5)
		if i < a.charge:
			Paint.resin(self, p, 5.5, Pal.GOLD if full else Pal.AMBER)
	Paint.key(self, "F", at + Vector2(-4.0, 6.0), Paint.S, not full)


func _lay(at: Vector2) -> void:
	var can := _can_lay()
	Paint.plate(self, Rect2(at, Vector2(SMALL, SMALL)), 34, Paint.RIM if can else Paint.RIM_DIM)
	Paint.icon(self, icons.icon("egg"), at + Vector2(SMALL * 0.5, SMALL * 0.5 - 3.0), 38.0, Color.WHITE if can else Color(0.5, 0.45, 0.5))
	Paint.text(self, str(run.lay_cost()), at + Vector2(SMALL + 2.0, SMALL + 1.0), Paint.S, Pal.UI if can else Paint.NO, 1.0, true)
	Paint.key(self, "E", at + Vector2(-4.0, 5.0), Paint.S, not can)


func _dash(at: Vector2) -> void:
	draw_set_transform(at, 0.0, Vector2.ONE * (1.0 + 0.2 * _ready_t / FLASH))
	Paint.wing_gauge(self, Vector2.ZERO, WING, 1.0 - _dash_left())
	draw_set_transform(Vector2.ZERO)
	if _dashes < LEARNT:
		Paint.key(self, "Espace", at + Vector2(-34.0, -31.0))
