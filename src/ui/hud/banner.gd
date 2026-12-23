extends "res://src/ui/hud/piece.gd"
## Top centre: the messages of the run, one at a time, on a plate hanging from two threads of silk.
## It drops, swings and settles, then the threads pull it back up. The name of a new floor has no
## plate: it is written large.

const TALL := 82.0
const DROP := 0.32
const LIFT := 0.16
const TONES := {"gold": Pal.GOLD, "red": Color("#ff6a58"), "teal": Pal.TEAL, "purple": Color("#d08aff")}
const LETTER := 0.022         # seconds between two letters of a floor's name

var _now: Dictionary = {}     # the message on screen, a copy that outlives the run's
var _source = null
var _t := 0.0
var _out := -1.0


func begin(new_run) -> void:
	super(new_run)
	_now = {}
	_source = null
	_out = -1.0


func _stir(dt: float) -> bool:
	var first = run.banners[0] if not run.banners.is_empty() else null
	var same: bool = first != null and is_same(first, _source)
	if not same and not _now.is_empty() and _out < 0.0:
		_out = 0.0
	if _out >= 0.0:
		_out += dt
		if _out >= LIFT:
			_now = {}
			_out = -1.0
			_source = null
	if _now.is_empty() and first != null:
		_source = first
		_now = _read(first)
		_t = 0.0
		return true
	_t += dt
	return not _now.is_empty() or _out >= 0.0


## Finds the picture that goes with a message, and whether it names a floor.
func _read(b: Dictionary) -> Dictionary:
	var tone: String = b.tone
	var out := {"title": b.title, "sub": b.sub, "tone": Pal.RARITY[int(tone.substr(1))] if tone.length() == 2 else TONES.get(tone, Pal.UI), "icon": "", "floor": false}
	for n: int in Content.FLOOR_NAME:
		if Content.FLOOR_NAME[n] == b.title:
			out.floor = true
	if tone.length() == 2 or b.title == Content.SAY.unlock[0]:
		for id: String in Content.ITEMS:
			var it: Dictionary = Content.ITEMS[id]
			if it.name == b.title or b.sub == Content.SAY.unlock[1] % it.name:
				out.icon = id
				if it.has("active") and it.name == b.title:
					out.sub = Paint.effect(it)
	return out


func _draw() -> void:
	if _now.is_empty():
		return
	if _now.floor:
		_floor_name()
	else:
		_hanging()


# ---- A plate on threads -------------------------------------------------------------------
func _hanging() -> void:
	var most := minf(560.0, size.x * 0.48)
	var pic: bool = _now.icon != ""
	var pad := 28.0
	var gap := 66.0 if pic else 0.0
	var lines := Paint.break_lines(_now.sub, Paint.S, most - pad * 2.0 - gap) if _now.sub != "" else PackedStringArray()
	var inner := Paint.width(_now.title, Paint.L)
	for l in lines:
		inner = maxf(inner, Paint.width(l, Paint.S))
	var wide := roundf(inner + pad * 2.0 + gap)
	var tall := TALL + (lines.size() - 1) * Paint.lead(Paint.S) if not lines.is_empty() else 62.0
	var rest := safe.position.y + 4.0
	var up := -tall - 20.0
	var y := lerpf(up, rest, Paint.land(_t / DROP))
	if _out >= 0.0:
		y = lerpf(rest, up, pow(_out / LIFT, 2.0))
	var swing := 0.045 * exp(-_t * 4.5) * sin(_t * 15.0) if _out < 0.0 else 0.0
	var pivot := Vector2(size.x * 0.5, -140.0)
	draw_set_transform_matrix(Transform2D(swing, pivot) * Transform2D(0.0, Vector2(-wide * 0.5, y - pivot.y)))
	for x: float in [30.0, wide - 30.0]:
		draw_line(Vector2(x, 10.0), Vector2(x, -y - 40.0), Color(Pal.SILK, 0.75), 2.0)
	Paint.plate(self, Rect2(0, 0, wide, tall), int(wide), _now.tone)
	for x: float in [30.0, wide - 30.0]:
		Paint.resin(self, Vector2(x, 4.0), 5.0, _now.tone)
	var middle := pad + gap + inner * 0.5
	if pic:
		Paint.icon(self, icons.icon(_now.icon), Vector2(pad + 22.0, tall * 0.5), 64.0)
	Paint.text(self, _now.title, Vector2(middle, 42.0), Paint.L, _now.tone, 0.5)
	for i in lines.size():
		Paint.text(self, lines[i], Vector2(middle, 67.0 + i * Paint.lead(Paint.S)), Paint.S, Pal.UI, 0.5)
	draw_set_transform_matrix(Transform2D.IDENTITY)


# ---- A new floor --------------------------------------------------------------------------
func _floor_name() -> void:
	var parts: PackedStringArray = _now.title.split(" - ", true, 1)
	var gone := clampf(_out / LIFT, 0.0, 1.0)
	var a := clampf(_t / 0.15, 0.0, 1.0) * (1.0 - gone)
	var y := safe.position.y + 86.0 - gone * 16.0
	var middle := size.x * 0.5
	Paint.text(self, parts[0], Vector2(middle, y - 57.0), Paint.M, Color(Pal.GOLD, a), 0.5, true)
	var name_ := Paint.fr(parts[-1])
	var x := middle - Paint.width(name_, Paint.XL) * 0.5
	for outlined: bool in [true, false]:       # every outline first, or each letter eats its neighbour
		for i in name_.length():
			var k := Paint.land((_t - i * LETTER) / 0.18)
			var on := clampf((_t - i * LETTER) / 0.08, 0.0, 1.0) * (1.0 - gone)
			var from := Paint.width(name_.substr(0, i), Paint.XL)
			Paint.text(self, name_[i], Vector2(x + from, y + (1.0 - k) * 26.0), Paint.XL, Color(Pal.UI, on), 0.0, outlined)
	Paint.text(self, _now.sub, Vector2(middle, y + 28.0), Paint.S, Color(Pal.UI, a * clampf((_t - 0.3) / 0.2, 0.0, 1.0)), 0.5, true)
