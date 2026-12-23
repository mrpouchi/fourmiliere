extends "res://src/ui/screens/page.gd"
## Choosing an ant. She stands in the middle, drawn by the 3D scene: this page leaves her the
## window x 38..62 %, y 35..78 % and speaks around it.

const Portraits := preload("res://src/ui/screens/portraits.gd")
const SIDE := 292.0           # width of the two plates
const TOP := 152.0            # they start here, clear of the ant, her feelers and the mushrooms
const HEAD := 60.0            # distance between two heads of the row
const SWAP := 0.18
const SWIPE := 70.0

var ids: Array = []
var index := 0

var _swap := 1.0
var _from := 1.0              # side from which the new texts come
var _finger := Vector2.INF


func _process(dt: float) -> void:
	_swap = minf(1.0, _swap + dt / SWAP)
	super(dt)


func _lay() -> Array[Dictionary]:
	var y := safe.end.y - 46.0
	var reach := (ids.size() * 0.5) * HEAD + 40.0
	var out: Array[Dictionary] = [
		{"id": "go", "rect": Rect2(Vector2(safe.end.x - 232.0, safe.end.y - 84.0), Vector2(208, 72))},
		{"id": "left", "rect": Rect2(Vector2(size.x * 0.5 - reach - 32.0, y - 32.0), Vector2(64, 64))},
		{"id": "right", "rect": Rect2(Vector2(size.x * 0.5 + reach - 32.0, y - 32.0), Vector2(64, 64))},
		{"id": "back", "rect": Rect2(Vector2(safe.position.x + 24.0, safe.end.y - 72.0), word_size("Retour"))},
	]
	for i in ids.size():
		var x := size.x * 0.5 + (i - (ids.size() - 1) * 0.5) * HEAD
		out.append({"id": "ant%d" % i, "rect": Rect2(Vector2(x - HEAD * 0.5, safe.end.y - 78.0), Vector2(HEAD, 64))})
	return out


func handle(ev: InputEvent) -> bool:
	if ev is InputEventScreenTouch:
		_finger = ev.position if ev.pressed else Vector2.INF
	elif ev is InputEventScreenDrag and _finger != Vector2.INF:
		var run_: float = ev.position.x - _finger.x
		if absf(run_) > SWIPE:
			_finger = Vector2.INF
			_browse(index - int(signf(run_)))
		return true
	return super(ev)


## The arrows always change ant; the cursor stays on the way out.
func _move(dir: Vector2) -> void:
	if dir.x != 0.0:
		_browse(index + int(dir.x))


func _browse(to: int) -> void:
	var n := ids.size()
	_from = signf(to - index)
	index = posmod(to, n)
	_swap = 0.0
	focus = "go"
	sound.emit(&"move")
	asked.emit(&"browse", index)


func _look(id: String) -> void:
	if id.begins_with("ant"):
		focus = id
	else:
		super(id)


func _choose(id: String) -> void:
	match id:
		"left":
			_browse(index - 1)
		"right":
			_browse(index + 1)
		"back":
			_back()
		"go":
			sound.emit(&"start")
			asked.emit(&"start", ids[index])
		_:
			if int(id.substr(3)) != index:
				_browse(int(id.substr(3)))
			focus = "go"


func _back() -> void:
	sound.emit(&"back")
	asked.emit(&"quit_run", null)


# ---- Drawing ------------------------------------------------------------------------------
func _draw() -> void:
	var id: String = ids[index]
	var k := Paint.ease_out(_swap)
	var slide := Vector2((1.0 - k) * 28.0 * _from, 0.0)
	var who: Dictionary = Portraits.ANTS[id]
	var left := safe.position.x + 40.0
	var right := safe.end.x - 24.0 - SIDE
	draw_set_transform(slide)
	_header(id, who, left, k)
	_attack(who, left, k)
	_traits(who, right, k)
	draw_set_transform(Vector2.ZERO)
	for side: String in ["left", "right"]:
		var h := heat(side)
		draw_set_transform(rect_of(side).get_center() + Vector2((h * 4.0) * (-1.0 if side == "left" else 1.0), 0), 0.0, Vector2.ONE * (0.92 if _sunk.has(side) else 1.0))
		Paint.disc(self, 24.0, 5 if side == "left" else 6, Pal.GOLD if h > 0.5 else Paint.RIM, Paint.FACE_LIT if h > 0.5 else Paint.FACE)
		Paint.glyph(self, StringName(side), Vector2.ZERO, 24, Pal.UI)
	draw_set_transform(Vector2(0, (1.0 - enter(2)) * 40.0))
	_row()
	word_button("back", "Retour")
	plate_button("go", "C'est elle", "Entrée")
	draw_set_transform(Vector2.ZERO)


func _header(id: String, who: Dictionary, x: float, k: float) -> void:
	var y := safe.position.y + 72.0
	Paint.text(self, Content.CHARS[id].name, Vector2(x, y), Paint.XL, Color(Pal.UI, k), 0.0, true)
	Paint.text(self, who.line, Vector2(x + 2.0, y + 38.0), Paint.M, Color(Paint.Heads.LOOK[id].shell.lerp(Pal.UI, 0.5), k), 0.0, true)
	for i: int in Content.CHARS[id].hearts:
		Paint.icon(self, icons.icon("heart"), Vector2(safe.end.x - 24.0 - 26.0 - i * 44.0, y - 20.0), 50.0 * Paint.land(_swap * 1.4 - i * 0.12))


func _attack(who: Dictionary, x: float, k: float) -> void:
	var lines := Paint.break_lines(Portraits.fill(who.attack), Paint.S, SIDE - 48.0)
	var r := Rect2(Vector2(x - 24.0, safe.position.y + TOP), Vector2(SIDE, 72.0 + lines.size() * Paint.lead(Paint.S)))
	Paint.plate(self, r, 41)
	Paint.text(self, "Au combat", r.position + Vector2(26, 38), Paint.M, Color(Pal.GOLD, k))
	for i in lines.size():
		Paint.text(self, lines[i], r.position + Vector2(26, 68 + i * Paint.lead(Paint.S)), Paint.S, Color(Pal.UI, k))


## What she does well, then what she does not.
func _traits(who: Dictionary, x: float, k: float) -> void:
	var rows: Array = []
	for words: String in who.good + [who.bad]:
		rows.append(Paint.break_lines(Portraits.fill(words), Paint.S, SIDE - 70.0))
	var tall := 34.0
	for lines: PackedStringArray in rows:
		tall += lines.size() * Paint.lead(Paint.S) + 8.0
	var r := Rect2(Vector2(x, safe.position.y + TOP), Vector2(SIDE, tall))
	Paint.plate(self, r, 42)
	var y := r.position.y + 36.0
	for i in rows.size():
		var last := i == rows.size() - 1
		Paint.glyph(self, &"minus" if last else &"plus", Vector2(r.position.x + 28.0, y - 6.0), 16, Color(Paint.NO if last else Pal.ACID, k))
		for l: String in rows[i]:
			Paint.text(self, l, Vector2(r.position.x + 48.0, y), Paint.S, Color(Pal.UI, k))
			y += Paint.lead(Paint.S)
		y += 8.0


func _row() -> void:
	for i in ids.size():
		var id := "ant%d" % i
		var here := i == index
		var at := rect_of(id).get_center()
		var grow := 1.0 + 0.32 * (Paint.land(_swap) if here else 0.0) + 0.12 * heat(id)
		var tint := Color.WHITE if here else Color(0.74, 0.68, 0.72).lerp(Color.WHITE, heat(id))
		Paint.head(self, ids[i], at - Vector2(0, 6.0 if here else 0.0), 42.0, grow, tint)
		if here:
			Paint.resin(self, at + Vector2(0, 33.0), 5.0)
