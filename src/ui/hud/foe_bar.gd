extends "res://src/ui/hud/piece.gd"
## Bottom centre: the life of the boss, a groove in the bark. The pale trail shows what the last
## blows took; each phase to come is a drop of resin that goes out when it starts.

const WIDE := 520.0
const TALL := 20.0
const RISE := 0.5             # seconds to fill when it appears
const HOLD := 0.45            # seconds before the trail follows
const FALL := 0.7             # seconds on screen once the boss is dead

var _foe = null
var _shown_t := 0.0
var _trail := 1.0
var _hold := 0.0
var _hp := 1.0
var _down := 0.0
var _phase := 1
var _phase_t := 0.0


func begin(new_run) -> void:
	super(new_run)
	_foe = null
	_down = 0.0


func _stir(dt: float) -> bool:
	if run.boss != null and run.boss != _foe:
		_foe = run.boss
		_shown_t = 0.0
		_trail = 1.0
		_hp = 1.0
		_down = 0.0
		_phase = 1
	if _foe == null:
		return false
	if run.boss == null:
		_down += dt
		if _down > FALL or _foe.hp > 0.0:
			_foe = null
			return true
	_shown_t += dt
	var now := clampf(_foe.hp / _foe.max_hp, 0.0, 1.0)
	if now < _hp:
		_hold = HOLD
	_hp = now
	_hold = maxf(0.0, _hold - dt)
	if _hold <= 0.0:
		_trail = maxf(_hp, _trail - dt * 0.6)
	if _foe.phase != _phase:
		_phase = _foe.phase
		_phase_t = 0.5
	_phase_t = maxf(0.0, _phase_t - dt)
	return true


func _draw() -> void:
	if _foe == null:
		return
	var enter := Paint.ease_out(_shown_t / 0.25)
	var out := clampf(_down / FALL, 0.0, 1.0)
	modulate.a = enter * (1.0 - out * out)
	var wide := minf(WIDE, safe.size.x * 0.5)
	var at := Vector2(size.x * 0.5 - wide * 0.5, safe.end.y - TALL - 12.0 + (1.0 - enter) * 30.0)
	Paint.text(self, _foe.name, at + Vector2(2.0, -11.0), Paint.M, Pal.UI, 0.0, true)
	Paint.plate(self, Rect2(at - Vector2(8, 5), Vector2(wide + 16.0, TALL + 10.0)), 51)
	var fill := Paint.ease_out(_shown_t / RISE)
	_groove(at, wide, 1.0, Paint.SIDE)
	_groove(at, wide, _trail * fill, Pal.CREAM)
	_groove(at, wide, _hp * fill, Color("#ff9a7a") if _foe.flash > 0.0 else Pal.HEART)
	if _hp * fill > 0.02:
		draw_rect(Rect2(at + Vector2(4, 3), Vector2(maxf(0.0, wide * _hp * fill - 8.0), 3.0)), Color(1, 1, 1, 0.28))
	_marks(at, wide)


func _groove(at: Vector2, wide: float, k: float, col: Color) -> void:
	var x := wide * k
	if x < 3.0:
		return
	var slope := minf(6.0, x * 0.5)
	Paint.shape(self, Transform2D(0.0, at) * PackedVector2Array([Vector2(3, 0), Vector2(x, 0), Vector2(x - slope, TALL), Vector2(0, TALL), Vector2(0, 3)]), col)


func _marks(at: Vector2, wide: float) -> void:
	var limits: Array = _foe.phases() if _foe.has_method("phases") else []
	for i in limits.size():
		var x: float = at.x + wide * limits[i]
		draw_line(Vector2(x, at.y - 1.0), Vector2(x - 5.0, at.y + TALL + 1.0), Paint.LINE, 3.0)
		var knob := Vector2(x - 5.0, at.y + TALL + 5.0)
		if _phase < i + 2:
			Paint.resin(self, knob, 6.0, Pal.AMBER)
		else:
			Paint.socket(self, knob, 5.0)
			if _phase == i + 2 and _phase_t > 0.0:
				Paint.resin(self, knob, 6.0, Pal.FLAME_HOT, 1.0 + (0.5 - _phase_t) * 2.0)
