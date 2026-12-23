extends Control
## Base of every full screen: places that can be chosen, one of them under the cursor, and the
## same behaviour for mouse, keys and touch. A page only draws and asks; screens.gd answers.

## Something was asked: a signal name of screens.gd, or a word that screens.gd understands.
signal asked(what: StringName, arg: Variant)
signal sound(name: StringName)

const Paint := preload("res://src/ui/paint.gd")
const Pal := preload("res://src/kit/pal.gd")
const Content := preload("res://src/sim/content.gd")
const Touch := preload("res://src/ui/touch.gd")

const WARM := 0.08            # seconds for a choice to light up
const ENTER := 0.2            # seconds for the page to settle

var icons
var save
var safe := Rect2()
var age := 0.0
var focus := ""
var spots: Array[Dictionary] = []   # {id, rect}: what can be chosen, set by _lay

var _heat := {}
var _sunk := {}


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_preset(PRESET_FULL_RECT)
	visible = false


## Shows the page with [param first] under the cursor.
func open(first: String) -> void:
	age = 0.0
	focus = first
	_heat = {first: 1.0}
	_sunk = {}
	modulate.a = 1.0
	visible = true
	_place()


func _process(dt: float) -> void:
	if not visible:
		return
	age += dt
	for s in spots:
		var goal := 1.0 if s.id == focus else 0.0
		_heat[s.id] = move_toward(_heat.get(s.id, 0.0), goal, dt / WARM)
	for id: String in _sunk.keys():
		_sunk[id] -= dt
		if _sunk[id] <= 0.0:
			_sunk.erase(id)
	_place()
	queue_redraw()


func _place() -> void:
	safe = Paint.safe(self)
	spots = _lay()


## Where the choices are now. Overridden.
func _lay() -> Array[Dictionary]:
	return []


## What a choice does. Overridden.
func _choose(_id: String) -> void:
	pass


## Escape. Overridden.
func _back() -> void:
	pass


# ---- Input --------------------------------------------------------------------------------
## Answers an event; true when it was for this page.
func handle(ev: InputEvent) -> bool:
	if ev is InputEventMouseMotion:
		var under := _at(ev.position)
		if under != "":
			_look(under)
		return true
	if ev is InputEventMouseButton or ev is InputEventScreenTouch:
		var left: bool = not ev is InputEventMouseButton or ev.button_index == MOUSE_BUTTON_LEFT
		if left and ev.pressed:
			var under := _at(ev.position)
			if under != "":
				_look(under)
				press(under)
		return true
	for dir: Array in [["ui_left", KEY_A, Vector2.LEFT], ["ui_right", KEY_D, Vector2.RIGHT], ["ui_up", KEY_W, Vector2.UP], ["ui_down", KEY_S, Vector2.DOWN]]:
		if ev.is_action_pressed(dir[0], true) or _is_key(ev, dir[1]):
			_move(dir[2])
			return true
	if ev.is_action_pressed("ui_accept"):
		press(focus)
		return true
	if ev.is_action_pressed("ui_cancel"):
		_back()
		return true
	return false


static func _is_key(ev: InputEvent, code: Key) -> bool:
	return ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == code


func _at(p: Vector2) -> String:
	for s in spots:
		if s.rect.has_point(p):
			return s.id
	return ""


## Puts the cursor on [param id].
func _look(id: String) -> void:
	if id == focus:
		return
	focus = id
	sound.emit(&"move")


## Chooses [param id].
func press(id: String) -> void:
	_sunk[id] = 0.12
	_choose(id)


## Moves the cursor to the nearest choice in a direction.
func _move(dir: Vector2) -> void:
	var from := rect_of(focus).get_center()
	var best := ""
	var near := INF
	for s in spots:
		var to: Vector2 = s.rect.get_center() - from
		var ahead := to.dot(dir)
		if s.id == focus or ahead < 6.0:
			continue
		var cost := ahead + absf(to.dot(dir.orthogonal())) * 2.4
		if cost < near:
			near = cost
			best = s.id
	if best != "":
		_look(best)


func rect_of(id: String) -> Rect2:
	for s in spots:
		if s.id == id:
			return s.rect
	return Rect2(size * 0.5, Vector2.ZERO)


# ---- Shared drawing -----------------------------------------------------------------------
## 0 to 1 as the page settles; [param order] delays what comes later in the reading.
func enter(order := 0.0) -> float:
	return Paint.ease_out((age - order * 0.02) / ENTER)


func heat(id: String) -> float:
	return _heat.get(id, 0.0)


## A big choice: a plate that lights up and rises under the cursor. [param key] is its key.
func plate_button(id: String, label: String, key := "") -> void:
	var r := rect_of(id)
	var h := heat(id)
	r.position.y += (4.0 if _sunk.has(id) else 0.0) - h * 2.0
	Paint.plate(self, r, id.length() * 7 + 3, Pal.GOLD if h > 0.5 else Paint.RIM, Paint.FACE_LIT if h > 0.5 else Paint.FACE)
	var middle := r.get_center()
	Paint.text(self, label, Vector2(middle.x, middle.y + Paint.drop(Paint.L if r.size.y > 60.0 else Paint.M)), Paint.L if r.size.y > 60.0 else Paint.M, Pal.UI, 0.5)
	if key != "" and not Touch.in_use():
		Paint.key(self, key, Vector2(r.end.x - Paint.key_width(key) + 8.0, r.position.y + 3.0))


## A small choice: words, and a drop of resin that comes beside them under the cursor.
func word_button(id: String, label: String, glyph := &"") -> void:
	var r := rect_of(id)
	var h := heat(id)
	var y := r.get_center().y
	var x := r.position.x + 24.0
	if h > 0.0:
		Paint.resin(self, Vector2(r.position.x + 10.0, y), 7.0, Pal.AMBER, h)
	Paint.text(self, label, Vector2(x, y + Paint.drop(Paint.M) + (2.0 if _sunk.has(id) else 0.0)), Paint.M, Pal.UI.lerp(Pal.GOLD, h), 0.0, true)
	if glyph != &"":
		Paint.glyph(self, glyph, Vector2(x + Paint.width(label, Paint.M) + 22.0, y), 24, Pal.GOLD if h > 0.5 else Pal.UI, true)


## The place taken by [method word_button].
static func word_size(label: String, glyph := false) -> Vector2:
	return Vector2(Paint.width(label, Paint.M) + 32.0 + (30.0 if glyph else 0.0), 48.0)


## Darkens the game behind the page.
func veil(strength: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(Pal.UI_BG, strength * clampf(age / 0.12, 0.0, 1.0)))
