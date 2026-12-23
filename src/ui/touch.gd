extends Control
## Playing with two thumbs. Left half: a stick that appears under the thumb. Right half: hold to
## aim. Buttons for the dash, the item used by hand, the egg and the pause. Nothing shows before
## the first touch, and a key pressed on a keyboard hides it again.

## The pause button was pressed.
signal pause_asked

const Paint := preload("res://src/ui/paint.gd")
const Pal := preload("res://src/kit/pal.gd")

const CORNER := 64.0          # room kept for the pause button in the top right corner
const REACH := 62.0           # travel of the stick
const DEAD := 0.16            # shorter pushes are ignored
const DASH_R := 52.0
const SMALL_R := 41.0
const PAUSE_R := 25.0
const SLACK := 10.0           # a button answers a little outside of its edge
const PRESS := 0.14

static var _used := false

## True once the screen has been touched.
var active: bool:
	get:
		return _used

var _icons
var _run
var _stick := -1              # finger on the stick
var _origin := Vector2.ZERO
var _push := Vector2.ZERO
var _aim := -1                # finger that aims
var _aim_at := Vector2.ZERO
var _clicked := false
var _asked := {}              # one-shot presses since the last read
var _pressed := {}            # button -> seconds left of its press


## True when the game is played on a touch screen: the HUD then leaves room for the thumbs.
static func in_use() -> bool:
	return _used or OS.has_feature("mobile")


## Remembers whether the last thing the player used was the screen or a keyboard. The pages call it
## too, so that they stop speaking of keys as soon as a finger lands.
static func notice(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		_used = true
	elif ev is InputEventKey and ev.pressed:
		_used = false


## [param icons] gives the pictures (src/view/icons.gd).
func setup(icons) -> void:
	_icons = icons
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visibility_changed.connect(_let_go)


## Tells which buttons the ant of [param run] needs and how ready they are.
func watch(run) -> void:
	_run = run


## Writes what the thumbs ask into a RunInput. Fingers that do nothing change nothing, so a
## keyboard still works beside them.
func read(input) -> void:
	if _stick >= 0:
		input.move = _push
	if _aim >= 0:
		input.aim = true
	input.clicked = input.clicked or _clicked
	for what: String in _asked:
		input.set(what, true)
	_clicked = false
	_asked.clear()


## Where the aiming finger is, on the screen.
func aim_point() -> Vector2:
	return _aim_at


func _let_go() -> void:
	_stick = -1
	_aim = -1
	_push = Vector2.ZERO
	_clicked = false
	_asked.clear()


func _process(dt: float) -> void:
	if not _used or not visible:
		return
	for b: String in _pressed.keys():
		_pressed[b] -= dt
		if _pressed[b] <= 0.0:
			_pressed.erase(b)
	queue_redraw()


# ---- Fingers ------------------------------------------------------------------------------
func _unhandled_input(ev: InputEvent) -> void:
	var was := _used
	notice(ev)
	if was and not _used:
		_let_go()
		queue_redraw()
	if not is_visible_in_tree():
		return
	if ev is InputEventScreenTouch:
		if ev.pressed:
			_touch(ev.index, ev.position)
		else:
			_lift(ev.index)
		get_viewport().set_input_as_handled()
	elif ev is InputEventScreenDrag:
		_drag(ev.index, ev.position)


func _touch(finger: int, at: Vector2) -> void:
	for b: Array in _buttons():
		if at.distance_to(b[1]) <= b[2] + SLACK:
			_pressed[b[0]] = PRESS
			if b[0] == "pause":
				pause_asked.emit()
			else:
				_asked[b[0]] = true
			return
	if at.x < size.x * 0.5:
		if _stick < 0:
			_stick = finger
			_origin = at
			_push = Vector2.ZERO
	elif _aim < 0:
		_aim = finger
		_aim_at = at
		_clicked = true


func _lift(finger: int) -> void:
	if finger == _stick:
		_stick = -1
		_push = Vector2.ZERO
	elif finger == _aim:
		_aim = -1


## Past the end of its travel, the stick follows the thumb: turning back answers at once.
func _drag(finger: int, at: Vector2) -> void:
	if finger == _aim:
		_aim_at = at
	if finger != _stick:
		return
	var off := at - _origin
	if off.length() > REACH:
		_origin = at - off.limit_length(REACH)
		off = at - _origin
	var k := off.length() / REACH
	_push = off.normalized() * clampf((k - DEAD) / (1.0 - DEAD), 0.0, 1.0)


## The buttons on screen: [name, centre, radius]. The names are those of RunInput.
func _buttons() -> Array:
	var area := Paint.safe(self)
	var corner := area.end
	var out := [
		["dash", corner - Vector2(DASH_R + 4.0, DASH_R + 8.0), DASH_R],
		["pause", Vector2(area.end.x - PAUSE_R, area.position.y + PAUSE_R), PAUSE_R],
	]
	if _run == null or _run.active != null:
		out.append(["active", corner - Vector2(DASH_R * 2.0 + SMALL_R + 26.0, SMALL_R + 4.0), SMALL_R])
	if _run == null or _run.gifted("swarm"):
		out.append(["lay", corner - Vector2(SMALL_R + 12.0, DASH_R * 2.0 + SMALL_R + 30.0), SMALL_R])
	return out


# ---- Drawing ------------------------------------------------------------------------------
func _draw() -> void:
	if not _used:
		return
	if _stick >= 0:
		_draw_stick()
	if _aim >= 0:
		_draw_aim()
	for b: Array in _buttons():
		var sink: float = 1.0 - 0.1 * (_pressed.get(b[0], 0.0) / PRESS)
		draw_set_transform(b[1], 0.0, Vector2.ONE * sink)
		match b[0]:
			"dash":
				_draw_dash(b[2])
			"active":
				_draw_active(b[2])
			"lay":
				_draw_lay(b[2])
			"pause":
				Paint.disc(self, b[2], 5, Paint.RIM_DIM)
				Paint.glyph(self, &"pause", Vector2.ZERO, 24, Pal.UI)
	draw_set_transform(Vector2.ZERO)


func _draw_stick() -> void:
	draw_set_transform(_origin)
	Paint.ring(self, REACH + 14.0, 4.0, Color(Pal.BONE, 0.5))
	draw_set_transform(_origin + _push * REACH)
	Paint.disc(self, 30.0, 11, Paint.RIM)
	Paint.resin(self, Vector2.ZERO, 9.0)
	draw_set_transform(Vector2.ZERO)


func _draw_aim() -> void:
	draw_set_transform(_aim_at)
	Paint.ring(self, 58.0, 4.0, Color(Pal.ACID, 0.75))
	draw_set_transform(Vector2.ZERO)


func _draw_dash(r: float) -> void:
	var left := clampf(_run.queen.dash_cd / maxf(0.01, _run.queen.dash_max), 0.0, 1.0) if _run != null else 0.0
	Paint.disc(self, r, 3, Pal.GOLD if left <= 0.0 else Paint.RIM_DIM)
	Paint.wing_gauge(self, Vector2.ZERO, 30.0, 1.0 - left)


func _draw_active(r: float) -> void:
	var a = _run.active if _run != null else null
	var full: bool = a == null or a.charge >= a.max
	Paint.disc(self, r, 8, Pal.GOLD if full else Paint.RIM_DIM)
	if a == null:
		return
	Paint.icon(self, _icons.icon(a.id), Vector2.ZERO, 58.0, Color.WHITE if full else Color(0.5, 0.45, 0.5))
	for i: int in a.max:
		var p := Vector2.from_angle(PI * 1.5 + (i - (a.max - 1) * 0.5) * 0.42) * (r + 1.0)
		Paint.socket(self, p, 6.0)
		if i < a.charge:
			Paint.resin(self, p, 6.0, Pal.GOLD if full else Pal.AMBER)


func _draw_lay(r: float) -> void:
	var can: bool = _run == null or (_run.food >= _run.lay_cost() and _run.workers.size() + _run.hatching.size() < _run.worker_cap())
	Paint.disc(self, r, 9, Paint.RIM if can else Paint.RIM_DIM)
	Paint.icon(self, _icons.icon("egg"), Vector2(0, -3), 50.0, Color.WHITE if can else Color(0.5, 0.45, 0.5))
	if _run != null:
		Paint.text(self, str(_run.lay_cost()), Vector2(r * 0.7, r * 0.8), Paint.S, Pal.UI if can else Paint.NO, 0.5, true)
